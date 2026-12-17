# Likelihoods

This document records the symbolic likelihoods and the TMB C++ implementation
notes for freqTLS. Any change to the likelihood parameterisation (the NLL, the
`phi` convention, the probability clamp) must update this file in the same commit
(AGENTS.md design rule 4). The load-bearing engine is `src/profile_tls.cpp` with
stable numeric helpers in `src/profile_tls_numeric.h`.

## Fitted survival probability

For observation `i` with temperature `T_i`, log10 duration `logd_i`, group design
rows `X_CT_i`, `X_logz_i`:

```
z_i  = exp(X_logz_i . beta_logz),
CT_i = X_CT_i . beta_CT,
mid_i = log10(tref) - (T_i - CT_i) / z_i,
eta_i = k_i * (logd_i - mid_i),
p_i  = low_i + (up_i - low_i) * F_curve(eta_i),
```

For the constant-shape default, `low_i`, `up_i`, and `k_i` are shared across
observations. When shape formulas are supplied, these terms are evaluated for
each observation from their corresponding design rows.

`F_curve` is the selected normalized descending mean curve:
`loglogistic = invlogit(-eta)`, `lognormal = Phi(-eta)`,
`weibull1 = exp(-log(2) exp(eta))`, and
`weibull2 = 1 - exp(-log(2) exp(-eta))`. Log-logistic is the default and
preserves the matched bayesTLS 4PL benchmark. With
`low = low_min + low_w * invlogit(beta_low)`,
`up = up_min + up_w * invlogit(beta_up)`, `k = exp(beta_logk)`. The probability is clamped to `[eps, 1 - eps]`
(`eps = 1e-12`) with a branch-free `CppAD::CondExp`, so the optimiser never sees a
hard 0 or 1 and the gradient stays finite.

## Binomial NLL (family_code 0)

```
nll -= dbinom(y_i, n_i, p_i, log = TRUE).
```

## Beta-binomial NLL (family_code 1)

With `phi = exp(log_phi)`, `a = max(p_i * phi, 1e-8)`,
`b = max((1 - p_i) * phi, 1e-8)`, and `yf = n_i - y_i`, the log density in
`lgamma` form is

```
log f = lgamma(n+1) - lgamma(y+1) - lgamma(yf+1)
      + lgamma(a+b) - lgamma(n+a+b)
      + lgamma(y+a) - lgamma(a)
      + lgamma(yf+b) - lgamma(b),
nll -= log f.
```

The normalizing term uses the same floored shapes `a` and `b` as the remaining
beta-binomial terms. This keeps the TMB likelihood equal to the beta-function
form `lchoose(n,y) + lbeta(y+a,yf+b) - lbeta(a,b)`, including at extreme `phi`.
(`drmTMB::src/drmTMB.cpp:1319-1328`); the CondExp clamp and shape floor follow
`drmTMB::src/drmTMB.cpp:1302-1314`. Provenance is recorded in `inst/COPYRIGHTS`.

`y` and `n` are `DATA_VECTOR` (Type), not IVECTOR, because the beta-binomial needs
`lgamma(y + a)` with `a` a `Type`.

## Beta likelihood with explicit left censoring (family_code 2)

For an uncensored continuous proportion, the contribution is the Beta log
density with `a_i = max(p_i * phi, 1e-8)` and
`b_i = max((1 - p_i) * phi, 1e-8)`. When both shapes are at least 16, the
implementation combines the Stirling normalization and observation terms as

```
log f(y_i) = -phi * KL(Bernoulli(p_i) || Bernoulli(y_i))
             + 0.5 * log(phi * p_i * (1 - p_i))
             - log(sqrt(2 * pi)) - log(y_i * (1 - y_i))
             + C(phi) - C(a_i) - C(b_i),
```

where `C(x)` is the Stirling correction to `log Gamma(x)`. A Taylor series for
`r - log(1 + r)` retains the quadratic deviance when `y_i` is very close to
`p_i`; this preserves the log-precision score instead of subtracting nearly
equal large log-Gamma values. If either shape is below 16, a scaled log-Gamma
increment computes the normalization. The value and score agree with R's
`dbeta()` through `phi = 1e17` in focused tests, including mixed exact and
censored data. At more extreme precision with off-center observations, the
log density can exceed double-precision range.

A row marked by the explicit logical `left_censored` input contributes the
probability that the latent proportion falls at or below its supplied
detection limit `L_i`:

```
nll_i = -log F_Beta(L_i; a_i, b_i),
```

