#' Fit a four-parameter log-normal thermal-survival curve
#'
#' Fits the same response likelihoods, direct `CTmax`/`z` coordinates, and
#' shape designs as [fit_tls()], with the log-normal mean curve
#' `low + (up - low) * pnorm(-k * (log10(duration) - mid))`. Here `mid` remains
#' the halfway point between `low` and `up`. The interpretation of `k` is
#' curve-specific; its normalized midpoint slope magnitude is
#' `k / sqrt(2 * pi)`.
#'
#' @param x A standardized data frame from [standardize_data()], raw data, or
#'   a [tls_bf()] formula.
#' @param ... Named workflow arguments are forwarded to [fit_4pl()] for
#'   standardized data. Explicit column arguments, including positional ones,
#'   go to [fit_tls()]. Raw data and formulas also use [fit_tls()]. The curve is fixed to `"lognormal"`.
#' @param curve Do not supply. This fitter fixes the curve to `"lognormal"`.
#' @return A `freq_tls` workflow for standardized data, or a `profile_tls` fit
#'   for the [fit_tls()] interfaces.
#' @examples
#' d <- simulate_tls(family = "binomial", curve = "lognormal",
#'                   CTmax = 36, z = 4, seed = 1)
#' fit <- fit_lognormal(
#'   d, y = survived, n = total, time = duration, temp = temp,
#'   family = "binomial", tref = 60
#' )
#' fit$curve
#' @export
fit_lognormal <- function(x, ..., curve = NULL) {
  if (!is.null(curve)) {
    cli::cli_abort("{.arg curve} is fixed to {.val lognormal} in {.fn fit_lognormal}.")
  }
  if (missing(x)) return(fit_tls(..., curve = "lognormal"))
  dots <- match.call(expand.dots = FALSE)$...
  if (tls_curve_uses_workflow(x, dots)) {
    return(fit_4pl(x, ..., curve = "lognormal"))
  }
  fit_tls(x, ..., curve = "lognormal")
}

#' Fit a four-parameter Weibull thermal-survival curve
#'
#' Fits the same response likelihoods, direct `CTmax`/`z` coordinates, and
#' shape designs as [fit_tls()], with a midpoint-centred Weibull mean curve.
#' Type 1 is Gompertz-shaped on log time; type 2 is inverse-Weibull (Frechet).
#' Both use `mid` for the halfway point between `low` and `up`. The normalized
#' midpoint slope magnitude is `k * log(2) / 2`, so the interpretation of `k` is
#' curve-specific.
#'
#' @param x A standardized data frame from [standardize_data()], raw data, or
#'   a [tls_bf()] formula.
#' @param ... Named workflow arguments are forwarded to [fit_4pl()] for
#'   standardized data. Explicit column arguments, including positional ones,
#'   go to [fit_tls()]. Raw data and formulas also use [fit_tls()]. The curve is fixed by `type`.
#' @param type Integer `1` (default) for Weibull type 1 or `2` for Weibull type 2.
#' @param curve Do not supply. This fitter selects the curve from `type`.
#' @return A `freq_tls` workflow for standardized data, or a `profile_tls` fit
#'   for the [fit_tls()] interfaces.
#' @examples
#' d <- simulate_tls(family = "binomial", curve = "weibull2",
#'                   CTmax = 36, z = 4, seed = 1)
#' fit <- fit_weibull(
#'   d, type = 2, y = survived, n = total, time = duration, temp = temp,
#'   family = "binomial", tref = 60
#' )
#' fit$curve
#' @export
fit_weibull <- function(x, ..., type = 1, curve = NULL) {
  if (!is.null(curve)) {
    cli::cli_abort("{.arg curve} is fixed by {.arg type} in {.fn fit_weibull}.")
  }
  if (!is.numeric(type) || length(type) != 1L || is.na(type) ||
      !is.finite(type) || !type %in% c(1, 2)) {
    cli::cli_abort("{.arg type} must be 1 (Weibull type 1) or 2 (Weibull type 2).")
  }
  curve <- if (type == 1) "weibull1" else "weibull2"
  if (missing(x)) return(fit_tls(..., curve = curve))
  dots <- match.call(expand.dots = FALSE)$...
  if (tls_curve_uses_workflow(x, dots)) {
    return(fit_4pl(x, ..., curve = curve))
  }
  fit_tls(x, ..., curve = curve)
}

tls_curve_uses_workflow <- function(x, dots) {
  if (!is.data.frame(x) || is.null(attr(x, "tdt_meta"))) return(FALSE)
  args <- names(dots)
  if (length(dots) && (is.null(args) || any(!nzchar(args)))) return(FALSE)
  !any(args %in% c("y", "n", "time", "temp", "tref"))
}
