// Stable numeric helpers for the freqTLS 4PL likelihood.
//
// These helpers are adapted (patterns only) from the drmTMB package
// (src/drm_numeric.h, GPL-3, https://github.com/itchyshin/drmTMB):
// the series-vs-direct CondExp switching for log1p / log1p(exp()) is theirs.
// freqTLS is GPL-3; see LICENSE.
#ifndef FREQTLS_NUMERIC_H
#define FREQTLS_NUMERIC_H

// Numerically stable inverse logit: 1 / (1 + exp(-eta)), branch-free.
template<class Type>
Type profile_tls_inv_logit(Type eta)
{
  return Type(1.0) / (Type(1.0) + exp(-eta));
}

// Stable log(1 + exp(eta)). For large eta, exp(eta) overflows, so fall back to
// logspace_add(0, eta); for moderate/small eta use a direct/series form. The
// series-vs-direct CondExp split follows drmTMB::drm_log1p_exp_stable.
template<class Type>
Type profile_tls_log1p_exp(Type eta)
{
  Type eta_for_direct = CppAD::CondExpGt(eta, Type(35.0), Type(0.0), eta);
  Type x = exp(eta_for_direct);
  Type series = x - x * x / Type(2.0) + x * x * x / Type(3.0);
  Type direct = log(Type(1.0) + x);
  Type small = CppAD::CondExpLt(x, Type(1e-6), series, direct);
  Type stable = logspace_add(Type(0.0), eta);
  return CppAD::CondExpGt(eta, Type(35.0), stable, small);
}

// Stirling's correction to log Gamma(x) for x >= 16. The first omitted
// term has magnitude below 2e-18 on this domain.
template<class Type>
Type profile_tls_stirling_correction(Type x)
{
  Type inv = Type(1.0) / x;
  Type inv2 = inv * inv;
  return inv * (Type(1.0 / 12.0) + inv2 *
    (Type(-1.0 / 360.0) + inv2 * (Type(1.0 / 1260.0) + inv2 *
    (Type(-1.0 / 1680.0) + inv2 * (Type(1.0 / 1188.0) -
                                   inv2 * Type(691.0 / 360360.0))))));
}

// log Gamma(shape + count) - log Gamma(shape) - count * log(shape).
// Using the scaled increment avoids subtracting large log Gamma values
// when phi is large and preserves the generalized density for real counts.
template<class Type>
Type profile_tls_scaled_log_gamma_increment(Type shape, Type count)
{
  const Type cutoff = Type(16.0);
  Type direct_shape = CppAD::CondExpLt(shape, cutoff, shape, cutoff);
  Type direct = lgamma(direct_shape + count) - lgamma(direct_shape) -
    count * log(direct_shape);

  Type x = CppAD::CondExpLt(shape, cutoff, cutoff, shape);
  Type r = count / x;
  const Type series_cutoff = Type(1e-3);
  Type s = CppAD::CondExpLt(r, series_cutoff, r, Type(0.0));
  // Use series for log(1+r) and ((1+r)*log(1+r)-r)/r as r tends to zero.
  Type log1p_series = s * (Type(1.0) + s * (Type(-0.5) + s *
    (Type(1.0 / 3.0) + s * (Type(-0.25) + s * Type(0.2)))));
  Type log1p_r = CppAD::CondExpLt(r, series_cutoff, log1p_series,
                                  log(Type(1.0) + r));
  Type core_series = count * s * (Type(0.5) + s * (Type(-1.0 / 6.0) + s *
    (Type(1.0 / 12.0) + s * (Type(-1.0 / 20.0) + s * Type(1.0 / 30.0)))));
  Type core = CppAD::CondExpLt(r, series_cutoff, core_series,
                               x * log1p_r - count + count * log1p_r);
  Type stirling = core - Type(0.5) * log1p_r +
    profile_tls_stirling_correction(x + count) -
    profile_tls_stirling_correction(x);
  return CppAD::CondExpLt(shape, cutoff, direct, stirling);
}

template<class Float>
Float profile_tls_lentz_denominator(Float x)
{
  const double floor = 1e-30;
  if (x < -floor || x > floor) return x;
  return x < 0.0 ? Float(-floor) : Float(floor);
}

