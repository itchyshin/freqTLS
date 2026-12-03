# Known Limitations

This is the authoritative fitted / planned / unsupported boundary for
freqTLS, indexed by capability. It mirrors the missing-cell audit in
`docs/design/46-capability-matrix.md`. Keep it synchronized with `README.Rmd`,
`ROADMAP.md`, `NEWS.md`, and the capability matrix in the same commit when a
capability changes.

> **0.2.0 candidate (2026-11-30).** The active empirical teaching set
> mirrors the pinned bayesTLS supplement: oxygen-gradient zebrafish, cereal
> aphids, Snow-gum PSII, and the mortality and awake/coma *Drosophila suzukii*
> endpoints. Brown shrimp and life-stage zebrafish remain benchmark-only
> compatibility fixtures; their source files were included in public package
> archives. They must not appear in active
> tutorials, navigation, README examples, current comparisons, or generated
> discovery surfaces. Censored-time, hurdle-productivity, posterior inference,
> and fitted repair dynamics are outside this phase. Submission remains an
> exact-candidate gate, not a model capability.

> **Historical 0.1.0 implementation baseline.** The bayesTLS-style API included:
> `standardize_data`/`fit_4pl`/`tls`/`extract_tdt`/`predict_survival_curves`/
> `diagnose_tdt_fit`/`two_stage`, with disjoint-bounds asymptotes. `fit_4pl`
> fits the relative backbone
> (absolute/LTx and T_crit are derived post-hoc via `extract_tdt`/`tls` bootstrap,
> not profiled). The initial interface used default `[0, 1]` bounds and estimated
> `low` and `up`; custom bounds and exact fixed asymptote values are later 0.2.0
> candidate additions listed below. `extract_tdt` intervals are bootstrap; this
> path is slower than the supported relative profile route. The benchmark cache
> is version-stamped and maintainer-built.

## Current status: 0.2.0 correctness candidate

The 0.2.0 candidate retains the single-stage four-parameter model scope. The
default mean curve is log-logistic (the 4PL), with optional log-normal and two
midpoint-centred Weibull alternatives. Only the log-logistic, constant-shape
configuration is matched to bayesTLS. Its likelihood, diagnostics, unit handling, prediction,
summary, and formula-validation corrections remain under candidate validation;
this document does not imply a release or CRAN submission.

The current 0.2.0 candidate includes explicit left-censored Beta observations
and multiple additive independent `CTmax` intercepts. They remain experimental
and unreleased until their own checks and review are complete.

Absolute-threshold derivations now support temperature-only varying shape
formulas through a bounded search over the observed temperature range. The
absolute `derive_ctmax()` scan requires one crossing detected on its finite
grid; crossings closer than the scan spacing may go undetected. Its relative
default uses the analytic inverse. `extract_tdt()` retains unsuccessful
bootstrap inversions as `NA` and counts them in `meta$inversion_counts`; shapes
that vary with other predictors still need their predictor values and remain
unsupported by these extraction helpers. Absolute-target bootstrap percentiles
use only converged refits whose asymptotes bracket the target. For
temperature-varying shapes, the target also needs one detected crossing over the
pooled fitted temperature range. These intervals are conditional on usable
refits; their counts are reported by quantity and fitted group.

The current candidate also supports custom asymptote bounds and exact fixed
values for constant `low` and `up`, including a 2PL fit. The bayesTLS-style
`lower` and `upper` aliases map to the endpoints of `bounds`. Fixed asymptotes
cannot vary by predictor or random effect, and bounds must leave room for the
estimated disjoint bands.

`get_tls_est()` returns draw-level refits only for explicit bootstrap
extraction. Automatic fallback from a relative profile request returns interval
limits and status without a draw-level table; Wald and profile summaries are
also summary-only unless bootstrap extraction is requested.
The follow-up `tls()` interface maps legacy `mode` / `p` threshold arguments,
accepts quantity vectors including `tcrit` when `lethal = TRUE`, and rejects
recognized Bayesian-only tuning options with guidance. These additions remain
unreleased until the full follow-up checks.

