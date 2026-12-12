#!/usr/bin/env Rscript

source("tools/interval-coverage-checks.R")

sha256_file <- function(path) {
  path <- normalizePath(path, winslash = "/", mustWork = TRUE)
  sha256sum <- Sys.which("sha256sum")
  shasum <- Sys.which("shasum")
  command <- if (nzchar(sha256sum)) sha256sum else shasum
  if (!nzchar(command)) stop("No SHA-256 utility is available.")
  command_args <- if (identical(basename(command), "shasum")) {
    c("-a", "256", path)
  } else path
  output <- system2(command, command_args, stdout = TRUE, stderr = FALSE)
  if (!length(output) || !grepl("^[0-9a-fA-F]{64}", output[[1L]])) {
    stop("Could not hash fixture file: ", path)
  }
  tolower(sub("\\s+.*$", "", output[[1L]]))
}

candidate_root <- tempfile("freqtls-verifier-candidate-")
dir.create(candidate_root)
copy_tree <- function(source, destination) {
  dir.create(destination, recursive = TRUE, showWarnings = FALSE)
  files <- list.files(source, recursive = TRUE, all.files = TRUE,
                      no.. = TRUE, full.names = TRUE)
  for (path in files) {
    relative <- substring(path, nchar(normalizePath(source, winslash = "/")) + 2L)
    target <- file.path(destination, relative)
    if (dir.exists(path)) {
      dir.create(target, recursive = TRUE, showWarnings = FALSE)
    } else {
      dir.create(dirname(target), recursive = TRUE, showWarnings = FALSE)
      if (!file.copy(path, target, overwrite = TRUE, copy.mode = TRUE)) {
        stop("Could not copy candidate fixture file: ", path)
      }
    }
  }
}
for (file in c("DESCRIPTION", "NAMESPACE")) {
  if (!file.copy(file, file.path(candidate_root, file), overwrite = TRUE)) {
    stop("Could not copy candidate fixture file: ", file)
  }
}
copy_tree("R", file.path(candidate_root, "R"))
copy_tree("src", file.path(candidate_root, "src"))
for (file in c(
  "data-raw/re-interval-coverage-study.R",
  "tools/coverage-helper-path.R",
  "tools/interval-coverage-checks.R",
  "tools/merge-interval-coverage-shards.R"
)) {
  target <- file.path(candidate_root, file)
  dir.create(dirname(target), recursive = TRUE, showWarnings = FALSE)
  if (!file.copy(file, target, overwrite = TRUE)) {
    stop("Could not copy candidate fixture file: ", file)
  }
}
run_git <- function(args) {
  output <- system2("git", c("-C", candidate_root, args),
                    stdout = TRUE, stderr = TRUE)
  status <- attr(output, "status")
  if (is.null(status)) status <- 0L
  if (status != 0L) stop("Fixture git command failed: ", paste(output, collapse = "\n"))
  output
}
invisible(run_git(c("init", "-q")))
invisible(run_git(c("config", "user.name", "freqTLS-fixture")))
invisible(run_git(c("config", "user.email", "freqtls-fixture@example.invalid")))
invisible(run_git(c("add", "-f", ".")))
invisible(run_git(c("commit", "--quiet", "-m", "Coverage-verifier-fixture")))
candidate_sha <- trimws(run_git(c("rev-parse", "HEAD"))[[1L]])
candidate_root <- normalizePath(candidate_root, winslash = "/", mustWork = TRUE)
out <- tempfile("freqtls-merged-coverage-", tmpdir = tempdir(), fileext = ".rds")
groups <- c(3L, 5L, 8L, 14L, 30L)
methods <- list(CTmax = c("wald", "profile", "bootstrap"),
                sigma_CTmax = c("wald", "bootstrap"))

runtime_paths <- coverage_runtime_source_paths(candidate_root)
runtime_md5 <- tools::md5sum(runtime_paths)
manifest <- tempfile("freqtls-source-manifest-")
writeLines(paste(unname(runtime_md5), names(runtime_md5)), manifest)
package_source_sha256 <- sha256_file(manifest)
unlink(manifest)
runner_sha256 <- sha256_file(
  file.path(candidate_root, "data-raw/re-interval-coverage-study.R")
)
coverage_helper_sha256 <- sha256_file(
  file.path(candidate_root, "tools/interval-coverage-checks.R")
)
loaded_dll_sha256 <- paste(rep("e", 64L), collapse = "")
r_version <- as.character(getRversion())
r_platform <- R.version$platform
rng_kind <- paste(RNGkind(), collapse = "/")
loaded_package_path <- candidate_root
runtime_file <- tempfile("freqtls-runtime-identity-")
writeLines(coverage_runtime_identity_fields(
  candidate_sha, package_source_sha256, loaded_package_path,
  loaded_dll_sha256, as.character(utils::packageVersion("TMB")),
  r_version, r_platform, rng_kind
), runtime_file)
runtime_identity_sha256 <- sha256_file(runtime_file)
unlink(runtime_file)

