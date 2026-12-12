# Few-group interval coverage for random-intercept CTmax fits.
#
# Run a short timing pilot first:
#   Rscript data-raw/re-interval-coverage-study.R pilot
# Preserve the Totoro pilot output by setting FREQTLS_INTERVAL_COVERAGE_OUT
# to an explicit private path outside the source tree.
# Exercise checkpoint creation and resume with a tiny private smoke run:
#   FREQTLS_INTERVAL_COVERAGE_OUT=/path/to/private/smoke.rds \
#     Rscript data-raw/re-interval-coverage-study.R smoke --stop-after-one
#   FREQTLS_INTERVAL_COVERAGE_OUT=/path/to/private/smoke.rds \
#     Rscript data-raw/re-interval-coverage-study.R smoke --resume
# A full study is gated on an explicit approval flag because it may take more
# than three hours:
#   FREQTLS_INTERVAL_COVERAGE_OUT=/path/to/private/results.rds \
#     Rscript data-raw/re-interval-coverage-study.R full --approved
# Resume a matching checkpoint after an interrupted full run:
#   FREQTLS_INTERVAL_COVERAGE_OUT=/path/to/private/results.rds \
#     Rscript data-raw/re-interval-coverage-study.R full --approved --resume
#
# Full runs require an explicit persistent private output path outside the
# package tree through FREQTLS_INTERVAL_COVERAGE_OUT. Resumable checkpoint
# writes require POSIX atomic rename semantics and are supported on macOS and
# Linux. An exclusive `.lock` directory prevents concurrent writers. After an
# aborted run, confirm that no process is active before explicitly removing a
# stale lock and resuming.
#
# On DRAC, use tools/run-interval-coverage-array.sh to compile the frozen
# candidate once, submit one checkpointed Slurm task per shard, and merge plus
# verify the final result after all tasks succeed. The default is 48 shards
# with at most 16 concurrent one-core tasks. To resume failed or interrupted
# shards at the same candidate and output path, pass `resume` as the final
# launcher argument after confirming no task remains active.

if (requireNamespace("pkgload", quietly = TRUE) && file.exists("DESCRIPTION")) {
  prebuilt <- identical(Sys.getenv("FREQTLS_PREBUILT", unset = "0"), "1")
  suppressMessages(pkgload::load_all(".", compile = !prebuilt, quiet = TRUE))
} else {
  library(freqTLS)
}

source("tools/interval-coverage-checks.R")

sha256_path <- function(path) {
  sha256sum <- Sys.which("sha256sum")
  shasum <- Sys.which("shasum")
  sha_cmd <- if (nzchar(sha256sum)) sha256sum else shasum
  if (!nzchar(sha_cmd)) stop("No SHA-256 utility is available.")
  sha_args <- if (identical(basename(sha_cmd), "shasum")) {
    c("-a", "256", path)
  } else path
  digest_line <- system2(sha_cmd, sha_args, stdout = TRUE, stderr = FALSE)
  if (!length(digest_line) || !grepl("^[0-9a-fA-F]{64}", digest_line[[1L]])) {
    stop("Could not compute SHA-256 for ", path)
  }
  tolower(sub("\\s+.*$", "", digest_line[[1L]]))
}

loaded_package_path <- normalizePath(
  getNamespaceInfo(asNamespace("freqTLS"), "path"), winslash = "/",
  mustWork = TRUE
)
loaded_dlls <- getLoadedDLLs()
dll_index <- which(names(loaded_dlls) == "freqTLS")
if (length(dll_index) != 1L) {
  stop("Could not identify exactly one loaded freqTLS compiled DLL.")
}
loaded_dll_path <- normalizePath(unclass(loaded_dlls[[dll_index]])[["path"]],
                                 winslash = "/", mustWork = TRUE)
loaded_dll_sha256 <- sha256_path(loaded_dll_path)
expected_prebuilt_dll <- Sys.getenv("FREQTLS_PREBUILT_DLL_SHA256", unset = "")
if (nzchar(expected_prebuilt_dll) &&
    !identical(loaded_dll_sha256, expected_prebuilt_dll)) {
  stop("Loaded freqTLS DLL does not match the prebuild receipt.")
}
tmb_version <- as.character(utils::packageVersion("TMB"))

