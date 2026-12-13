# Capability Matrix (Missing-Cell Audit)

This is the missing-cell audit for freqTLS: the authoritative grid of what is
fitted, planned, and unsupported. It is kept synchronized with
`docs/dev-log/known-limitations.md`, `README.Rmd`, `ROADMAP.md`, and `NEWS.md` in
the same commit when a capability changes (AGENTS.md design rule 10). The live
phase status is on the dashboard (`docs/dev-log/dashboard/status.json`).

> **Experimental teaching contract.** Active empirical cases mirror
> the pinned bayesTLS supplement: `zebrafish_o2`, `aphid_tdt`, `snowgum_psii`,
> and the mortality and awake/coma endpoints from `dsuzukii`. Brown shrimp and
> life-stage zebrafish are excluded from the package and examples. The
> supplement's censored-time and hurdle models use brms directly; both
> packages require user-supplied repair parameters. Every implemented cell below remains experimental.

> **1.4.1 optional penalties.** `fit_tls()` and `fit_4pl()` accept Normal
> penalties for named fixed `CTmax` and `log_z` coefficients. Point estimates
> and predictions are supported on penalized fits. Confidence intervals,
> likelihood-ratio tests, and likelihood-based comparisons require prior-free
> fits. Variance-component priors are outside this scope.

> **1.4.0 source surface.** This describes the freqTLS review candidate.
> The user-facing API is
> `standardize_data()` -> `fit_4pl()` -> `tls()` / `extract_tdt()` /
> `predict_survival_curves()` / `diagnose_tdt_fit()`, with `two_stage` as the
> classical comparator; the profileTLS names (`fit_tls`, `tidy_parameters`,
> `get_ctmax`, ...) remain as the internal engine and still work. The matrices
> below state the current family, design, interval, and target-specific limits.

The 0.2.0 release added explicit left-censored Beta observations and multiple
additive independent `CTmax` intercepts. These features remain experimental.

The mean-survival curve defaults to the log-logistic 4PL. `fit_tls(curve =)`
also selects a log-normal or either of two midpoint-centred Weibull curves.
Each uses the same direct `CTmax`/`z` midpoint; `k` retains a
curve-specific scale. Only the log-logistic, constant-shape configuration is
matched to bayesTLS for benchmark-equivalence claims.

The current candidate fits asymptotes under caller-supplied bounds and supports
exact constant `fixed_low` / `fixed_up` values. The `lower` and `upper` aliases
map to the respective endpoints of `bounds`. Fixing both produces a 2PL curve;
the default 4PL remains unchanged. Fixed values cannot vary by predictor or
random effect.

`get_tls_est()` extracts summary quantities from any `tls()` result and returns
paired parametric-bootstrap refits when `tls()` used bootstrap intervals. It
does not manufacture draws for profile or Wald intervals.
The follow-up `tls()` interface also maps legacy `mode` / `p` thresholds,
accepts quantity vectors including `tcrit` when `lethal = TRUE`, and errors with
guidance for recognized Bayesian-only arguments it cannot use.

## 0.2.0 family x design x interval grid

For the ordinary curve parameters, the current experimental source implements the full cross-product of
three families, ungrouped/grouped designs, and Wald/profile/bootstrap confidence
intervals. `beta` consumes a continuous proportion in `(0, 1)`; the two count
families consume successes/trials. “Yes” means implemented with tests and
documentation in the package source.

| Family | Design | Point | Wald | Profile | Bootstrap |
| --- | --- | --- | --- | --- | --- |
| binomial | ungrouped | yes | yes | yes | yes |
| binomial | grouped | yes | yes | yes | yes |
| beta-binomial | ungrouped | yes | yes | yes | yes |
| beta-binomial | grouped | yes | yes | yes | yes |
| beta | ungrouped | yes | yes | yes | yes |
| beta | grouped | yes | yes | yes | yes |

Grouped means per-group `CTmax` and `log_z` through the column interface or
formula designs. The explicit formula interface supports independent fixed
designs on `CTmax` and `log_z`. Raw-data fits without `by` or a compatibility
preset use shared shapes by default. The formula interface also allows independent fixed designs on
`low`, `up`, and `log_k`, including
continuous covariates, subject to the target-specific routing below.

