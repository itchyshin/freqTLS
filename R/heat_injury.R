tls_resolve_heat_injury_options <- function(target_surv, t_c, repair,
                                            irreversible, T_c,
                                            irreversible_mortality,
                                            repair_pars,
                                            irreversible_missing = TRUE) {
  if (!is.null(T_c) && !is.null(t_c)) {
    cli::cli_abort("Supply {.arg T_c} or {.arg t_c}; they cannot both be supplied.")
  }
  if (!is.null(T_c)) t_c <- T_c
  if (!is.null(irreversible_mortality)) {
    if (!is.logical(irreversible_mortality) || length(irreversible_mortality) != 1L ||
        is.na(irreversible_mortality)) {
      cli::cli_abort("{.arg irreversible_mortality} must be one non-missing logical value.")
    }
    if (!irreversible_missing &&
        !identical(irreversible, irreversible_mortality)) {
      cli::cli_abort("{.arg irreversible} and {.arg irreversible_mortality} disagree.")
    }
    irreversible <- irreversible_mortality
  }
  if (!is.logical(irreversible) || length(irreversible) != 1L ||
      is.na(irreversible)) {
    cli::cli_abort("{.arg irreversible} must be one non-missing logical value.")
  }
  if (!is.null(repair_pars)) {
    if (is.logical(repair) && length(repair) == 1L && !is.na(repair) &&
        identical(repair, FALSE)) {
      cli::cli_abort("{.arg repair_pars} cannot be supplied when {.arg repair} is FALSE.")
    }
    if (!is.null(repair) && !(is.logical(repair) && length(repair) == 1L &&
                              !is.na(repair) && identical(repair, TRUE))) {
      cli::cli_abort("Supply {.arg repair_pars} or {.arg repair}; they cannot both be supplied.")
    }
    repair <- tls_resolve_repair_parameters(repair_pars, hourly = TRUE)
  } else if (is.logical(repair)) {
    if (length(repair) != 1L || is.na(repair)) {
      cli::cli_abort("{.arg repair} must be one logical switch or a named parameter list.")
    }
    if (isTRUE(repair)) {
      cli::cli_abort("{.arg repair} is TRUE; supply the Bayesian parameter list with {.arg repair_pars}.")
    }
    repair <- NULL
  } else if (!is.null(repair)) {
    repair <- tls_resolve_repair_parameters(repair, hourly = FALSE)
  }
  if (is.character(target_surv)) {
    if (length(target_surv) != 1L || is.na(target_surv) ||
        !target_surv %in% c("relative", "absolute")) {
      cli::cli_abort("Character {.arg target_surv} must be {.val relative} or {.val absolute}.")
    }
    target_surv <- if (target_surv == "relative") NULL else 0.5
  }
  list(target_surv = target_surv, t_c = t_c, repair = repair,
       irreversible = irreversible)
}