base_meta <- list(
  mode = "full", freqTLS_version = "0.2.0", nsim = 220L, nboot = 199L,
  npoints = 20L, level = 0.95, group_counts = groups,
  truth = c(CTmax = 36, sigma_CTmax = 1.5), duration_unit = "minutes",
  reference_time_minutes = 60L,
  candidate_base_sha = candidate_sha, candidate_worktree_dirty = FALSE,
  runner_sha256 = runner_sha256,
  coverage_helper_sha256 = coverage_helper_sha256,
  package_source_sha256 = package_source_sha256,
  loaded_package_path = loaded_package_path,
  loaded_dll_sha256 = loaded_dll_sha256,
  tmb_version = as.character(utils::packageVersion("TMB")),
  runtime_identity_sha256 = runtime_identity_sha256,
  r_version = r_version, r_platform = r_platform, rng_kind = rng_kind,
  elapsed_min = 1, started_unix = 1000, completed_unix = 1060
)

for (index in seq_len(48L)) {
  grid <- coverage_shard_grid(groups, 220L, index, 48L)
  rows <- do.call(rbind, lapply(seq_len(nrow(grid)), function(i) {
    do.call(rbind, lapply(names(methods), function(target) {
      data.frame(
        n_groups = grid$n_groups[[i]], replicate = grid$replicate[[i]],
        seed = 710000L + grid$n_groups[[i]] * 1000L + grid$replicate[[i]],
        target = target, method_requested = methods[[target]],
        fit_converged = TRUE, pd_hess = TRUE, n_boot_requested = 199L,
        n_boot_converged = 199L, n_boot_failed = 0L,
        bootstrap_error = NA_character_, method_returned = methods[[target]],
        conf_status = ifelse(methods[[target]] == "bootstrap", "bootstrap", "ok"),
        estimate = ifelse(target == "CTmax", 36, 1.5),
        conf_low = ifelse(target == "CTmax", 35, 0.5),
        conf_high = ifelse(target == "CTmax", 37, 2.5),
        elapsed_sec = 0, error = NA_character_, stringsAsFactors = FALSE
      )
    }))
  }))
  irregular <- rows$n_groups == 3L & rows$replicate == 1L &
    rows$target == "CTmax" & rows$method_requested == "profile"
  rows$conf_status[irregular] <- "optimizer_mismatch"
  rows$interval_available <- coverage_interval_status_available(
    rows$conf_low, rows$conf_high, rows$conf_status
  )
  rows$truth <- ifelse(rows$target == "CTmax", 36, 1.5)
  rows$covered <- rows$interval_available & rows$conf_low <= rows$truth &
    rows$conf_high >= rows$truth
  rows$width <- ifelse(rows$interval_available,
                       rows$conf_high - rows$conf_low, NA_real_)
  rows$error_estimate <- rows$estimate - rows$truth
  meta <- base_meta
  meta$shard_index <- index
  meta$shard_count <- 48L
  meta$shard_dataset_count <- nrow(grid)
  meta$checkpoint_file <- paste0(coverage_shard_output_path(out, index, 48L),
                                 ".checkpoint.rds")
  saveRDS(list(replicate_results = rows, meta = meta),
          coverage_shard_output_path(out, index, 48L))
}
saveRDS(list(meta = list(
  runtime_identity_sha256 = base_meta$runtime_identity_sha256,
  candidate_base_sha = base_meta$candidate_base_sha
)), paste0(out, ".checkpoint.rds"))

merge_script <- normalizePath("tools/merge-interval-coverage-shards.R",
                              winslash = "/", mustWork = TRUE)
merged_output <- system2(
  file.path(R.home("bin"), "Rscript"),
  c("--vanilla", merge_script, out, "48", candidate_root),
  stdout = TRUE, stderr = TRUE
)
merge_status <- attr(merged_output, "status")
if (is.null(merge_status)) merge_status <- 0L
if (merge_status != 0L ||
    !any(grepl("MERGED_INTERVAL_COVERAGE_SHARDS_OK", merged_output))) {
  stop("Synthetic shard merge failed: ", paste(merged_output, collapse = "\n"))
}