The Beta family supports an additional explicit left-censored observation
mechanism: rows flagged by `left_censored` contribute the probability below the
supplied `censor_limit`. This is an assay-specific input; exact zeros do not
imply censoring. The pinned Snow-gum comparator has no documented detection
limit and remains an uncensored Beta fit.

## Target-specific interval routing

The family grid does not imply that every target is profiled. freqTLS reports
the actual interval route in `interval_type` and `conf.status` rather than
silently presenting a fallback as a profile interval.

| Target | Point | Wald | Profile request | Bootstrap | Important boundary |
| --- | --- | --- | --- | --- | --- |
| `CTmax`, `z`/`log_z`, intercept or factor-level `low`, `k`/`log_k` | yes | yes | likelihood profile | yes | fixed-effects profiles may use bootstrap; random-effects profiles use Wald when they do not close |
| `phi` (beta-binomial or beta) | yes | yes | likelihood profile | yes | weak dispersion identification can make profile coverage poor; with a weak beta-binomial `phi`, default fallback routes `CTmax`/`z` to Wald |
| upper asymptote `up` | yes | delta-method | Wald fallback (`conf.status = "wald_fallback"`) | yes | the disjoint-bounds `beta_up` coordinate is not profiled |
| general continuous shape slopes | yes | yes | Wald fallback | yes | no universal profile coordinate for these slopes |
| random-effect fixed effects | yes | yes | likelihood profile with Laplace rerun | yes | a non-closing profile falls back to Wald; the Confidence Eye uses Wald for speed |
| variance components | yes | log-scale Wald | Wald under a profile request | RE-aware bootstrap | no variance-component profile coordinate |
| absolute/LTx and `T_crit` derived quantities | yes | not universal | not profiled | yes | deterministic post-fit transforms; relative `CTmax` remains the fitted coordinate |
| group contrasts `dCTmax`, `dlog_z` | yes | yes | yes | yes | contrast profiles are for fixed-effect grouped fits; they are rejected for random-effect fits |

The Confidence Eye visualizes the interval actually used; it is never a
posterior density. The default `fit_4pl()` model uses a relative threshold and
constant shapes. Empirical comparisons may specify case-specific shape formulas
to match the pinned paper analysis; those formulas are listed separately in
`docs/design/06-benchmark-protocol.md` and do not expand the default model.

### Interfaces

Both interfaces map to the same engine and produce numerically identical fits:

`standardize_data()` converts recognised input duration units to minutes. An
omitted `tref` / `t_ref` is therefore always `60` minutes (one hour); explicit
numeric values are likewise minutes, including the benchmark-specific 240-minute
estimand. Bare formula/column data must already use minutes.

| Interface | Status | Notes |
| --- | --- | --- |
| column (tidy-eval `y`/`n`/`time`/`temp`/`group`) | fitted (P1-P2) | the original interface; unchanged |
| formula (`tls_bf()` -> `fit_tls()`) | fitted | brms/drmTMB-style grammar; independent fixed designs for `CTmax` and `log_z`; `low`, `up`, and `log_k` have independent fixed designs; multiple additive independent intercepts on `CTmax`, one on each of `log_z`, `low`, or `log_k` |

## Implementation status across 0.1.0 and the 0.2.0 candidate

- Covariate (grouped) effects on the shape parameters (`low` / `up` / `log_k`):
  **fitted** -- via the formula interface (`low ~ group`, `up ~ group`,
  `log_k ~ group`), relaxing the midpoint-only invariant. The engine carries
  per-sub-parameter design matrices, so the intercept-only default is
  byte-identical. Per-group estimates with profile, Wald, and bootstrap intervals
  (`low:<g>` / `k:<g>` profile; `up:<g>` delta-method Wald; all via the bootstrap)
  and per-group `predict()`. Since the continuous-covariate work each shape may
  carry its OWN design independently (factor, continuous covariate, or intercept),
  no longer required to share one design or match `CTmax` / `log_z`. A general
  (continuous) shape coefficient (`k:body_size`) is a link-scale slope with a Wald
  interval (profile routes to Wald); `predict()` rebuilds the design from
  `newdata`. See `docs/dev-log/decisions.md` (2026-06-17).
