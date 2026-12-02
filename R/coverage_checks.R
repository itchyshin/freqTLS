coverage_interval_available <- function(lower, upper) {
  if (!is.numeric(lower) || !is.numeric(upper) || length(lower) != length(upper)) {
    stop("Interval limits must be numeric vectors of equal length.", call. = FALSE)
  }
  available <- is.finite(lower) & is.finite(upper)
  if (any(available & lower > upper)) {
    stop("An available interval has a lower limit greater than its upper limit.",
         call. = FALSE)
  }
  available
}

coverage_interval_status_valid <- function(x) {
  required <- c("conf_low", "conf_high", "interval_available",
                "method_requested", "method_returned", "conf_status")
  if (!all(required %in% names(x))) return(FALSE)
  available <- coverage_interval_available(x$conf_low, x$conf_high)
  if (!identical(as.logical(x$interval_available), available)) return(FALSE)
  method_requested <- as.character(x$method_requested)
  method_returned <- as.character(x$method_returned)
  status <- as.character(x$conf_status)
  if (any(available & (is.na(method_returned) | is.na(status) |
                       is.na(method_requested)))) return(FALSE)
  if (any(!is.na(method_returned) & method_returned != method_requested,
          na.rm = TRUE)) {
    return(FALSE)
  }
  if (any(available & !status %in% c("ok", "bootstrap"), na.rm = TRUE)) {
    return(FALSE)
  }
  if (any(!available & status %in% c("ok", "bootstrap"), na.rm = TRUE)) {
    return(FALSE)
  }
  TRUE
}

coverage_acquire_run_lock <- function(output_path) {
  lock_path <- paste0(output_path, ".lock")
  if (!dir.create(lock_path, showWarnings = FALSE, recursive = FALSE)) {
    stop(
      "A coverage run lock already exists at ", lock_path,
      ". Confirm no run is active, then remove a stale lock explicitly.",
      call. = FALSE
    )
  }
  owner <- c(
    paste0("pid=", Sys.getpid()),
    paste0("host=", Sys.info()[["nodename"]]),
    paste0("started=", format(Sys.time(), tz = "UTC", usetz = TRUE))
  )
  tryCatch(writeLines(owner, file.path(lock_path, "owner")), error = function(e) {
    unlink(lock_path, recursive = TRUE)
    stop("Could not record coverage lock owner: ", conditionMessage(e),
         call. = FALSE)
  })
  function() unlink(lock_path, recursive = TRUE)
}

coverage_canonical_output_path <- function(path) {
  if (!is.character(path) || length(path) != 1L || is.na(path) ||
      !nzchar(path) || basename(path) %in% c(".", "..")) {
    stop("Coverage output must be one non-empty file path.", call. = FALSE)
  }
  path <- path.expand(path)
  parent <- dirname(path)
  dir.create(parent, showWarnings = FALSE, recursive = TRUE)
  parent <- normalizePath(parent, winslash = "/", mustWork = TRUE)
  canonical <- file.path(parent, basename(path))
  if (dir.exists(canonical)) {
    stop("Coverage output path names a directory: ", canonical, call. = FALSE)
  }
  link_target <- Sys.readlink(canonical)
  if (length(link_target) && !is.na(link_target) && nzchar(link_target) &&
      !file.exists(canonical)) {
    stop("Coverage output cannot be a dangling symbolic link: ", canonical,
         call. = FALSE)
  }
  if (file.exists(canonical)) {
    canonical <- normalizePath(canonical, winslash = "/", mustWork = TRUE)
  }
  canonical
}

coverage_write_checkpoint <- function(checkpoint, checkpoint_path) {
  tmp_path <- tempfile(
    pattern = paste0(basename(checkpoint_path), ".tmp-"),
    tmpdir = dirname(checkpoint_path)
  )
  on.exit(unlink(tmp_path), add = TRUE)
  saveRDS(checkpoint, tmp_path)
  if (!file.rename(tmp_path, checkpoint_path)) {
    stop("Could not atomically replace checkpoint at ", checkpoint_path,
         call. = FALSE)
  }
  invisible(checkpoint_path)
}

