# The bayesTLS-analogue survival-surface predictor. predict_survival_curves() returns
# the fitted survival probability over a temperature x duration grid with
# confidence bands, in bayesTLS's $summary shape (survival_lower/median/upper).
# Bands are pointwise quantiles of survival from the fitted prediction formulas
# evaluated at each bootstrap refit's parameters.

#' Predict the fitted survival surface with bootstrap confidence bands
#'
#' The frequentist analogue of `bayesTLS::predict_survival_curves()`. Evaluates the
#' fitted thermal-survival probability over a temperature-by-duration grid and adds
#' parametric-bootstrap confidence bands. For random-effects fits the curves are
#' population-level: random intercepts are integrated during bootstrap refits,
#' but no fitted group BLUP (best linear unbiased predictor; see [ranef()]) is
#' added to the reported curve.
#'
#' @param object A `freq_tls` fit from [fit_4pl()] (or a `profile_tls` fit).
#' @param temps Temperatures to predict at (default: the observed assay temps).
#' @param durations Exposure durations in minutes (default: 100 points
#'   log-spaced over the observed range). `fit_4pl()` standardizes duration to
#'   minutes, including data supplied in hours.
#' @param nboot Number of bootstrap refits requested for the bands (default 500).
#'   Each refit evaluates the same fitted formulas at the prediction grid.
#' @param probs Optional symmetric quantile probabilities. Supply either
#'   `probs` or `level`.
#' @param level Confidence level (default 0.95).
#' @param seed Optional RNG seed.
#' @param by Optional name for the grouping column.
#' @param cell Optional named list or one-row data frame of fitted predictor
#'   values beyond temperature and duration. For a single-factor grouped fit,
#'   omit the group to predict for every observed level.
#' @return A `freq_surv_curves` object: `$summary` (a tibble of
#'   `[<group>,] temp, duration, survival_lower, survival_median, survival_upper`)
#'   and `$meta`, which records the requested, converged, failed, and usable
#'   refit counts and the predictor values supplied in `cell`.
#'   The `survival_median` column holds the pointwise median across usable
#'   bootstrap predictions.
#' @seealso [fit_4pl()], [predict_survival_surface()], [tls()]
#' @examples
#' \donttest{
#' raw <- simulate_tls(family = "binomial", CTmax = 36, z = 4,
#'                     times = c(30, 60, 120, 240, 480), tref = 60, seed = 1)
#' dat <- standardize_data(
#'   raw, temp = "temp", duration = "duration",
#'   n_total = "total", n_surv = "survived", duration_unit = "minutes"
#' )
#' fit <- fit_4pl(dat, family = "binomial", t_ref = 60, quiet = TRUE)
#' curves <- predict_survival_curves(
#'   fit, temps = c(34, 36), durations = c(60, 240), nboot = 10, seed = 1
#' )
#' curves$summary
#' }
#' @export
predict_survival_curves <- function(object, temps = NULL, durations = NULL,
                                    nboot = 500L, level = 0.95, seed = NULL,
                                    by = NULL, cell = NULL, probs = NULL) {
  level <- tls_interval_probability(level, probs, missing(level))
  if (inherits(object, "freq_tls")) {
    fit <- object$fit; meta <- object$meta
  } else if (inherits(object, "profile_tls")) {
    fit <- object; meta <- list()
  } else {
    cli::cli_abort("{.arg object} must be a {.cls freq_tls} or {.cls profile_tls} fit.")
  }

  tls_validate_summary_by(by, fit, meta, object)
  ds <- fit$data_summary
  if (is.null(temps)) temps <- sort(unique(fit$diag_data$temp))
  if (is.null(durations))
    durations <- 10^seq(log10(ds$time_range[1L]), log10(ds$time_range[2L]),
                        length.out = 100L)
  if (!is.numeric(temps) || !is.numeric(durations) || !length(temps) ||
      !length(durations) || any(!is.finite(temps)) ||
      any(!is.finite(durations)) || any(durations <= 0)) {
    cli::cli_abort(c(
      "{.arg temps} and {.arg durations} must be numeric, non-empty, and finite.",
      i = "{.arg durations} must be strictly positive."
    ))
  }
  if (!is.numeric(level) || length(level) != 1L || !is.finite(level) ||
      level <= 0 || level >= 1) {
    cli::cli_abort("{.arg level} must be a single number in (0, 1).")
  }

  cell <- tls_validate_band_cell(cell, fit, coordinates = "duration")
  group_source <- tls_band_group_source(fit)
  group <- tls_band_group(fit, cell, group_source)
  grouped <- !is.null(group_source)
  by_name <- (by %||% meta$moderators %||% "group")[1L]
  if (grouped && by_name %in% c("temp", "duration", "survival_lower",
                               "survival_median", "survival_upper")) {
    cli::cli_abort("{.arg by} must differ from the prediction and band column names.")
  }
  axes <- list(temp = temps, duration = durations)
  if (grouped) {
    axes$group <- group %||% intersect(fit$group_levels, fit$diag_data$group)
  }
  grid <- expand.grid(axes, KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE)
  newdata <- tls_band_newdata(grid, cell, fit, group_source, grid$group)

  predict_grid <- function(draw_fit) {
    predict.profile_tls(draw_fit, newdata, re.form = "population")
  }
  # Resolve the requested design before starting any bootstrap refits.
  if (any(!is.finite(predict_grid(fit)))) {
    cli::cli_abort("The fitted survival surface contains non-finite predictions.")
  }
  boot <- tls_prediction_bootstrap(fit, nboot, seed, predict_grid)
  alpha <- (1 - level) / 2
  band <- tls_prediction_percentiles(boot, nrow(grid), c(alpha, 0.5, 1 - alpha))

  summary <- data.frame(
    temp = grid$temp, duration = grid$duration,
    survival_lower = band$quantiles[, 1L], survival_median = band$quantiles[, 2L],
    survival_upper = band$quantiles[, 3L]
  )
  if (grouped) {
    summary[[by_name]] <- grid$group
    summary <- summary[c(by_name, setdiff(names(summary), by_name))]
  }

  out <- list(
    summary = tibble::as_tibble(summary),
    meta = c(list(nboot = band$counts$n_usable, level = level,
                  by = if (grouped) by_name else NULL, tref = fit$tref,
                  duration_unit = meta$duration_unit %||% NULL,
                  cell = if (length(cell)) cell else NULL),
             band$counts)
  )
  class(out) <- c("freq_surv_curves", "list")
  out
}

