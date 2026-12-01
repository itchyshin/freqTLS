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
eta_i = k * (logd_i - mid_i),
p_i  = low + (up - low) * invlogit(-eta_i),
```

with `low = low_min + low_w * invlogit(beta_low)`,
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

For an uncensored continuous proportion, the contribution remains
`-dbeta(y_i, a_i, b_i, log = TRUE)`. A row marked by the explicit logical
`left_censored` input contributes the probability that the latent proportion
falls at or below its supplied detection limit `L_i`:

```
nll_i = -log F_Beta(L_i; a_i, b_i),
```

where `a_i = max(p_i * phi, 1e-8)` and
`b_i = max((1 - p_i) * phi, 1e-8)`, matching the exact-density path. The
likelihood evaluates the regularized incomplete-beta CDF in log space, with a
continued-fraction tail calculation and a central large-shape Edgeworth
approximation; the compiled value and `log_phi` derivative are checked against
R's `pbeta()`. Both inputs are required together, and zero responses are never
automatically interpreted as censored. Bootstrap replicates redraw latent Beta
values and apply each row's limit to generate new censor flags.

## REPORT and ADREPORT

The engine reports the natural-scale parameters for `print`/`summary` (`REPORT`)
and for `sdreport` standard errors (`ADREPORT`):

```
REPORT(low); REPORT(up); REPORT(k); REPORT(phi);
REPORT(beta_CT); REPORT(z_group); REPORT(p_fitted);
ADREPORT(low); ADREPORT(up); ADREPORT(k);
ADREPORT(beta_CT); ADREPORT(beta_logz); ADREPORT(z_group);
if (family_code == 1) ADREPORT(phi);
```

`z_group = exp(beta_logz)` is the per-group thermal sensitivity on the natural
scale.

## Numerical stability

- Positive parameters (`k`, `phi`, `z`) are on log internal scales; `low` and `up`
  each on a logit onto their half-band (disjoint bounds).
- `invlogit(-eta)` is used directly for the descending curve.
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
