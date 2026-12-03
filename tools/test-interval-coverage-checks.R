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

checkpoint_order <- list(first = 1L, second = 2L)
checkpoint_meta <- list(second = 2L, first = 1L, updated = Sys.time())
stopifnot(coverage_checkpoint_metadata_matches(checkpoint_meta, checkpoint_order))
prebuild_receipt <- c(
  "candidate_sha=abc123", "dll_sha256=0123456789abcdef",
  "root=/project/freqTLS"
)
stopifnot(coverage_prebuild_receipt_valid(
  prebuild_receipt, "abc123", "/project/freqTLS", "0123456789abcdef"
))
stopifnot(!coverage_prebuild_receipt_valid(
  prebuild_receipt, "abc123", "/project/freqTLS", "changed-dll"
))
stopifnot(!coverage_prebuild_receipt_valid(
  prebuild_receipt, "different-sha", "/project/freqTLS", "0123456789abcdef"
))
stopifnot(!coverage_prebuild_receipt_valid(
  prebuild_receipt, "abc123", "/project/other-root", "0123456789abcdef"
))
stopifnot(coverage_bootstrap_counts_valid(valid_intervals, nboot = 199L))

failed_bootstrap <- valid_intervals
failed_bootstrap$n_boot_converged[] <- NA_integer_
failed_bootstrap$n_boot_failed[] <- NA_integer_
failed_bootstrap$bootstrap_error[] <- "controlled bootstrap failure"
stopifnot(coverage_bootstrap_counts_valid(failed_bootstrap, nboot = 199L))
failed_bootstrap$bootstrap_error[] <- NA_character_
stopifnot(!coverage_bootstrap_counts_valid(failed_bootstrap, nboot = 199L))

small_groups <- c(3L, 5L)
small_nsim <- 3L
shard_count <- 4L
shards <- lapply(seq_len(shard_count), function(shard_index) {
  coverage_shard_grid(small_groups, small_nsim, shard_index, shard_count)
})
all_shard_datasets <- do.call(rbind, shards)
stopifnot(
  nrow(all_shard_datasets) == length(small_groups) * small_nsim,
  !anyDuplicated(all_shard_datasets[c("n_groups", "replicate")]),
  identical(
    all_shard_datasets[order(all_shard_datasets$n_groups,
                             all_shard_datasets$replicate), , drop = FALSE],
    do.call(rbind, lapply(small_groups, function(group) {
      data.frame(n_groups = group, replicate = seq_len(small_nsim))
    }))
  )
)

make_shard_rows <- function(dataset_grid) {
  expected_methods <- list(
    CTmax = c("wald", "profile", "bootstrap"),
    sigma_CTmax = c("wald", "bootstrap")
  )
  rows <- lapply(seq_len(nrow(dataset_grid)), function(i) {
    do.call(rbind, lapply(names(expected_methods), function(target) {
      data.frame(
        n_groups = dataset_grid$n_groups[[i]],
        replicate = dataset_grid$replicate[[i]],
        target = target,
        method_requested = expected_methods[[target]],
        stringsAsFactors = FALSE
      )
    }))
  })
  do.call(rbind, rows)
}

shard_rows <- lapply(shards, make_shard_rows)
checkpoint_rows_ok <- coverage_checkpoint_rows_valid(
  shard_rows[[1L]], shards[[1L]],
  methods = list(CTmax = c("wald", "profile", "bootstrap"),
                 sigma_CTmax = c("wald", "bootstrap"))
)
stopifnot(checkpoint_rows_ok)
checkpoint_rows_missing <- shard_rows[[1L]][-1L, , drop = FALSE]
stopifnot(!coverage_checkpoint_rows_valid(
  checkpoint_rows_missing, shards[[1L]],
  methods = list(CTmax = c("wald", "profile", "bootstrap"),
                 sigma_CTmax = c("wald", "bootstrap"))
))
checkpoint_rows_wrong_grid <- shard_rows[[1L]]
checkpoint_rows_wrong_grid$n_groups[[1L]] <- 99L
stopifnot(!coverage_checkpoint_rows_valid(
  checkpoint_rows_wrong_grid, shards[[1L]],
  methods = list(CTmax = c("wald", "profile", "bootstrap"),
                 sigma_CTmax = c("wald", "bootstrap"))
))
merged_rows <- coverage_merge_shard_rows(
  shard_rows, group_counts = small_groups, nsim = small_nsim
)
stopifnot(
  nrow(merged_rows) == length(small_groups) * small_nsim * 5L,
  !anyDuplicated(merged_rows[c(
    "n_groups", "replicate", "target", "method_requested"
  )]),
  identical(
    merged_rows$n_groups,
    rep(rep(small_groups, each = small_nsim), each = 5L)
  )
)