#' Predict cumulative heat injury under a temperature trace
#'
#' `predict_heat_injury()` is the deterministic, maximum-likelihood **prediction**
#' analogue of `bayesTLS::predict_heat_injury()`: given a fitted thermal-load-
#' sensitivity curve and a temperature time-series (a "trace"), it accumulates
#' thermal damage as a fraction of the lethal dose and reads survival back off the
#' fitted survival curve. It does **not** fit an injury or repair model -- fitting injury /
#' repair parameters are supplied by the user in both packages;
#' `predict_heat_injury()` only predicts injury from the already-fitted survival
#' curve. For a random-effects fit it uses the population curve and does not add
#' a fitted group BLUP (best linear unbiased predictor; see [ranef()]).
#'
#' @details
#' ## Dose-accumulation model
#' One **lethal dose** is the thermal load that drives survival to a target set by
#' `target_surv`. With the default `target_surv = NULL` the target is the
#' project-default **relative** threshold -- the curve midpoint `(low + up) / 2`.
#' At temperature `T` the lethal time to the target is
#' `LT(T) = tref * 10^((CTmax - T) / z - q / k)`, where `q` is the negative
#' inverse curve coordinate for the requested normalized survival fraction.
#' Thus `q = 0` at the common midpoint, and the value matches [derive_lt()].
#' The instantaneous
#' damage rate is `1 / LT(T)` (lethal doses per time unit). Cumulative dose is
#' accumulated by forward Euler over the trace, using the actual per-step time
#' increments:
#' \deqn{D_j = \max\!\big(0,\; D_{j-1} + (\mathrm{dmg}(T_{j-1}) -
#'   \mathrm{rep}_{j-1})\,\Delta t_j\big),\quad D_1 = 0,}
#' where \eqn{\Delta t_j = t_j - t_{j-1}}. Survival is read back from the selected curve by
#' treating the accumulated dose as an equivalent `log10`-time:
#' `survival(D)` evaluates the selected mean curve at `k * log10(D) - q`, so
#' `D = 1` (one lethal dose) reaches exactly `target_surv` -- the relative midpoint
#' `(low + up) / 2` by default, or an **absolute** survival threshold when
#' `target_surv` is supplied.
#'
#' The trace `time` and the fit's duration / `tref` **must share a time unit**.
#' Supported fits use minutes, so `trace_unit = NULL` means that trace time is
#' already in minutes. Omitting `trace_unit` prints this assumption. Supply `trace_unit` to convert hours, seconds, or days to
#' minutes. With `irreversible = TRUE` (default)
#' survival is monotone non-increasing. A damage cutoff `t_c` (for example from
#' [derive_tcrit()]) sets the damage rate to zero at or below `t_c`.
#' By default, `low`, `up`, and `k` formulas are evaluated at the fitted
#' centering temperature. Set `shape = "varying"` to evaluate them at each trace
#' temperature. [heat_injury_envelope()] applies the same rule to each refit.
#'
#' This integrator is forward Euler (left-endpoint, per actual step), not the
#' single-`dt` scheme some implementations use; irregular traces are integrated
#' with their real increments.
#'
#' ## Repair (optional, not identified by the data)
#' If `repair` is supplied, a Sharpe-Schoolfield repair rate is subtracted each
#' step (scaled by the current survival fraction, so repair shrinks as the
#' population dies). The repair parameters are a **user-supplied scenario layer**:
#' they are not identified by the survival data the model was fitted to, so
#' `predict_heat_injury()` warns when they are used. `repair` is a named list with
#' `r_ref`, `t_a`, `t_al`, `t_ah`, `t_l`, `t_h`, `t_ref`, with the four reference
#' temperatures in **Kelvin**. The freqTLS `repair` list expresses `r_ref` per
#' fitted time unit. Compatibility `repair_pars` treats `r_ref` as doses per
#' hour and converts it to the fitted minute scale.
#'
#' @param object A `profile_tls` fit from [fit_tls()], or a `freq_tls` workflow
#'   from [fit_4pl()].
#' @param trace A data frame with numeric columns `time` (strictly increasing,
#'   at least two rows) and `temp` (degrees C).
#' @param group One observed group level for a single-factor grouped fit. Supply
#'   the group here or as a predictor value in `cell`.
#' @param cell Optional named list or one-row data frame of fitted predictor
#'   values beyond the trace temperature and group.
#' @param target_surv Optional absolute survival threshold defining one lethal
#'   dose: a single probability strictly between the fitted lower and upper
#'   asymptotes. `NULL` (default) uses the project-default relative threshold (the
#'   curve midpoint `(low + up) / 2`), matching [derive_ctmax()] and [derive_lt()].
#'   For a bootstrap envelope the target must also be attainable in every
#'   converged bootstrap refit; otherwise the function aborts rather than clipping
#'   an invalid refit's threshold.
#' @param t_c Optional damage-cutoff temperature (degrees C): at or below it the
#'   damage rate is zero. `NULL` (default) applies no cutoff.
#' @param repair Optional named list of Sharpe-Schoolfield repair parameters (see
#'   Details); `NULL` (default) or `FALSE` means no repair. `TRUE` requires
#'   `repair_pars`.
#' @param irreversible Logical; if `TRUE` (default) survival is monotone
#'   non-increasing (mortality does not reverse even if dose is repaired).
#' @param shape Evaluate the shape at the fitted centering temperature
#'   (constant, default) or at each trace temperature (varying).
#' @param T_c,trace_unit,irreversible_mortality,repair_pars Compatibility
#'   aliases for `t_c`, trace time units, `irreversible`, and `repair`. `T_c`
#'   and `t_c` cannot both be supplied. `trace_unit` accepts the same unit
#'   labels as [standardize_data()] and converts trace times to minutes when
#'   supplied. `NULL` (default) means the trace time is already in minutes. In
#'   `repair = TRUE, repair_pars = ...`, the Bayesian `r_ref` is converted from
#'   doses per hour to doses per minute.
#'   `irreversible_mortality` sets the same behavior as `irreversible`.
#'   `target_surv = "relative"` selects the default relative midpoint and
#'   `target_surv = "absolute"` selects 0.5. `repair_pars` accepts either
#'   freqTLS parameter names or the uppercase names used by bayesTLS.
#'
#' @return A data frame with columns `time_min`, `time` (an alias for `time_min`),
#'   `temp`, `dose` (cumulative, as a
#'   fraction of the lethal dose), `injury` (`dose * 100`, percent), and
#'   `survival`.
#'
#' @seealso [derive_lt()] for the lethal time, [derive_tcrit()] for a damage
#'   cutoff temperature.
#' @examples
#' d <- simulate_tls(family = "binomial", times = c(30, 60, 120, 240, 480),
#'                   CTmax = 36, z = 4, tref = 60, seed = 1)
#' fit <- fit_tls(d, y = survived, n = total, time = duration, temp = temp,
#'                family = "binomial", tref = 60)
#' trace <- data.frame(time = seq(0, 2, by = 0.05),
#'                     temp = 34 + 6 * sin(seq(0, 2, by = 0.05)))
#' head(predict_heat_injury(fit, trace, trace_unit = "hours"))
#' @export
predict_heat_injury <- function(object, trace, group = NULL, target_surv = NULL,
                                t_c = NULL, repair = NULL, irreversible = TRUE,
                                T_c = NULL, trace_unit = NULL,
                                irreversible_mortality = NULL,
                                repair_pars = NULL,
                                shape = c("constant", "varying"), cell = NULL) {
  shape <- match.arg(shape)
  irreversible_missing <- missing(irreversible)
  options <- tls_resolve_heat_injury_options(
    target_surv, t_c, repair, irreversible, T_c,
    irreversible_mortality, repair_pars, irreversible_missing
  )
  target_surv <- options$target_surv
  t_c <- options$t_c
  repair <- options$repair
  irreversible <- options$irreversible
  if (inherits(object, "freq_tls")) object <- object$fit
  if (!inherits(object, "profile_tls")) {
    cli::cli_abort("{.arg object} must be a {.cls profile_tls} fit from {.fn fit_tls} (or a {.cls freq_tls} workflow from {.fn fit_4pl}).")
  }
  if (!is.data.frame(trace)) {
    cli::cli_abort("{.arg trace} must be a data frame with columns {.code time} and {.code temp}.")
  }
  missing_cols <- setdiff(c("time", "temp"), names(trace))
  if (length(missing_cols) > 0L) {
    cli::cli_abort("{.arg trace} is missing required column{?s}: {.code {missing_cols}}.")
  }
  time <- trace$time
  temp <- trace$temp
  if (!is.numeric(time) || !is.numeric(temp)) {
    cli::cli_abort("{.code trace$time} and {.code trace$temp} must be numeric.")
  }
  if (missing(trace_unit)) {
    cli::cli_inform("Assuming trace time is in minutes. Set {.arg trace_unit} explicitly if your trace uses another unit.")
  }
  if (!is.null(trace_unit)) time <- time * tls_minutes_multiplier(trace_unit)
  if (anyNA(time) || anyNA(temp)) {
    cli::cli_abort("{.arg trace} must not contain missing values.")
  }
  if (any(!is.finite(time)) || any(!is.finite(temp))) {
    cli::cli_abort("{.arg trace} must contain finite times and temperatures.")
  }
  n <- nrow(trace)
  if (n < 2L) {
    cli::cli_abort("{.arg trace} needs at least two rows to integrate a trajectory.")
  }
  if (any(diff(time) <= 0)) {
    cli::cli_abort("{.code trace$time} must be strictly increasing.")
  }

  cell <- tls_validate_band_cell(cell, object)
  group_source <- tls_band_group_source(object)
  group <- tls_band_group(object, cell, group_source, group)
  nd <- tls_band_newdata(data.frame(temp = temp), cell, object, group_source, group)
  pars <- tls_heat_injury_pars(object, nd, shape)

  if (!is.null(target_surv)) {
    if (!is.numeric(target_surv) || length(target_surv) != 1L) {
      cli::cli_abort("{.arg target_surv} must be a single survival probability or {.code NULL}.")
    }
    if (!is.finite(target_surv) || !tls_heat_target_available(target_surv, pars)) {
      cli::cli_abort(c(
        "{.arg target_surv} must lie strictly between the fitted asymptotes.",
        i = "Lower asymptote {.val {round(range(pars$low), 4)}}, upper asymptote {.val {round(range(pars$up), 4)}}; got {.val {target_surv}}."
      ))
    }
  }

  # Validate the optional damage cutoff (applied inside the integrator).
  if (!is.null(t_c) && (!is.numeric(t_c) || length(t_c) != 1L)) {
    cli::cli_abort("{.arg t_c} must be a single temperature or {.code NULL}.")
  }

  rep_rate <- rep(0, n)
  if (!is.null(repair)) {
    cli::cli_warn(c(
      "Repair parameters are a user-supplied scenario layer and are {.strong not identified} by the survival data this model was fitted to.",
      i = "Treat the repaired trajectory as a what-if, not an estimate."
    ))
    rep_rate <- tls_repair_rate_schoolfield(temp, repair)
  }

  traj <- tls_heat_injury_trajectory(object, pars, time, temp, target_surv,
                                     t_c, rep_rate, irreversible)

  data.frame(
    time_min = time, time = time, temp = temp, dose = traj$dose,
    injury = traj$dose * 100, survival = traj$survival
  )
}