The v0.1 implementation established the TMB 4PL
engine, `fit_tls()`, and `simulate_tls()` (Phase 1); the S3 method surface
(`print`/`summary`/`coef`/`vcov`/`logLik`/`AIC`/`nobs`) and the tidy extractors
(`tidy_parameters()`, `get_ctmax()`, `get_z()`, `get_shape()`) (Phase 2); the
profile-likelihood machinery (`profile()`, `confint(method = "profile")`), the
12 identifiability diagnostics, and the eye-style profile plot (Phase 3);
data-adequacy checks are requested through `check_tls()`, while profile-geometry
checks are emitted by `profile()` / `confint()`; prediction
(`predict()`, `predict_survival_surface()`, `derive_lt()`) and the Confidence-Eye
and curve/surface plots (Phase 4); the R-SHRIMP-corrected `shrimp_lethal` and
`zebrafish_lethal` datasets and the benchmark harness (Phase 5); and the README,
the original vignette suite, NEWS, and pkgdown site (Phases 6–7). The release
contract reclassifies those implementation surfaces against the pinned bayesTLS teaching set;
"fitted" below means implemented and locally tested, not accepted by CRAN.

### Grouped API contract (fitted)

Per-group `CTmax` and `z` (shared `low`/`up`/`k`) are fitted via `~ 0 + group`
on both `CTmax` and `log_z`. The canonical grouped simulation call is
`simulate_tls(group = c("A","B"), CTmax = c(34,38), z = c(3,5))`: `group` is an
**atomic** vector and `CTmax`/`z` are parallel vectors with one value per
distinct group level (or a single shared scalar). A list `group` or a
length-mismatched `CTmax`/`z` is an error, not a silent recycle. Fitted
estimates and `tidy_parameters()` label grouped rows `CTmax:<level>` and
`z:<level>`.

### Interval methods (Wald and profile)

Both interval methods are fitted. `confint()` defaults to **profile** intervals
(`method = "profile"`); `tidy_parameters()` defaults to **Wald** intervals
(`method = "wald"`). Profile intervals retain likelihood asymmetry. Wald
intervals are calculated on the internal link scale and back-transformed
(first-order, symmetric on the link scale). Under disjoint bounds the upper asymptote `up` has its own coordinate
`beta_up` but is not yet profiled, so it is reported with a delta-method **Wald**
interval under either method (labelled `interval_type = "wald"`,
`conf.status = "wald_fallback"`) and may slightly exceed 1 near the boundary.
`data-raw/performance-study.R` reports near-nominal profile coverage in its
tested binomial design. The historical `data-raw/coverage-study.R` cache does
not retain per-row method provenance. Bootstrap percentile limits in
`confint()`, `extract_tdt()`, and `tls()` require at least 20 usable refits per
target and group; failed fits and unusable inversions remain counted. For an
absolute threshold, a converged refit is usable only when its asymptotes bracket
the target; temperature-varying shapes additionally require one detected
crossing in range. The reported intervals are conditional on these usable
refits. This threshold avoids reporting limits from very small empirical tails,
but does not guarantee coverage. The beta-binomial profile can under-cover when dispersion
`phi` is weakly identified; see the design-specific evidence below.

### Interfaces: column and formula (both fitted)

`fit_tls()` accepts either the original tidy-eval column interface
(`fit_tls(data, y, n, time, temp, group)`) or a brms/drmTMB-style formula built
with `tls_bf()` (`fit_tls(tls_bf(...), data = ...)`). The formula path resolves
the response (`successes | trials(total)` or `cbind(successes, failures)`), the
`time()` / `temp()` axes, and the `CTmax` / `log_z` fixed-effect designs, then
feeds the same engine, so a grouped formula fit equals the matching `group =`
column fit to optimiser tolerance. `CTmax` and `log_z` may carry supported fixed
designs but must produce the same model-matrix columns; their random-intercept
groupings may differ. The three shape designs are independent of each other and
of the headline fixed design.
Random-effect bars are supported as independent random
*intercepts* on `CTmax` / `log_z` / `low` / `log_k`; `CTmax` accepts multiple
additive grouping terms. Random slopes, correlated effects, and nested grouping
syntax remain out of scope (use `bayesTLS`). The grouped-by-
factor case (`CTmax ~ group`) is emitted as `~ 0 + group` so its design, labels,
and fit are byte-identical to the column `group =` call. Single-factor formula
grouping (`CTmax ~ group`) reconstructs the per-row grouping vector, so the
group-aware data-adequacy warnings, `diag_data`, and `plot_survival_curves()`
match the column interface. A general multi-predictor design has no single
grouping label, so it carries none.

