# freqTLS Vision

`freqTLS` complements `bayesTLS` with profile-likelihood inference. By default it
fits a single-stage log-logistic four-parameter logistic (4PL) thermal-load-sensitivity
(thermal death-time) model by prior-free maximum likelihood through Template Model
Builder (TMB). Optional Normal penalties support point estimation. Optional log-normal and
midpoint-centred Weibull curves preserve the direct midpoint coordinates:
`CTmax` (critical thermal maximum at reference exposure time `tref`) and `z`
(thermal sensitivity, degrees Celsius per order-of-magnitude change in
duration). Both headline quantities are directly profile-able.

## Core idea

The default log-logistic 4PL thermal death-time curve relates survival to
exposure temperature and duration. The bayesTLS framework reads `z` and
`CTmax` off the midpoint of that
curve after fitting. freqTLS instead makes `CTmax` and `z` the model
coordinates, via `mid = log10(tref) - (temp - CTmax) / z`. This is a smooth,
invertible reparameterisation of the bayesTLS constant-shape model, so it has the
same likelihood, the same fitted curve, and the same maximum-likelihood estimate.
What changes is that the headline scientific quantities are now coordinates,
which makes them directly profile-able, and profile likelihood is equivariant
under a monotone reparameterisation, so the `z` profile is `exp()` of the
`log_z` profile.

## Readers and users

The primary readers are:

- applied thermal-biology ecologists and evolutionary biologists who run thermal
  death-time assays and want defensible intervals for `CTmax` and `z`;
- statistical method developers interested in the likelihood-versus-Bayes
  contrast for this model class;
- R package contributors.

## Signature features

- Profile-likelihood confidence intervals for `CTmax` and `z`, displayed as
  Confidence Eyes rather than posterior densities. freqTLS produces likelihood
  confidence intervals; the prose and the figures never imply a posterior.
- An explicit identifiability story: 12 warnings (emitted, never silent) that
  tell the user when the data do not identify the target and point them to
  `bayesTLS` or a bootstrap. The Bayesian path lacks this guard, so it is
  freqTLS's clearest value-add.
- A fair, cached three-way benchmark against `bayesTLS` (Bayesian) and the
  classical two-stage estimator on shared, vendored datasets.

## Scope

The package supports:

- a single-stage thermal-survival model with a default log-logistic 4PL and
  optional log-normal and midpoint-centred Weibull mean curves. All use the
  direct `CTmax`/`z` midpoint; the default uses shared `low`, `up`, and `k`;
- count response data (`binomial`, `beta_binomial` with overdispersion `phi`) and
  continuous proportions (`beta`);
- ungrouped fits, fixed-effect groups via `~ 0 + group`, per-sub-parameter fixed
  predictors and a formula DSL (`tls_bf()`), additive independent random
  intercepts on `CTmax`, and one random intercept on `log_z` / `low` / `log_k`;
- Wald, profile-likelihood, and parametric-bootstrap confidence intervals, with the
  Bates–Watts profile-t small-sample calibration;
- derived heat-injury / `T_crit` quantities and the Confidence-Eye uncertainty plot.

The package does not currently support (non-goals):

- time-to-event or multi-trait responses;
- fitted heat-injury or repair-rate dynamics (deterministic prediction from a
  fitted 4PL and user-supplied scenarios are supported);
- a fit-time absolute-threshold option (the fit is on the relative threshold;
  absolute / p-survival quantities come from `extract_tdt()`) or non-default
  asymptote `bounds`;
- correlated or random-slope random effects, nested random-effect syntax, or a
  random effect / profile coordinate for the upper asymptote `up`;
- universal profile support for `up`, variance components, or continuous shape
  slopes.

## Sibling boundary

- `bayesTLS` (Daniel W. A. Noble, Pieter A. Arnold, Patrice Pottier): the
  Bayesian path, the broad thermal-load-sensitivity workflow, heat-injury models,
  and posterior inference. freqTLS implements **their** framework by
  likelihood; they are co-authors.
- `drmTMB`: general univariate and bivariate distributional regression.
  freqTLS is purpose-built for single-stage thermal-survival models, not
  general regression.

## Core contracts

| Contract | Meaning | Where implemented (planned) | Validation |
| --- | --- | --- | --- |
| `fit_tls()` | tidy-eval fit of the default log-logistic 4PL or an optional midpoint-centred curve by ML | `R/fit_tls.R` | `test-fit-binomial`, `test-alternative-curves` |
| `CTmax` | critical thermal maximum at `tref` | `src/profile_tls.cpp`, `R/extract.R` | `test-parameter-transforms` |
| `z` | thermal sensitivity (deg C per 10-fold duration change) | `src/profile_tls.cpp`, `R/extract.R` | `test-parameter-transforms`, `test-profile` |
| `confint(method = "profile")` | profile-likelihood confidence interval | `R/profile.R`, `R/confint.R` | `test-profile` (`ci_z == exp(ci_log_z)`) |
| Confidence Eye | default uncertainty visual (not a posterior) | `R/plotting.R` | Florence figure-audit gate |

## Evidence standard

An implemented claim needs a code path, test or simulation evidence,
documentation or an example, a check-log entry, and an after-task or after-phase
note for meaningful changes. A planned claim is labelled as planned in
user-facing prose, the roadmap, and the capability matrix.