args <- commandArgs(trailingOnly = TRUE)
shard_args <- coverage_parse_shard_args(args)
args <- shard_args$remaining_args
shard_index <- shard_args$shard_index
shard_count <- shard_args$shard_count
mode <- if (length(args) && args[[1L]] %in% c("pilot", "smoke", "full")) args[[1L]] else "pilot"
approved <- "--approved" %in% args
resume <- "--resume" %in% args
stop_after_one <- "--stop-after-one" %in% args
if (stop_after_one && !identical(mode, "smoke")) {
  stop("--stop-after-one is available only in smoke mode.")
}
if (identical(mode, "full") && !approved) {
  stop("The full simulation exceeds the three-hour run gate; rerun with --approved after approval.")
}
if (shard_count > 1L && !identical(mode, "full")) {
  stop("Sharding is supported only for full mode.")
}

if (identical(mode, "pilot")) {
  group_counts <- c(3L, 5L, 8L, 14L, 30L)
  nsim <- 2L
  nboot <- 49L
  npoints <- 6L
  out_file <- Sys.getenv("FREQTLS_INTERVAL_COVERAGE_OUT", unset = "")
  if (nzchar(out_file)) {
    out_file <- coverage_canonical_output_path(out_file)
    repo_root <- normalizePath(".", winslash = "/")
    result_dir <- dirname(out_file)
    if (identical(result_dir, repo_root) ||
        startsWith(result_dir, paste0(repo_root, "/"))) {
      stop("The pilot output path must be outside the package tree.")
    }
    if (file.exists(out_file)) {
      stop("Refusing to overwrite existing pilot output: ", out_file)
    }
  } else {
    out_file <- tempfile("freqtls-re-interval-pilot-", tmpdir = "/tmp",
                         fileext = ".rds")
  }
} else {
  if (identical(mode, "smoke")) {
    group_counts <- 3L
    nsim <- 2L
    nboot <- 20L
    npoints <- 5L
  } else {
    group_counts <- c(3L, 5L, 8L, 14L, 30L)
    nsim <- 220L
    nboot <- 199L
    npoints <- 20L
  }
  out_file <- Sys.getenv("FREQTLS_INTERVAL_COVERAGE_OUT", unset = "")
  if (!nzchar(out_file)) {
    stop("For smoke and full runs, set FREQTLS_INTERVAL_COVERAGE_OUT to a private persistent path outside the package tree.")
  }
  if (identical(.Platform$OS.type, "windows")) {
    stop("Resumable coverage checkpoints require POSIX atomic rename semantics; run smoke/full on macOS or Linux.")
  }
  out_file <- coverage_canonical_output_path(out_file)
  repo_root <- normalizePath(".", winslash = "/")
  result_dir <- dirname(out_file)
  if (identical(result_dir, repo_root) || startsWith(result_dir, paste0(repo_root, "/"))) {
    stop("The output path must be outside the package tree.")
  }
  out_file <- coverage_shard_output_path(out_file, shard_index, shard_count)
}

checkpoint_enabled <- mode %in% c("smoke", "full")
if (resume && !checkpoint_enabled) {
  stop("--resume is available only in smoke or full mode.")
}
runner_path <- "data-raw/re-interval-coverage-study.R"
runner_sha256 <- tryCatch({
  sha256_path(runner_path)
}, error = function(e) NA_character_)
if (is.na(runner_sha256) || !nzchar(runner_sha256)) {
  stop("Could not compute the runner SHA-256 fingerprint.")
}
coverage_helper_sha256 <- sha256_path("tools/interval-coverage-checks.R")
git_head <- tryCatch(
  system2("git", c("rev-parse", "HEAD"), stdout = TRUE, stderr = FALSE)[[1L]],
  error = function(e) NA_character_
)
git_dirty <- tryCatch(
  length(system2("git", c("status", "--porcelain"),
                 stdout = TRUE, stderr = FALSE)) > 0L,
  error = function(e) NA
)
runtime_paths <- coverage_runtime_source_paths(".")
runtime_md5 <- tools::md5sum(runtime_paths)
runtime_manifest <- tempfile("freqtls-re-runtime-manifest-")
writeLines(paste(unname(runtime_md5), names(runtime_md5)), runtime_manifest)
package_source_sha256 <- tryCatch({
  sha256_path(runtime_manifest)
}, error = function(e) NA_character_)
unlink(runtime_manifest)
if (is.na(package_source_sha256) || !nzchar(package_source_sha256)) {
  stop("Could not compute the package-source SHA-256 fingerprint.")
}
runtime_identity_file <- tempfile("freqtls-runtime-identity-")
r_version <- as.character(getRversion())
r_platform <- R.version$platform
rng_kind <- paste(RNGkind(), collapse = "/")
writeLines(coverage_runtime_identity_fields(
  git_head, package_source_sha256, loaded_package_path,
  loaded_dll_sha256, tmb_version, r_version, r_platform, rng_kind
), runtime_identity_file)
runtime_identity_sha256 <- sha256_path(runtime_identity_file)
unlink(runtime_identity_file)