Phylogenetic covariance is not an independent grouping factor: a
`gr(species, cov = tree)` term is rejected before fitting rather than being
misreported as an optimizer failure. Use `bayesTLS` when the model needs that
covariance structure.

## Implemented core matrix

The original core matrix covered two count families, two designs, and two CI
methods. The current source includes the Beta family, formula/shape designs,
limited random intercepts, and parametric bootstrap with target-specific routing:

- families: `binomial` and `beta_binomial` for count data, plus `beta` for
  continuous proportions in `(0, 1)`; `phi` is the dispersion coordinate for
  beta-binomial and Beta fits;
- designs: ungrouped and grouped `CTmax` / `log_z` with shared fixed design
  columns, plus independent formula designs on `low`, `up`, and `log_k`;
- CI methods: Wald, profile likelihood, and parametric bootstrap, with the
  target-specific exceptions stated below and in the capability matrix.

Additional implemented capability:

- the matched bayesTLS benchmark configuration keeps the temperature effect
  through the midpoint only (constant shape); the wider fitted API can model
  supported shape designs;
- Wald, profile-likelihood, and bootstrap confidence intervals for `CTmax`, `z`,
  `low`, `k`, `phi`, with `up` via the delta-method Wald fallback (its
  disjoint-bounds coordinate `beta_up` is not yet profiled) and group contrasts
  `dCTmax`, `dlog_z`;
- 12 identifiability diagnostics: data-adequacy checks are available on demand
  through `check_tls()`, and profile-geometry warnings are emitted when
  `profile()` / `confint()` evaluates the profile. Fit-specific warnings appear
  during fitting where implemented;
- Confidence-Eye uncertainty plots (the default), survival curves, the thermal
  death-time curve, and the survival surface;
- the canonical six-unit comparator against pinned bayesTLS, with actual
  ML-minus-posterior-median differences; the older shrimp/life-stage cache is
  retained only as internal compatibility evidence.

### Benchmark data and cache (Phase 5)

Fitted:

- `shrimp_lethal`, `shrimp_sublethal`, and `zebrafish_lethal` remain installed
  as benchmark-only compatibility fixtures; shrimp and life-stage zebrafish
  source files were included in public package archives. They may be used by
  internal legacy benchmark tests but are excluded from active examples,
  navigation, search, summaries, and current comparison claims.
- The byte-identical *Eucalyptus pauciflora* Snow-gum PSII object is installed,
  tested, and rendered in the experimental GitHub/pkgdown development build
  under its separately recorded CC BY-NC 4.0 terms and the data holder's
  package-use authorization. The component ledger records this component as
  eligible for source-package distribution with its own licence notice and
  attribution; this does not authorize commercial downstream redistribution or
  adaptations, which require broader written permission. See
  `docs/design/47-data-license-ledger.md` for the controlling record.
- `dsuzukii` (1407 rows, per-individual *Drosophila suzukii* mortality by sex with
  a 0/1 `dead` indicator; CC BY 4.0, Ørsted et al. 2024, Zenodo
  10.5281/zenodo.10602268) is the lethal endpoint. Aggregating to `(temp, time,
  sex)` cells and fitting `fit_4pl`/`fit_tls(group = sex, family =
  "beta_binomial", tref = 240)` (240 min = 4 h, relative midpoint threshold) recovers the
  published per-sex CTmax ~35.2 C and z ~3.0/3.2 (conv 0). The awake/coma count
  endpoint is also supported after aggregation as
  `n_awake = sum(is.na(t_coma))`; this is distinct from fitting the censored
  individual `t_coma` times. Censored time-to-coma and hurdle productivity
  remain unsupported and are routed to bayesTLS.