tls_heat_injury_pars <- function(fit, newdata, shape) {
  if (identical(shape, "varying")) return(tls_predict_pars(fit, newdata))

  # Keep the rowwise CTmax and z, with each shape parameter frozen at the
  # fitted centering temperature for this predictor cell.
  midpoint <- tls_predict_pars(fit, newdata, include_shapes = FALSE)
  at_center <- newdata[1L, , drop = FALSE]
  at_center$temp <- fit$prediction_meta$temp_center %||% mean(fit$diag_data$temp)
  shapes <- tls_predict_pars(fit, at_center)
  c(midpoint, shapes[c("low", "up", "k")])
}

tls_heat_target_available <- function(target_surv, pars) {
  isTRUE(all(target_surv > pars$low & target_surv < pars$up))
}

tls_heat_injury_trajectory <- function(fit, pars, time, temp, target_surv,
                                       t_c, rep_rate, irreversible) {
  curve <- fit$curve %||% "loglogistic"
  # At the relative midpoint q is zero. An absolute threshold shifts the
  # lethal time and the survival map so that one dose reaches the target.
  q <- if (is.null(target_surv)) {
    0
  } else {
    -tls_curve_eta_between(target_surv, pars$low, pars$up, curve)
  }
  tls_injury_traj(pars$low, pars$up, pars$k, pars$CTmax, pars$z, fit$tref,
                  time, temp, q, t_c, rep_rate, irreversible, curve = curve)
}

