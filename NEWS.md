# freqTLS 1.4.1

- `fit_tls()` and `fit_4pl()` accept optional Normal penalties for named
  fixed `CTmax` and `log_z` coefficients. Penalized (MAP) fits provide point
  estimates and point predictions. Confidence intervals and likelihood-based
  model comparisons are available for prior-free fits.
- The new Optional priors and penalties article works through a sparse assay.
  Prior-free maximum likelihood remains the default.

# freqTLS 1.4.0.1

- Shortened release checks by using small seeded bootstrap tests and avoiding
  duplicate canonical fits during CRAN checks. The full regression suite
  retains the canonical fits.
- The bayesTLS comparison renders the four-hour mortality point estimates
  directly and includes the bootstrap confidence interval as a runnable example. The random-effects vignette likewise provides an
  optional population CTmax profile alongside its live Wald intervals.

# freqTLS 1.4.0

- Seven fitting and reporting functions now take `object`. The old named
  `fit` argument prints a migration message. Heat-injury functions print the
  minute assumption when a trace is supplied without `trace_unit`.

- Formula and likelihood-profile objects now print complete summaries to standard
  output. General `log_z` coefficients carry the log-scale label in
  `tidy_parameters()`. Old positional column calls still work in the
  log-normal and Weibull fitters.
- Use `tls(method = "bootstrap")` and `get_tls_est()` for new extraction code.
  The nested `extract_tdt()` format and its accessors remain available.
  In `tls()`, absolute thresholds now set `meta$mode = "absolute"` and
  record the threshold probability in `meta$p`.

## Breaking changes

* Two-stage output uses `CTmax` at the reference duration recorded in
  `t_ref` (minutes). Replace `CTmax_1hr` with `CTmax` and check that
  `t_ref == 60` for a one-hour estimate. Both `ts_ci()` methods report
  the reference duration alongside the corresponding estimate or bounds.

* The unpublished brown-shrimp and life-stage zebrafish datasets and their
  legacy caches are no longer bundled. The oxygen-gradient zebrafish dataset
  remains available as `zebrafish_o2`.
* For a grouped prediction, the fitted factor column and the compatibility
  `group` column must agree if you supply both. Supply either one to choose
  the fitted group.
* The default damage-rate floor in `derive_tcrit()` is the geometric midpoint
  of 0.1 and 1 percent per hour, matching the default in `tls()`. Supply
  `rate = 1` to reproduce the previous result.

* `simulate_tls()` now defaults to durations of 30–480 minutes, `tref = 60`,
  `z = 4`, and the random grouping column `group`. Supply the earlier design
  and names explicitly when reproducing a simulation. Use `re_rho` for
  cross-trait correlation and a matrix `re_cor` for correlations among groups.
* With `by` alone, `fit_4pl()` gives each observed group its own midpoint
  coordinates and temperature-dependent shape curves. For constant shapes,
  specify the grouped midpoint formulas directly and set `low = up = k = ~1`
  through the individual arguments.
* `derive_lt()` defaults to the fitted relative midpoint. Use
  `target_surv = 0.5` to reproduce the former absolute default.
* Absolute threshold summaries with temperature-varying shapes report the
  mean local thermal sensitivity. Their critical damage-rate temperature uses
  the one-hour crossing and a shift based on that local sensitivity.
* Heat-injury predictions and envelopes hold fitted shapes at the centering
  temperature by default. Set `shape = "varying"` to use the earlier rule.
  The returned `time_min` names the minute scale explicitly.

## Interface fixes

* `ranef()` uses the shared `nlme` generic so both packages' methods dispatch.
* Use `object` as the first argument to `plot_survival_curves()` and
  `plot_tdt_curve()`. The old name `fit` is accepted with a migration message.
* Summary readers report unsupported random-effect and unknown group
  requests. `tdt_parameter_table()` reports an error for an unsupported
  bootstrap request instead of returning Wald limits.
* Integrate the test coverage, survival-band diagnostics, and simulation
  changes from PRs #66, #70, and #71.

# freqTLS 1.3.0

