tls_resolve_fixed_priors <- function(priors, design) {
  if (is.null(priors)) return(NULL)
  required <- c("parameter", "term", "mean", "sd")
  if (!is.data.frame(priors) || anyDuplicated(names(priors)) ||
      !all(required %in% names(priors))) {
    cli::cli_abort("{.arg priors} must be a data frame with parameter, term, mean and sd columns.")
  }
  priors <- as.data.frame(priors)[required]
  if (!is.character(priors$parameter) || !is.null(dim(priors$parameter)) ||
      anyNA(priors$parameter) ||
      any(!priors$parameter %in% c("CTmax", "log_z"))) {
    cli::cli_abort("Prior parameter must be CTmax or log_z.")
  }
  if (!is.character(priors$term) || !is.null(dim(priors$term)) ||
      anyNA(priors$term) ||
      any(!nzchar(priors$term))) {
    cli::cli_abort("Prior term must name an exact design-matrix coefficient.")
  }
  if (!is.numeric(priors$mean) || !is.null(dim(priors$mean)) ||
      any(!is.finite(priors$mean))) {
    cli::cli_abort("Prior mean must be finite and numeric.")
  }
  if (!is.numeric(priors$sd) || !is.null(dim(priors$sd)) ||
      any(!is.finite(priors$sd) | priors$sd <= 0)) {
    cli::cli_abort("Prior sd must be finite, numeric and positive.")
  }
  if (anyDuplicated(priors[c("parameter", "term")])) {
    cli::cli_abort("Duplicate prior target. Supply one prior per coefficient.")
  }
  if (!nrow(priors)) return(NULL)
  terms <- list(CTmax = colnames(design$X_CT), log_z = colnames(design$X_logz))
  priors$index <- vapply(seq_len(nrow(priors)), function(i) {
    index <- match(priors$term[i], terms[[priors$parameter[i]]])
    if (is.na(index)) {
      cli::cli_abort("Unknown prior term {.val {priors$term[i]}} for {.val {priors$parameter[i]}}.")
    }
    index - 1L
  }, integer(1))
  priors
}
