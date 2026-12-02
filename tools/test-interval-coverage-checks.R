source("R/coverage_checks.R")
source("tools/coverage-helper-path.R")
stopifnot(identical(coverage_helper_relative_path("."), "R/coverage_checks.R"))
legacy_root <- "/Users/z3437171/.codex/worktrees/freqtls-g7-3051484/freqTLS"
if (file.exists(file.path(legacy_root, "tools", "interval-coverage-checks.R"))) {
  stopifnot(identical(coverage_helper_relative_path(legacy_root),
                      "tools/interval-coverage-checks.R"))
}

valid <- coverage_interval_available(
  lower = c(1, NA_real_, -2), upper = c(2, 1, -1)
)
stopifnot(identical(valid, c(TRUE, FALSE, TRUE)))

reversed <- tryCatch({
  coverage_interval_available(2, 1)
  FALSE
}, error = function(e) grepl("lower.*upper", conditionMessage(e)))
stopifnot(reversed)

status_rows <- data.frame(
  conf_low = c(1, NA_real_, 2), conf_high = c(2, NA_real_, 3),
  interval_available = c(TRUE, FALSE, TRUE),
  method_requested = c("wald", "profile", "bootstrap"),
  method_returned = c("wald", "profile", "bootstrap"),
  conf_status = c("ok", "open_both", "bootstrap"),
  stringsAsFactors = FALSE
)
stopifnot(coverage_interval_status_valid(status_rows))
status_rows$conf_status[[1L]] <- "invalid_center"
stopifnot(!coverage_interval_status_valid(status_rows))
status_rows$conf_status[[1L]] <- "ok"
status_rows$method_returned[[1L]] <- "profile"
stopifnot(!coverage_interval_status_valid(status_rows))

replicates <- data.frame(
  fit_converged = c(TRUE, FALSE, TRUE),
  pd_hess = c(TRUE, FALSE, FALSE),
  interval_available = c(TRUE, FALSE, FALSE),
  method_requested = c("wald", "wald", "profile"),
  method_returned = c("wald", NA_character_, "profile")
)
counts <- coverage_failure_counts(replicates)
stopifnot(identical(counts, c(
  n_fit_failed = 1L,
  n_pd_hess_failed = 1L,
  n_interval_unavailable = 2L,
  n_fallback = 0L
)))

replicates$method_returned[[3L]] <- "wald"
stopifnot(coverage_failure_counts(replicates)[["n_fallback"]] == 1L)

runtime_paths <- coverage_runtime_source_paths(".")
stopifnot(
  all(file.exists(runtime_paths)),
  any(grepl("^R/", runtime_paths)),
  any(grepl("^src/", runtime_paths)),
  all(!is.na(tools::md5sum(runtime_paths)))
)

valid_intervals <- data.frame(
  n_groups = rep(3L, 5L), replicate = rep(1L, 5L),
  method_requested = c("wald", "profile", "bootstrap", "wald", "bootstrap"),
  fit_converged = rep(TRUE, 5L), pd_hess = rep(FALSE, 5L),
  n_boot_requested = rep(199L, 5L), n_boot_converged = rep(190L, 5L),
  n_boot_failed = rep(9L, 5L), bootstrap_error = rep(NA_character_, 5L)
)
stopifnot(coverage_bootstrap_counts_valid(valid_intervals, nboot = 199L))

failed_bootstrap <- valid_intervals
failed_bootstrap$n_boot_converged[] <- NA_integer_
failed_bootstrap$n_boot_failed[] <- NA_integer_
failed_bootstrap$bootstrap_error[] <- "controlled bootstrap failure"
stopifnot(coverage_bootstrap_counts_valid(failed_bootstrap, nboot = 199L))
failed_bootstrap$bootstrap_error[] <- NA_character_
stopifnot(!coverage_bootstrap_counts_valid(failed_bootstrap, nboot = 199L))

cat("INTERVAL_COVERAGE_CHECKS_OK\n")