* Supply a named genetic or phylogenetic covariance matrix with
  `(1 | gr(species, cov = A))` and `data2 = list(A = A)` for random intercepts on
  `CTmax` and `log_z`. Conditional predictions and bootstrap refits use the
  fitted covariance structure.
* Request `compat = "bayesTLS_1.3.0"` in `standardize_data()` and `fit_4pl()` to
  use hours for unspecified input units and temperature-dependent shape
  formulas for unspecified shapes. Existing calls retain their current defaults.
* Conditional prediction now uses the fitted deviations from each separate
  crossed intercept on `CTmax`.

# freqTLS 0.2.0

## Compatibility and paper-model follow-up

* Add optional log-normal and midpoint-centred Weibull type 1 and type 2
  thermal-survival curves to `fit_tls()`, `simulate_tls()`, prediction,
  threshold extraction, plotting, and deterministic heat-injury prediction.
  The log-logistic curve remains the default and the only configuration covered
  by the exact bayesTLS benchmark-equivalence claim. Steepness `k` is
  curve-specific.

* Accept legacy `tls(mode, p)` threshold aliases, quantity vectors including
  `tcrit` (with explicit `lethal = TRUE`), preserve explicit quantity selection
  when `lethal = TRUE`, and report recognized bayesTLS tuning arguments that
  freqTLS cannot honor.
* Make `fit_4pl()` and `fit_tls()` reject Bayesian HMC settings such as
  `adapt_delta` and `max_treedepth`, and validate the supported `nlminb`
  optimizer-control names, value types, and ranges so misspelled or malformed
  settings are not silently coerced. Both entry points also reject non-logical
  `trace` values, accept `abs.tol = 0`, and pass vector `scale` to the
  correct `nlminb()` argument while requiring scalar `scale.init`.

* Support an explicit left-censored observation mechanism for the Beta family.
  Supply both a censor flag and an assay detection limit; zero values are not
  automatically censored. The pinned Snow-gum comparator remains an ordinary
  Beta fit and is not treated as evidence for a detection limit.
* Support multiple additive independent random intercepts on `CTmax`, with a
  separate variance per grouping factor. The crossed plant/day implementation
  is tested on synthetic data; the Snow-gum comparator remains plant-only.
* Allow custom ordered asymptote bounds and fixed natural-scale values for
  `low` and `up`, including the exact fixed-asymptote 2PL. The default 4PL
  bounds and estimated asymptotes remain unchanged. The bayesTLS-style
  `lower` and `upper` arguments map individually to the endpoints of `bounds`.
* Add `get_tls_est()` for `tls()` summaries and paired parametric-bootstrap
  refits. Explicit bootstrap extraction returns draw-level frequentist
  estimates; automatic fallback from a relative profile request returns
  interval limits and status without a draw table. Empty quantity filters are
  rejected.
* Add `bayesTLS`-style aliases to deterministic heat-injury prediction for
  relative/absolute targets, `T_c`, trace time units, repair parameters, and
  irreversible mortality. Fits use minutes; an explicit trace unit converts to
  minutes, while the default expects minute-valued trace time. Bayesian repair rates convert from
  doses per hour to doses per minute.
* Extend `plot_tdt_curve()` with target labels, linear/log/both panels, and an
  optional fixed colour while preserving its existing log-scale default.
* Invert absolute survival thresholds for temperature-varying shape formulas
  over the observed temperature range. Absolute-target bootstrap intervals use
  converged refits whose asymptotes bracket the target; temperature-varying
  shapes also need one detected crossing in range. Intervals are conditional on
  these usable refits, which are counted in `extract_tdt()` metadata and must
  number at least 20 per fitted group. Unusable target inversions remain `NA`.
* Match independent shape profiles to each shape formula's own factor order and
  route general continuous shape coefficients to link-scale Wald intervals;
  direct response-scale profiles for those coefficients now error clearly.
  Exact fixed asymptotes retain exact limits and are labeled as fixed.
* Require exact Beta responses to respect declared detection limits, use censor
  bounds in data-adequacy checks, and reserve the binomial-limit warning for
  beta-binomial fits. Warn separately when every response in a fitted group is
  left-censored, even if other groups contain exact responses.