truth <- c(CTmax = 36, sigma_CTmax = 1.5)
targets <- list(
  CTmax = c("wald", "profile", "bootstrap"),
  sigma_CTmax = c("wald", "bootstrap")
)
rows <- vector("list", length(group_counts) * nsim * 5L)
run_grid <- coverage_shard_grid(group_counts, nsim, shard_index, shard_count)
rows <- vector("list", nrow(run_grid) * 5L)
row_i <- 0L
started <- Sys.time()
checkpoint_file <- if (checkpoint_enabled) paste0(out_file, ".checkpoint.rds") else NULL
completed <- character()

if (checkpoint_enabled) {
  release_run_lock <- coverage_acquire_run_lock(out_file)
  if (resume) {
    if (!file.exists(checkpoint_file)) {
      stop("Cannot resume: no checkpoint exists at ", checkpoint_file)
    }
    checkpoint <- readRDS(checkpoint_file)
    expected <- list(
      runner_sha256 = runner_sha256,
      coverage_helper_sha256 = coverage_helper_sha256,
      candidate_base_sha = git_head,
      package_source_sha256 = package_source_sha256,
      candidate_worktree_dirty = git_dirty, group_counts = group_counts,
      loaded_package_path = loaded_package_path,
      loaded_dll_sha256 = loaded_dll_sha256, tmb_version = tmb_version,
      r_version = r_version, r_platform = r_platform, rng_kind = rng_kind,
      runtime_identity_sha256 = runtime_identity_sha256,
      nsim = nsim, nboot = nboot, npoints = npoints, truth = truth,
      shard_index = shard_index, shard_count = shard_count
    )
    if (!coverage_checkpoint_metadata_matches(checkpoint$meta, expected)) {
      stop("Cannot resume: the checkpoint metadata does not match this runner and design.")
    }
    saved_rows <- checkpoint$replicate_results
    if (nrow(saved_rows) > length(rows) ||
        !coverage_checkpoint_rows_valid(saved_rows, run_grid)) {
      stop("Cannot resume: checkpoint row count is invalid for this design.")
    }
    rows[seq_len(nrow(saved_rows))] <- lapply(seq_len(nrow(saved_rows)), function(i) {
      saved_rows[i, , drop = FALSE]
    })
    row_i <- nrow(saved_rows)
    completed <- unique(paste(saved_rows$n_groups, saved_rows$replicate, sep = ":"))
    message("Resuming after ", length(completed), " completed replicate datasets.")
  } else {
    if (file.exists(checkpoint_file) || file.exists(out_file)) {
      stop("Refusing to overwrite existing study output or checkpoint. Use --resume with a matching checkpoint.")
    }
  }
}

