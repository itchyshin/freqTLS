# After-task report: inversion stability and candidate verification

## Scope

This phase fixed absolute-threshold bootstrap reporting, strengthened the
private few-group coverage runner, corrected profile and censoring edge cases,
and reconciled the 0.2.0 candidate documentation. It does not finish the full
candidate coverage study, authorize manuscript review, or authorize a release.

## Changes

`extract_tdt()` now requires 20 usable bootstrap values before reporting
percentile limits. When a temperature-varying shape inversion has too few usable
draws, the summary retains the point estimate and draw counts, leaves failed
crossings as `NA`, withholds limits, and warns with the usable count. The same
minimum applies to `T_crit` inversions.

The coverage runner records its package source fingerprint, loaded namespace
path, compiled DLL SHA-256, TMB version, and runtime identity. Checkpoints bind
to those values and retain fit failures, non-positive-definite Hessians,
unavailable intervals, and bootstrap execution errors. Its checker tests pass.

Independent review found and fixed additional issues in shape-profile labels,
general shape-coefficient profiling, random-effects Wald routing, exact Beta
responses below detection limits, missing censored-Beta responses, fixed
parameter intervals, and several diagnostic messages. General continuous
`low` and `k` regression coefficients use link-scale Wald intervals; direct
response-scale profiles now error. One-hot cell-mean designs remain profileable.

The roadmap, NEWS, SPEC, family registry, and *Drosophila suzukii* vignette now
identify the 0.2.0 implementation as an unreleased candidate and distinguish
implemented behavior from remaining work. `predict_survival_curves()` now uses
simulated durations and a reference time consistent with its 60- and 240-minute
predictions.

## Verification

On the current dirty worktree, the full `devtools::test()` suite passed after
the code changes. The final package documentation and vignette snapshot passed:

```sh
env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::check(document = FALSE)'
```

It returned `Status: OK`, with 0 errors, 0 warnings, and 0 notes on R 4.6.0,
macOS arm64. This includes package build and installation, examples including
`--run-donttest`, tests, and vignette rebuilds.

`pkgdown::check_pkgdown()` reported `No problems found.` The deployment-safe
local build and `python3 tools/check-generated-site.py` passed with 104 HTML
pages, 107 images, and `PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`. The sweep checked
local links and fragments, image descriptions, page titles, experimental
warning banners, internal-file leakage, and generated discovery files. A
current text scan found no conflicting 0.1.0 or 0.2.0 scope claims.

The installed S3 load-order smoke passed in fresh R processes against local
bayesTLS 1.0.0 in both load orders. The Totoro pre-run used one CPU core and
completed in 7.54 minutes: 10 of 10 fits converged with positive-definite
Hessians, all 490 requested bootstrap refits converged, and all 50 requested
intervals were available. The saved pilot file and log are outside the package
tree under `/Users/z3437171/.codex/evidence/freqtls-coverage-2026-12-01/`.

These checks establish the current dirty snapshot. The candidate remains
unfrozen, so exact-candidate gates stay open. An older Nibi coverage job remains
running and has not been stopped. Its package
source and runner fingerprints differ from this candidate, so its results are
legacy evidence and do not close G7. A candidate-qualified full study remains
pending.

The shared `docs/dev-log/check-log.md` was not edited because its path overlaps
Cursor's separate draft PR #66. Exact commands and outcomes are recorded here
and in the unlazy gates. Issue #67 has regression coverage but remains open;
no GitHub reply or collaborator notification was sent.

Daniel's response letter, manuscript, supplement, and reviewer materials were
not opened or uploaded. They remain offline for the later private review.
Nothing was pushed, tagged, submitted to CRAN, or published.

## Remaining gates

Create a clean local candidate snapshot, rerun the exact-candidate checks, and
review the candidate before starting a candidate-qualified full coverage run.
Keep the full study output private. After package completion, review the latest
revision documents offline and prepare local scientific review notes.
