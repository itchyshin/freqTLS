# freqTLS 0.2.0 candidate implementation and pre-freeze checks

## 1. Goal

Implement the package corrections in the approved revision plan and issue #67 in the isolated main-based worktree. Keep the paper review deferred until package validation is complete. Do not upload manuscript or related files.

This report records a pre-freeze package phase. The candidate base is `91bd21bf44b04b42a8cb8d9e9d3951216081f7b0`; the branch is `codex/freqtls-020-correctness`. The candidate has not been committed yet.

## 2. Implemented

The beta-binomial normalizer now uses the floored shapes consistently, and fit diagnostics surface a non-positive-definite Hessian even when the optimizer returns code zero. Formula predictors are checked in R before matrix construction; tests cover missing values in all five predictor coordinates.

`standardize_data()` requires an explicit input duration unit and stores standardized time in minutes. `fit_4pl()` converts legacy standardized data whose metadata records another duration unit and reports that conversion. `T_crit` is referenced to one hour. Its absolute target uses the corrected threshold expression, while relative `T_crit` remains supported for temperature-varying shapes.

The compiled 4PL and R prediction paths agree for one-column continuous shape designs. Prediction reuses fitted transformation terms and uses each independent shape design's row assignments. Bootstrap intervals preserve general shape coefficients on their link scale. Lethal-time extraction rejects contrast-coded group designs and retains crossed grouping columns.

Summary output labels coefficient scales by row, and effective `low`, `up`, and `k` formulas appear in the `fit_4pl()` summary. `freq_tls_summary` has its own print dispatch. README, NEWS, roadmap, capability matrix, known limitations, function help, and the main vignette describe the 0.2.0 candidate and its unit, prediction, scale, and threshold behavior.

The mathematical contract remains the direct-`CTmax`/`z` single-stage 4PL:

```text
p = low + (up - low) / (1 + exp(k * (log10(duration) - mid)))
mid = log10(tref) - (temp - CTmax) / z
```

The constant-shape, midpoint-only benchmark defaults are unchanged. Broader model extensions remain in the follow-up program.

## 3a. Decisions and Rejected Alternatives

The TMB scalar shortcut is reserved for an intercept-only matrix. A one-column continuous design still evaluates its matrix product, even when the observed predictor happens to be constant. This preserves the formula meaning and agreement among likelihood, prediction, and bootstrap paths.

General shape coefficients and their intervals remain on the fitted link scale. Applying another `log()` or `qlogis()` to those bootstrap coefficients changes the estimand and can turn valid negative coefficients into `NaN`.

The source snapshot excludes `.unlazy` and the locally generated `README.html` for package checks. `.Rbuildignore` remains untouched because another lane owns changes to that shared file. Cursor PR #66 remains separate.

## 4. Files Touched

Changed tracked files: `DESCRIPTION`, `NAMESPACE`, `NEWS.md`; `R/bootstrap.R`, `R/diagnostics.R`, `R/extract.R`, `R/extract_tdt.R`, `R/fit_4pl.R`, `R/fit_tls.R`, `R/formula.R`, `R/heat_injury.R`, `R/methods.R`, `R/plotting.R`, `R/predict.R`, `R/predict_survival_curves.R`, `R/profile.R`, `R/standardize_data.R`, `R/tls.R`, `R/utils.R`; `README.Rmd`, `README.md`, `ROADMAP.md`, `SPEC.md`; design files `01-model-and-parameterisation.md`, `03-likelihoods.md`, and `46-capability-matrix.md`; `docs/dev-log/check-log.md`, `decisions.md`, and `known-limitations.md`; generated help for `derive_lt`, `derive_tcrit`, `diagnose_tdt_fit`, `extract_tdt`, `fit_4pl`, `get_shape`, `predict_heat_injury`, `predict_survival_curves`, `standardize_data`, `tdt-accessors`, `tdt_parameter_table`, `tidy_parameters`, and `tls`; `src/profile_tls.cpp`; test files for calibration, canonical case specifications, extract_tdt, fit_4pl, formula, heat injury, prediction, continuous shapes, shared API compatibility, standardize_data, and tls; and `vignettes/freqTLS.Rmd`.

New files: `.unlazy/GATES.md`, `tests/testthat/test-revision-likelihood.R`, and `tools/smoke_s3_load_order.R`.

## 5. Checks Run

- `Rscript -e 'devtools::document()'` -> regenerated roxygen help and compiled the revised TMB objective.
- `Rscript -e 'testthat::test_local(filter = "shape-continuous|extract-tdt|tls|fit-4pl|revision-likelihood|predict|methods", stop_on_failure = TRUE); cat("REVISION_INVARIANTS_OK\\n")'` -> current worktree: 339 passed; 0 failures, warnings, or skips.
- `Rscript -e 'testthat::test_local(filter = "revision|predict|shape-continuous|extract-tdt|heat-injury|standardize_data|profile|calibration", stop_on_failure = TRUE); cat("INVARIANTS_OK\\n")'` -> current worktree: 306 passed; 0 failures, warnings, or skips.
- The b2749ae clean source snapshot passed 1,226 full-suite assertions, `R CMD check` Status: OK (0 errors, warnings, notes), and `pkgdown::check_pkgdown()` with no problems. This run is historical because exact review found same-moderator compatibility issues; it does not verify the current worktree.
- `Rscript tools/smoke_s3_load_order.R . '/Users/z3437171/Dropbox/Github Local/bayesTLS'` -> exit 0; fresh sessions printed `LOAD_ORDER_OK` for both source load orders and `S3_LOAD_ORDER_SMOKE_OK`.
- `Rscript -e 'rmarkdown::render("README.Rmd", output_format = rmarkdown::github_document(), quiet = TRUE)'` -> regenerated `README.md`. Pandoc could not fetch remote badges or MathJax in this environment; links remained in the Markdown. The generated `README.html` was removed and excluded from the source snapshot.
- `Rscript tools/build-site.R .` -> exit 0. The guarded build removed internal `AGENTS`, `CLAUDE`, and `SPEC` pages and discovery entries. No benchmark-only paths remained in search, sitemap, or article index. Six reference pages received example alt text. The build still prints deprecation warnings for `--katex` and `--mathjax`.
- `git diff --check` -> clean.