where `a_i = max(p_i * phi, 1e-8)` and
`b_i = max((1 - p_i) * phi, 1e-8)`, matching the exact-density path. Bootstrap
simulation uses the same shape floor when generating latent proportions. The
likelihood evaluates the regularized incomplete-beta CDF in log space.
Small-shape tails use a continued fraction; for fixed limits below `1e-8`, a
log-prefactor continued fraction keeps second derivatives finite. Near the mean
with large shapes, a three-node Gauss-Legendre integral starts from a nearby
TOMS 708 anchor to avoid differentiating its square-root expansion at zero;
other cases use TOMS 708 directly. Values, scores, and Hessians are checked
against R's `pbeta()` over ordinary, tail, and central cases. Both censoring
inputs are required together, and zero responses are never automatically
interpreted as censored. Bootstrap replicates redraw latent Beta values and
apply each row's limit to generate new censor flags.

When censoring columns are supplied, standardization preserves exact interior
proportions and flagged placeholders. It clamps only exact 0/1 endpoints for
the Beta density; an exact upper endpoint is rejected if the requested
`proportion_eps` would clamp it below its detection limit. Direct fitting also
changes only exact uncensored endpoints, leaving other exact observations and
censored placeholders untouched. Without censoring columns, the documented
`proportion_eps` range clamp continues to apply to exact proportions.

## REPORT and ADREPORT

The engine reports the natural-scale parameters for `print`/`summary` (`REPORT`)
and for `sdreport` standard errors (`ADREPORT`):

```
REPORT(low); REPORT(up); REPORT(k); REPORT(phi);
REPORT(beta_CT); REPORT(z_group); REPORT(p_fitted);
ADREPORT(low); ADREPORT(up); ADREPORT(k);
ADREPORT(beta_CT); ADREPORT(beta_logz); ADREPORT(z_group);
if (family_code >= 1) ADREPORT(phi);
```

`z_group = exp(beta_logz)` is the per-group thermal sensitivity on the natural
scale.

## Numerical stability

- Positive parameters (`k`, `phi`, `z`) are on log internal scales; `low` and `up`
  each on a logit onto their half-band (disjoint bounds).
- The selected mean-curve kernel is evaluated directly for the descending
  curve. Its midpoint remains at `eta = 0`; the corresponding inverse maps are
  used by prediction and threshold extraction.
- The probability clamp uses nested `CppAD::CondExpLt`/`CondExpGt`, never an `if`
  on a `Type`.
- The header `src/profile_tls_numeric.h` provides a branch-free `invlogit` and a
  stable `log1p_exp` (the series-vs-direct CondExp switch follows
  `drmTMB::src/drm_numeric.h`). Headers use a `#ifndef` guard.
- `src/init.c` registers the DLL; both `init.c` and `profile_tls.cpp` include the
  drmTMB Boolean.h pre-include guard so the package compiles cleanly under R 4.5's
  Apple clang.

## map fixes

For the binomial family, `log_phi` is mapped out (`map = list(log_phi =
factor(NA))`) so it is not estimated. Starting values: the asymptotes start at
`low ~ 0.05` and `up ~ 0.95` mapped onto their half-bands
(`beta_low = qlogis((0.05 - low_min)/low_w)`,
`beta_up = qlogis((0.95 - up_min)/up_w)`); `beta_logk = log(5)`,
`beta_CT = median(temp)` (per group), `beta_logz = log(3)`, `log_phi = log(100)`.

## Matrix-backed random intercepts

For supplied covariance matrix `A = L L'`, the centered group deviations
`b` have covariance `sigma^2 A`. The Gaussian penalty is
`-sum(dnorm(forwardsolve(L, b), 0, sigma, log = TRUE)) + sum(log(diag(L)))`.
TMB applies it to that grouping term before integrating the random effects.
The response likelihood is the same conditional on `b`. With `A = I`, the
existing independent Gaussian penalty applies.

## Optional Normal penalties

By default, the objective is the prior-free negative log-likelihood.
For each selected fixed coefficient `b`, add
`0.5 * ((b - mean) / sd)^2` to the objective. The omitted Normal
normalization constant is independent of the fitted parameters.
Coefficients on CTmax are in degrees Celsius, and coefficients on
log_z use the natural-log scale. Each coefficient enters the penalty once.
The fixed-coefficient penalty is constant with respect to any random
effects integrated by the Laplace approximation. Subtract the penalty
from the minimized objective to recover the unpenalized marginal negative
log-likelihood at the MAP estimates. Use this value as a diagnostic.
