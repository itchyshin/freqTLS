# After Phase: Likelihood and Threshold-Inversion Rechecks

## Goal

Close two independent numerical findings in the active freqTLS 0.2.0 candidate:
high-precision exact Beta scoring and draw-specific absolute-threshold inversion
for crossed predictor designs.

## Implemented

The exact Beta density now uses a stable deviance expression when both shapes
are large, retaining the `log_phi` score near the fitted mean. Smaller shapes
continue to use the scaled log-Gamma calculation. Absolute-threshold bootstrap
inversion now reconstructs crossed `CTmax`, `log_z`, and shape coefficients from
each draw. One-hot asymptotes at a numerical endpoint no longer discard valid
draws from other cells. Public extraction accepts the temperature source column
recorded by a formula fit.

## Mathematical Contract

The 4PL mean curve, direct `CTmax`/`z` mapping, asymptote bounds, and censoring
CDF are unchanged. For large Beta shapes, the log density is evaluated as the
Bernoulli deviance `-phi * KL(Bernoulli(p) || Bernoulli(y))`, its log prefactor,
and Stirling corrections. Temperature-dependent threshold roots use the fitted
4PL evaluated with the matched bootstrap draw and requested duration.

## Files Changed

`src/profile_tls.cpp`, `src/profile_tls_numeric.h`, `R/predict.R`,
`R/extract_tdt.R`, `tests/testthat/test-followup-a-likelihood-stability.R`,
`tests/testthat/test-followup-a-bootstrap-inversion.R`,
`docs/design/03-likelihoods.md`, `NEWS.md`, regenerated help files, and
`.unlazy/GATES-followup.md`.

## Checks Run

- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla -e 'devtools::document(); cat("DOCUMENTATION_REGENERATED_OK\\n")'` exited 0 and printed `DOCUMENTATION_REGENERATED_OK`.
- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla -e 'devtools::test(filter = "likelihood-stability|censored-beta|revision-likelihood|followup-a-bootstrap-inversion|followup-a-absolute-thresholds|extract-tdt|^predict$|^fit-beta$|^fit-beta-binomial$|beta-binomial-phi", reporter = "summary", stop_on_failure = TRUE); cat("CURRENT_NUMERICS_AND_INVERSION_REGRESSIONS_OK\\n")' && git diff --check` exited 0. All selected test files passed.
- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla -e 'devtools::test(reporter="summary", stop_on_failure=TRUE); cat("CURRENT_DIRTY_FULL_SUITE_OK\\n")'` exited 0 and reached `══ DONE ══`. Two deliberate invalid-profile-center fixtures emitted their expected warnings.
- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla -e 'chk <- devtools::check(document=FALSE); stopifnot(chk$error == 0L, chk$warning == 0L, chk$note == 0L); cat("CURRENT_DIRTY_SOURCE_CHECK_OK\\n")'` exited 0. `R CMD check --as-cran --no-manual` ended `Status: OK` with zero errors, warnings, or notes.
- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla -e 'pkgdown::check_pkgdown()' && env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript tools/build-site.R . && python3 tools/check-generated-site.py` exited 0. The checker reported 104 HTML pages, 107 images, and `PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`.
- `PYTHONPATH=/tmp/freqtls-playwright-audit python3 /Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/capture-site-pages.py` exited 0 with 104 pages and no capture failures. I visually inspected the index, getting-started, prediction, extraction, profile-likelihood, and heat-injury pages. The screenshot runner blocks external network resources, so remote status-badge icons are outside this evidence.
- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla tools/smoke_installed_s3_load_order.R '/Users/z3437171/Dropbox/Github Local/bayesTLS'` exited 0 with both load-order markers and `INSTALLED_S3_LOAD_ORDER_SMOKE_OK`.

These are dirty-snapshot results at `e315c76ddee8be9190e30123efdc4bb9bcde366e`, not the exact frozen-candidate G4 check.

## Tests Of The Tests

Before the likelihood fix, the exact row at `p = y = 0.5`, `phi = 1e17`
returned NLL `-288` and a zero `log_phi` score, while R `dbeta()` gave NLL
`-19.34618` and the limiting score was `-0.5`. The new test compares value,
score, and Hessian against independent calculations. The final compiled NLL is
`-19.3461819378047`, within `3.6e-15` of R, and the score is `-0.5`. A mixed
exact/censored case also has a finite Hessian. A 392-point probe through
`phi = 1e17` found no nonfinite Hessians.

Before the inversion fix, the public two-draw extraction test produced four
endpoint failures for the second draw and one named-temperature-column error.
The passing regression checks all eight `CTmax` roots at 240 minutes and all
eight `T_crit` roots at 80 minutes across four crossed cells and two engineered
draws. Each root reproduces survival 0.43 under its own draw, including an
unrelated cell whose fitted asymptote is at its exact lower endpoint.

## Consistency Audit

Roxygen regenerated the changed public help. The likelihood note and NEWS now
describe the large-shape calculation and its tested range. The rendered site
passed its 104-page link and accessibility check, and the six inspected pages
showed no layout failures. Issue #67 remains open; its regression is present and
passes, but no GitHub message or issue-state change was made. PR #66 remains
separate. `docs/dev-log/check-log.md` was not edited because the active #66 lane
owns that shared path; the exact commands and outcomes are in the private
unlazy ledger instead.

## What Did Not Go Smoothly

A first attempt stabilized the exact Beta value but left its automatic score at
zero. That change was reverted before implementing the combined deviance and
prefactor formula. The separate old-base coverage run also exposed two
continuation jobs writing one temporary checkpoint path; one writer failed.

## Team Learning

For likelihood changes, compare the value, first derivative, and second
derivative independently. Before another resumable coverage run, prevent two
Slurm continuations from owning the same output path and give checkpoint writes
an exclusive owner. The current older run remains active and was not restarted
or interrupted.

## Known Limitations

Extreme off-center Beta log densities can exceed double-precision range. The
old-base coverage run is not candidate calibration evidence. At the last
verified poll, its checkpoint held 739 of 1,100 datasets on base
`30514849e29b005cbff0aa0ace93d384ce62daee`, while continuation `846334` was
still running. It must not qualify the dirty candidate.

## Next Actions

Finish remaining documentation ownership checks, repair the coverage-run
checkpoint collision, perform the approved Totoro pre-run after candidate
freeze, and run the candidate-qualified study. Keep manuscript and supplement
review deferred until the package candidate and its gates are complete. No
manuscript files were opened or uploaded during this phase.