for (grid_i in seq_len(nrow(run_grid))) {
    ng <- run_grid$n_groups[[grid_i]]
    rep_i <- run_grid$replicate[[grid_i]]
    replicate_key <- paste(ng, rep_i, sep = ":")
    if (replicate_key %in% completed) next
    seed <- 710000L + as.integer(ng) * 1000L + rep_i
    d_hours <- simulate_tls(
      temps = seq(30, 42, by = 2), times = c(0.5, 1, 2, 4, 8),
      reps = 3, n = 20, low = 0.02, up = 0.98, k = 5,
      CTmax = truth[["CTmax"]], z = 4, family = "binomial",
      re_sd = truth[["sigma_CTmax"]], n_re_groups = ng,
      re_group_name = "colony", tref = 1, seed = seed
    )
    d <- standardize_data(
      d_hours, temp = "temp", duration = "duration", n_total = "total",
      n_surv = "survived", duration_unit = "hours"
    )
    fit_error <- NA_character_
    fit <- tryCatch(
      suppressWarnings(fit_tls(
        tls_bf(survived | trials(total) ~ time(duration) + temp(temp),
               CTmax ~ 1 + (1 | colony)),
        data = d, family = "binomial", tref = 60, quiet = TRUE
      )),
      error = function(e) {
        fit_error <<- conditionMessage(e)
        NULL
      }
    )
    fitted <- !is.null(fit) && isTRUE(fit$convergence$code == 0)
    pd_hess <- fitted && isTRUE(fit$convergence$pdHess)
    bootstrap_ci <- NULL
    bootstrap_replicates <- NULL
    bootstrap_error <- NA_character_
    bootstrap_elapsed <- NA_real_
    if (fitted) {
      clock <- proc.time()[["elapsed"]]
      bootstrap_ci <- tryCatch(
        {
          bootstrap_replicates <- freqTLS:::tls_bootstrap_replicates(
            fit, nboot = nboot, seed = seed + 100000L, cores = 1L
          )
          suppressWarnings(suppressMessages(freqTLS:::tls_confint_bootstrap(
            fit, parm = names(targets), level = 0.95,
            replicates = bootstrap_replicates
          )))
        },
        error = function(e) {
          bootstrap_error <<- conditionMessage(e)
          NULL
        }
      )
      bootstrap_elapsed <- proc.time()[["elapsed"]] - clock
    }

    for (target in names(targets)) {
      target_estimate <- if (fitted) {
        fit$estimates$estimate[match(target, fit$estimates$parameter)]
      } else {
        NA_real_
      }
      for (method in targets[[target]]) {
        row_i <- row_i + 1L
        row <- data.frame(
          n_groups = ng, replicate = rep_i, seed = seed,
          target = target, method_requested = method,
          fit_converged = fitted, pd_hess = pd_hess,
          n_boot_requested = if (fitted) nboot else NA_integer_,
          n_boot_converged = if (is.null(bootstrap_replicates)) NA_integer_ else
            bootstrap_replicates$n_converged,
          n_boot_failed = if (is.null(bootstrap_replicates)) NA_integer_ else
            bootstrap_replicates$nboot - bootstrap_replicates$n_converged,
          method_returned = NA_character_, conf_status = NA_character_,
          estimate = target_estimate,
          conf_low = NA_real_, conf_high = NA_real_,
          elapsed_sec = NA_real_, error = fit_error,
          bootstrap_error = bootstrap_error,
          stringsAsFactors = FALSE
        )
        if (fitted) {
          if (identical(method, "bootstrap")) {
            ci <- if (is.null(bootstrap_ci)) NULL else
              bootstrap_ci[bootstrap_ci$parameter == target, , drop = FALSE]
            ci_error <- bootstrap_error
            # One bootstrap run serves both targets; split its time evenly in
            # the target-level table so summing rows recovers the actual cost.
            row$elapsed_sec <- bootstrap_elapsed / length(targets)
          } else {
            clock <- proc.time()[["elapsed"]]
            ci_error <- NA_character_
            ci <- tryCatch(
              suppressWarnings(suppressMessages(confint(
                fit, parm = target, level = 0.95, method = method,
                fallback = FALSE, npoints = npoints
              ))),
              error = function(e) {
                ci_error <<- conditionMessage(e)
                NULL
              }
            )
            row$elapsed_sec <- proc.time()[["elapsed"]] - clock
          }
          if (!is.null(ci) && nrow(ci) == 1L) {
            row$method_returned <- as.character(ci$method[[1L]])
            row$conf_status <- as.character(ci$conf.status[[1L]])
            row$conf_low <- as.numeric(ci$conf.low[[1L]])
            row$conf_high <- as.numeric(ci$conf.high[[1L]])
          }
          if (!is.na(ci_error)) row$error <- ci_error
        }
        rows[[row_i]] <- row
      }
    }
    completed <- c(completed, replicate_key)
    if (checkpoint_enabled) {
      checkpoint_rows <- do.call(rbind, rows[seq_len(row_i)])
      checkpoint <- list(
        replicate_results = checkpoint_rows,
        meta = list(
          runner_sha256 = runner_sha256, candidate_base_sha = git_head,
          coverage_helper_sha256 = coverage_helper_sha256,
          package_source_sha256 = package_source_sha256,
          candidate_worktree_dirty = git_dirty, group_counts = group_counts,
          loaded_package_path = loaded_package_path,
          loaded_dll_sha256 = loaded_dll_sha256, tmb_version = tmb_version,
          r_version = r_version, r_platform = r_platform, rng_kind = rng_kind,
          runtime_identity_sha256 = runtime_identity_sha256,
          nsim = nsim, nboot = nboot, npoints = npoints, truth = truth,
          shard_index = shard_index, shard_count = shard_count,
          updated = Sys.time()
        )
      )
      coverage_write_checkpoint(checkpoint, checkpoint_file)
    }
    cat(sprintf("mode=%s groups=%d replicate=%d/%d fitted=%s pdHess=%s elapsed=%.1f min\n",
                mode, ng, rep_i, nsim, fitted, pd_hess,
                as.numeric(difftime(Sys.time(), started, units = "mins"))))
    if (stop_after_one) {
      cat("CHECKPOINT_SMOKE_STOPPED_AFTER_ONE_REPLICATE\n")
      if (checkpoint_enabled) release_run_lock()
      quit(save = "no", status = 0L)
    }
}

