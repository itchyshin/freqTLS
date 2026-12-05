# Match a named covariance to the fitted grouping levels and store a lower
# Cholesky factor for the Gaussian density and parametric bootstrap.
tls_resolve_re_covariance <- function(term, data2) {
  covariance_name <- term$covariance_name
  if (is.null(covariance_name)) return(term)

  group <- term$group_var
  entries <- which(names(data2) == covariance_name)
  if (length(entries) != 1L) {
    cli::cli_abort(c(
      "{.arg data2} must contain exactly one entry named {.val {covariance_name}} for grouping {.val {group}}.",
      i = "Supply the named matrix through {.arg data2}, e.g. {.code data2 = list(A = A)} for {.code cov = A}."
    ))
  }
  A <- data2[[entries]]
  invalid_covariance <- function(reason) {
    cli::cli_abort(c(
      "Invalid covariance matrix {.val {covariance_name}} in {.arg data2} for grouping {.val {group}}.",
      x = reason
    ))
  }
  if (!is.matrix(A) || !is.numeric(A) || nrow(A) == 0L ||
      nrow(A) != ncol(A) || any(!is.finite(A))) {
    invalid_covariance("Supply a non-empty square numeric matrix with finite entries.")
  }

  rows <- rownames(A)
  columns <- colnames(A)
  valid_labels <- function(x) {
    !is.null(x) && !anyNA(x) && all(nzchar(x)) && !anyDuplicated(x)
  }
  if (!valid_labels(rows) || !valid_labels(columns) || !setequal(rows, columns)) {
    invalid_covariance("Row and column names must be non-empty, unique, and match as sets.")
  }

  levels <- term$group_levels
  missing_levels <- setdiff(levels, rows)
  if (length(missing_levels)) {
    invalid_covariance("Missing covariance names for observed levels {.val {missing_levels}}.")
  }
  # Observed levels are the leading block, in exactly the order used by b.
  # Verify positive definiteness on the full supplied matrix before subsetting.
  ordered <- c(levels, setdiff(rows, levels))
  A <- A[ordered, ordered, drop = FALSE]
  # Compare paired entries on their own scale so a large variance elsewhere
  # cannot hide asymmetry. Divide before subtracting to avoid overflow.
  diagonal_scale <- sqrt(abs(diag(A)))
  pair_scale <- pmax(abs(A), abs(t(A)), tcrossprod(diagonal_scale))
  pair_scale[pair_scale == 0] <- 1
  relative <- A / pair_scale
  if (max(abs(relative - t(relative))) > 1e-8) {
    invalid_covariance("The matrix must be symmetric within a relative tolerance of 1e-8.")
  }
  scale <- max(abs(A))
  if (scale == 0) {
    invalid_covariance("The matrix must be positive definite.")
  }
  scaled <- A / scale
  scaled <- (scaled + t(scaled)) / 2
  upper <- tryCatch(chol(scaled), error = function(e) NULL)
  if (is.null(upper)) {
    invalid_covariance("The matrix must be positive definite.")
  }

  observed <- seq_along(levels)
  block <- scaled[observed, observed, drop = FALSE]
  conditioning <- rcond(block / max(abs(block)))
  if (!is.finite(conditioning) || conditioning <= 1e-10) {
    invalid_covariance("The observed covariance block is ill-conditioned (rcond must exceed 1e-10).")
  }
  # Use the original numerical path for exact identity covariance. Otherwise
  # undo the validation scaling so sigma remains on the supplied matrix scale.
  if (!all(A[observed, observed, drop = FALSE] == diag(length(observed)))) {
    term$covariance_chol <- t(upper[observed, observed, drop = FALSE]) * sqrt(scale)
  }
  term
}