* Direct Beta fitting now rejects an exact upper endpoint when the endpoint
  clamp would move it below its declared detection limit. Bootstrap summaries
  retain converged draws but withhold percentile limits below 20 usable refits,
  and report requested, converged, failed, and unusable counts. The weak-`phi`
  Wald route is described as a heuristic based on design-specific evidence, not
  as a general coverage guarantee.
* Reject below-limit exact Beta values in `standardize_data()` before its
  boundary clamp can turn them into apparently valid exact observations. Use a
  saturation-safe inverse logit and a log-prefactor continued fraction for very
  small valid censoring limits, preserving finite likelihood Hessians. Evaluate
  high-precision exact Beta densities with a stable deviance form that retains
  accurate `log_phi` scores through `phi = 1e17`.
* Preserve exact interior Beta values and recorded left-censored placeholders
  during standardization. Bootstrap refits generate new responses and reapply
  declared detection limits with new censor flags; only exact 0/1 responses
  receive boundary clamping. Reject an upper-endpoint clamp that would cross its
  detection limit. Direct fitting likewise clamps only exact boundary rows.
* Validate `tls()` interval methods before choosing relative, absolute, or
  lethal extraction paths; correct profile-fallback and 0.2.0 capability
  descriptions across the help, vignettes, README, and design notes.
* Print per-parameter interval methods and statuses for mixed `tls()` summaries,
  and show how to inspect confidence status separately from the Confidence Eye
  plot.
* Validate `extract_tdt()` confidence levels and lethal damage-rate ranges
  before running bootstrap refits; fixed rates remain available by supplying
  equal range endpoints.

## Correctness fixes from the initial 0.2.0 candidate

* Corrected the beta-binomial normalizing term to use the same floored shapes as the rest of the likelihood, and surface a non-positive-definite Hessian through `check_tls()` and `tls()`.
* Reject missing formula predictors in R before `model.matrix()` can drop rows, including the issue #67 failure path.
* Require an explicit `duration_unit` in `standardize_data()`. Standardized durations and reference times use minutes; `fit_4pl()` converts legacy standardized data with a recorded non-minute unit and informs the user.
* Define `T_crit` at the one-hour reference and allow an explicit `target_surv` in `derive_tcrit()`. Evaluate temperature-varying shapes row by row in lethal-time and heat-injury predictions. `derive_ctmax()` and `extract_tdt()` support bounded absolute-threshold inversion when shape formulas vary with temperature.
* Keep covariate shape coefficients and their Wald limits on the link scale, preserve response-scale summaries for constant or cell-mean shapes, and identify exponentiated `z` coefficients as natural-scale multipliers.
* Evaluate extrapolation diagnostics from the CTmax design matrix so contrast-coded interaction coefficients are not mistaken for fitted cell values.
* Preserve separate shape predictors in new-data predictions, reject ambiguous absolute-threshold extraction and mislabeled group summaries, and label the displayed estimate scale in `tidy_parameters()`.
* Give `tls()` results a dedicated `freq_tls_summary` print method and include the effective `low`, `up`, and `k` formulas in `fit_4pl()` output.
* Check the 50% survival threshold within each fitted group. Mark non-monotone, failed, or optimizer-mismatched profile curves with a non-success status; identify `extract_tdt()`'s `z` as the relative-midpoint thermal-sensitivity coordinate even when `CTmax` uses an absolute target.
* Do not replace an `invalid_center` profile with bootstrap limits: a non-zero deviance at the fitted estimate is a refit inconsistency that needs inspection.
* Keep constant-shape defaults; use case-specific shape formulas when reproducing paper-matched empirical comparisons.
* Validate `proportion_eps` as one finite number in `(0, 0.5)` before clamping
  continuous proportions. Convert mortality proportions by rounding survivors
  directly, matching the pinned bayesTLS rule at half-integer ties; the
  R-SHRIMP reconstruction retains its observed 0–11 deaths (738 total).

# freqTLS 0.1.0

## Subsequent development notes

The entries below describe documentation, teaching-data, and interface work
added after the public freqTLS 0.1.0 package archive. They are not a record of
the contents of the July 2026 CRAN artifact.

