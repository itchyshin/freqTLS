#!/usr/bin/env Rscript

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 3L) {
  stop("Usage: Rscript tools/merge-interval-coverage-shards.R ",
       "<full-output.rds> <shard-count> <source-root>")
}
output_path <- args[[1L]]
shard_count <- suppressWarnings(as.integer(args[[2L]]))
source_root <- normalizePath(args[[3L]], winslash = "/", mustWork = TRUE)
if (is.na(shard_count) || shard_count < 1L ||
    !identical(as.character(shard_count), args[[2L]])) {
  stop("`shard-count` must be a positive integer.")
}

setwd(source_root)
source("tools/interval-coverage-checks.R")
output_path <- coverage_canonical_output_path(output_path)
merged_checkpoint <- paste0(output_path, ".checkpoint.rds")
if (file.exists(output_path)) {
  stop("Refusing to overwrite an existing merged output.")
}

group_counts <- c(3L, 5L, 8L, 14L, 30L)
nsim <- 220L
base_meta <- NULL
shard_results <- vector("list", shard_count)
shard_elapsed <- numeric(shard_count)
shard_started <- numeric(shard_count)
shard_completed <- numeric(shard_count)
for (shard_index in seq_len(shard_count)) {
  shard_path <- coverage_shard_output_path(output_path, shard_index, shard_count)
  if (!file.exists(shard_path)) stop("Missing shard output: ", shard_path)
  shard <- readRDS(shard_path)
  if (!all(c("replicate_results", "meta") %in% names(shard)) ||
      !identical(as.integer(shard$meta$shard_index), as.integer(shard_index)) ||
      !identical(as.integer(shard$meta$shard_count), as.integer(shard_count))) {
    stop("Shard metadata does not match its expected index: ", shard_path)
  }
  timing <- unlist(shard$meta[c("elapsed_min", "started_unix", "completed_unix")],
                   use.names = FALSE)
  if (length(timing) != 3L || any(!is.finite(as.numeric(timing))) ||
      timing[[1L]] < 0 || timing[[3L]] < timing[[2L]]) {
    stop("Shard timing metadata is missing or invalid: ", shard_path)
  }
  shard_elapsed[[shard_index]] <- as.numeric(timing[[1L]])
  shard_started[[shard_index]] <- as.numeric(timing[[2L]])
  shard_completed[[shard_index]] <- as.numeric(timing[[3L]])
  if (is.null(base_meta)) {
    base_meta <- shard$meta
  } else {
    invariant_fields <- c(
      "mode", "freqTLS_version", "nsim", "nboot", "npoints", "level",
      "group_counts", "truth", "duration_unit", "reference_time_minutes",
      "candidate_base_sha", "candidate_worktree_dirty", "runner_sha256",
      "coverage_helper_sha256", "package_source_sha256", "loaded_package_path",
      "loaded_dll_sha256", "tmb_version", "runtime_identity_sha256",
      "r_version", "r_platform", "rng_kind"
    )
    if (!identical(shard$meta[invariant_fields], base_meta[invariant_fields])) {
      stop("Shard candidate/runtime metadata differ across outputs.")
    }
  }
  expected_grid <- coverage_shard_grid(
    group_counts, nsim, shard_index = shard_index, shard_count = shard_count
  )
  actual_grid <- unique(shard$replicate_results[c("n_groups", "replicate")])
  expected_key <- paste(expected_grid$n_groups, expected_grid$replicate, sep = ":")
  actual_key <- paste(actual_grid$n_groups, actual_grid$replicate, sep = ":")
  if (nrow(shard$replicate_results) != nrow(expected_grid) * 5L ||
      anyDuplicated(actual_key) || !setequal(expected_key, actual_key)) {
    stop("Shard rows do not match the assigned replicate grid: ", shard_path)
  }
  shard_results[[shard_index]] <- shard$replicate_results
}

replicates <- coverage_merge_shard_rows(
  shard_results, group_counts = group_counts, nsim = nsim
)
if (!coverage_interval_status_valid(replicates)) {
  stop("A shard's interval availability, method, or status is inconsistent.")
}
replicates$truth <- ifelse(replicates$target == "CTmax", 36, 1.5)
replicates$interval_available <- coverage_interval_status_available(
  replicates$conf_low, replicates$conf_high, replicates$conf_status
)
replicates$covered <- replicates$interval_available &
  replicates$conf_low <= replicates$truth & replicates$conf_high >= replicates$truth
replicates$width <- ifelse(replicates$interval_available,
                           replicates$conf_high - replicates$conf_low, NA_real_)
replicates$error_estimate <- replicates$estimate - replicates$truth
merged_checkpoint <- paste0(output_path, ".checkpoint.rds")
merged_meta <- base_meta
merged_meta$shard_index <- NULL
merged_meta$shard_count <- NULL
merged_meta$shard_dataset_count <- NULL
merged_meta$shard_indices <- seq_len(shard_count)
merged_meta$shard_count <- shard_count
merged_meta$merged <- TRUE
merged_meta$checkpoint_file <- merged_checkpoint
merged_meta$elapsed_min <- (max(shard_completed) - min(shard_started)) / 60
merged_meta$array_compute_wall_min <- merged_meta$elapsed_min
merged_meta$shard_compute_min_total <- sum(shard_elapsed)
merged_meta$shard_compute_min_max <- max(shard_elapsed)
merged_meta$started_unix <- min(shard_started)
merged_meta$completed_unix <- max(shard_completed)
if (file.exists(merged_checkpoint)) {
  old_checkpoint <- readRDS(merged_checkpoint)
  old_meta <- old_checkpoint$meta
  if (!identical(old_meta$runtime_identity_sha256,
                 merged_meta$runtime_identity_sha256) ||
      !identical(old_meta$candidate_base_sha, merged_meta$candidate_base_sha)) {
    stop("An existing merge checkpoint belongs to a different candidate runtime.")
  }
}
merged <- list(
  replicate_results = replicates,
  summary = coverage_summarize_results(replicates),
  meta = merged_meta
)
coverage_write_checkpoint(
  list(replicate_results = replicates,
       meta = list(
         runtime_identity_sha256 = merged_meta$runtime_identity_sha256,
         candidate_base_sha = merged_meta$candidate_base_sha
       )),
  merged_checkpoint
)
saveRDS(merged, output_path)
cat("MERGED_INTERVAL_COVERAGE_SHARDS_OK\n")
cat("wrote ", output_path, " from ", shard_count, " shards\n", sep = "")
