# Daniel package requests follow-up plan

## Goal

Implement the package changes in the approved Daniel revision plan after the
verified 0.2.0 correctness candidate. This work is local. Manuscript and related
review files remain outside the repository and are not uploaded.

## Phase A: paper-model coverage

1. Add left-censored Beta likelihood support with an explicit censoring limit
   and indicator, retaining the uncensored Beta likelihood exactly. Do not
   infer censoring from exact zeros. The limit is an explicit assay input; the
   pinned Snow-gum data do not establish a detection limit, so this is a
   sensitivity mode rather than a reproduction of Daniel's comparator.
2. Support multiple independent random intercepts on one fitted coordinate.
   Use additive crossed `plant` and `meas_day` terms on `CTmax` as an
   implementation case, while treating the pinned Snow-gum comparator as
   `CTmax ~ recovery + (1 | plant)` because it explicitly omits two-level
   `meas_day`. Demonstrate variance recovery in a larger synthetic design;
   do not claim the Snow-gum data identify a separate day variance. Preserve
   current single-RE and no-RE results and document the variance structure.
3. Support group-varying absolute thresholds with bounded numerical inversion
   when curve shape varies by temperature. Count and report unusable bootstrap
   inversions; do not silently discard them.
4. Add fixed asymptotes and explicit bounds needed for the supplement's 2PL
   reproduction-incidence comparison, while preserving the default 4PL
   benchmark. The supplement's hurdle positive log-normal productivity model
   is a different response model and must not be represented as a TLS curve.

## Phase B: bayesTLS-compatible package surface

1. Audit `tls()` arguments and returned draws, `get_tls_est()`, and the exact
   `fit_4pl()` to `fit_tls()` translation. Emit explicit messages for known
   Bayesian-only arguments that freqTLS cannot honor. **Partial status
   (2026-11-30):** argument aliases, draw extraction, explicit unsupported-option
   errors, and exact grouped-count plus censored-Beta translation regressions
   pass locally. The full frozen-candidate review remains open.
   **Regression resolved (2026-11-30):** the facade now flattens the engine's
   parsed fixed `CTmax` terms for moderator labels, retaining a variable also
   used by a random intercept and representing no fixed moderator as `NULL`.
   Focused regressions pass against direct `fit_tls()` estimates, likelihood,
   random-only `extract_tdt()` and bootstrap `tls()`, and shared fixed/random
   grouping labels. Follow-up checks also cover low/up/k formulas, hour-to-minute
   conversion, one-hour reference time, and bounds forwarding. Full candidate
   review remains open.
2. Validate `proportion_eps` and resolve odd-count mortality rounding against
   the pinned bayesTLS implementation. **Status (2026-11-30):** the scalar
   range check and survivor-first conversion are implemented and have focused
   regression coverage. A direct comparison against installed bayesTLS 1.3.0
   matched survivor counts, mortality counts, survival proportions, and the
   configured `proportion_eps` output on boundary cases.
3. Align plotting and heat-injury argument names and behavior, with regression
   tests for time units, target thresholds, groups, and repair inputs.
4. Scope any log-normal and Weibull fits as separate model slices, only after
   identifying the exact response, likelihood, link, and estimand requested
   in Daniel's materials. The pinned supplement uses a log-normal hurdle
   productivity component and right-censored coma time in Bayesian submodels;
   neither is itself an alternate TLS 4PL family. Any approved family needs
   parameter-recovery tests, likelihood documentation, and synchronized
   capability documentation.
5. Decide the few-group interval policy from parameter-recovery and coverage
   evidence before changing any interval default. **Partial status
   (2026-11-30):** reran the 150-fit-per-cell random-effect study on freqTLS
   0.2.0. Wald CTmax coverage was 0.740, 0.853, 0.893, 0.933, and 0.920
   for 3, 5, 8, 14, and 30 groups. This supports retaining the few-group
   warning but does not compare profile and bootstrap coverage. A timing pilot
   for the planned 220-replicate-per-group-count comparison took 2.54 minutes
   for 10 datasets and projects to roughly 12.5 hours sequentially. The full
   run is waiting for explicit approval because it exceeds the three-hour gate.

## Execution order and ownership

Work one bounded slice at a time. Before each implementation slice, read the
current `SPEC.md` and the relevant design document. Use a separate new test
file for each slice; do not edit Cursor PR #66 files. Keep the default matched
benchmark configuration unchanged. After each slice run its focused tests,
obtain an independent specification review, then a code-quality review. Update
`README.Rmd`, `ROADMAP.md`, `NEWS.md`, known limitations, the capability matrix,
the relevant design document, `check-log.md`, and an after-task report when a
public capability changes. Keep the latest manuscript, supplement, response
letter, reviewer comments, and review notes offline and out of public
repositories. Do not push, tag, post an issue comment, email, or upload any
manuscript-related file.

## Exit condition

All requested Phase A and Phase B slices have implementation, recovery or
coverage evidence, documentation, independent review, and passing local
package checks. The 0.2.0 candidate and its G0-G5 evidence remain preserved as
the baseline. Any request that cannot be supported by the current data rights
or model specification must be recorded as blocked with evidence, not silently
omitted.

## Current implementation status, 2026-12-02

Phase A implementation is present in the candidate worktree: explicit
left-censored Beta observations, additive independent `CTmax` intercepts,
temperature-varying absolute-threshold inversion with counted unusable
bootstrap inversions, and fixed-asymptote 2PL support. The relevant design
pages, `README.Rmd`, `ROADMAP.md`, `NEWS.md`, known limitations, capability
matrix, vignettes, and focused regression tests describe these additions.
Phase B items 1-3 are implemented with compatibility, rounding, plotting,
heat-injury, fit-control, and installed-dispatch regressions. No new log-normal
or Weibull TLS family has been added: the response, likelihood, link, and
estimand must be taken from the latest private paper materials before that
separate model work can be specified.

The latest dirty-snapshot full test suite, source-package check, pkgdown check,
generated-site scan, all-page offline capture, and both S3 load-order smoke
tests passed on 2026-12-02. These checks are not yet exact-frozen-candidate
evidence, and the adversarial code, math, and user reviews must be repeated on
one frozen SHA. The authorized interval-coverage campaign remains live on the
older 0.2.0 baseline; its output cannot establish current-candidate coverage.
Few-group interval defaults have not changed. The private manuscript review
and scientific notes remain deferred until the package candidate gates pass.
