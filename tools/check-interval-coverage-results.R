#!/usr/bin/env Rscript

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 3L) {
  stop(
    "Usage: Rscript tools/check-interval-coverage-results.R ",
    "<results.rds> <candidate-sha> <candidate-source-root>"
  )
}

result_path <- normalizePath(args[[1L]], winslash = "/", mustWork = TRUE)
expected_candidate_sha <- args[[2L]]
source_root <- normalizePath(args[[3L]], winslash = "/", mustWork = TRUE)

if (!grepl("^[0-9a-f]{40}$", expected_candidate_sha)) {
  stop("The expected candidate SHA must be a full 40-character Git SHA.")
}

sha256_file <- function(path) {
  path <- normalizePath(path, winslash = "/", mustWork = TRUE)
  sha256sum <- Sys.which("sha256sum")
  shasum <- Sys.which("shasum")
  command <- if (nzchar(sha256sum)) sha256sum else shasum
  if (!nzchar(command)) stop("No SHA-256 utility is available.")
  command_args <- if (identical(basename(command), "shasum")) {
    c("-a", "256", path)
  } else {
    path
  }
  output <- system2(command, command_args, stdout = TRUE, stderr = FALSE)
  if (!length(output) || !grepl("^[0-9a-fA-F]{64}", output[[1L]])) {
    stop("Could not compute SHA-256 for ", path)
  }
  tolower(sub("\\s+.*$", "", output[[1L]]))
}

with_source_root <- function(expr) {
  old <- setwd(source_root)
  on.exit(setwd(old), add = TRUE)
  force(expr)
}

script_file <- sub("^--file=", "", grep(
  "^--file=", commandArgs(trailingOnly = FALSE), value = TRUE
)[[1L]])
script_dir <- dirname(normalizePath(script_file, winslash = "/", mustWork = TRUE))
source(file.path(script_dir, "coverage-helper-path.R"), local = environment())
coverage_helper_relative <- coverage_helper_relative_path(source_root)
source(file.path(source_root, coverage_helper_relative), local = environment())
if (!exists("coverage_interval_status_available", mode = "function",
            inherits = FALSE)) {
  coverage_interval_status_available <- function(lower, upper, status) {
    coverage_interval_available(lower, upper) &
      !is.na(status) & status %in% c("ok", "bootstrap")
  }
}
if (!exists("coverage_interval_status_valid", mode = "function",
            inherits = FALSE)) {
  coverage_interval_status_valid <- function(x) {
    available <- coverage_interval_status_available(
      x$conf_low, x$conf_high, as.character(x$conf_status)
    )
    requested <- as.character(x$method_requested)
    returned <- as.character(x$method_returned)
    status <- as.character(x$conf_status)
    if (!identical(as.logical(x$interval_available), available) ||
        any(available & (is.na(returned) | is.na(status) | is.na(requested))) ||
        any(!is.na(returned) & returned != requested, na.rm = TRUE) ||
        any(available & !status %in% c("ok", "bootstrap"), na.rm = TRUE) ||
        any(!available & status %in% c("ok", "bootstrap"), na.rm = TRUE)) {
      return(FALSE)
    }
    TRUE
  }
}

result <- readRDS(result_path)
required_top <- c("replicate_results", "summary", "meta")
if (!all(required_top %in% names(result))) {
  stop("Result RDS is missing one or more top-level components: ",
       paste(setdiff(required_top, names(result)), collapse = ", "))
}

meta <- result$meta
replicates <- result$replicate_results
summary <- result$summary
required_meta <- c(
  "mode", "freqTLS_version", "nsim", "nboot", "npoints", "level",
  "group_counts", "truth", "duration_unit", "reference_time_minutes",
  "candidate_base_sha", "candidate_worktree_dirty", "runner_sha256",
  "coverage_helper_sha256", "package_source_sha256", "loaded_package_path", "loaded_dll_sha256",
  "tmb_version", "r_version", "r_platform", "rng_kind",
  "runtime_identity_sha256", "checkpoint_file"
)
if (!all(required_meta %in% names(meta))) {
  stop("Result metadata lacks candidate/runtime provenance fields: ",
       paste(setdiff(required_meta, names(meta)), collapse = ", "))
}

