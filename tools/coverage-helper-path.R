coverage_helper_relative_path <- function(source_root) {
  candidates <- c("R/coverage_checks.R", "tools/interval-coverage-checks.R")
  found <- candidates[file.exists(file.path(source_root, candidates))]
  if (length(found) != 1L) {
    stop("Candidate source must contain exactly one recognized coverage-check helper.",
         call. = FALSE)
  }
  found[[1L]]
}
