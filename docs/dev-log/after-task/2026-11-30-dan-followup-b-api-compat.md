# Dan follow-up B API compatibility slice

This slice adds legacy `tls()` argument translation, explicit errors for
Bayesian-only arguments, selectable T_crit output, and bootstrap replicate
extraction. It also aligns the TDT plotting and deterministic heat-injury
interfaces while retaining freqTLS time and repair-rate conventions. Recognized
Bayesian-only fitting options passed to `fit_4pl()` now receive a direct
maximum-likelihood guidance message, and unknown names are reported explicitly.

Validation on 2026-11-30 used R 4.6.0 on aarch64-apple-darwin23. The command
`Rscript -e 'devtools::document(); testthat::test_local(filter = "followup-b", stop_on_failure = TRUE); pkgdown::check_pkgdown(); cat("FOLLOWUP_B_API_TESTS_OK\\n")' && git diff --check`
exited 0. The test result was 78 passed, 0 failures, warnings, or skips.
`pkgdown::check_pkgdown()` reported no problems. Pandoc emitted existing
warnings that `--katex` is deprecated. `git diff --check` was clean.

`Rscript -e 'testthat::test_local(filter = "followup-b-fit4pl-compat", stop_on_failure = TRUE); cat("FIT4PL_EXACT_TRANSLATION_OK\\n")'`
exited 0 with 20 passed, 0 failures, warnings, or skips. The new checks compare
grouped beta-binomial and left-censored Beta facade calls with explicit
`fit_tls()` calls, including estimates, log likelihood, design matrices, fixed
asymptotes, and censoring inputs.

An independent facade audit found that `fit_4pl()` failed after fitting when
`CTmax` contained multiple random-intercept terms: moderator-label extraction
treated the list of engine descriptors as a single descriptor. The adapter now
normalizes descriptors through `tls_re_terms()` before extracting grouping
variables. The regression confirms the facade matches direct `fit_tls()`
estimates, likelihood, and random-effect terms, and reports no random grouping
variable as a fixed moderator.

`Rscript -e 'testthat::test_local(filter = "followup-b-fit4pl-compat", stop_on_failure = TRUE); cat("FIT4PL_EXACT_TRANSLATION_OK\\n")' && git diff --check`
exited 0 with 32 passed, 0 failures, warnings, or skips. The expanded tests also
compare independent `low`, `up`, and `k` formulas with direct engine formulas.
`Rscript -e 'testthat::test_local(filter = "followup-b-fit4pl-compat|fit-4pl|multiple-ctmax-random-intercepts", stop_on_failure = TRUE); cat("FIT4PL_AND_CROSSED_RE_TESTS_OK\\n")' && git diff --check`
exited 0 with 120 passed, 0 failures, warnings, or skips.

The complete currently named Phase B test filter also passes:
`Rscript -e 'testthat::test_local(filter = "followup-b", stop_on_failure = TRUE); cat("FOLLOWUP_B_API_TESTS_OK\\n")' && git diff --check`
exited 0 with 110 passed, 0 failures, warnings, or skips. This covers the
implemented API, standardization, plot, and heat-injury compatibility slices;
it does not cover separate log-normal or Weibull model extensions, the full
few-group interval-method comparison, or the final frozen-candidate gates.

Boole's second read-only audit found two moderator-metadata edge cases. The
facade now derives labels from the engine's parsed fixed `CTmax` terms, so a
variable used as both a fixed moderator and random grouping factor remains
visible. Fits with no fixed moderator store `NULL`, allowing `extract_tdt()` and
bootstrap `tls()` to use their default grouping fallback. The updated focused
suite passed 41 tests, and the adjacent facade/engine suite passed 129 tests;
Boole signed off on both corrections by inspection.

The direct bayesTLS parity command recorded in `check-log.md` exited 0 against
bayesTLS 1.3.0. Survivor counts, death counts, survival proportions, and
`proportion_eps` metadata matched for the tested odd-count and boundary cases.

Boole's read-only review of the plotting, heat-injury, and TLS compatibility
changes found no remaining blocker after corrections. This slice does not
complete all Phase B compatibility work: separate log-normal or Weibull model
specifications and the few-group interval policy remain open. The full package
suite, source build/check, installed
package smoke checks, few-group coverage decision, and comparator reproduction
also remain open. The interval-coverage timing pilot estimates 12.5 hours for
the full planned study; that study has not been launched and is awaiting
explicit approval. No
manuscript or related review file was opened or uploaded.

After those corrections, the complete Phase B filter passed again:
`Rscript -e 'testthat::test_local(filter = "followup-b", stop_on_failure = TRUE); cat("FOLLOWUP_B_API_TESTS_OK\\n")' && git diff --check`
exited 0 with 119 passed, 0 failures, warnings, or skips. The corrected
Unlazy ledger then reverified G4-G6 on this source state: the full Phase B
filter passed, `devtools::check()` reported `Status: OK` with zero errors,
warnings, or notes, and `pkgdown::check_pkgdown()` plus `pkgdown::build_site()`
passed. G7-G9 remain open for the interval coverage comparison, the deferred
offline supplement comparator, and local frozen-candidate packet assembly.