if (!identical(meta$mode, "full") ||
    !identical(as.integer(meta$nsim), 220L) ||
    !identical(as.integer(meta$nboot), 199L) ||
    !identical(as.integer(meta$npoints), 20L) ||
    !identical(as.numeric(meta$level), 0.95) ||
    !identical(as.integer(meta$group_counts), c(3L, 5L, 8L, 14L, 30L)) ||
    !identical(meta$duration_unit, "minutes") ||
    !identical(as.integer(meta$reference_time_minutes), 60L) ||
    !identical(as.character(meta$freqTLS_version), "0.2.0") ||
    !identical(unname(as.numeric(meta$truth[c("CTmax", "sigma_CTmax")])),
               c(36, 1.5))) {
  stop("The RDS metadata does not describe the required full 0.2.0 design.")
}

if (!identical(as.character(meta$candidate_base_sha), expected_candidate_sha) ||
    !identical(isTRUE(meta$candidate_worktree_dirty), FALSE)) {
  stop("Results were not produced from the expected clean candidate SHA.")
}

with_source_root({
  head <- system2("git", c("rev-parse", "HEAD"), stdout = TRUE, stderr = FALSE)
  dirty <- system2("git", c("status", "--porcelain"), stdout = TRUE, stderr = FALSE)
  if (!identical(head[[1L]], expected_candidate_sha) || length(dirty) != 0L) {
    stop("Candidate source root is not clean at the expected SHA.")
  }

  runner_path <- "data-raw/re-interval-coverage-study.R"
  runner_sha <- sha256_file(runner_path)
  if (!identical(meta$runner_sha256, runner_sha)) {
    stop("Runner SHA-256 does not match the current candidate runner.")
  }
  helper_sha <- sha256_file(coverage_helper_relative)
  if (!identical(meta$coverage_helper_sha256, helper_sha)) {
    stop("Coverage-helper SHA-256 does not match the current candidate helper.")
  }

  runtime_paths <- coverage_runtime_source_paths(".")
  runtime_md5 <- tools::md5sum(runtime_paths)
  manifest <- tempfile("freqtls-runtime-manifest-")
  on.exit(unlink(manifest), add = TRUE)
  writeLines(paste(unname(runtime_md5), names(runtime_md5)), manifest)
  source_sha <- sha256_file(manifest)
  if (!identical(meta$package_source_sha256, source_sha)) {
    stop("The recorded package-source fingerprint differs from the candidate source.")
  }

  loaded_path <- normalizePath(meta$loaded_package_path, winslash = "/",
                               mustWork = TRUE)
  if (!identical(loaded_path, source_root)) {
    stop("The fit runtime was not loaded from the candidate source root.")
  }
})

if (!grepl("^[0-9a-f]{64}$", meta$loaded_dll_sha256) ||
    !nzchar(meta$tmb_version) ||
    !grepl("^[0-9a-f]{64}$", meta$runtime_identity_sha256)) {
  stop("Loaded DLL, TMB, or runtime identity metadata is missing or malformed.")
}

runtime_fields <- coverage_runtime_identity_fields(
  expected_candidate_sha,
  meta$package_source_sha256,
  normalizePath(meta$loaded_package_path, winslash = "/", mustWork = TRUE),
  meta$loaded_dll_sha256,
  meta$tmb_version, as.character(meta$r_version),
  as.character(meta$r_platform), as.character(meta$rng_kind)
)
runtime_file <- tempfile("freqtls-runtime-identity-")
writeLines(runtime_fields, runtime_file)
expected_runtime_sha <- sha256_file(runtime_file)
unlink(runtime_file)
if (!identical(meta$runtime_identity_sha256, expected_runtime_sha)) {
  stop("The runtime identity hash does not match the recorded source, DLL, and TMB.")
}

checkpoint_path <- normalizePath(meta$checkpoint_file, winslash = "/",
                                 mustWork = TRUE)