- **R-SHRIMP is handled at `standardize_data()` time.** freqTLS vendors the raw
  CSV mortality *proportion* (`Mortality_after_trial`) with
  `N_individuals_after_trial`, not baked-in counts.
  `standardize_data(mortality = "Mortality_after_trial")` reconstructs survivor
  counts by rounding `(1 - mortality_prop) * total`, matching the pinned
  bayesTLS conversion rule. For this dataset that yields the same death counts
  as `round(mortality_prop * total)`: 0–11 deaths, 738 total. This sidesteps the
  upstream collapse in `bayesTLS::shrimp_lethal`, which floors mortality to {0, 1}
  (sum 35) where the CSV implies 0..11 (sum 738); 86 rows were zeroed upstream.
  The vendored proportion spans the real mortality range, verified against the CSV.

Benchmark-cache limitations:

- The existing bayesTLS + two-stage benchmark cache is a retained **internal
  legacy cache**, not current empirical teaching evidence. It
  (`inst/extdata/bayesTLS_benchmark_cache.rds`) covers shrimp, zebrafish (per
  stage), and *D. suzukii* (per sex), freshly rebuilt against `bayesTLS` 1.0.0
  commit `578740f20f3a2e6e81b3b700b1d0f0e5a06ecf8a` + CmdStan 2.36 via the
  maintainer-run `data-raw/build_benchmark_cache.R`. The rebuild is a maintainer
  step because bayesTLS + CmdStan must not be a CI dependency; the script is
  guarded and stops when they are absent. Snow-gum-derived rows and metadata
  were excluded from the rebuild on 2026-07-11 for licensing. The cache's
  `freqTLS_note` records the historical live-fit/comparator contract. The
  `test-benchmark-sanity` tripwire covers only those retained configurations.
  The canonical six-unit comparator cache is now published at
  `inst/extdata/canonical_bayesTLS_cache.rds` and covers the five endpoints plus
  the all-age aphid extension. It contains Bayesian summaries and diagnostics;
  the comparison article refits freqTLS live and reports actual point
  differences. Its Snow-gum rows use the locked shared-shape analogue, not the
  richer shape terms displayed in the pinned supplement. Drosophila mortality
  compares only the absolute 240-minute LT50 point because the direct freqTLS
  `z` coordinate is a relative-threshold estimand.

## Out of scope for experimental 0.1.0

- Time-to-event responses; multi-trait responses.
- **Fitting** heat-injury / repair sub-models (belongs to `bayesTLS`);
  deterministic heat-injury **prediction** from the fitted curve is retained in
  experimental 0.1.0 (see "Heat-injury prediction" below).
- An absolute-threshold default (the default is the relative threshold).
- Correlated, random-slope, nested, or `up` random effects. Multiple additive
  independent terms are supported on `CTmax` only.
- Universal profile intervals for `up`, variance components, or general
  continuous shape slopes.

General distributional regression belongs to `drmTMB`. The full Bayesian
workflow, heat-injury models, and posterior inference belong to `bayesTLS`.

## Inference caveats (the honest ship stance)

The profile likelihood gives fast, prior-free, asymmetry-respecting confidence
intervals when the MLE is interior and the data identify the target. For boundary
asymptotes, very sparse designs, overdispersion concentrated at zero, or random
effects, the profile may not close; freqTLS warns when you are in that regime
and uses a fit-specific fallback. Fixed-effects profiles attempt a prior-free
parametric bootstrap; random-effects profiles use Wald intervals when they do
not close. If the selected method cannot return an interval, it remains `NA`;
freqTLS does not fabricate bounds. You can
also prefer `bayesTLS` there. freqTLS never claims the profile is universally
superior to the Bayesian path. CTmax extrapolated beyond the duration span is
flagged and shaded.