coverage_checkpoint_metadata_matches <- function(checkpoint_meta, expected) {
  if (!is.list(checkpoint_meta) || !is.list(expected) ||
      is.null(names(expected)) || any(!nzchar(names(expected)))) {
    return(FALSE)
  }
  identical(checkpoint_meta[names(expected)], expected)
}

coverage_failure_counts <- function(replicates) {
  required <- c(
    "fit_converged", "pd_hess", "interval_available",
    "method_requested", "method_returned"
  )
  if (!is.data.frame(replicates) || !all(required %in% names(replicates))) {
    stop("Replicate rows lack fields required for failure counts.", call. = FALSE)
  }
  for (field in c("fit_converged", "pd_hess", "interval_available")) {
    if (!is.logical(replicates[[field]]) || anyNA(replicates[[field]])) {
      stop("Replicate field `", field, "` must contain non-missing logical values.",
           call. = FALSE)
    }
  }
  if (!is.character(replicates$method_requested) ||
      !is.character(replicates$method_returned)) {
    stop("Requested and returned methods must be character vectors.", call. = FALSE)
  }
  c(
    n_fit_failed = as.integer(sum(!replicates$fit_converged)),
    n_pd_hess_failed = as.integer(sum(replicates$fit_converged &
                                        !replicates$pd_hess)),
    n_interval_unavailable = as.integer(sum(!replicates$interval_available)),
    n_fallback = as.integer(sum(!is.na(replicates$method_returned) &
                                  replicates$method_returned !=
                                    replicates$method_requested))
  )
}

coverage_runtime_source_paths <- function(root = ".") {
  old <- getwd()
  on.exit(setwd(old), add = TRUE)
  setwd(root)
  c(
    "DESCRIPTION", "NAMESPACE",
    sort(list.files("R", pattern = "[.]R$", recursive = TRUE,
                    full.names = TRUE)),
    sort(list.files("src", pattern = "[.](cpp|h)$", recursive = TRUE,
                    full.names = TRUE))
  )
}

coverage_bootstrap_counts_valid <- function(replicates, nboot) {
  required <- c(
    "n_groups", "replicate", "method_requested", "fit_converged",
    "n_boot_requested", "n_boot_converged", "n_boot_failed",
    "bootstrap_error"
  )
  if (!is.data.frame(replicates) || !all(required %in% names(replicates))) {
    return(FALSE)
  }
  key <- interaction(replicates$n_groups, replicates$replicate, drop = TRUE)
  for (idx in split(seq_len(nrow(replicates)), key)) {
    rows <- replicates[idx, , drop = FALSE]
    if (length(unique(rows$fit_converged)) != 1L) return(FALSE)
    counts <- rows[c("n_boot_requested", "n_boot_converged", "n_boot_failed")]
    if (!isTRUE(rows$fit_converged[[1L]])) {
      if (any(!is.na(unlist(counts)))) return(FALSE)
      next
    }
    if (any(is.na(rows$n_boot_requested)) ||
        any(rows$n_boot_requested != nboot)) return(FALSE)
    count_matrix <- as.matrix(counts[c("n_boot_converged", "n_boot_failed")])
    if (all(is.na(count_matrix))) {
      failed <- any(rows$method_requested == "bootstrap" &
                      !is.na(rows$bootstrap_error) &
                      nzchar(rows$bootstrap_error))
      if (!failed) return(FALSE)
      next
    }
    if (anyNA(count_matrix) ||
        any(count_matrix[, 1L] < 0L | count_matrix[, 1L] > nboot) ||
        any(count_matrix[, 2L] < 0L | count_matrix[, 2L] > nboot) ||
        any(rowSums(count_matrix) != nboot) ||
        any(apply(count_matrix, 2L, function(x) length(unique(x)) != 1L))) {
      return(FALSE)
    }
  }
  TRUE
}
