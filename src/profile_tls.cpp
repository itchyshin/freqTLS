// freqTLS TMB likelihood: single-stage 4PL thermal-load-sensitivity model
// with a direct CTmax / log_z midpoint reparameterisation and disjoint-bounds
// asymptotes (matching bayesTLS::compute_4pl_bounds). Families: binomial (0),
// beta-binomial (1), beta (2).
//
// Engineering patterns adapted from drmTMB (GPL-3,
// https://github.com/itchyshin/drmTMB):
//   - the Boolean.h pre-include guard below mirrors drmTMB::src/drmTMB.cpp:1-14;
//   - the beta-binomial lgamma density follows drmTMB::src/drmTMB.cpp:1319-1328;
//   - the CondExp probability clamp and shape floor follow
//     drmTMB::src/drmTMB.cpp:1302-1314.
// freqTLS is GPL-3; see LICENSE.

// R 4.5's Apple clang headers currently use a diagnostic pragma for
// -Wfixed-enum-extension that this local clang does not recognize. Including
// Boolean.h through the legacy branch before TMB avoids a package-check
// installation warning without shipping non-portable compiler flags.
#include <Rconfig.h>
#ifdef HAVE_ENUM_BASE_TYPE
#define FREQTLS_RESTORE_HAVE_ENUM_BASE_TYPE 1
#undef HAVE_ENUM_BASE_TYPE
#endif
#include <R_ext/Boolean.h>
#ifdef FREQTLS_RESTORE_HAVE_ENUM_BASE_TYPE
#define HAVE_ENUM_BASE_TYPE 1
#endif
#include <TMB.hpp>
#include "profile_tls_numeric.h"

// Bind expm1 for CppAD so Weibull 2 retains precision close to q = 0.
TMB_ATOMIC_VECTOR_FUNCTION(profile_tls_expm1, 1,
  ty[0] = std::expm1(tx[0]);,
  px[0] = py[0] * exp(tx[0]);
)

// For b ~ N(0, sd^2 L L^T), solve L v = b and account for the Jacobian
// of the solve. The parameters b remain the actual group deviations.
template<class Type>
Type profile_tls_covariance_nll(const vector<Type>& b, int offset,
                                const matrix<Type>& L, const Type& sd)
{
  vector<Type> v(L.rows());
  Type nll = Type(0.0);
  for (int i = 0; i < L.rows(); ++i) {
    Type residual = b(offset + i);
    for (int j = 0; j < i; ++j) {
      residual -= L(i, j) * v(j);
    }
    v(i) = residual / L(i, i);
    nll += log(L(i, i)) - dnorm(v(i), Type(0.0), sd, true);
  }
  return nll;
}