**Beta-binomial dispersion (weak `phi`).** When overdispersion is mild (`phi`
large, the data near the binomial limit), `phi` can be weakly identified. In the
historical simulation design recorded in `data-raw/beta-binomial-phi-study.R`,
the profile interval for `CTmax` / `z` under-covered in the weakest-`phi`
scenario; the worst reported 95% coverage for `z` was about 0.65, versus about
0.93 for Wald and 0.89 for bootstrap. These results are specific to that
simulation design and do not establish general coverage for any route.
`fit_tls()` warns when `phi`'s relative SE exceeds 1; the default fallback uses
Wald intervals for supported targets as a heuristic. This is not a clamping
artefact.

## Random effects (experimental 0.1.0 baseline with 0.2.0 extensions)

Random intercepts on `CTmax`, `log_z`, `low`, and `log_k`,
`<param> ~ <fixed> + (1 | group)`, are fitted by TMB's Laplace approximation.
`CTmax` accepts multiple additive independent grouping terms; the other
coordinates accept one grouping factor each. Caveats:

- `sigma_CTmax` / `sigma_logz` / `sigma_low` / `sigma_logk` are maximum-likelihood
  variance components, biased **low** with few groups (no REML correction); treat
  them cautiously below ~5–8 groups. They live on each coordinate's internal scale:
  `sigma_CTmax` in °C, `sigma_logz` a SD on `log(z)` (a multiplicative spread on
  `z`; read `exp(sigma_logz)`), `sigma_low` a SD on `logit(low)`, `sigma_logk` a
  SD on `log(k)`; none are natural-scale SDs except `sigma_CTmax`. The shape REs
  (`low` / `log_k`) are more weakly identified than `CTmax` and need data that
  informs the asymptote / steepness per group.
- Random effects are supported on `CTmax`, `log_z`, `low`, and `log_k` only, not
  the upper asymptote `up` (the compiled objective has no random-intercept term
  for it). `CTmax` accepts multiple additive independent grouping terms;
  `log_z`, `low`, and `log_k` accept one grouping factor each. Correlated random
  effects and random slopes remain unsupported.
- Placing random intercepts on the **same** grouping factor for two or more
  coordinates fits **independent** variances (correlation forced to zero) and
  **warns**; any true correlation between the group-level deviations is absorbed
  into the marginal SDs and the fixed-effect intervals. A correlated multivariate
  random effect is out of scope; use `bayesTLS`. A `log_z` (or shape) RE and a
  beta-binomial `phi` can also trade off.

`ranef()` returns the per-term BLUPs (term column) and the variance
components get log-scale Wald intervals. `confint(method = "profile")` and
`profile()` profile the fixed-effect coordinates under the random effect(s)
(re-running the Laplace at each grid point with all active blocks);
the variance components stay on Wald under the profile method (no profile
coordinate), the non-closing fallback uses Wald, and the Confidence Eye stays on
Wald for speed; a prior-free RE-aware bootstrap (`method = "bootstrap"`) redraws
every block's deviations and refits, giving variance-component intervals (slow; a
Laplace refit per replicate). The no-RE path is byte-identical to the
fixed-effects model. See `docs/design/08-random-effects.md`.

For direct survival prediction, `predict(..., re.form = "population")` sets the
random intercepts to zero and `re.form = "conditional"` adds fitted BLUPs for
known groups supplied in `newdata`. Omitting `re.form` warns and returns the
population prediction; missing or unseen conditional groups stop. The
specialised surface, lethal-time, critical-temperature, and heat-injury helpers
remain population-level for random-effects fits. General continuous fixed
designs on `CTmax`/`log_z` are rebuilt by `predict()` from `newdata`; specialised
grid helpers do not yet accept arbitrary covariate settings.

Multiple independent `CTmax` intercepts are exercised with crossed plant and
measurement-day labels in a synthetic recovery test. The pinned Snow-gum
comparator remains `CTmax ~ recovery + (1 | plant)` and omits its two-level
measurement-day term; no separate day-variance claim is made from those data.

## Beta family (experimental 0.1.0 baseline with 0.2.0 censoring support)