replicate_results <- do.call(rbind, rows[seq_len(row_i)])
replicate_results$truth <- truth[replicate_results$target]
replicate_results$interval_available <- coverage_interval_status_available(
  replicate_results$conf_low, replicate_results$conf_high,
  replicate_results$conf_status
)
replicate_results$covered <- with(
  replicate_results,
  interval_available & conf_low <= truth & conf_high >= truth
)
replicate_results$width <- with(
  replicate_results,
  ifelse(interval_available, conf_high - conf_low, NA_real_)
)
replicate_results$error_estimate <- replicate_results$estimate -
  replicate_results$truth

key <- interaction(replicate_results$n_groups, replicate_results$target,
                   replicate_results$method_requested, drop = TRUE)
summary_results <- coverage_summarize_results(replicate_results)
elapsed_min <- as.numeric(difftime(Sys.time(), started, units = "mins"))
out <- list(
  replicate_results = replicate_results,
  summary = summary_results,
  meta = list(
    date = as.character(Sys.Date()), mode = mode,
    freqTLS_version = as.character(utils::packageVersion("freqTLS")),
    nsim = nsim, nboot = nboot, npoints = npoints, level = 0.95,
    group_counts = group_counts, truth = truth,
    temps = seq(30, 42, by = 2), times_minutes = c(30, 60, 120, 240, 480),
    duration_unit = "minutes", reference_time_minutes = 60L,
    bootstrap_refits = nboot,
    reps = 3L, n = 20L, z = 4, low = 0.02, up = 0.98, k = 5,
    elapsed_min = round(elapsed_min, 2),
    started_unix = as.numeric(started), completed_unix = as.numeric(Sys.time()),
    session = utils::sessionInfo(),
    candidate_base_sha = git_head, candidate_worktree_dirty = git_dirty,
    runner_sha256 = runner_sha256, package_source_sha256 = package_source_sha256,
    coverage_helper_sha256 = coverage_helper_sha256,
    loaded_package_path = loaded_package_path,
    loaded_dll_sha256 = loaded_dll_sha256, tmb_version = tmb_version,
    r_version = r_version, r_platform = r_platform, rng_kind = rng_kind,
    runtime_identity_sha256 = runtime_identity_sha256,
    checkpoint_file = checkpoint_file, resumed = resume,
    shard_index = shard_index, shard_count = shard_count,
    shard_dataset_count = nrow(run_grid)
  )
)
saveRDS(out, out_file)
cat(sprintf("\nwrote %s after %.2f minutes\n", out_file, elapsed_min))
print(summary_results, row.names = FALSE)
if (any(!replicate_results$interval_available)) {
  cat("\nUnavailable intervals and errors:\n")
  print(replicate_results[!replicate_results$interval_available,
    c("n_groups", "replicate", "target", "method_requested", "method_returned", "error")
  ], row.names = FALSE)
}
if (checkpoint_enabled) release_run_lock()