- Heat-injury prediction (`predict_heat_injury()`): **implemented deterministic prediction** -- the
  deterministic ML analogue of `bayesTLS::predict_heat_injury()`. Accumulates
  thermal damage from the fitted curve under a temperature trace (forward Euler,
  per-step increments) as a fraction of the lethal dose, reads survival back off
  the 4PL (one lethal dose -> the **relative** midpoint survival by default, or
  an **absolute** survival threshold via `target_surv`), with an optional
  damage cutoff `t_c` and an optional Sharpe-Schoolfield `repair` layer (flagged
  as not identified by the data). `bayesTLS`-style aliases accept relative/
  absolute targets, `T_c`, trace time units, `repair_pars`, and
  `irreversible_mortality`; Bayesian repair rates are converted from per hour to
  per minute. Fits use minutes; the default expects minute-valued traces and an
  explicit `trace_unit` converts to minutes. This *predicts* injury from the fitted curve;
  shapes are held at the centering temperature by default. Both packages use
  user-supplied repair parameters.
  Uncertainty: `heat_injury_envelope()` adds a prior-free parametric-bootstrap
  confidence band around the trajectory (the likelihood-path analogue of the
  `bayesTLS` posterior band), and `plot_heat_injury()` draws it; both reuse the
  same dose-accumulation integrator as `predict_heat_injury()` (v0.3). The
  bootstrap envelope evaluates each usable refit's shape formulas.
  `plot_tdt_curve()` accepts relative/absolute target labels and supports linear,
  log, or paired panels. Its log default preserves freqTLS behavior; bayesTLS
  defaults to paired panels.
- Beta (continuous-proportion) family (`family = "beta"`, `family_code = 2`):
  **fitted** -- models a response proportion in `(0, 1)` directly with
  `y ~ Beta(p * phi, (1 - p) * phi)`, no trials `n` required (a dummy is supplied
  internally and ignored by the likelihood). Point estimates, Wald, profile
  (including `phi`), and parametric-bootstrap intervals all work, and grouped
  `CTmax`/`z` are supported. The column interface takes the proportion as `y`;
  the formula interface takes a bare-name response
  (`prop ~ time(duration) + temp(temp)`). See
  `docs/design/02-family-registry.md`.
- Parametric bootstrap confidence intervals: **fitted** -- prior-free, available
  as `confint(method = "bootstrap")` and as the automatic fallback for a
  non-closing fixed-effects profile or a non-positive-definite fixed-effects
  Hessian. If a profile refit cannot reproduce the fitted likelihood, the
  affected limits remain `NA` with `invalid_center`. Random-effects profiles
  use Wald fallback. Percentile limits require at least 20 usable refits;
  otherwise they remain `NA` with `bootstrap_unstable`. Rendered as a distinct
  lens in the Confidence Eye. See
  `docs/design/04-profile-likelihood.md`.
- Canonical bayesTLS comparator cache: **built and independently published**
  from pinned bayesTLS commit `76510412` on Totoro
  (`inst/extdata/canonical_bayesTLS_cache.rds`; SHA-256
  `3b04bb161250abb1628e3018ff25648984b7c6a4131272e6e9c0557b15c3b2f0`).
  It covers all six locked analysis units, records exact hashes/formulas/
  thresholds/versions/seeds and passed sampler diagnostics, and is displayed
  beside live freqTLS fits with actual point differences. The older shrimp and
  life-stage-zebrafish cache remains internal legacy evidence only.
- Multicore bootstrap (`cores`): **fitted** -- forked refits, reproducible
  regardless of cores.
- `derive_ctmax()`: absolute-threshold critical temperature (closed-form inverse
  for constant or cell-mean shapes; bounded single-detected-crossing inverse over the
  observed temperature range for temperature-varying shapes). The default
  reproduces `CTmax`.
- `derive_tcrit()`: the rate-multiplier critical temperature
  anchored at one hour and the selected survival target, then shifted by
  `z * log10(rate / 100)` for constant shapes. For temperature-varying shapes
  and an absolute target, use the one-hour crossing and mean local thermal
  sensitivity of the absolute lethal-time curve. Lethal-endpoint only; `rate` is a fixed
  input (freqTLS does not sample it).
  Relative targets remain supported with temperature-varying shapes because the
  midpoint correction is zero. `extract_tdt()` reports unusable absolute
  bootstrap inversions in its metadata and retains those draws as `NA`. Absolute
  target percentile intervals are conditional on converged refits whose
  asymptotes bracket the target; varying shapes also require one detected
  crossing in range. At least 20 usable refits per fitted group are required.
  The 201-point scan can miss crossings closer than its grid spacing.