tls_resolve_repair_parameters <- function(repair, hourly = FALSE) {
  if (!is.list(repair) || is.null(names(repair)) || anyNA(names(repair)) ||
      any(!nzchar(names(repair)))) {
    cli::cli_abort("{.arg repair} must be a named list of Sharpe-Schoolfield parameters.")
  }
  aliases <- c(TA = "t_a", TAL = "t_al", TAH = "t_ah", TL = "t_l",
               TH = "t_h", TREF = "t_ref")
  if (!isTRUE(hourly) && any(names(repair) %in% names(aliases))) {
    cli::cli_abort("Uppercase Bayesian repair names belong in {.arg repair_pars}; use lowercase names in {.arg repair}.")
  }
  if (any(names(repair) %in% names(aliases)) &&
      any(names(repair) %in% unname(aliases))) {
    cli::cli_abort("{.arg repair} cannot mix uppercase Bayesian and lowercase freqTLS parameter names.")
  }
  hit <- intersect(names(repair), names(aliases))
  mapped <- unname(aliases[hit])
  if (any(mapped %in% names(repair))) {
    cli::cli_abort("{.arg repair} contains duplicate Bayesian and freqTLS parameter names.")
  }
  names(repair)[match(hit, names(repair))] <- mapped
  if (isTRUE(hourly)) {
    kelvin <- unlist(repair[c("t_l", "t_h", "t_ref")], use.names = TRUE)
    suspicious <- names(kelvin)[!is.finite(kelvin) | kelvin < 150]
    if (length(suspicious)) {
      cli::cli_abort(c(
        "Bayesian repair temperatures must be supplied in Kelvin; {.val {suspicious}} is below 150.",
        i = "Add 273.15 to a Celsius value before passing {.arg repair_pars}."
      ))
    }
  }
  if (isTRUE(hourly) && "r_ref" %in% names(repair)) {
    repair$r_ref <- repair$r_ref / 60
  }
  repair
}

