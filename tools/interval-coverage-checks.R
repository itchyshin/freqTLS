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