* Updated citation to the bayesTLS framework preprint. Publications should now
  cite the paper freqTLS implements: Noble DWA, Arnold PA, Nakagawa S & Pottier P
  (2026), *A flexible modelling framework for estimating thermal tolerance and
  sensitivity*, bioRxiv, doi:10.64898/2026.07.16.738378, rather than a separate
  freqTLS R-package self-citation. Shinichi Nakagawa is now credited as a
  co-author of that framework across `DESCRIPTION`, the package documentation,
  and `inst/CITATION`.
* Added an `.onAttach` startup message (`R/zzz.R`) that points users to the paper
  and `citation("freqTLS")`, mirroring `bayesTLS` (without the Stan/brms lines).
* Rebased the empirical teaching plan on the pinned bayesTLS supplement
  rendered 2026-07-14 (commit `76510412e06c594c96894a1baba1f0e1a34a5aea`).
  Canonical cases are oxygen-gradient zebrafish, cereal aphids, Snow-gum PSII,
  and the mortality and awake/coma *Drosophila suzukii* endpoints.
* Brown shrimp and life-stage zebrafish remain installed benchmark-only legacy
  fixtures but are removed from active examples, navigation, and current
  comparison surfaces.
* Retained Beta responses, limited random intercepts, shape formulas,
  deterministic heat-injury prediction, the formula interface, and the
  frequentist interval/diagnostic displays as explicitly experimental.
* Censored-time, hurdle-productivity, fitted repair dynamics, and CRAN
  submission remain out of scope.
* Corrected formula starts so intercept models initialise only their intercept
  while no-intercept cell-mean models initialise every cell. Difficult fits may
  receive a deterministic `nloptr` Newton refinement when it improves both the
  objective and maximum gradient.
* Added row-specific parameter prediction for interacted formula designs via
  `predict(..., type = "parameters")`, including `freq_tls` S3 dispatch.
* Added the reviewed canonical bayesTLS comparator cache built on Totoro from
  pinned bayesTLS commit `76510412`, with exact analysis hashes, sampler
  diagnostics, source versions, seeds, and a public table of actual
  freqTLS-minus-bayesTLS differences. The historical shrimp/life-stage cache
  remains internal legacy evidence only.
* `standardize_data()` now warns with the affected count and epsilon whenever
  a continuous proportion is moved off 0 or 1 for the Beta likelihood. The
  Snow-gum example makes its 90 adjusted values explicit.
* `standardize_data()` now converts recognised duration inputs to minutes, and
  omitted `tref` / `t_ref` therefore resolves to 60 minutes (one physical hour).
  Bare formula/column data must already use minutes, so an ambiguous CTmax
  reference is never silent.
* `get_ctmax()`, `get_z()`, and `get_shape()` now pass `method = "wald"` or
  `"profile"` through to `tidy_parameters()` and retain per-coordinate interval
  routing in `interval_type`.
* Refined the Confidence Eye into a minimal default: independently scaled
  parameter panels, no default rug/legend/title, outlined interval lenses, and
  an explicit opt-in diagnostic rug for `CTmax`. Open profiles remain visibly
  hollow-only. The heat-injury article now uses the licensed oxygen-gradient
  zebrafish assay fit with a clearly hypothetical staged exposure scenario;
  deterministic prediction remains distinct from fitted injury/repair dynamics.
* Corrected public unit and threshold examples; validated `fit_4pl(p)`; improved
  column-interface errors to name an unresolved data column; and added regression
  coverage for the R-SHRIMP direct death reconstruction rule.

* Corrected grouped contrast direction so `dCTmax:A-B`, `dlog_z:A-B`, and
  `dz:A-B` now follow their written meaning: group A minus group B.

freqTLS is the frequentist counterpart to the Bayesian **bayesTLS** package: it
fits the four-parameter logistic thermal-load-sensitivity (thermal death-time)
model by maximum likelihood via TMB, parameterised directly in CTmax and thermal
sensitivity (z). Under the matched relative-threshold, constant-shape
configuration, it targets the same fitted curve as `bayesTLS`; uncertainty is
reported through three frequentist methods: Wald (delta), profile-likelihood,
and bootstrap, instead of a posterior. Forked from **profileTLS** (commit
`6f963a9`, v0.3.3), which it supersedes.