#' Integrate one heat-injury survival trajectory
#'
#' The forward-Euler dose-accumulation core shared by [predict_heat_injury()] (at
#' the fitted parameters) and [heat_injury_envelope()] (at each bootstrap draw).
#' Curve parameters may vary by trace temperature; `q` is the target-survival
#' offset (`0` for the relative midpoint), `rep_rate` the per-step
#' repair rate (zeros for none), and `t_c` an optional damage cutoff (degrees C).
#'
#' @return A list with `dose` (cumulative, lethal-dose fraction) and `survival`.
#' @keywords internal
#' @noRd
tls_injury_traj <- function(low, up, k, CTmax, z, tref, time, temp, q,
                            t_c = NULL, rep_rate = NULL, irreversible = TRUE,
                            curve = "loglogistic") {
  n <- length(time)
  low <- rep(low, length.out = n)
  up <- rep(up, length.out = n)
  k <- rep(k, length.out = n)
  q <- rep(q, length.out = n)
  CTmax <- rep(CTmax, length.out = n)
  z <- rep(z, length.out = n)
  curve <- tls_validate_curve(curve)
  if (is.null(rep_rate)) rep_rate <- rep(0, n)
  # Lethal time to the survival target at each trace temperature (q = 0 is the
  # relative midpoint), and the damage rate.
  lt <- 10^(log10(tref) - (temp - CTmax) / z - q / k)
  dmg <- 1 / lt
  if (!is.null(t_c)) dmg[temp <= t_c] <- 0

  survival_from_dose <- function(dose, i) {
    tls_curve_mean(k[i] * log10(max(dose, 1e-12)) - q[i],
                   low[i], up[i], curve)
  }

  dose <- numeric(n)
  surv <- numeric(n)
  dose[1L] <- 0
  surv[1L] <- survival_from_dose(0, 1L)
  for (j in seq.int(2L, n)) {
    dt <- time[j] - time[j - 1L]
    # Repair shrinks as the population dies (scaled by the current survival).
    rep_j <- rep_rate[j - 1L] * surv[j - 1L] / up[j - 1L]
    net <- dmg[j - 1L] - rep_j
    dose[j] <- max(0, dose[j - 1L] + net * dt)
    s <- survival_from_dose(dose[j], j)
    surv[j] <- if (isTRUE(irreversible)) min(surv[j - 1L], s) else s
  }

  list(dose = dose, survival = surv)
}

#' Sharpe-Schoolfield repair rate
#'
#' Optional enzyme-kinetic repair rate for [predict_heat_injury()]. All reference
#' temperatures are in Kelvin; the input temperature is in degrees C. Non-finite
#' or negative rates are coerced to zero.
#'
#' @param temp_c Temperature(s) in degrees C.
#' @param pars Named list with `r_ref`, `t_a`, `t_al`, `t_ah`, `t_l`, `t_h`,
#'   `t_ref`.
#' @return A numeric vector of repair rates.
#' @keywords internal
#' @noRd
tls_repair_rate_schoolfield <- function(temp_c, pars) {
  need <- c("r_ref", "t_a", "t_al", "t_ah", "t_l", "t_h", "t_ref")
  missing_pars <- setdiff(need, names(pars))
  if (length(missing_pars) > 0L) {
    cli::cli_abort(c(
      "{.arg repair} is missing parameter{?s}: {.code {missing_pars}}.",
      i = "Supply a named list with {.code {need}} (reference temperatures in Kelvin)."
    ))
  }
  tk <- temp_c + 273.15
  num <- pars$r_ref * exp(pars$t_a * (1 / pars$t_ref - 1 / tk))
  den <- 1 +
    exp(pars$t_al * (1 / tk - 1 / pars$t_l)) +
    exp(pars$t_ah * (1 / pars$t_h - 1 / tk))
  r <- num / den
  r[!is.finite(r) | r < 0] <- 0
  r
}

