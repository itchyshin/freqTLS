# After Task: Profile warning tests and candidate check

## 1. Goal

Add deterministic regression coverage for the profile warning paths identified in independent review, then rerun the complete freqTLS test suite and source check.

## 2. Implemented

Added mocked profile-curve tests for non-monotonicity, negative deviance away from the reported maximum, and failed inner profile re-optimization. Updated the unlazy ledger and check log with the result. No likelihood, parameterisation, interface, or paper files changed.

## 3a. Decisions and Rejected Alternatives

Mocked profile evaluations keep the tests deterministic and avoid additional TMB fits while directly exercising warning and status behavior. Assumption: the mocked evaluator represents the output contract of the inner profile optimizer; low-level optimizer error handling remains a separate limitation.

## 4. Files Touched

- `.unlazy/GATES.md`
- `.unlazy/GATES-followup.md`
- `tests/testthat/test-profile.R`
- `docs/dev-log/check-log.md`
- `docs/dev-log/after-task/2026-12-01-profile-warning-tests-and-final-check.md`
- `docs/dev-log/recovery-checkpoints/2026-12-01-124536-checkpoint.md`

## 5. Checks Run

- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(filter = "profile", reporter = "summary", stop_on_failure = TRUE); cat("PROFILE_WARNING_TESTS_OK\\n")'` -> exit 0 after correction; focused tests passed and printed `PROFILE_WARNING_TESTS_OK`.
- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(reporter="summary", stop_on_failure=TRUE); chk <- devtools::check(document=FALSE); stopifnot(chk$errors == 0L, chk$warnings == 0L, chk$notes == 0L); cat("PROFILE_TESTS_FROZEN_CANDIDATE_OK\\n")'` -> exit 0; full tests `DONE`; source check `Status: OK`, zero errors, warnings, or notes, R 4.6.0 macOS arm64.
- `R CMD build --no-manual /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS` -> archive built from candidate `1d5b9f5570f8a251cca4a5c551756368be6b9436` at `/Users/z3437171/.codex/evidence/freqtls-coverage-2026-12-01/final-1d5b9f/freqTLS_0.2.0.tar.gz`.
- `R CMD check --as-cran --no-manual freqTLS_0.2.0.tar.gz` -> exit 0; `Status: OK`, zero errors, warnings, or notes; full package tests and vignette rebuild passed.
- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'pkgdown::check_pkgdown(); cat("PKGDOWN_EXACT_CANDIDATE_OK\\n")' && env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript tools/smoke_installed_s3_load_order.R '/Users/z3437171/Dropbox/Github Local/bayesTLS'` -> exit 0; pkgdown reported no problems and both package load orders passed.
- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript tools/build-site.R . && python3 tools/check-generated-site.py` -> exit 0; 104 HTML pages, 107 images, and `PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK` on the current package-source candidate.
- `python3 /Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-01/capture-site-pages.py` -> `SITE_VISUAL_CAPTURE_OK pages=104 failures=0 min_height=1092 max_height=16425`; network requests were blocked during local captures.
- Bounded site stale-wording search with the patterns in `.unlazy/GATES-followup.md` -> `SITE_STALE_WORDING_NONE`.
- `git diff --check` -> exit 0.
- The initial regression set and ledger were committed as `3a8088f986f34afab6af66518d0d120935dd9d3c`; review then caught and corrected one negative-deviance fixture in `1d5b9f5570f8a251cca4a5c551756368be6b9436`. The corrected candidate archive passed `R CMD check --as-cran --no-manual`, zero errors, warnings, or notes. Archive SHA-256: `20e169eafd4ffd5eac841e79323acae1e1698214bea82ca6d4542ae729388bfb`.
- `pkgdown::check_pkgdown()` reported `No problems found`. Fresh-process S3 load-order smoke passed in both orders with bayesTLS 1.0.0. The corrected archive and logs are private under `/Users/z3437171/.codex/evidence/freqtls-coverage-2026-12-01/final-1d5b9f/`.

## 6. Tests of the Tests

The synthetic curves deliberately trigger the respective branches: a second local minimum, zero deviance at the MLE plus a negative dip away from it, and `NA` inner evaluations. The tests assert the emitted warning, missing deviance values, and open-both status where applicable. Independent review caught that the first negative-deviance fixture also dipped at the MLE; it was replaced, and the regression now asserts both `D(MLE) = 0` and a remote dip below `-0.001`. No deliberate code mutation was used to demonstrate failure.

## 7a. Issue Ledger

No new issue. The existing profile calibration question (Bates–Watts profile-t versus chi-square) remains open pending the full interval coverage results. Issue #67 remains fixed in the candidate; no GitHub comment or closure was made.

## 8. Consistency Audit

The tests exercise only diagnostic branches in `R/profile.R`; they do not change the documented profile calibration or model behavior. The corrected profile test and complete candidate checks passed on package source SHA `1d5b9f5570f8a251cca4a5c551756368be6b9436`. The full site build and visual capture are from `3a8088f`; the later source change only touched a test fixture, so page content is identical. The exact-source pkgdown check and installed S3 smoke were rerun and passed. Current DRAC coverage remains active and private; at 19:57 UTC it had reached 78/220 datasets in the five-group stratum (298/1,100 overall). The checkpoint contains 1,490 rows, with all 297 completed datasets converged, positive-definite, and no returned-method mismatches. Final interval availability and coverage fields are created only when the campaign finishes. The job loaded clean source commit `3051484`, while the release candidate is `1d5b9f`; the profile, confidence interval, bootstrap, `fit_tls()`, TMB, runner, and result-check files are identical, while post-launch API edits affect only `fit_4pl()` aliases and empty `get_tls_est()` parameter validation. A clean exact-source verifier worktree is ready at `/Users/z3437171/.codex/worktrees/freqtls-g7-3051484/freqTLS`; its recomputed package-source fingerprint matches the DRAC checkpoint. G7 stays open pending full-result verification and documented inference-path equivalence to the release candidate.

## 9. What Did Not Go Smoothly

The lane lease registry took longer than expected to respond during the refreshed ownership check. The session was continued only after the current scoped lease was confirmed. An initial closeout helper invocation targeted the Shinichi brain repository; that generated placeholder was immediately removed and no unrelated repository change remains.

## 10. Known Residuals

The full DRAC coverage run, profile calibration decision, offline scientific review, and final local handoff packet are not complete. The real low-level optimizer-error path inside `tls_profile_nll_fun()` and an actual boundary MLE are not directly tested; the added mocked tests check higher-level warning/status propagation. No manuscript or supplement material was accessed during this test slice.

## 11. Team Learning

Mocking profile objective evaluations gives cheap, deterministic coverage for warning and interval-status branches, while real optimizer failures still require a separate integration test.

## 12. Cross-Product Coverage

This change affects diagnostic handling of profile curves only. It covers the profile warning/status branches and the package test suite. It does NOT cover TMB likelihood behavior, low-level optimizer failure propagation, interval calibration, or few-group coverage; those remain under separate verification.