## bayesTLS-analogue API (historical 0.1 surface)

* `standardize_data()`: the shared raw-data entry point for count or
  continuous-proportion responses (adopted from bayesTLS).
* `fit_4pl()` + `make_4pl_formula()`: the direct CTmax/z formula interface
  (`ctmax`/`z`/`up`/`low`/`k`/`by`, plus `threshold`, `t_ref`, `bounds`,
  `family`), fitted by maximum likelihood through the TMB engine; returns a
  `freq_tls` workflow object.
* `tls()` / `tls_z()` / `tls_ctmax()` / `tls_tcrit()`: z, CTmax, and T_crit with
  confidence intervals at the relative midpoint, the absolute (LT50) threshold,
  or any LTx.
* `extract_tdt()` with `get_z_*` / `get_ctmax_*` / `get_tcrit_*` accessors: the
  nested z / CTmax / T_crit structure, with parametric-bootstrap replicates as
  the frequentist analogue of posterior draws.
* `predict_survival_curves()`: the fitted survival surface with bootstrap bands.
* `diagnose_tdt_fit()` and `tdt_parameter_table()`: convergence diagnostics
  (optimiser/Hessian/gradient) and the 4PL parameter table.
* `two_stage` (`ts_stage1()` / `ts_stage2()` / `ts_ci()` / `ts_curve()`): the
  classical two-stage comparator, reporting both normal and small-sample t
  intervals.
* The plots (`plot_confidence_eye()`, `plot_survival_curves()`, `plot_tdt_curve()`,
  `plot_heat_injury()`) and extractors accept the `freq_tls` workflow object.
* Shared empirical data include `aphid_tdt` and `zebrafish_o2`; the active
  teaching set and legacy boundary are listed above.

## Inference and calibration

* **Small-sample t calibration evidence:** in one binomial design with three
  temperatures, one replicate per cell, and median residual df 10, the 95%
  normal-Wald `CTmax` interval covered 0.927 of 494 usable fits; the t(df =
  n − p) Wald interval covered 0.964. Monte Carlo SE was 0.010. This is one
  simulated design, not a general coverage guarantee. The design and results
  are recorded in `data-raw/calibration-study.R` and
  `inst/extdata/calibration_results.rds`.
* A three-way **benchmark** (repository-only
  `data-raw/benchmark-vs-bayes.R`, not installed): freqTLS reproduces
  bayesTLS's CTmax to ~0.07 °C on the brown-shrimp data, beside the classical
  two-stage estimator.

## Analogue S3 surface

* `confint()`, `summary()`, `ranef()`, and `coef()`/`logLik()`/`vcov()`/`nobs()`,
  the heat-injury functions (`predict_heat_injury()` / `plot_heat_injury()` /
  `heat_injury_envelope()`), and `check_tls()` all accept the `freq_tls` workflow
  object. This listed post-fit surface works on the `fit_4pl()` result.
* `fit_4pl(by = "g")` now labels groups by the bare factor levels
  (`CTmax:young_embryos`), identical to the column interface, end to end.

## Case studies and vignettes (render without Stan)

* The **frequentist-and-bayesian** centerpiece carries the coverage panel and the
  three-way benchmark; `comparing-to-bayesTLS` carries the live + cached
  comparison.
* Historical articles used benchmark-only compatibility fixtures whose source
  files were included in public package archives. They are not part of the
  active teaching set or current discovery surfaces.

## Simulation

* The build-excluded repository directory `scripts/simulations/` contains a
  freqTLS (ML/TMB) analogue of the bayesTLS two-stage-bias simulation (shared
  data-generating process + scoring), with a comparison to the bayesTLS results.
  These maintainer scripts and their DRAC launcher are not installed with the
  package.

## Engine

* Asymptotes use bayesTLS's **disjoint-bounds** reparameterisation
  (`compute_4pl_bounds`); `up` is now a direct coordinate.
* Convergence / positive-definite-Hessian status is surfaced at fit time.

## Superseding profileTLS

* freqTLS is the intended successor to **profileTLS**, its engine donor.