#' Parametric-bootstrap confidence envelope for a heat-injury trajectory
#'
#' `heat_injury_envelope()` is the uncertainty counterpart of
#' [predict_heat_injury()]: it redraws the fitted curve parameters by parametric
#' bootstrap (the same machinery [confint()] uses), re-integrates the survival
#' trajectory under the temperature `trace` for each draw with the documented
#' dose-accumulation map, and returns a pointwise confidence band around the
#' point-estimate survival curve. The band is **prior-free** -- it carries no
#' prior and makes no probability statement about the parameters; it is the
#' likelihood-path analogue of the `bayesTLS` posterior survival band, **not** a
#' credible band.
#'
#' @inheritParams predict_heat_injury
#' @param nboot Number of bootstrap replicates (default `1000`).
#' @param probs Optional symmetric quantile probabilities. Supply either
#'   `probs` or `conf.level`.
#' @param conf.level Width of the pointwise confidence band (default `0.95`).
#' @param seed Optional integer seed; when supplied the bootstrap is reproducible
#'   without disturbing the caller's random stream.
#'
#' @return A [tibble][tibble::tibble] with `time_min`, `time` (an alias for
#'   `time_min`), `temp`, `survival` (the point-estimate trajectory from
#'   [predict_heat_injury()]), and `conf.low` / `conf.high` (the pointwise
#'   parametric-bootstrap confidence band). The `bootstrap` attribute records the
#'   requested, converged, failed, and usable refit counts.
#'
#' @seealso [predict_heat_injury()] for the point trajectory, [plot_heat_injury()]
#'   to draw the band.
#' @examples
#' d <- simulate_tls(family = "binomial", times = c(30, 60, 120, 240, 480),
#'                   CTmax = 36, z = 4, tref = 60, seed = 1)
#' fit <- fit_tls(d, y = survived, n = total, time = duration, temp = temp,
#'                family = "binomial", tref = 60)
#' trace <- data.frame(time = seq(0, 120, by = 6),
#'                     temp = 34 + 6 * sin(seq(0, 2, by = 0.1)))
#' heat_injury_envelope(fit, trace, nboot = 50, seed = 1)
#' @export
heat_injury_envelope <- function(object, trace, group = NULL, target_surv = NULL,
                                 t_c = NULL, repair = NULL, irreversible = TRUE,
                                 nboot = 1000L, conf.level = 0.95, seed = NULL,
                                 T_c = NULL, trace_unit = NULL,
                                 irreversible_mortality = NULL,
                                 repair_pars = NULL,
                                 shape = c("constant", "varying"), cell = NULL, probs = NULL) {
  conf.level <- tls_interval_probability(conf.level, probs, missing(conf.level))
  shape <- match.arg(shape)
  irreversible_missing <- missing(irreversible)
  if (inherits(object, "freq_tls")) object <- object$fit
  if (!inherits(object, "profile_tls")) {
    cli::cli_abort(c(
      "{.arg object} must be a {.cls freq_tls} workflow or {.cls profile_tls} fit.",
      i = "Pass a fitted model and its temperature trace to compute a freqTLS envelope."
    ))
  }
  if (missing(trace)) cli::cli_abort("Supply the temperature {.arg trace} for the fitted model.")
  if (!is.numeric(conf.level) || length(conf.level) != 1L ||
      !is.finite(conf.level) || conf.level <= 0 || conf.level >= 1) {
    cli::cli_abort("{.arg conf.level} must be a single number in (0, 1).")
  }
  # The point trajectory also validates object / trace / group / target_surv and
  # emits the single repair warning (suppressed below for the per-draw refits).
  options <- tls_resolve_heat_injury_options(
    target_surv, t_c, repair, irreversible, T_c,
    irreversible_mortality, repair_pars, irreversible_missing
  )
  target_surv <- options$target_surv
  t_c <- options$t_c
  repair <- options$repair
  irreversible <- options$irreversible
  if (missing(trace_unit)) {
    cli::cli_inform("Assuming trace time is in minutes. Set {.arg trace_unit} explicitly if your trace uses another unit.")
  }
  point <- predict_heat_injury(
    object, trace, group = group, target_surv = target_surv, t_c = t_c,
    repair = repair, irreversible = irreversible, trace_unit = trace_unit,
    shape = shape, cell = cell
  )
  time <- point$time_min
  temp <- point$temp
  cell <- tls_validate_band_cell(cell, object)
  group_source <- tls_band_group_source(object)
  group <- tls_band_group(object, cell, group_source, group)
  nd <- tls_band_newdata(data.frame(temp = temp), cell, object, group_source, group)

  # The repair rate depends only on temperature + the user scenario (not the
  # curve parameters), so it is the same for every bootstrap draw.
  rep_rate <- rep(0, length(time))
  if (!is.null(repair)) {
    rep_rate <- suppressWarnings(tls_repair_rate_schoolfield(temp, repair))
  }

  boot <- tls_prediction_bootstrap(object, nboot, seed, function(draw_fit) {
    pars <- tls_heat_injury_pars(draw_fit, nd, shape)
    if (any(!is.finite(unlist(pars)))) return(NULL)
    if (!is.null(target_surv) && !tls_heat_target_available(target_surv, pars)) {
      return(list(attainable = FALSE))
    }
    traj <- tls_heat_injury_trajectory(draw_fit, pars, time, temp, target_surv,
                                       t_c, rep_rate, irreversible)
    list(survival = traj$survival)
  })
  n_unattainable <- sum(vapply(boot$predictions, function(draw) {
    identical(draw$attainable, FALSE)
  }, logical(1)))
  if (n_unattainable > 0L) {
    cli::cli_abort(c(
      "The absolute {.arg target_surv} {.val {target_surv}} is not attainable in {n_unattainable} of {boot$counts$n_converged} converged bootstrap refits.",
      i = "Choose a target farther from the fitted asymptotes, or use the relative midpoint threshold."
    ))
  }
  boot$predictions <- lapply(boot$predictions, function(draw) draw$survival)
  alpha <- (1 - conf.level) / 2
  band <- tls_prediction_percentiles(boot, length(time), c(alpha, 1 - alpha))
  out <- tibble::tibble(
    time_min = time, time = time, temp = temp, survival = point$survival,
    conf.low = band$quantiles[, 1L], conf.high = band$quantiles[, 2L]
  )
  attr(out, "bootstrap") <- band$counts
  attr(out, "conf.level") <- conf.level
  out
}