checkpoint <- readRDS(checkpoint_path)
if (!identical(checkpoint$meta$runtime_identity_sha256,
               meta$runtime_identity_sha256) ||
    !identical(checkpoint$meta$candidate_base_sha,
               meta$candidate_base_sha)) {
  stop("Final results and checkpoint were produced by different loaded runtimes.")
}
checkpoint_rows <- checkpoint$replicate_results
checkpoint_keys <- c("n_groups", "replicate", "target", "method_requested")
checkpoint_core <- c(
  checkpoint_keys, "seed", "fit_converged", "pd_hess", "n_boot_requested",
  "n_boot_converged", "n_boot_failed", "bootstrap_error", "method_returned",
  "conf_status", "estimate", "conf_low", "conf_high"
)
if (!is.data.frame(checkpoint_rows) ||
    !all(checkpoint_core %in% names(checkpoint_rows)) ||
    nrow(checkpoint_rows) != nrow(replicates)) {
  stop("The checkpoint does not contain the complete final replicate rows.")
}
coverage_row_key <- function(x) {
  do.call(paste, c(x[checkpoint_keys], sep = "|"))
}
final_keys <- coverage_row_key(replicates)
saved_keys <- coverage_row_key(checkpoint_rows)
if (anyDuplicated(saved_keys) || !setequal(final_keys, saved_keys)) {
  stop("The checkpoint replicate keys differ from the final result rows.")
}
saved_order <- match(final_keys, saved_keys)
checkpoint_compare <- union(
  setdiff(checkpoint_core, checkpoint_keys),
  intersect(c("truth", "interval_available", "covered", "width",
              "error_estimate"), names(checkpoint_rows))
)
for (field in checkpoint_compare) {
  if (!isTRUE(all.equal(replicates[[field]],
                        checkpoint_rows[[field]][saved_order],
                        tolerance = 0, check.attributes = FALSE))) {
    stop("Checkpoint and final result values disagree in field `", field, "`.")
  }
}

required_columns <- c(
  "n_groups", "replicate", "seed", "target", "method_requested",
  "fit_converged", "pd_hess", "n_boot_requested", "n_boot_converged",
  "n_boot_failed", "bootstrap_error", "method_returned", "conf_status", "estimate",
  "conf_low", "conf_high", "truth", "interval_available", "covered", "width",
  "error_estimate"
)
if (!all(required_columns %in% names(replicates))) {
  stop("Replicate results are missing columns: ",
       paste(setdiff(required_columns, names(replicates)), collapse = ", "))
}

groups <- c(3L, 5L, 8L, 14L, 30L)
methods <- data.frame(
  target = c(rep("CTmax", 3L), rep("sigma_CTmax", 2L)),
  method_requested = c("wald", "profile", "bootstrap", "wald", "bootstrap"),
  stringsAsFactors = FALSE
)
expected <- do.call(rbind, lapply(groups, function(g) {
  do.call(rbind, lapply(seq_len(220L), function(i) {
    data.frame(
      n_groups = g, replicate = i, target = methods$target,
      method_requested = methods$method_requested,
      stringsAsFactors = FALSE
    )
  }))
}))
key_columns <- c("n_groups", "replicate", "target", "method_requested")
key <- function(x) do.call(paste, c(x[key_columns], sep = "|"))
if (nrow(replicates) != 5500L ||
    anyDuplicated(key(replicates)) ||
    !setequal(key(replicates), key(expected))) {
  stop("Replicate/method rows do not cover the complete unique 5,500-row design.")
}

expected_seed <- 710000L + as.integer(replicates$n_groups) * 1000L +
  as.integer(replicates$replicate)
if (!identical(as.integer(replicates$seed), expected_seed)) {
  stop("Replicate seeds do not match the declared deterministic schedule.")
}

if (!coverage_bootstrap_counts_valid(replicates, nboot = 199L)) {
  stop("Bootstrap attempt counts, errors, and fitted-data status do not reconcile.")
}

available <- coverage_interval_status_available(
  replicates$conf_low, replicates$conf_high, replicates$conf_status
)
if (!identical(as.logical(replicates$interval_available), available)) {
  stop("The interval-availability flag disagrees with finite limits and status.")
}
if (!coverage_interval_status_valid(replicates)) {
  stop(paste(
    "Interval availability, requested/returned method, and confidence status",
    "do not agree."
  ))
}
if (!coverage_fit_interval_consistency_valid(replicates)) {
  stop("Fit convergence, Hessian, estimates, and interval rows contradict one another.")
}

truth <- ifelse(replicates$target == "CTmax", 36, 1.5)
if (!isTRUE(all.equal(as.numeric(replicates$truth), as.numeric(truth),
                      tolerance = 0, check.attributes = FALSE))) {
  stop("Stored replicate truth does not match the declared design truth.")
}
covered <- available & replicates$conf_low <= truth &
  replicates$conf_high >= truth
if (!identical(as.logical(replicates$covered), covered)) {
  stop("The replicate-level coverage flag disagrees with the stored limits.")
}
expected_width <- ifelse(available, replicates$conf_high - replicates$conf_low,
                         NA_real_)