// Modified Lentz continued fraction for the incomplete beta ratio. Keep
// the fixed iteration count so integer shapes retain their derivatives
// even when the fraction for the value terminates exactly.
template<class Float>
Float profile_tls_log_beta_tail_cf(Float x, Float a, Float b)
{
  using std::log;
  Float sum = a + b;
  Float c = 1.0;
  Float initial = (1.0 - x) + (1.0 - b) * x / (a + 1.0);
  Float d = 1.0 / profile_tls_lentz_denominator(initial);
  Float h = d;
  for (int m = 1; m <= 150; ++m) {
    double m2 = 2.0 * m;
    Float u = (m / (a + m2 - 1.0)) * ((b - m) * x / (a + m2));
    d = 1.0 / profile_tls_lentz_denominator(Float(1.0 + u * d));
    c = profile_tls_lentz_denominator(Float(1.0 + u / c));
    h *= d * c;

    u = -((a + m) / (a + m2)) * ((sum + m) * x / (a + m2 + 1.0));
    d = 1.0 / profile_tls_lentz_denominator(Float(1.0 + u * d));
    c = profile_tls_lentz_denominator(Float(1.0 + u / c));
    h *= d * c;
  }
  return atomic::toms708::brcomp(a, b, x, Float(1.0 - x), 1) + log(h) - log(a);
}

template<class Float>
Float profile_tls_central_beta_pdf(Float x, Float a, Float b)
{
  using std::exp;
  Float complement = 1.0 - x;
  return exp(atomic::toms708::brcomp(a, b, x, complement, 1)) / (x * complement);
}

template<class Float>
Float profile_tls_beta_logcdf(Float x, Float a, Float b)
{
  using std::exp;
  using std::log;
  using std::sqrt;
  Float total = a + b;
  if (a <= 40.0 || b <= 40.0) {
    // Some of TOMS 708's small-shape special cases drop derivatives at
    // exact integer and half-integer shapes. Only reuse its stable prefactor.
    if (x < (a + 1.0) / (total + 2.0)) {
      return profile_tls_log_beta_tail_cf(x, a, b);
    }
    Float log_tail = profile_tls_log_beta_tail_cf(Float(1.0 - x), b, a);
    return atomic::robust_utils::logspace_sub(Float(0.0), log_tail);
  }
  if (a > 100.0 && b > 100.0) {
    // Work from the nearer endpoint so a small offset remains representable.
    bool reflect = a > b;
    Float q = reflect ? Float(1.0 - x) : x;
    Float left_shape = reflect ? b : a;
    Float right_shape = reflect ? a : b;
    Float mean = left_shape / total;
    Float sd = sqrt(mean * (1.0 - mean) / (total + 1.0));
    Float distance = q - mean;
    if (distance > -0.005 * sd && distance < 0.005 * sd) {
      // TOMS 708's large-shape expansion differentiates sqrt(0) at the
      // mean. Evaluate the CDF at a nearby anchor, then integrate its
      // smooth density to x with a three-node Gauss-Legendre rule.
      Float anchor = mean - 0.01 * sd;
      Float half_width = 0.5 * (q - anchor);
      Float center = anchor + half_width;
      Float offset = sqrt(3.0 / 5.0) * half_width;
      Float increment = half_width * (
        (5.0 / 9.0) *
          (profile_tls_central_beta_pdf(Float(center - offset), left_shape, right_shape) +
           profile_tls_central_beta_pdf(Float(center + offset), left_shape, right_shape)) +
        (8.0 / 9.0) * profile_tls_central_beta_pdf(center, left_shape, right_shape)
      );
      Float log_tail = log(exp(atomic::toms708::pbeta(anchor, left_shape, right_shape, 1, 1)) +
                           increment);
      return reflect ? atomic::robust_utils::logspace_sub(Float(0.0), log_tail) : log_tail;
    }
  }
  return atomic::toms708::pbeta(x, a, b, 1, 1);
}

// Local numerical branches are selected at each evaluation of the atomic.
// The censoring limit x is fixed data; differentiate only the two shapes.
TMB_BIND_ATOMIC(profile_tls_log_pbeta, 011,
                profile_tls_beta_logcdf(x[0], x[1], x[2]))

template<class Type>
Type profile_tls_log_beta_cdf(Type x, Type a, Type b)
{
  CppAD::vector<Type> args(4);
  args[0] = x;
  args[1] = a;
  args[2] = b;
  args[3] = Type(0.0); // Evaluate the function; TMB advances derivative orders.
  return profile_tls_log_pbeta(args)[0];
}

#endif