#' Plot a heat-injury survival trajectory with a bootstrap confidence band
#'
#' `plot_heat_injury()` draws the point-estimate survival trajectory from
#' [predict_heat_injury()] inside the pointwise parametric-bootstrap confidence
#' band from [heat_injury_envelope()]. A freqTLS prediction alone gives one
#' survival panel. Use `bayesTLS::plot_heat_injury()` for that package's
#' survival and cumulative-injury panels.
#'
#' @param object A fitted workflow with a temperature trace, or the result of
#'   [predict_heat_injury()] or [heat_injury_envelope()].
#' @inheritParams heat_injury_envelope
#' @param time_div Optional positive divisor applied to returned time on the
#'   x-axis. For a `fit_4pl()` fit, use `60` to show hours or `1440` to show days.
#'   Default `1`.
#' @param xlab,ylab Axis labels. `xlab = NULL` (default) labels the known
#'   scale in minutes, hours, or days according to `time_div`.
#'
#' @return A `ggplot` object.
#' @seealso [heat_injury_envelope()] for the band data, [predict_heat_injury()]
#'   for the point trajectory.
#' @examples
#' raw <- simulate_tls(family = "binomial", times = c(30, 60, 120, 240, 480),
#'                     CTmax = 36, z = 4, tref = 60, seed = 1)
#' dat <- standardize_data(raw, temp = "temp", duration = "duration",
#'   n_total = "total", n_surv = "survived", duration_unit = "minutes")
#' fit <- fit_4pl(dat, family = "binomial", t_ref = 60,
#'   method = "wald", quiet = TRUE)
#' trace <- data.frame(time = seq(0, 120, by = 5),
#'                     temp = 34 + 6 * sin(seq(0, 2 * pi, length.out = 25)))
#' plot_heat_injury(fit, trace, nboot = 50, seed = 1)
#' @export
plot_heat_injury <- function(object, trace, group = NULL, target_surv = NULL,
                             t_c = NULL, repair = NULL, irreversible = TRUE,
                             nboot = 1000L, conf.level = 0.95, seed = NULL,
                             time_div = 1, xlab = NULL, ylab = "Survival",
                             T_c = NULL, trace_unit = NULL,
                             irreversible_mortality = NULL,
                             repair_pars = NULL,
                             shape = c("constant", "varying"), cell = NULL, probs = NULL) {
  conf.level <- tls_interval_probability(conf.level, probs, missing(conf.level))
  shape <- match.arg(shape)
  irreversible_missing <- missing(irreversible)
  if (!requireNamespace("ggplot2", quietly = TRUE)) {
    cli::cli_abort("{.pkg ggplot2} is required for {.fn plot_heat_injury}.")
  }
  if (!is.numeric(time_div) || length(time_div) != 1L || time_div <= 0) {
    cli::cli_abort("{.arg time_div} must be a single positive number.")
  }
  if (is.null(xlab)) {
    displayed_unit <- if (time_div == 1) {
      "minutes"
    } else if (time_div == 60) {
      "hours"
    } else if (time_div == 1440) {
      "days"
    } else {
      sprintf("minutes / %s", format(time_div))
    }
    xlab <- sprintf("Time (%s)", displayed_unit)
  }
  if (is.data.frame(object) && missing(trace)) {
    if (!all(c("time_min", "survival") %in% names(object))) {
      cli::cli_abort("Pass a fitted model with a trace, or output from {.fn predict_heat_injury} or {.fn heat_injury_envelope}.")
    }
    env <- object
  } else if (!inherits(object, c("freq_tls", "profile_tls"))) {
    cli::cli_abort(c(
      "Supply a fitted freqTLS model with a trace or a freqTLS heat-injury prediction.",
      i = "Plot bayesTLS heat-injury predictions with {.fn bayesTLS::plot_heat_injury}."
    ))
  } else {
    options <- tls_resolve_heat_injury_options(
      target_surv, t_c, repair, irreversible, T_c,
      irreversible_mortality, repair_pars, irreversible_missing
    )
    if (missing(trace_unit)) {
      cli::cli_inform("Assuming trace time is in minutes. Set {.arg trace_unit} explicitly if your trace uses another unit.")
    }
    env <- heat_injury_envelope(
      object, trace, group = group, target_surv = options$target_surv,
      t_c = options$t_c, repair = options$repair,
      irreversible = options$irreversible, nboot = nboot,
      conf.level = conf.level, seed = seed, trace_unit = trace_unit,
      shape = shape, cell = cell
    )
  }
  counts <- attr(env, "bootstrap")
  conf.level <- attr(env, "conf.level") %||% conf.level
  env$x <- env$time_min / time_div
  pct <- round(100 * conf.level)
  plot <- ggplot2::ggplot(env, ggplot2::aes(x = .data$x))
  if (all(c("conf.low", "conf.high") %in% names(env))) {
    plot <- plot + ggplot2::geom_ribbon(
      ggplot2::aes(ymin = .data$conf.low, ymax = .data$conf.high),
      fill = "#1B7837", alpha = 0.18
    )
  }
  plot +
    ggplot2::geom_line(ggplot2::aes(y = .data$survival), colour = "#1B7837",
                       linewidth = 0.6) +
    ggplot2::ylim(0, 1) +
    ggplot2::labs(
      x = xlab, y = ylab,
      caption = if (!is.null(counts)) paste(strwrap(paste0(
        "Shaded: ", pct,
        "% pointwise parametric-bootstrap confidence band ",
        "(B = ", counts$nboot_requested, " requested refits, ",
        counts$n_usable, " usable)."
      ), width = 96L), collapse = "\n")
    ) +
    ggplot2::theme_bw(base_size = 11) +
    ggplot2::theme(
      plot.caption = ggplot2::element_text(hjust = 0),
      plot.margin = ggplot2::margin(5.5, 12, 16, 12)
    )
}