#' @export
print.freq_surv_curves <- function(x, ...) {
  counts <- x$meta
  if (is.null(counts$nboot_requested) || counts$n_usable == counts$nboot_requested) {
    cat(sprintf("<freq_surv_curves> %d grid cells; %d bootstrap replicates\n",
                nrow(x$summary), counts$nboot))
  } else {
    cat(sprintf("<freq_surv_curves> %d grid cells; %d of %d bootstrap refits usable\n",
                nrow(x$summary), counts$n_usable, counts$nboot_requested))
  }
  print(utils::head(x$summary))
  invisible(x)
}

# A grouped column fit and a simple factor formula both retain one observed
# group label per assay row. General designs instead need source values in cell.
tls_band_group_source <- function(fit) {
  X <- fit$tmb_inputs$data
  both_grouped <- ncol(X$X_CT) > 1L && ncol(X$X_logz) > 1L
  if (is.null(fit$diag_data$group) ||
      (both_grouped && !tls_shared_midpoint_predictors(fit$fixed_terms))) return(NULL)
  role <- if (tls_is_constant_design(fit$tmb_inputs$data$X_CT)) "log_z" else "CTmax"
  vars <- all.vars(fit$fixed_terms[[role]] %||% ~ 1)
  if (length(vars) == 1L) vars else "group"
}

tls_validate_band_cell <- function(cell, fit, coordinates = character()) {
  coordinates <- c("temp", "temp_c", fit$prediction_meta$temp_variable, coordinates)
  reserved <- intersect(names(cell), coordinates)
  if (length(reserved)) {
    cli::cli_abort(c(
      "{.arg cell} cannot override the prediction coordinates {.val {reserved}}.",
      i = "Supply those values in the prediction grid or temperature trace."
    ))
  }
  tls_validate_derived_cell(cell, fit)
}

tls_band_group <- function(fit, cell, group_source, group = NULL) {
  if (!is.null(group) && (length(group) != 1L || is.na(group))) {
    cli::cli_abort("{.arg group} must be a single group level.")
  }
  if (is.null(group_source)) {
    if (!is.null(group)) {
      cli::cli_abort(c(
        "{.arg group} is only available for a single-factor grouped fit.",
        i = "Supply predictor values for a general design in {.arg cell}."
      ))
    }
    return(NULL)
  }
  candidates <- Filter(Negate(is.null), list(group, cell[["group"]], cell[[group_source]]))
  levels <- unique(fit$diag_data$group)
  for (value in candidates) {
    if (length(value) != 1L || is.na(value) || !as.character(value) %in% levels) {
      cli::cli_abort(c(
        "{.arg group} must be one observed fitted group level.",
        i = "Observed levels: {.val {levels}}."
      ))
    }
  }
  selected <- unique(vapply(candidates, as.character, character(1)))
  if (length(selected) > 1L) {
    cli::cli_abort("{.arg group} and {.arg cell} give different fitted group levels.")
  }
  if (length(selected)) selected else NULL
}

tls_band_newdata <- function(grid, cell, fit, group_source, group) {
  for (nm in names(cell)) grid[[nm]] <- cell[[nm]]
  if (!is.null(group)) {
    grid$group <- group
    grid[[group_source]] <- factor(group, levels = fit$group_levels)
  }
  grid
}

tls_prediction_bootstrap <- function(fit, nboot, seed, evaluate) {
  boot <- tls_bootstrap_replicates(fit, nboot = nboot, seed = seed)
  converged <- which(boot$converged)
  predictions <- lapply(converged, function(i) {
    draw_fit <- tls_fit_with_boot_draw(fit, boot$replicates[i, ])
    if (!is.null(draw_fit)) evaluate(draw_fit)
  })
  list(predictions = predictions,
       counts = list(nboot_requested = boot$nboot,
                     n_converged = length(converged),
                     n_failed = boot$nboot - length(converged)))
}

tls_prediction_percentiles <- function(boot, n_points, probs) {
  use <- vapply(boot$predictions, function(x) {
    length(x) == n_points && all(is.finite(x))
  }, logical(1))
  counts <- boot$counts
  counts$n_usable <- sum(use)
  counts$n_unusable <- counts$n_converged - counts$n_usable
  if (counts$n_usable < 2L) {
    cli::cli_abort(c(
      "Only {counts$n_usable} of {counts$nboot_requested} requested bootstrap refits yielded complete finite predictions.",
      i = "Increase {.arg nboot}, or check the stability of the fitted model."
    ))
  }
  mat <- matrix(unlist(boot$predictions[use], use.names = FALSE), nrow = n_points)
  quantiles <- t(apply(mat, 1L, stats::quantile, probs = probs, names = FALSE))
  list(quantiles = quantiles, counts = counts)
}