- Random intercepts on `CTmax`, `log_z`, `low`, and `log_k`
  (`<param> ~ <fixed> + (1 | group)`): **fitted** -- TMB Laplace, no-RE path
  byte-identical; `sigma_CTmax` (°C) / `sigma_logz` (SD on `log z`) / `sigma_low`
  (SD on `logit low`) / `sigma_logk` (SD on `log k`), all ML and biased low with
  few groups, with log-scale Wald intervals; `ranef()` BLUPs per term;
  profile-likelihood intervals for the fixed effects under the RE(s) (Laplace re-run
  at each grid point; the Confidence Eye stays on Wald for speed); and a prior-free
  RE-aware bootstrap (`method = "bootstrap"`) that redraws each block's deviations
  and refits. Any subset combines (same or different grouping); sharing a grouping
  factor fits independent variances and warns. The upper asymptote `up` is excluded
  (the compiled objective has no random-intercept term for `up`). See
  `docs/design/08-random-effects.md`.
- Random-effect prediction: **fitted** -- `predict(..., re.form = "population")`
  sets random intercepts to zero; `re.form = "conditional"` adds fitted BLUPs
  for known grouping levels supplied in `newdata`. Omitting `re.form` warns and
  returns the population prediction. Specialised surface, lethal-time,
  critical-temperature, and heat-injury helpers are population-level for
  random-effects fits.

## Unsupported in experimental 0.1.0

- Random effects beyond additive independent intercepts on `CTmax` and a single
  intercept on `log_z` / `low` / `log_k` (random slopes, a RE on the upper
  asymptote `up`, multiple grouping terms on the other coordinates, and
  correlated multivariate random effects across coordinates). The 1.3.0
  candidate supports relatedness among levels within one `CTmax` or `log_z`
  term via `gr(species, cov = A)` and a user-supplied matrix. The intercepts on `CTmax` /
  `log_z` / `low` / `log_k` -- with profile intervals for the fixed effects and a
  prior-free RE-aware bootstrap for the variance components -- are fitted.
- Beta / continuous responses: **fitted** (`family = "beta"`). The
  simulated parameter-recovery tests and the Snow-gum development example
  demonstrate this capability. The processed Snow-gum object and vignette ship
  with the MIT notice for the bayesTLS 1.3.0 data component.
- Time-to-event responses: non-goal (the wider TDT literature is largely
  failure-time data; the 4PL count/proportion model is the wrong tool for it).
- Multi-trait joint likelihoods remain a non-goal. The aggregated awake/coma
  count endpoint is supported; censored `t_coma` and hurdle `prod` models are
  not.
- **Fitting** heat-injury / repair sub-models (estimating injury or repair
  dynamics as part of the likelihood): non-goal (belongs to bayesTLS).
  Deterministic heat-injury **prediction** from the already-fitted curve is
  implemented in 0.1.0 (`predict_heat_injury()`; see the implementation section).
- Grouped effects on `low`, `up`, `log_k`: **fitted** (see the implementation
  section). General continuous covariates on the shapes are **also fitted** (each
  shape carries its own independent design; link-scale coefficients + Wald).
- Absolute-threshold default: non-goal (the default is relative).
- A formula interface (`tls_bf()`): **fitted** (a thin front-end to the column
  interface). Predictors on `low`/`up`/`log_k`, shared-column fixed designs for
  `CTmax` / `log_z`, and the limited random-intercept structures listed above
  are retained in experimental 0.1.0.
- CRAN hardening is release engineering rather than a model capability; this
  matrix does not claim public CRAN availability.

## Risk register cross-reference

The risks that shape these cells are R-SHRIMP (vendored shrimp counts),
R-STALE (cache drift), R-IDENT (sparse-mortality non-identifiability), R-RELABS
(relative vs absolute threshold), R-UNITS (time/`tref` mismatch), R-EXTRAP
(CTmax extrapolation), R-PHI (phi convention), R-LICENSE (CC-BY attribution),
R-PROFILE (non-closing profile), and R-POSTERIOR (a figure implying a posterior).
R-LICENSE is enforced per component by `docs/design/47-data-license-ledger.md`;
there is no package-wide assumption that every upstream dataset is CC BY 4.0.
See `SPEC.md` section 14 for the full register and mitigations.