if (!isTRUE(all.equal(replicates$width, expected_width,
                      tolerance = 1e-12, check.attributes = FALSE))) {
  stop("The stored interval widths disagree with the interval limits.")
}
expected_error <- replicates$estimate - truth
if (!isTRUE(all.equal(replicates$error_estimate, expected_error,
                      tolerance = 1e-12, check.attributes = FALSE))) {
  stop("The stored estimate errors disagree with the declared truth.")
}

summary_required <- c(
  "n_groups", "target", "method", "n_requested", "n_fit_failed",
  "n_pd_hess_failed", "n_interval_unavailable", "n_fallback", "fit_rate",
  "pd_hess_rate", "interval_rate", "coverage_available",
  "coverage_mcse", "coverage_all_requested", "median_width", "bias",
  "bias_mcse", "rmse", "rmse_mcse"
)
if (!all(summary_required %in% names(summary)) || nrow(summary) != 25L ||
    anyDuplicated(summary[c("n_groups", "target", "method")]) ||
    any(summary$n_requested != 220L)) {
  stop("Summary rows do not preserve all 25 requested design/method denominators.")
}

summary_key <- function(x) {
  do.call(paste, c(x[c("n_groups", "target", "method")], sep = "|"))
}
expected_summary <- unique(data.frame(
  n_groups = expected$n_groups,
  target = expected$target,
  method = expected$method_requested,
  stringsAsFactors = FALSE
))
if (!setequal(summary_key(summary), summary_key(expected_summary))) {
  stop("The summary does not contain exactly the requested design/method cells.")
}

close_enough <- function(observed, expected, tolerance = 1e-10) {
  if (length(observed) != length(expected) || length(observed) != 1L) {
    return(FALSE)
  }
  if (is.na(observed) && is.na(expected)) return(TRUE)
  if (!is.finite(observed) || !is.finite(expected)) return(FALSE)
  abs(observed - expected) <= tolerance * max(1, abs(expected))
}
for (i in seq_len(nrow(summary))) {
  row <- summary[i, , drop = FALSE]
  rows <- replicates[
    replicates$n_groups == row$n_groups &
      replicates$target == row$target &
      replicates$method_requested == row$method,
    , drop = FALSE
  ]
  ok_estimate <- is.finite(rows$estimate)
  ok_interval <- rows$interval_available
  coverage_available <- if (any(ok_interval)) {
    mean(rows$covered[ok_interval])
  } else {
    NA_real_
  }
  estimate_error <- rows$error_estimate[ok_estimate]
  rmse <- if (length(estimate_error)) sqrt(mean(estimate_error^2)) else NA_real_
  expected_metrics <- c(
    fit_rate = mean(rows$fit_converged),
    pd_hess_rate = mean(rows$pd_hess),
    interval_rate = mean(ok_interval),
    coverage_available = coverage_available,
    coverage_mcse = if (any(ok_interval)) {
      sqrt(coverage_available * (1 - coverage_available) / sum(ok_interval))
    } else {
      NA_real_
    },
    coverage_all_requested = mean(rows$covered),
    median_width = if (any(ok_interval)) median(rows$width[ok_interval]) else NA_real_,
    bias = if (length(estimate_error)) mean(estimate_error) else NA_real_,
    bias_mcse = if (length(estimate_error) > 1L) {
      stats::sd(estimate_error) / sqrt(length(estimate_error))
    } else {
      NA_real_
    },
    rmse = rmse,
    rmse_mcse = if (length(estimate_error) > 1L &&
                    is.finite(rmse) && rmse > 0) {
      stats::sd(estimate_error^2) /
        (2 * sqrt(length(estimate_error)) * rmse)
    } else {
      NA_real_
    }
  )
  expected_counts <- coverage_failure_counts(rows)
  for (count_name in names(expected_counts)) {
    if (!identical(as.integer(row[[count_name]]),
                   unname(expected_counts[[count_name]]))) {
      stop("Summary failure count ", count_name, " is inconsistent for ",
           paste(row$n_groups, row$target, row$method, sep = "/"), ".")
    }
  }
  for (metric in names(expected_metrics)) {
    if (!close_enough(row[[metric]], expected_metrics[[metric]])) {
      stop("Summary metric ", metric, " is inconsistent for ",
           paste(row$n_groups, row$target, row$method, sep = "/"), ".")
    }
  }
}

cat("RE_INTERVAL_COVERAGE_FULL_CANDIDATE_OK\n")
