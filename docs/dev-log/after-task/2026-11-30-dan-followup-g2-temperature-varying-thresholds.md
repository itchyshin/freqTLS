## 1. Goal

Implement and verify group-varying absolute-threshold inversions for temperature-varying shape formulas, preserving unusable bootstrap replicates as counted `NA` values.

## 2. Implemented

`derive_ctmax()` and `derive_tcrit()` now use a bounded temperature inversion when supported shape formulas vary with temperature. `extract_tdt()` applies the draw-specific coefficients and group cell to each inversion. Bootstrap rows with no unique detected crossing remain in the draw tables with `NA` values and `.valid = FALSE`; metadata separates requested, converged, and usable inversion counts. A single-level or unknown group is validated against the fitted grouping metadata, and an ungrouped fit rejects a supplied `group` argument.

## 3a. Decisions and Rejected Alternatives

The search uses 201 points over the observed temperature range by default, then `uniroot()` inside the interval around one detected crossing. Crossings closer than one grid spacing may be missed. A missing or multiple detected crossing is unusable, not silently selected. Explicit `temp_bounds` remain available to `derive_ctmax()`.

Assumptions made without asking: a detected crossing means one exact grid point or one adjacent sign change; changing this rule would require an explicit policy for tangencies and multiple roots.

## 4. Files Touched

- `R/predict.R`
- `R/extract_tdt.R`
- `tests/testthat/test-followup-a-absolute-thresholds.R`
- `README.Rmd`
- `NEWS.md`
- `ROADMAP.md`
- `docs/design/01-model-and-parameterisation.md`
- `docs/design/04-profile-likelihood.md`
- `docs/design/46-capability-matrix.md`
- `docs/dev-log/known-limitations.md`
- `docs/dev-log/check-log.md`
- `man/derive_ctmax.Rd`
- `man/derive_tcrit.Rd`
- `man/extract_tdt.Rd`
- `.unlazy/GATES-followup.md`

The shared `.unlazy/GATES.md` file is owned by another lane and was not edited in this slice.

## 5. Checks Run

- `Rscript -e 'devtools::test(filter = "followup-a-absolute-thresholds|extract-tdt|shape-continuous"); cat("FOLLOWUP_A_THRESHOLD_TESTS_OK\\n")'` -> exit 0 on R 4.6.0, aarch64-apple-darwin23; 97 passed, no failures, warnings, or skips; marker printed.
- After adding the draw-accessor integration check, `Rscript -e 'devtools::test(filter = "followup-a-absolute-thresholds|extract-tdt|shape-continuous", stop_on_failure = TRUE); cat("FOLLOWUP_A_THRESHOLD_TESTS_OK\\n")'` -> exit 0; 100 passed, no failures, warnings, or skips; marker printed.
- `pkgdown::check_pkgdown()` -> exit 0; `No problems found`. Quarto printed existing Pandoc `--katex` deprecation warnings.
- `git diff --check` -> exit 0; no whitespace errors.
- `python3 /Users/z3437171/shinichi-brain/tools/slop_check.py /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS/ROADMAP.md` -> exit 0; 6.4 hits per 1,000 words and no em dashes.
- `python3 /Users/z3437171/shinichi-brain/tools/closeout.py check /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS/docs/dev-log/after-task/2026-11-30-dan-followup-g2-temperature-varying-thresholds.md` -> structural check passed; overall exit 1 because the shared `.unlazy/GATES.md` acceptance ledger remains unmet and is owned by another lane. The slice report is recorded, but the repository-wide closeout gate is not cleared here.

## 6. Tests of the Tests

The direct prediction round-trips check that returned temperatures satisfy the fitted survival equation at multiple durations and groups. The tests also cover no-root, one-root, and multiple-root cases, unknown and malformed groups, and unusable bootstrap draws. A code review found the one-level and ungrouped group-validation gap; regression tests now cover it. No mutation run was performed.

## 7a. Issue Ledger

No GitHub issue was changed. Issue #67 remains open pending the separate release communication gate. The bounded inversion's grid-resolution limitation is recorded in code help, design documentation, and this report.

## 8. Consistency Audit

The derivation, extraction path, bootstrap metadata, README, NEWS, Roadmap, known-limitations page, capability matrix, and generated help pages were checked together. `extract_tdt()` supplies the requested group and shape predictors during prediction. The observed temperature range is used for extraction, while `derive_ctmax()` accepts explicit bounds. The supported inverse currently accepts temperature and group shape predictors; other shape predictors require predictor values and are not handled by these helpers.

## 9. What Did Not Go Smoothly

The independent code review found a group-validation edge case after the main implementation. I fixed the validator and added focused tests before completing this report. The after-task generator resolves relative paths against the second-brain repository, so its first invocation wrote a template to the wrong local repository. I removed that generated file and wrote this report in the freqTLS worktree.

## 10. Known Residuals

The finite grid can miss roots closer than its spacing and can miss tangential crossings without a sign change. The exact scientific review of Daniel's latest manuscript and supplement remains deferred until package implementation is complete. The 0.2.0 release candidate, full package checks, installed-package checks, and supplement comparator remain outstanding.

## 11. Team Learning

Memory receipt: `route.py` reported no `LOAD-FIRST` manifest for this checkout. The project instructions, canonical operating contract, efficiency protocol, follow-up plan, relevant design document, and no-ai-slop skill informed the work. No sibling project was researched. Golden Set: not in scope.

## 12. Cross-Product Coverage

Covers: ✓ direct absolute `CTmax` inversion; ✓ absolute `T_crit` rate-to-duration conversion; ✓ temperature-varying shape coefficients by fitted group; ✓ bootstrap draw retention and unusable-count metadata; ✓ group input validation.

Does NOT cover: temperature-varying shape predictors other than temperature and supported group labels; tangential roots or crossings closer than the grid spacing; changes to the fitted 4PL likelihood or the frozen 0.2.0 candidate; review of private manuscript materials.
