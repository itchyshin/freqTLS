# After Task: candidate integration fixes

## Goal

Close two integration failures found by the first full test run and verify the
source package after the corrections.

## Implemented

Contrast refits now carry the fitted asymptote bands and fixed endpoint values
into TMB, and map fixed asymptote coefficients out of the contrast likelihood.
The temperature-varying-shape test for `derive_ctmax()` now verifies the
bounded inverse by evaluating the fitted survival at each returned temperature.

## Mathematical Contract

Treatment-coded group contrasts represent the same fitted likelihood as the
original cell-means fit. Their contrast refit must retain the original bounds
and fixed `low`/`up` values. The temperature-varying-shape inverse returns a
temperature only when the requested survival crossing lies within the declared
bounds; the regression test uses observed temperature limits and checks the
forward 4PL probability at each solved root.

## Files Changed

`R/profile.R`, `tests/testthat/test-group.R`,
`tests/testthat/test-predict.R`, and `.Rbuildignore`. The latter excludes
worktree-only `.unlazy` files from the source package.

## Checks Run

`Rscript -e 'testthat::test_local(filter = "followup-a-censored-beta|group|predict", stop_on_failure = TRUE); cat("CONTRAST_AND_INVERSE_REGRESSIONS_OK\\n")'`
passed 167 tests, 0 failures, warnings, or skips. The added fixed-asymptote
contrast regression passed in the 30-test `group` filter.

`Rscript -e 'devtools::check()'` completed on R 4.6.0, aarch64-apple-darwin23:
0 errors, 0 warnings, and 0 notes. The package build omitted `.unlazy`; its
hidden-file check passed. `pkgdown::check_pkgdown()` found no problems, and
`pkgdown::build_site()` completed. Existing Pandoc `--katex` and `--mathjax`
deprecation warnings remain. A later check found duplicated `fit_4pl()` Rd
entries for three new asymptote arguments; the duplicate roxygen entry was
removed, documentation regenerated, and a second full check passed with 0
errors, 0 warnings, and 0 notes.

The installed-package smoke used `FREQTLS_SMOKE_LIB=$(mktemp -d /tmp/freqtls-smoke-lib-XXXXXX); export FREQTLS_SMOKE_LIB; R CMD INSTALL --preclean --no-multiarch -l "$FREQTLS_SMOKE_LIB" .`, followed by `R_LIBS="/private/tmp/freqtls-smoke-lib-ew8DAM" Rscript --vanilla -e 'library(freqTLS); raw <- simulate_tls(family = "binomial", CTmax = 36, z = 4, seed = 772); std_min <- standardize_data(raw, temp = "temp", duration = "duration", n_total = "total", n_surv = "survived", duration_unit = "minutes"); legacy_hr <- std_min; legacy_hr$duration <- legacy_hr$duration / 60; legacy_hr$logd <- log10(legacy_hr$duration); meta <- attr(legacy_hr, "tdt_meta"); meta$duration_unit <- "hours"; attr(legacy_hr, "tdt_meta") <- meta; messages <- character(); f_min <- fit_4pl(std_min, family = "binomial", t_ref = 60, quiet = TRUE); f_hr <- withCallingHandlers(fit_4pl(legacy_hr, family = "binomial", t_ref = 60, quiet = TRUE), message = function(m) {messages <<- c(messages, conditionMessage(m)); invokeRestart("muffleMessage")}); stopifnot(isTRUE(all.equal(f_hr$data$duration, f_min$data$duration)), any(grepl("Converting standardized", messages, fixed = TRUE))); printed <- capture.output(print(tls(f_min, method = "wald"))); stopifnot(inherits(tls(f_min, method = "wald"), "freq_tls_summary"), any(grepl("<tls>", printed, fixed = TRUE))); cat("INSTALLED_LEGACY_UNIT_AND_PRINT_SMOKE_OK\n")'`. It passed for legacy non-minute standardized-data conversion and `freq_tls_summary` printing.

The crossed-cell regression exposed a dropped-factor-level error in absolute
threshold extraction with a temperature-varying shape. `tls_cellmean_labels()`
now preserves fitted factor levels when it maps source rows to cells.
`Rscript -e 'testthat::test_local(filter = "followup-a-absolute-thresholds", stop_on_failure = TRUE); cat("ABSOLUTE_THRESHOLD_FOCUSED_OK\\n")'`
passed 33 tests, 0 failures, warnings, or skips.

`Rscript -e 'devtools::document(); cat("DOCS_REGENERATED_OK\\n")' && git diff --check`
completed successfully. The final `Rscript -e 'devtools::check()'` passed on R
4.6.0, aarch64-apple-darwin23 with 0 errors, warnings, or notes. The final
`Rscript -e 'pkgdown::check_pkgdown(); pkgdown::build_site(); cat("PKGDOWN_FINAL_OK\\n")' && git diff --check`
passed; Pandoc emitted existing `--katex` and `--mathjax` deprecation warnings.

The final installed dual-package smoke installed the candidate to a temporary
library, then ran two fresh `Rscript --vanilla` sessions with synthetic
`freq_tls_summary` and bayesTLS `tls` objects. Both `freqTLS-first` and
`bayesTLS-first` sessions printed both summaries and emitted
`INSTALLED_TLS_LOAD_ORDER_OK`.

## Tests Of The Tests

The new fixed-asymptote contrast test checks the preserved TMB flags, endpoint
values, and likelihood equivalence. The inverse test checks each computed root
against direct `predict()` evaluation of the fitted curve.
The crossed-cell test calls both `derive_ctmax()` and `derive_tcrit()` for one
cell while preserving the full factor levels, then runs grouped absolute
extraction with bootstrap draws. Before the factor-level fix, extraction failed
while rebuilding the one-cell model matrix.

## Consistency Audit

The model equations and fixed-effect parameterisation did not change. The
bounded inversion behavior follows the completed temperature-varying threshold
slice. The cell-label mapping now retains factor levels used by those formulas.
`R CMD check`, pkgdown, and fresh installed-package smoke tests cover the
packaged interface. The existing randomized recovery cache is pinned to
freqTLS 0.2.0. No manuscript or related review file was opened or uploaded.

## GitHub Issue Maintenance

Issue #67 has regression coverage in the package tree, but its GitHub state was
not changed. No GitHub communication was made. Draft PR #66 remains separate.

## What Did Not Go Smoothly

The first full test run exposed failures that isolated feature tests had not
combined: TMB contrast refits omitted fixed-asymptote inputs, the inverse test
used a range too narrow to contain all crossings, and crossed-cell extraction
dropped unused factor levels. The first check also found duplicated Rd entries
for the new asymptote arguments; documentation regeneration after removing the
duplicate resolved it. A wrapper attempt used a non-exported testthat summary
helper, and an initial `devtools::install(lib = ...)` call used an unsupported
argument.

## Team Learning

Cross-feature tests should combine contrast profiling with censoring and fixed
asymptotes, and inverse tests should check forward predictions at the solved
roots. Extraction tests for crossed predictors should retain the factor-level
metadata needed to rebuild one-cell design matrices.

## Known Limitations

The few-group study reports Wald coverage only and does not select between
Wald, profile, and bootstrap intervals. The dual-package print smoke used bayesTLS 1.3.0 in a temporary library and
passed in fresh R sessions with freqTLS loaded first and bayesTLS loaded first.
The bayesTLS path built a fit specification only; it did not run MCMC.

## Next Actions

Complete the interval-method comparison and the remaining bayesTLS compatibility
scope, then rerun the frozen-candidate gates. Keep manuscript-related work
offline until package work is finished.