The first `R CMD check` attempt found one NOTE for the generated `README.html`. After removing it and excluding it from the clean source snapshot, the complete check passed with no notes.

## 6. Tests of the Tests

Regression tests compare the compiled likelihood's fitted probabilities with public predictions for one-column continuous shapes, independently grouped shapes, and transformed predictors. A factor-prediction test failed on b2749ae when the same `population` factor was supplied through the canonical `group` helper interface; it passes now, and a companion test confirms explicit `population` input takes precedence when it differs from `group`. Absolute extraction rejects independent shape cells but accepts equivalent `~population` and `~ 0 + population` cell means. Group-summary tests reject duplicated or fabricated labels. Scale tests verify natural-scale output for constant/cell-mean values and exponentiated `z` multipliers, while continuous `low`, `up`, and `k` coefficients stay on their fitted links. Bootstrap target tests use negative link-scale coefficients to ensure the interval path does not apply a second natural-scale transform. Unit tests assert duration conversion and equal `CTmax`, `z`, and log-likelihood after conversion.

The issue #67 tests put `NA` in continuous `CTmax`, `log_z`, `low`, `up`, and `log_k` predictors. They assert an R error before model-matrix row omission; the process continues through subsequent assertions and tests. The compiled beta-binomial test compares the objective to an independent R `lbeta()` calculation at ordinary and extreme `phi` values.

## 7a. Issue Ledger

Issue #67 remains open on GitHub. Its missing-predictor crash is fixed in this worktree and covered by regression tests. No GitHub comment or issue state change was made because release and communication approval remain separate gates.

Cursor draft PR #66 was not edited, merged, or closed. Existing check-log content was preserved; this entry was appended without changing it.

## 8. Consistency Audit

The 0.2.0 version is synchronized across DESCRIPTION, NEWS, README source and generated Markdown, roadmap, capability matrix, and known-limitations status. Duration examples pass explicit units. The main vignette fits `fit_tls()` to minutes and asserts equivalence with `fit_4pl()`. Extractor help and summary output distinguish natural-scale parameters from link-scale shape coefficients.

The guarded site build has no internal governance pages or benchmark-only shrimp/life-stage discovery entries. The rendered site is local and has not been deployed.

## 9. What Did Not Go Smoothly

Independent review caught the mismatch between one-column continuous shape designs and the TMB scalar shortcut, link-scale bootstrap transforms, crossed shape-group predictions, contrast-coded extraction labels, requested versus actual interval-method metadata, and same-moderator formula spelling compatibility. It also caught a `z` multiplier scale label that followed the internal link rather than the displayed exponentiated estimate. Focused regressions now pass; final full checks and exact-candidate reviews are pending.

The first documentation generation exposed a syntax error in the new `tls()` interval-method metadata; it was corrected. The closeout helper initially targeted the canonical Shinichi checkout rather than this managed worktree. Its empty template was removed; this report was created directly in freqTLS.

## 10. Known Residuals

This candidate is not frozen. Fisher and Rose blocked b2749ae on same-moderator prediction and extraction compatibility and the `z` multiplier scale label. The current fixes are uncommitted; repeat G4 and request all three independent reviews against the next exact commit.

G3, the matched §17 aphid comparison, and G5, source-pinned scientific notes and the local release packet, remain pending. Following the user's direction, the latest manuscript, supplement, response letter, and review comments have not been opened. No manuscript materials were uploaded.

External actions remain unperformed: no push, PR, tag, release, CRAN submission, email, or GitHub issue comment. Platform coverage beyond this macOS ARM64 environment has not been verified.

## 11. Team Learning

Store a shape design's fitted `terms` object and reuse it for prediction. A new data batch must not define the centering or scaling of a fitted transformation. Reuse canonical group lookup only when the shape and midpoint use the same single-factor predictor; matching training rows alone do not establish that. Check compiled fitted probabilities against public predictions for one-column formulas and independent shape group assignments.

Memory receipt: the repository contract, project `SPEC.md`, efficiency protocol, and freqTLS project notes were read earlier in this task. The local Basic Memory connector was unavailable, so no cloud-memory receipt is claimed.

Golden Set: not run; this phase changed package inference and presentation code, not agent prompt or model-routing behavior.

## 12. Cross-Product Coverage

Covers so far: local R 4.6.0 on aarch64 macOS, TMB compilation, focused testthat suites, b2749ae full source build/check, fresh-process source load orders, pkgdown checks, and guarded local site build. The current follow-up has focused-test evidence only.

Does NOT cover: Windows or Linux checks, Daniel's revision documents, the §17 aphid reproduction, final exact-candidate signoff, or an external release.