merged <- readRDS(out)
stopifnot(
  nrow(merged$replicate_results) == 5500L,
  nrow(merged$summary) == 25L,
  isTRUE(merged$meta$merged),
  merged$meta$elapsed_min == 1,
  merged$meta$shard_compute_min_total == 48,
  merged$meta$shard_compute_min_max == 1,
  identical(merged$meta$shard_indices, seq_len(48L)),
  file.exists(merged$meta$checkpoint_file),
  identical(readRDS(merged$meta$checkpoint_file)$meta$runtime_identity_sha256,
            base_meta$runtime_identity_sha256),
  sum(merged$replicate_results$interval_available) == 5499L,
  !merged$replicate_results$interval_available[
    merged$replicate_results$n_groups == 3L &
      merged$replicate_results$replicate == 1L &
      merged$replicate_results$target == "CTmax" &
      merged$replicate_results$method_requested == "profile"
  ]
)

verifier <- normalizePath("tools/check-interval-coverage-results.R",
                          winslash = "/", mustWork = TRUE)
run_verifier <- function() {
  output <- suppressWarnings(system2(
    file.path(R.home("bin"), "Rscript"),
    c("--vanilla", verifier, out, candidate_sha, candidate_root),
    stdout = TRUE, stderr = TRUE
  ))
  status <- attr(output, "status")
  if (is.null(status)) status <- 0L
  list(status = status, output = output)
}
valid_check <- run_verifier()
if (valid_check$status != 0L ||
    !any(grepl("RE_INTERVAL_COVERAGE_FULL_CANDIDATE_OK", valid_check$output))) {
  stop("Real verifier rejected the valid merged fixture: ",
       paste(valid_check$output, collapse = "\n"))
}

valid_result <- readRDS(out)
valid_checkpoint <- readRDS(valid_result$meta$checkpoint_file)
expect_rejected <- function(result, checkpoint = valid_checkpoint, label) {
  saveRDS(result, out)
  saveRDS(checkpoint, valid_result$meta$checkpoint_file)
  check <- run_verifier()
  if (check$status == 0L) {
    stop("Real verifier accepted corrupted fixture: ", label)
  }
}
reset_fixture <- function() {
  saveRDS(valid_result, out)
  saveRDS(valid_checkpoint, valid_result$meta$checkpoint_file)
}

bad <- valid_result
boot_rows <- bad$replicate_results$n_groups == 3L &
  bad$replicate_results$replicate == 1L
bad$replicate_results$n_boot_converged[boot_rows] <- 0L
bad$replicate_results$n_boot_failed[boot_rows] <- 199L
expect_rejected(bad, label = "finite bootstrap interval with zero usable refits")
reset_fixture()

bad <- valid_result
fit_rows <- bad$replicate_results$n_groups == 3L &
  bad$replicate_results$replicate == 2L
bad$replicate_results$fit_converged[fit_rows] <- FALSE
bad$replicate_results$n_boot_requested[fit_rows] <- NA_integer_
bad$replicate_results$n_boot_converged[fit_rows] <- NA_integer_
bad$replicate_results$n_boot_failed[fit_rows] <- NA_integer_
expect_rejected(bad, label = "failed fit with a positive Hessian and finite intervals")
reset_fixture()

bad <- valid_result
profile_row <- bad$replicate_results$n_groups == 3L &
  bad$replicate_results$replicate == 2L &
  bad$replicate_results$target == "CTmax" &
  bad$replicate_results$method_requested == "profile"
bad$replicate_results$conf_status[profile_row] <- "bootstrap"
expect_rejected(bad, label = "profile method with bootstrap status")
reset_fixture()

bad <- valid_result
truth_row <- bad$replicate_results$n_groups == 3L &
  bad$replicate_results$replicate == 2L &
  bad$replicate_results$target == "CTmax"
bad$replicate_results$truth[truth_row] <- 99
expect_rejected(bad, label = "incorrect stored truth")
reset_fixture()

bad_checkpoint <- valid_checkpoint
bad_checkpoint$replicate_results$conf_low[[1L]] <-
  bad_checkpoint$replicate_results$conf_low[[1L]] - 1
expect_rejected(valid_result, checkpoint = bad_checkpoint,
                label = "checkpoint limits changed under the same runtime hash")
reset_fixture()

cat("SYNTHETIC_INTERVAL_COVERAGE_MERGE_AND_VERIFIER_OK\n")
unlink(candidate_root, recursive = TRUE)