The `beta` family (`family = "beta"`, `family_code = 2`) fits a continuous
proportion response `y` in `(0, 1)` directly, `y ~ Beta(p * phi, (1 - p) * phi)`,
using the selected mean curve (the log-logistic 4PL by default) and the same
`phi` convention as the beta-binomial.
No trials column `n` is required (a dummy is supplied internally and ignored by
the likelihood); pass the proportion as `y` in the column interface, or a
bare-name response (`prop ~ time(duration) + temp(temp)`) in the formula
interface. Caveats: the beta density is undefined at exactly `0` and `1`, so
boundary responses are clamped inward to `(1e-6, 1 - 1e-6)` with a warning (model
genuine zero/one inflation with the beta-binomial or a different tool); the
likelihood assumes the dispersion `phi` is constant across the curve. Point
estimates, Wald, profile (including a `phi` profile), and parametric-bootstrap
intervals are all available, and grouped `CTmax`/`z` work. See
`docs/design/02-family-registry.md`.

An explicit left-censor mechanism is available when the assay detection limit is
known: provide both `left_censored` and `censor_limit` to `fit_tls()`. Flagged
rows contribute the Beta probability below that limit, and bootstrap replicates
redraw latent values before applying the limit. Censoring is never inferred from
zero values. The pinned Snow-gum comparator does not identify a detection limit;
it remains an ordinary Beta fit with boundary clamping. Data-adequacy checks
warn when the entire assay is censored and when all responses within any fitted
group are censored, because those groups provide no exact observations for
checking the response shape or thermal midpoint.

## Heat-injury prediction (experimental 0.1.0 capability)

`predict_heat_injury()` is a deterministic predictor, not a fitted model: it
accumulates thermal damage from the already-fitted 4PL under a user-supplied
temperature trace and reads survival back off the curve (the ML analogue of
`bayesTLS::predict_heat_injury()`). Boundary: *fitting* injury / repair dynamics
stays a `bayesTLS` concern; freqTLS only *predicts* from its fitted curve.
One lethal dose maps to the **relative** midpoint survival by default
(`LT(T) = tref * 10^((CTmax - T) / z)`); supplying `target_surv` instead defines
the lethal dose at an **absolute** survival threshold, shifting the lethal time
and the dose-to-survival map by `qlogis((target_surv - low) / (up - low)) / k`
(the same threshold convention as `derive_ctmax()` / `derive_lt()`). Fits use
minutes; trace time defaults to minutes, and `trace_unit` converts hours, seconds,
or days. Integration is forward Euler over the actual per-step increments;
and the
optional Sharpe-Schoolfield `repair` parameters are a user-supplied scenario
layer that is **not identified** by the survival data (a warning is emitted when
repair is used).
Point prediction evaluates shape formulas at each trace temperature. The
bootstrap envelope still requires constant or cell-mean shape designs.

## Grouped shape parameters (experimental 0.1.0 capability)

`low`, `up`, and `log_k` may vary by a grouping factor via the formula interface
(`low ~ group`, `up ~ group`, `log_k ~ group`), relaxing the midpoint-only
invariant (see `docs/dev-log/decisions.md`, 2026-06-17). The engine carries
per-sub-parameter design matrices; the intercept-only default is byte-identical
to the shared-shape model. Since the continuous-covariate work, each shape may
carry its **own** design independently (a grouping factor OR a continuous
covariate OR an intercept), no longer required to share one design or match the
`CTmax` / `log_z` grouping. The grouped shape coordinates `low:<g>` and `k:<g>`
get profile, Wald, and bootstrap intervals; `up:<g>` is not yet profiled
(disjoint-bounds `beta_up`), so it uses the delta-method Wald (like the scalar `up`) and
the bootstrap. A general (continuous) shape coefficient (`k:body_size`) is
reported on its link scale (a log-scale slope) with a Wald interval; profiling a
single continuous slope routes to Wald (no group level to address), and
`predict()` rebuilds the shape design from `newdata`. The `fit_4pl()` default is
shared-shape (constant-shape). Empirical comparisons that match paper analyses can
request their case-specific `low`, `up`, or `k` formulas; see the pinned formulas
in `docs/design/06-benchmark-protocol.md`. The Snow-gum frequentist analogue
intentionally retains shared shapes.