duplicate_shards <- shard_rows
duplicate_shards[[2L]] <- rbind(duplicate_shards[[2L]], shard_rows[[1L]][1L, ])
duplicate_rejected <- tryCatch({
  coverage_merge_shard_rows(duplicate_shards, small_groups, small_nsim)
  FALSE
}, error = function(e) grepl("duplicate", conditionMessage(e), ignore.case = TRUE))
stopifnot(duplicate_rejected)

missing_shards <- shard_rows
missing_shards[[1L]] <- missing_shards[[1L]][-1L, , drop = FALSE]
missing_rejected <- tryCatch({
  coverage_merge_shard_rows(missing_shards, small_groups, small_nsim)
  FALSE
}, error = function(e) grepl("complete|missing", conditionMessage(e),
                              ignore.case = TRUE))
stopifnot(missing_rejected)

invalid_shard_rejected <- tryCatch({
  coverage_shard_grid(small_groups, small_nsim, shard_index = 0L,
                      shard_count = shard_count)
  FALSE
}, error = function(e) grepl("shard_index", conditionMessage(e)))
stopifnot(invalid_shard_rejected)

stopifnot(
  identical(
    coverage_shard_output_path("/private/freqtls/coverage.rds", 1L, 48L),
    "/private/freqtls/coverage.shard-001-of-048.rds"
  ),
  identical(
    coverage_shard_output_path("/private/freqtls/coverage.rds", 1L, 1L),
    "/private/freqtls/coverage.rds"
  )
)

parsed_shard <- coverage_parse_shard_args(
  c("full", "--approved", "--shard-index", "7", "--shard-count", "48")
)
stopifnot(
  identical(parsed_shard$shard_index, 7L),
  identical(parsed_shard$shard_count, 48L),
  identical(parsed_shard$remaining_args, c("full", "--approved"))
)
default_shard <- coverage_parse_shard_args(c("smoke", "--stop-after-one"))
stopifnot(default_shard$shard_index == 1L, default_shard$shard_count == 1L)
for (bad_args in list(
  c("full", "--shard-index", "2"),
  c("full", "--shard-index", "1", "--shard-count", "3", "--shard-count", "3"),
  c("full", "--shard-index", "x", "--shard-count", "3"),
  c("full", "--shard-index", "4", "--shard-count", "3")
)) {
  rejected <- tryCatch({
    coverage_parse_shard_args(bad_args)
    FALSE
  }, error = function(e) TRUE)
  stopifnot(rejected)
}

summary_rows <- data.frame(
  n_groups = rep(3L, 3L), target = rep("CTmax", 3L),
  method_requested = rep("wald", 3L),
  fit_converged = c(TRUE, TRUE, FALSE), pd_hess = c(TRUE, FALSE, FALSE),
  interval_available = c(TRUE, FALSE, FALSE), covered = c(TRUE, FALSE, FALSE),
  width = c(1, NA_real_, NA_real_), estimate = c(36.1, 35.9, NA_real_),
  error_estimate = c(0.1, -0.1, NA_real_),
  method_returned = c("wald", NA_character_, NA_character_),
  stringsAsFactors = FALSE
)
summary_result <- coverage_summarize_results(summary_rows)
stopifnot(
  nrow(summary_result) == 1L,
  summary_result$n_requested == 3L,
  summary_result$n_fit_failed == 1L,
  summary_result$n_pd_hess_failed == 1L,
  summary_result$n_interval_unavailable == 2L,
  summary_result$fit_rate == 2 / 3,
  summary_result$pd_hess_rate == 1 / 3,
  summary_result$interval_rate == 1 / 3,
  summary_result$coverage_available == 1,
  summary_result$coverage_all_requested == 1 / 3,
  summary_result$median_width == 1
)

cat("INTERVAL_COVERAGE_CHECKS_OK\n")

if ("--runner-failure-smoke" %in% commandArgs(trailingOnly = TRUE)) {
  smoke_path <- tempfile("freqtls-ci-failure-", fileext = ".rds")
  Sys.setenv(FREQTLS_INTERVAL_COVERAGE_OUT = smoke_path)
  runner <- new.env()
  runner$commandArgs <- function(trailingOnly = FALSE) "smoke"
  runner$confint <- function(object, ..., method) {
    if (identical(method, "profile")) stop("controlled profile failure")
    stats::confint(object, ..., method = method)
  }
  sys.source("data-raw/re-interval-coverage-study.R", envir = runner)
  smoked <- readRDS(smoke_path)$replicate_results
  failed <- smoked[smoked$method_requested == "profile", , drop = FALSE]
  stopifnot(
    nrow(failed) == 2L, all(failed$fit_converged),
    all(failed$error == "controlled profile failure"),
    all(!failed$interval_available), all(is.finite(failed$estimate)),
    coverage_fit_interval_consistency_valid(smoked)
  )
  unlink(c(smoke_path, paste0(smoke_path, ".checkpoint.rds")))
  cat("COVERAGE_RUNNER_CI_FAILURE_OK\n")
}
