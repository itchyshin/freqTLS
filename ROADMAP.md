# freqTLS Roadmap

freqTLS is the maximum-likelihood / profile-likelihood complement to
`bayesTLS`: it fits single-stage thermal-load-sensitivity models by ML
via TMB, parameterised directly in `CTmax` and `z`, and returns Wald,
profile-likelihood, and bootstrap confidence intervals. This roadmap
lists the build phases and their status. The authoritative
fitted/planned/unsupported boundary is
`docs/dev-log/known-limitations.md` and
`docs/design/46-capability-matrix.md`; the live phase board is
`docs/dev-log/dashboard/`.

Version status: 0.2.0 is published on CRAN. Version 1.3.0 is on GitHub.
Version 1.4.0 is in candidate verification.

## 1.3.0 GitHub release

Support supplied genetic or phylogenetic covariance on random intercepts
for `CTmax` and `log_z`. Add an opt-in preset for the bayesTLS 1.3.0
duration and shape defaults. The GitHub release includes simulation
recovery, a matched comparison and installed-package checks.

## 0.2.0 correctness and compatibility release

Version 0.2.0 corrects likelihood diagnostics, duration-unit handling,
one-hour threshold definitions, row-specific predictions, summary
scales, and formula validation while keeping the log-logistic,
constant-shape benchmark defaults. It also includes the completed
left-censored Beta, multiple independent `CTmax` intercepts,
fixed-asymptote 2PL, varying-shape absolute inversion, and bounded
[`tls()`](https://itchyshin.github.io/freqTLS/reference/tls.md) /
plotting compatibility work. Optional log-normal and two
midpoint-centred Weibull curves share the direct `CTmax`/`z` midpoint
parameterisation; only the log-logistic configuration is matched to
bayesTLS. The published 0.2.0 source contains these capabilities.

## Further work after 0.2.0

- Compare interval coverage and failure rates for Wald, profile, and
  bootstrap procedures before changing few-group guidance or defaults.
  The DRAC study was launched from clean base
  `30514849e29b005cbff0aa0ace93d384ce62daee`; its results are supporting
  evidence only and do not qualify the current dirty candidate.
  Interpretation and final summaries remain pending.
- Broader response distributions, correlated and random-slope effects,
  and nested group structures remain outside this package’s current
  model scope. Multiple independent additive intercepts are supported on
  `CTmax`; `log_z`, `low`, and `log_k` each accept one random-intercept
  term. Different coordinates may use different grouping factors.
  Correlated effects, random slopes, and nested structures remain
  unsupported. bayesTLS fitting arguments that freqTLS cannot honor
  continue to produce an explicit guidance error.

The active phase rebases reader-facing examples on the pinned `bayesTLS`
supplement’s canonical data, subsets, endpoints, and estimands. Formula,
threshold, and reference-time matching follows each case in the
comparator manifest; aphid and Drosophila comparisons use explicit
case-specific shape formulas while the package default remains
constant-shape. Inference and uncertainty language remain frequentist.
Brown shrimp and life-stage zebrafish are excluded from the package and
teaching examples.

Status legend: `initial` (scaffold only, not yet implemented),
`implemented` (landed with tests, docs, examples, check-log, and an
after-task report), and `planned`.

## Phases

### Phase 0 – Bootstrap team, memory, docs, and package scaffold (implemented)

Owners: Ada + Grace + Rose. Copy and adapt the drmTMB agent-kit:
`AGENTS.md`, `CLAUDE.md`, `.claude/agents/` and `.codex/agents/`,
`.agents/skills/`, the SessionStart hook; build the `docs/dev-log/`
tree, the dashboard (port 8767), and `tools/checkpoint.R`; write the
numbered design docs; write `ROADMAP.md`, `NEWS.md`, `README.Rmd`, the
`DESCRIPTION` (four authors), a minimal `NAMESPACE`, `_pkgdown.yml`, the
CI workflows, `.Rbuildignore`, `inst/COPYRIGHTS`, and `inst/CITATION`.
**Gate:** the DESCRIPTION parses; usethis/devtools see a valid skeleton;
the vision, roadmap, and AGENTS are committed; the first check-log and
after-task entries are written.

### Phase 1 – TMB core and fit engine (implemented)

Owners: Gauss + Noether (+ Emmy). `src/profile_tls.cpp`,
`src/profile_tls_numeric.h`, `src/init.c`; `R/families.R`,
`R/model_matrix.R`, `R/fit_engine.R`, `R/fit_tls.R`, `R/utils.R`,
`R/simulate.R`; `test-parameter-transforms`. **Gate:** the package
compiles; binomial and beta-binomial simulations fit; finite logLik;
convergence code 0; `CTmax` and `z` recovered near truth; the transforms
test is green.

### Phase 2 – API, methods, and extractors (implemented)

Owners: Emmy + Boole + Curie. `R/methods.R` (print, summary, coef, vcov,
logLik, AIC, nobs), `R/extract.R` (`tidy_parameters`, `get_ctmax`,
`get_z`, `get_shape`); `test-fit-binomial`, `test-fit-beta-binomial`.
**Gate:** ungrouped and grouped fits are readable; recovery tests are
green.

### Phase 3 – Profile likelihood and identifiability diagnostics (implemented)

Owners: Fisher + Gauss + Pat. `R/profile.R`, `R/confint.R`,
`R/diagnostics.R` (the 12 warnings), an eye-style
`plot.profile_tls_profile`; `test-profile`, `test-group`. **Gate:**
`D(MLE)` near zero; finite closed CIs; `ci_z == exp(ci_log_z)`; a
non-closing profile gives a warning; group targets work.

### Phase 4 – Predict and Confidence-Eye plotting (implemented)

Owners: Florence + Darwin (parallel with Phase 5 after Phase 3).
`R/predict.R`, `R/plotting.R` (survival curves, the thermal death-time
curve, the surface, the Confidence-Eye profile and interval plots);
`test-predict`. **Gate:** monotone surfaces; the eye plots render;
Florence’s figure-audit passes.

### bayesTLS benchmark harness (implemented)

The active comparison uses the canonical summaries and the four retained
teaching datasets. Legacy shrimp and life-stage zebrafish benchmarks can
be reproduced from the historical source revision that shipped their
inputs.

### Phase 6 – Docs and pkgdown site (implemented)

Owners: documentation-writer + pkgdown-editor + Pat + Darwin +
literature-curator + Grace. README, the vignette suite (`freqTLS`,
`model-math`, `profile-likelihood`, `random-effects`,
`comparing-to-bayesTLS`, `frequentist-and-bayesian`, `heat-injury`, and
five case-study articles), NEWS, the final `_pkgdown.yml`. **Gate:**
[`devtools::document()`](https://devtools.r-lib.org/reference/document.html),
[`devtools::test()`](https://devtools.r-lib.org/reference/test.html),
[`devtools::check()`](https://devtools.r-lib.org/reference/check.html),
and
[`pkgdown::build_site()`](https://pkgdown.r-lib.org/reference/build_site.html)
are clean locally.

Each phase closes with an after-task report, a check-log entry, and a
known-limitations / ROADMAP / README / capability-matrix sync
(Definition of Done). The adversarial Definition-of-Done gate before
“core done” is Rose + Pat + Fisher. Execution is sequential P0 -\> P1
-\> P2 -\> P3 (shared engine contract), then parallel P4 and P5, then
P6.

## Historical 0.1.0 capability boundary

The earlier `v0.1`/`v0.2`/`v0.3` headings below are implementation
milestones, not public-release labels. This section records the 0.1.0
baseline and later experimental additions. The status of each release
appears at the top of this roadmap.

The v0.1 milestone (core) is count data (binomial and beta-binomial),
shared shape, grouped `CTmax`/`z`, profile CIs (and Wald), a
brms/drmTMB-style formula interface
([`tls_bf()`](https://itchyshin.github.io/freqTLS/reference/tls_bf.md)),
and the cached three-way benchmark. Later implementation milestones
added the Beta family, random effects, bootstrap CIs, heat-injury, and
shape predictors to the 0.1.0 baseline. Genuinely still out of scope:
time-to-event, multi-trait responses, a fit-time absolute-threshold
default, a profile interval or random effect for the upper asymptote
`up`, and correlated, random-slope, or nested random effects. Multiple
independent grouping terms are supported on `CTmax`; `log_z`, `low`, and
`log_k` support one each, and grouping factors may differ across
coordinates. Submission remains deferred until the exact-candidate
ledger is complete. See `docs/design/46-capability-matrix.md`. The
supplement uses brms directly for censored-time and hurdle-productivity
analyses. Both packages take repair parameters as scenario inputs.

## Additional experimental capabilities and safeguards

Building beyond the v0.1 core, with complementary (not competitive)
framing against `bayesTLS` – the two packages are two valid lenses on
the same model.

- Parametric bootstrap CIs are done. Prior-free percentile intervals are
  available via `confint(method = "bootstrap")`. For fixed-effects fits,
  `fallback = TRUE` also tries bootstrap intervals when a profile does
  not close or the fitted Hessian is not positive definite.
  Random-effects profiles use Wald fallback. Percentile limits require
  at least 20 usable refits; otherwise freqTLS returns `NA` limits with
  an explicit status rather than fabricating bounds.
- The canonical `bayesTLS` comparator cache is done. Built on Totoro
  from the pinned bayesTLS commit `76510412`, independently published by
  exact SHA-256, and checked for exact data/formulas/thresholds plus
  passing sampler diagnostics. The comparison article reports actual
  point differences without treating posterior medians and ML estimates
  as identical targets.
- **Random intercept on `CTmax` – done.**
  `CTmax ~ <fixed> + (1 | group)` via TMB Laplace; no-RE path
  byte-identical; `sigma_CTmax` reported (ML, biased low with few
  groups);
  [`ranef()`](https://itchyshin.github.io/freqTLS/reference/ranef.md)
  BLUPs; and profile-likelihood intervals for the fixed effects under
  the random effect (the Laplace is re-run at each grid point;
  `sigma_CTmax`, the bootstrap, and the Confidence Eye stay on Wald).
- **Beta (continuous-proportion) family – done.** `family = "beta"` fits
  a response proportion in `(0, 1)` directly
  (`y ~ Beta(p * phi, (1 - p) * phi)`), no trials `n` required; point,
  Wald, profile (including `phi`), and bootstrap intervals all work, and
  grouped `CTmax`/`z` are supported.
- **Critical-temperature derivations – done.**
  [`derive_ctmax()`](https://itchyshin.github.io/freqTLS/reference/derive_ctmax.md)
  (absolute threshold) and
  [`derive_tcrit()`](https://itchyshin.github.io/freqTLS/reference/derive_tcrit.md)
  (one-hour threshold plus the rate-multiplier, lethal-endpoint only)
  complete the `bayesTLS`
  [`extract_tdt()`](https://itchyshin.github.io/freqTLS/reference/extract_tdt.md)
  absolute family by ML, as deterministic transforms of the fitted
  `CTmax`/`z`.
- **Heat-injury prediction – done.**
  [`predict_heat_injury()`](https://itchyshin.github.io/freqTLS/reference/predict_heat_injury.md)
  deterministically accumulates thermal damage from the fitted curve
  under a temperature trace (the ML analogue of
  `bayesTLS::predict_heat_injury()`), with an optional damage cutoff and
  an optional (unidentified) Sharpe-Schoolfield repair layer. One lethal
  dose maps to the **relative** midpoint survival by default, or to an
  **absolute** survival threshold via `target_surv`. It predicts from
  the fitted curve. By default, it holds shape parameters at their
  values at the centering temperature. Use `shape = "varying"` to
  evaluate them at each trace temperature, including in bootstrap
  envelopes. Supply repair parameters to evaluate a repair scenario.
  Trace-unit, target, cutoff, repair, and irreversibility aliases
  support common bayesTLS calls. Explicit trace units convert to
  minutes; the default expects minute-valued traces for both
  [`fit_4pl()`](https://itchyshin.github.io/freqTLS/reference/fit_4pl.md)
  and direct
  [`fit_tls()`](https://itchyshin.github.io/freqTLS/reference/fit_tls.md)
  fits.
  [`plot_tdt_curve()`](https://itchyshin.github.io/freqTLS/reference/plot_tdt_curve.md)
  accepts relative/absolute target labels and can draw linear, log, or
  paired panels; it keeps the freqTLS log-scale default while bayesTLS
  defaults to both panels.
- **Covariate (grouped) effects on the shape parameters – done.** `low`
  / `up` / `log_k` can vary by a grouping factor through the formula
  interface, relaxing the midpoint-only invariant (engine carries shape
  design matrices; intercept-only is byte-identical). Per-group
  estimates + Wald intervals +
  [`predict()`](https://rdrr.io/r/stats/predict.html);
  [`simulate_tls()`](https://itchyshin.github.io/freqTLS/reference/simulate_tls.md)
  accepts per-group shapes.
- **General continuous covariates on the shapes – done.** Each shape may
  carry its own design *independently* (continuous covariate, grouping
  factor, or intercept), no longer constrained to share one design or
  match the `CTmax` / `log_z` grouping. Per-shape engine widths
  (byte-identical default), link-scale coefficient estimates
  (`k:body_size` is a log-scale slope) with Wald intervals, and
  [`predict()`](https://rdrr.io/r/stats/predict.html) rebuilds each
  shape design from `newdata`.

## Further implementation details from the 0.1.0 baseline

- The random intercept on `log_z` (item 5) is done.
  `log_z ~ <fixed> + (1 | group)` adds a random intercept on thermal
  sensitivity, the symmetric counterpart of the `CTmax` intercept
  (engine `b_logz` / `log_sd_logz` / `re_index_logz`, no-RE path
  byte-identical). `sigma_logz` is an ML SD on `log(z)` (a
  multiplicative spread on `z`, biased low with few groups);
  [`ranef()`](https://itchyshin.github.io/freqTLS/reference/ranef.md)
  returns the `log_z` BLUPs; fixed effects profile under the Laplace;
  the RE-aware bootstrap redraws the deviations. `CTmax` and `log_z`
  intercepts combine (same or different grouping); the same grouping
  fits two **independent** variances and warns. See
  `docs/design/08-random-effects.md`.
- Random intercepts on the shape coordinates `low` and `log_k` are done.
  `low ~ <fixed> + (1 | group)` and `log_k ~ <fixed> + (1 | group)`
  complete “random effects on any sub-parameter,” so REs are available
  on `CTmax` / `log_z` / `low` / `log_k` (engine `b_low` / `b_logk`,
  byte-identical no-RE path). `sigma_low` is a SD on `logit(low)`,
  `sigma_logk` on `log(k)` (both ML). The upper asymptote `up` is
  excluded (the compiled objective has no random-intercept term for it).
  The same-grouping independent-variance warning is generalised across
  all four coordinates. A dedicated
  [`vignette("random-effects")`](https://itchyshin.github.io/freqTLS/articles/random-effects.md)
  walks through the lot.
- The heat-injury bootstrap envelope is done.
  [`heat_injury_envelope()`](https://itchyshin.github.io/freqTLS/reference/heat_injury_envelope.md)
  returns a prior-free parametric-bootstrap confidence band around the
  [`predict_heat_injury()`](https://itchyshin.github.io/freqTLS/reference/predict_heat_injury.md)
  survival trajectory (the likelihood-path analogue of the `bayesTLS`
  posterior survival band), reusing the same dose-accumulation
  integrator;
  [`plot_heat_injury()`](https://itchyshin.github.io/freqTLS/reference/plot_heat_injury.md)
  draws it.
- **Planned:** additional random-effect structures beyond additive
  independent `CTmax` intercepts, including multiple grouping terms on
  `log_z` / shape coordinates, random slopes, and correlated
  multivariate effects. `bayesTLS` remains the path for correlated
  random structures.