template<class Type>
Type objective_function<Type>::operator()()
{
  // ---- data ----------------------------------------------------------------
  DATA_VECTOR(y);          // successes (survived), Type so beta-binomial works
  DATA_VECTOR(n);          // trials (total)
  DATA_IVECTOR(left_censored); // explicit Beta observation-censoring flag
  DATA_VECTOR(censor_limit);   // row-specific lower detection limit
  DATA_VECTOR(log_time);   // log10(duration)
  DATA_VECTOR(temp);       // assay temperature (deg C)
  DATA_MATRIX(X_CT);       // design matrix for CTmax
  DATA_MATRIX(X_logz);     // design matrix for log(z)
  DATA_MATRIX(X_low);      // design matrix for low (logit)
  DATA_MATRIX(X_up);       // design matrix for up (disjoint-bounds logit)
  DATA_MATRIX(X_logk);     // design matrix for log(k)
  DATA_INTEGER(low_shared);  // scalar shortcut only for an intercept-only design
  DATA_INTEGER(up_shared);
  DATA_INTEGER(logk_shared);
  DATA_INTEGER(family_code); // 0 binomial, 1 beta_binomial, 2 beta
  // Older TMB input lists predate curve selection and use log-logistic.
  int mean_curve_code = 0;
  if (!Rf_isNull(getListElement(this->data, "curve_code"))) {
    DATA_INTEGER(curve_code); // 0 log-logistic, 1 log-normal, 2/3 Weibull 1/2
    mean_curve_code = curve_code;
  }
  if (mean_curve_code < 0 || mean_curve_code > 3) {
    Rf_error("Invalid mean curve code");
  }
  DATA_SCALAR(log10_tref); // log10 of the reference time
  DATA_SCALAR(low_min);    // disjoint asymptote bounds (bayesTLS compute_4pl_bounds):
  DATA_SCALAR(low_w);      //   low in [low_min, low_min + low_w]
  DATA_SCALAR(up_min);     //   up  in [up_min,  up_min  + up_w]
  DATA_SCALAR(up_w);
  DATA_INTEGER(fixed_low);
  DATA_SCALAR(fixed_low_value);
  DATA_INTEGER(fixed_up);
  DATA_SCALAR(fixed_up_value);
  DATA_IVECTOR(re_index);  // legacy first CTmax random-intercept index
  DATA_IMATRIX(re_index_CT); // flattened indices, one crossed CTmax RE per column
  DATA_IVECTOR(re_sd_index_CT); // SD component index per flattened CTmax level
  DATA_INTEGER(n_re_CT_terms); // number of CTmax grouping factors
  DATA_IVECTOR(re_index_logz); // 0-based random-intercept group per obs (log_z RE)
  DATA_IVECTOR(re_index_low);  // 0-based random-intercept group per obs (low RE)
  DATA_IVECTOR(re_index_logk); // 0-based random-intercept group per obs (log_k RE)

  // ---- parameters ----------------------------------------------------------
  PARAMETER_VECTOR(beta_low);   // lower-asymptote coefficients (logit, per column)
  PARAMETER_VECTOR(beta_up);    // upper-asymptote coefficients (disjoint-bounds logit, per column)
  PARAMETER_VECTOR(beta_logk);  // log-steepness coefficients (per column)
  PARAMETER_VECTOR(beta_CT);    // CTmax coefficients (per design column)
  PARAMETER_VECTOR(beta_logz);  // log(z) coefficients (per design column)
  PARAMETER(log_phi);           // log precision (beta-binomial and Beta)
  PARAMETER_VECTOR(b_CT);       // CTmax random intercepts (empty vector => no RE)
  PARAMETER_VECTOR(log_sd_CT);  // one log SD per CTmax grouping factor
  PARAMETER_VECTOR(b_logz);     // log(z) random intercepts (empty vector => no RE)
  PARAMETER(log_sd_logz);       // log SD of the log(z) random intercept
  PARAMETER_VECTOR(b_low);      // lower-asymptote random intercepts (empty => no RE)
  PARAMETER(log_sd_low);        // log SD of the low random intercept
  PARAMETER_VECTOR(b_logk);     // log-steepness random intercepts (empty => no RE)
  PARAMETER(log_sd_logk);       // log SD of the log_k random intercept

  Type eps = Type(1e-12);
  Type phi = exp(log_phi);

  vector<Type> CT   = X_CT * beta_CT;
  vector<Type> logz = X_logz * beta_logz;

  // Shape parameters. Only an intercept-only design takes the scalar path,
  // preserving the bit-identical shared-shape likelihood. Any nonconstant
  // one-column design (for example `~ 0 + x`) uses its per-observation matrix
  // product just like a wider continuous design. Each shape sub-parameter has
  // its own design and may be shared or vary independently.
  // Disjoint-bounds asymptotes (bayesTLS::compute_4pl_bounds): low and up each map
  // an unconstrained coefficient onto a half-open interval splitting [lower, upper]
  // at its midpoint, so low < up by construction and `up` is a DIRECT coordinate
  // (no nested gap on low). Each shape sub-parameter has its OWN design and may be
  // shared (a single intercept coefficient -> the scalar path) or vary per
  // observation, INDEPENDENTLY of the others.
  Type low_s = fixed_low ? fixed_low_value :
    low_min + profile_tls_inv_logit(beta_low(0)) * low_w;
  Type up_s = fixed_up ? fixed_up_value :
    up_min + profile_tls_inv_logit(beta_up(0)) * up_w;
  Type k_s   = exp(beta_logk(0));
  vector<Type> low_lin, up_lin, logk_lin;
  if (!low_shared)  low_lin  = X_low  * beta_low;
  if (!up_shared)   up_lin   = X_up   * beta_up;
  if (!logk_shared) logk_lin = X_logk * beta_logk;

  // Per-design-column natural-scale shape values for the report, each sized to its
  // OWN coefficient vector. low and up are now INDEPENDENT (disjoint bounds), so
  // `up` is sized to beta_up directly.
  vector<Type> low(beta_low.size());
  for (int j = 0; j < beta_low.size(); ++j) {
    low(j) = fixed_low ? fixed_low_value :
      low_min + profile_tls_inv_logit(beta_low(j)) * low_w;
  }
  vector<Type> up(beta_up.size());
  for (int j = 0; j < beta_up.size(); ++j) {
    up(j) = fixed_up ? fixed_up_value :
      up_min + profile_tls_inv_logit(beta_up(j)) * up_w;
  }
  vector<Type> k(beta_logk.size());
  for (int j = 0; j < beta_logk.size(); ++j) {
    k(j) = exp(beta_logk(j));
  }

  Type nll = Type(0.0);
  vector<Type> p_fitted(y.size());

  for (int i = 0; i < y.size(); ++i) {
    // log(z) with an optional random intercept, added on the LOG scale BEFORE
    // exp(): when b_logz is empty (no RE) logz_i equals logz(i) exactly, so
    // z_i = exp(logz(i)) is byte-identical to the no-RE model.
    Type logz_i = logz(i);
    if (b_logz.size() > 0) logz_i += b_logz(re_index_logz(i));
    Type z_i = exp(logz_i);
    // CTmax with an optional random intercept. When b_CT is empty (no RE) CT_i
    // equals CT(i) exactly, so the no-RE likelihood is byte-identical.
    Type CT_i = CT(i);
    if (b_CT.size() > 0) {
      for (int j = 0; j < n_re_CT_terms; ++j) {
        int idx = re_index_CT(i, j);
        if (idx >= 0) CT_i += b_CT(idx);
      }
    }
    // Per-observation shape values (disjoint bounds). low and up each map their
    // own coordinate onto [min, min + w]; low may carry a random intercept on its
    // pre-bounds logit coordinate (added before inv_logit). up has no RE and is a
    // direct coordinate independent of low.
    Type low_i;
    if (fixed_low) {
      low_i = fixed_low_value;
    } else if (b_low.size() > 0) {
      Type low_eta = (low_shared ? beta_low(0) : low_lin(i)) + b_low(re_index_low(i));
      low_i = low_min + profile_tls_inv_logit(low_eta) * low_w;
    } else {
      low_i = low_shared ? low_s : (low_min + profile_tls_inv_logit(low_lin(i)) * low_w);
    }
    Type up_i = fixed_up ? fixed_up_value :
      (up_shared ? up_s : (up_min + profile_tls_inv_logit(up_lin(i)) * up_w));
    // log_k, with an optional random intercept on the log scale (bit-identical
    // when b_logk is empty).
    Type k_i;
    if (b_logk.size() > 0) {
      Type logk_eta = (logk_shared ? beta_logk(0) : logk_lin(i)) + b_logk(re_index_logk(i));
      k_i = exp(logk_eta);
    } else {
      k_i = logk_shared ? k_s : exp(logk_lin(i));
    }
    Type mid = log10_tref - (temp(i) - CT_i) / z_i;    // direct CTmax/z param
    Type eta = k_i * (log_time(i) - mid);
    Type p;
    if (mean_curve_code == 0) {
      p = low_i + (up_i - low_i) * profile_tls_inv_logit(-eta);
    } else {
      Type q;
      if (mean_curve_code == 1) {
        q = pnorm(Type(-eta));
      } else {
        Type log_hazard = mean_curve_code == 2 ? eta : -eta;
        // The Weibull tails have saturated by 8, before exp can overflow.
        Type cap = Type(8.0);
        log_hazard = CppAD::CondExpGt(log_hazard, cap, cap, log_hazard);
        Type neg_hazard = -Type(std::log(2.0)) * exp(log_hazard);
        if (mean_curve_code == 2) {
          q = exp(neg_hazard);
        } else {
          CppAD::vector<Type> args(1);
          args[0] = neg_hazard;
          q = -profile_tls_expm1(args)[0];
        }
      }
      p = low_i + (up_i - low_i) * q;
    }
    // clamp p to [eps, 1 - eps] without branching on a Type (drmTMB pattern)
    p = CppAD::CondExpLt(
      p, eps, eps,
      CppAD::CondExpGt(p, Type(1.0) - eps, Type(1.0) - eps, p)
    );
    p_fitted(i) = p;

    if (family_code == 0) {
      nll -= dbinom(y(i), n(i), p, true);
    } else if (family_code == 1) {
      // Beta-binomial with the binomial-limit terms factored out.
      Type a = p * phi;
      Type b = (Type(1.0) - p) * phi;
      // shape floor to keep lgamma well behaved (drmTMB:1302-1314)
      Type shape_floor = Type(1e-8);
      a = CppAD::CondExpLt(a, shape_floor, shape_floor, a);
      b = CppAD::CondExpLt(b, shape_floor, shape_floor, b);
      Type yf = n(i) - y(i);
      Type log_odds = log(a / b);
      Type log_density =
        lgamma(n(i) + Type(1.0)) -
        lgamma(y(i) + Type(1.0)) -
        lgamma(yf + Type(1.0)) -
        y(i) * profile_tls_log1p_exp(Type(-log_odds)) -
        yf * profile_tls_log1p_exp(log_odds) +
        profile_tls_scaled_log_gamma_increment(a, y(i)) +
        profile_tls_scaled_log_gamma_increment(b, yf) -
        profile_tls_scaled_log_gamma_increment(a + b, n(i));
      nll -= log_density;
    } else {
      // beta: continuous proportion y in (0, 1). Same p*phi / (1-p)*phi shape
      // convention as the beta-binomial, with the shapes floored so the density stays
      // well behaved (drmTMB:1302-1314). n(i) is an unused dummy here.
      Type a = p * phi;
      Type b = (Type(1.0) - p) * phi;
      Type shape_floor = Type(1e-8);
      a = CppAD::CondExpLt(a, shape_floor, shape_floor, a);
      b = CppAD::CondExpLt(b, shape_floor, shape_floor, b);
      if (left_censored(i)) {
        nll -= profile_tls_log_beta_cdf(censor_limit(i), a, b);
      } else {
        nll -= profile_tls_log_beta_density(asDouble(y(i)), p, a, b);
      }
    }
  }

  // Random-intercept prior on CTmax. Skipped when there is no RE, so the no-RE
  // negative log-likelihood is byte-identical to the fixed-effects model.
  if (b_CT.size() > 0) {
    // Optional fields are absent for independent blocks and older TMB inputs.
    int structured_term = -1;
    if (!Rf_isNull(getListElement(this->data, "re_covariance_chol_CT"))) {
      DATA_MATRIX(re_covariance_chol_CT);
      DATA_INTEGER(re_covariance_CT_term);
      DATA_INTEGER(re_covariance_CT_offset);
      structured_term = re_covariance_CT_term;
      Type sd_CT = exp(log_sd_CT(structured_term));
      nll += profile_tls_covariance_nll(b_CT, re_covariance_CT_offset,
                                        re_covariance_chol_CT, sd_CT);
    }
    for (int j = 0; j < b_CT.size(); ++j) {
      int term = re_sd_index_CT(j);
      if (term == structured_term) continue;
      Type sd_CT_j = exp(log_sd_CT(term));
      nll -= dnorm(b_CT(j), Type(0.0), sd_CT_j, true);
    }
  }
  // Random-intercept prior on log(z). Skipped when there is no RE, so the no-RE
  // negative log-likelihood is byte-identical to the fixed-effects model.
  if (b_logz.size() > 0) {
    Type sd_logz = exp(log_sd_logz);
    if (!Rf_isNull(getListElement(this->data, "re_covariance_chol_logz"))) {
      DATA_MATRIX(re_covariance_chol_logz);
      nll += profile_tls_covariance_nll(b_logz, 0, re_covariance_chol_logz, sd_logz);
    } else {
      nll -= dnorm(b_logz, Type(0.0), sd_logz, true).sum();
    }
  }
  // Random-intercept priors on low / log_k. Skipped when absent (byte-identical).
  if (b_low.size() > 0) {
    Type sd_low = exp(log_sd_low);
    nll -= dnorm(b_low, Type(0.0), sd_low, true).sum();
  }
  if (b_logk.size() > 0) {
    Type sd_logk = exp(log_sd_logk);
    nll -= dnorm(b_logk, Type(0.0), sd_logk, true).sum();
  }

  vector<Type> z_group = exp(beta_logz);

  REPORT(low);
  REPORT(up);
  REPORT(k);
  REPORT(phi);
  REPORT(beta_CT);
  REPORT(z_group);
  REPORT(p_fitted);
  if (b_CT.size() > 0) {
    vector<Type> sigma_CT = exp(log_sd_CT);
    REPORT(sigma_CT);
    REPORT(b_CT);
  }
  if (b_logz.size() > 0) {
    Type sigma_logz = exp(log_sd_logz);
    REPORT(sigma_logz);
    REPORT(b_logz);
  }
  if (b_low.size() > 0) {
    Type sigma_low = exp(log_sd_low);
    REPORT(sigma_low);
    REPORT(b_low);
  }
  if (b_logk.size() > 0) {
    Type sigma_logk = exp(log_sd_logk);
    REPORT(sigma_logk);
    REPORT(b_logk);
  }

  ADREPORT(low);
  ADREPORT(up);
  ADREPORT(k);
  ADREPORT(beta_CT);
  ADREPORT(beta_logz);
  ADREPORT(z_group);
  if (family_code >= 1) ADREPORT(phi);
  if (b_CT.size() > 0) {
    vector<Type> sigma_CT = exp(log_sd_CT);
    ADREPORT(sigma_CT);
  }
  if (b_logz.size() > 0) {
    Type sigma_logz = exp(log_sd_logz);
    ADREPORT(sigma_logz);
  }
  if (b_low.size() > 0) {
    Type sigma_low = exp(log_sd_low);
    ADREPORT(sigma_low);
  }
  if (b_logk.size() > 0) {
    Type sigma_logk = exp(log_sd_logk);
    ADREPORT(sigma_logk);
  }

  return nll;
}
