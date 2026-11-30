# The bayesTLS-analogue comprehensive extractor. extract_tdt() returns the nested
# $z / $CTmax / $T_crit structure (draws + summary) bayesTLS produces, but the
# per-"draw" rows are parametric-bootstrap replicates (the frequentist analogue
# of posterior draws) rather than MCMC draws. Point estimates (`*_median`) are the
# MLE; intervals are bootstrap percentiles. z is threshold-invariant under the
# constant-shape model; CTmax shifts with the survival threshold; T_crit is the
# damage-rate-floor critical temperature derived per replicate.

#' Extract z, CTmax and (optionally) T_crit with bootstrap confidence intervals
#'
#' The frequentist analogue of `bayesTLS::extract_tdt()`. Runs a parametric bootstrap
#' (via the freqTLS engine), derives the thermal-death-time quantities on each
#' replicate, and returns the same nested `$z` / `$CTmax` / `$T_crit` structure
#' (each a list of `draws` + `summary`). Each row of a per-replicate table is a
#' derived estimate from one parametric-bootstrap refit: it is a resampled
#' frequentist estimate, not a posterior draw. `*_median` is the
#' maximum-likelihood point estimate and `*_lower` / `*_upper` are bootstrap
#' percentiles.
#'
#' @param object A `freq_tls` fit from [fit_4pl()] (or a `profile_tls` fit).
#' @param target_surv `"relative"` (curve midpoint, default), `"absolute"`
#'   (50% survival), or a numeric survival level in `(0, 1)` for an LTx CTmax.
#'   An absolute target must lie strictly between the fitted asymptotes for every
#'   reported group; otherwise no finite crossing exists.
#' @param lethal If `TRUE`, also derive `T_crit` (the damage-rate-floor critical
#'   temperature, `CTmax + z * log10(rate / 100)`, `rate` log-uniform over
#'   `TC_rate_range`), using the lethal temperature at one hour.
#' @param TC_rate_range Damage-rate floor range (percent of lethal dose per hour)
#'   for `T_crit`. Default `c(0.1, 1)`.
#' @param nboot Number of bootstrap replicates (default 1000; smaller is faster).
#' @param level Confidence level (default 0.95).
#' @param seed Optional RNG seed for reproducible replicates / rate draws.
#' @param by Optional name or names of source-data grouping columns; defaults to
#'   the fit moderator. Crossed cell-means fits can report multiple columns.
#' @return A list with `$z`, `$CTmax`, (`$T_crit` when `lethal`), and `$meta`.
#'   Each quantity is `list(draws = <tibble>, summary = <tibble>)`. Column names
#'   follow bayesTLS: `z_median/z_lower/z_upper` for z; `temp_median/temp_lower/
#'   temp_upper` for CTmax and T_crit; per-draw value columns are `z` / `temp`.
#'   `$meta$tref` records the reference time; `$meta$duration_unit` is retained
#'   when the input is a [fit_4pl()] workflow.
#' @seealso [fit_4pl()], [tls()], [get_z_summary()], [get_ctmax_summary()]
#' @examples
#' \donttest{
#' raw <- simulate_tls(family = "binomial", CTmax = 36, z = 4, seed = 1)
#' dat <- standardize_data(
#'   raw, temp = "temp", duration = "duration",
#'   n_total = "total", n_surv = "survived", duration_unit = "minutes"
#' )
#' fit <- fit_4pl(dat, family = "binomial", t_ref = 60, quiet = TRUE)
#' tdt <- extract_tdt(fit, nboot = 10, seed = 1)
#' tdt$CTmax$summary
#' }
#' @export
extract_tdt <- function(object, target_surv = "relative", lethal = FALSE,
                        TC_rate_range = c(0.1, 1), nboot = 1000L,
                        level = 0.95, seed = NULL, by = NULL) {
  if (inherits(object, "freq_tls")) {
    fit <- object$fit; meta <- object$meta
  } else if (inherits(object, "profile_tls")) {
    fit <- object; meta <- list()
  } else {
    cli::cli_abort("{.arg object} must be a {.cls freq_tls} or {.cls profile_tls} fit.")
  }

  if (is.character(target_surv)) {
    target_surv <- match.arg(target_surv, c("relative", "absolute"))
    mode <- target_surv
    p <- if (identical(mode, "absolute")) 0.5 else NA_real_
  } else if (is.numeric(target_surv) && length(target_surv) == 1L &&
             is.finite(target_surv) && target_surv > 0 && target_surv < 1) {
    mode <- "absolute"; p <- as.numeric(target_surv)
  } else {
    cli::cli_abort('{.arg target_surv} must be "relative", "absolute", or a number in (0, 1).')
  }

  est <- fit$estimates
  by_names <- by %||% meta$moderators %||% "group"
  source_data <- if (inherits(object, "freq_tls")) object$data else NULL
  if (!is.character(by_names) || !length(by_names) || anyNA(by_names) ||
      any(!nzchar(by_names)) || anyDuplicated(by_names)) {
    cli::cli_abort("{.arg by} must name one or more distinct source-data columns.")
  }
  ct_rows <- est[grepl("^CTmax(:|$)", est$parameter), , drop = FALSE]
  z_rows  <- est[grepl("^z(:|$)",   est$parameter), , drop = FALSE]
  grouped <- any(grepl(":", ct_rows$parameter))
  if (grouped) {
    X_CT <- fit$tmb_inputs$data$X_CT
    X_logz <- fit$tmb_inputs$data$X_logz
    matching_cells <- tls_is_onehot(X_CT) && tls_is_onehot(X_logz) &&
      identical(colnames(X_CT), colnames(X_logz)) &&
      identical(unname(X_CT), unname(X_logz)) && all(colSums(abs(X_CT)) > 0)
    label_map <- if (matching_cells) {
      tls_cellmean_labels(X_CT, source_data, by_names)
    } else NULL
    fallback_by <- meta$moderators %||% "group"
    if (is.null(label_map) && is.null(source_data) &&
        identical(by_names, fallback_by) && matching_cells &&
        length(by_names) == 1L &&
        length(fit$group_levels) == ncol(X_CT)) {
      label_map <- data.frame(.cell = colnames(X_CT), stringsAsFactors = FALSE)
      label_map[[by_names]] <- as.character(fit$group_levels)
    }
    if (is.null(label_map)) {
      cli::cli_abort(c(
        "Grouped {.fn extract_tdt} requires matching represented cell-mean designs for {.code CTmax} and {.code log_z}.",
        i = "The requested source columns must identify each fitted cell uniquely; for crossed cells, supply all required grouping columns."
      ))
    }
  } else label_map <- NULL
  label_for <- function(g) {
    if (!grouped) return(NULL)
    i <- match(g, label_map$.cell)
    if (is.na(i)) cli::cli_abort("Could not map a fitted group label to its source rows.")
    as.list(label_map[i, by_names, drop = FALSE])
  }
  mk_draws <- function(gl, v, value_name, extra = NULL) {
    cols <- list()
    if (!is.null(gl)) cols <- c(cols, gl)
    cols$.draw <- seq_along(v)
    cols[[value_name]] <- v
    if (!is.null(extra)) cols <- c(cols, extra)
    as.data.frame(cols, stringsAsFactors = FALSE)
  }
  mk_summ <- function(gl, med, q2, nms) {
    cols <- list()
    if (!is.null(gl)) cols <- c(cols, gl)
    cols[[nms[1L]]] <- med; cols[[nms[2L]]] <- q2[[1L]]; cols[[nms[3L]]] <- q2[[2L]]
    as.data.frame(cols, stringsAsFactors = FALSE)
  }

  varying_shapes <- tls_bootstrap_varying_shapes(fit)
  if (identical(mode, "absolute") && length(varying_shapes)) {
    cli::cli_abort(c(
      "Absolute-threshold or {.code T_crit} extraction is unavailable when {.val {varying_shapes}} has a varying fixed-effect shape design.",
      i = "These transforms require shape parameters at an unknown target temperature.",
      i = "Use constant shapes, or wait for bounded temperature-varying inversion support."
    ))
  }

  if (identical(mode, "absolute")) {
    shape_designs <- list(
      low = fit$tmb_inputs$data$X_low,
      up = fit$tmb_inputs$data$X_up,
      log_k = fit$tmb_inputs$data$X_logk
    )
    same_rhs <- function(a, b) {
      if (is.null(a) || is.null(b)) return(is.null(a) && is.null(b))
      ta <- stats::terms(a); tb <- stats::terms(b)
      identical(attr(ta, "term.labels"), attr(tb, "term.labels")) &&
        identical(all.vars(tls_formula_rhs(a)), all.vars(tls_formula_rhs(b)))
    }
    fixed_rhs <- fit$fixed_terms$CTmax %||% NULL
    matched <- vapply(names(shape_designs), function(role) {
      X <- shape_designs[[role]]
      if (tls_is_constant_design(X)) return(TRUE)
      grouped && identical(unname(X), unname(fit$tmb_inputs$data$X_CT)) &&
        same_rhs(fit$shape_terms[[role]], fixed_rhs)
    }, logical(1))
    if (!all(matched)) {
      cli::cli_abort(c(
        "Absolute-threshold extraction requires shared shapes or shapes matched to the CTmax cells.",
        i = "An independent shape grouping does not define one absolute threshold per CTmax group."
      ))
    }
  }

  alpha <- (1 - level) / 2; qs <- c(alpha, 1 - alpha)
  boot <- tls_bootstrap_replicates(fit, nboot = nboot, seed = seed)
  R <- boot$replicates[boot$converged, , drop = FALSE]
  if (nrow(R) < 2L)
    cli::cli_abort("Too few converged bootstrap replicates ({nrow(R)}); increase {.arg nboot}.")

  # Grouped iff coefficients are level-tagged ("CTmax:lvl"); an ungrouped fit's
  # single "all"/intercept level is not surfaced as a group column.
  z_d <- z_s <- c_d <- c_s <- t_d <- t_s <- vector("list", nrow(ct_rows))
  for (i in seq_len(nrow(ct_rows))) {
    g  <- ct_rows$group[i]; gl <- label_for(g)
    zi <- if (is.na(g)) 1L else match(g, z_rows$group)
    z_v <- R[, z_rows$parameter[zi]]; z_mle <- z_rows$estimate[zi]
    ctr_v <- R[, ct_rows$parameter[i]]; ctr_mle <- ct_rows$estimate[i]

    z_d[[i]] <- mk_draws(gl, z_v, "z")
    z_s[[i]] <- mk_summ(gl, z_mle, stats::quantile(z_v, qs, names = FALSE),
                        c("z_median", "z_lower", "z_upper"))

    if (identical(mode, "absolute")) {
      shape_col <- function(name) {
        if (name %in% colnames(R)) name else {
          cell_name <- paste0(name, ":", g)
          if (cell_name %in% colnames(R)) cell_name else
            cli::cli_abort(c(
              "Absolute-threshold extraction cannot match {.code {name}} to group {.val {g}}.",
              i = "Use shared shapes or cell-mean shape formulas on the same group labels."
            ))
        }
      }
      low_col <- shape_col("low"); up_col <- shape_col("up"); k_col <- shape_col("k")
      low_v <- R[, low_col]; up_v <- R[, up_col]; k_v <- R[, k_col]
      low_mle <- est$estimate[est$parameter == low_col]
      up_mle <- est$estimate[est$parameter == up_col]
      k_mle <- est$estimate[est$parameter == k_col]
      valid_target <- is.finite(low_v) & is.finite(up_v) & p > low_v & p < up_v
      if (!all(valid_target) || !(p > low_mle && p < up_mle)) {
        cli::cli_abort(c(
          "The absolute {.arg target_surv} {.val {p}} is not attainable in the fitted curve or {sum(!valid_target)} bootstrap refits for group {.val {gl}}.",
          i = "Choose a target farther from the fitted asymptotes, or use the relative midpoint threshold."
        ))
      }
      ct_v   <- ctr_v   - z_v   * stats::qlogis((p - low_v)  / (up_v  - low_v))  / k_v
      ct_mle <- ctr_mle - z_mle * stats::qlogis((p - low_mle) / (up_mle - low_mle)) / k_mle
    } else {
      ct_v <- ctr_v; ct_mle <- ctr_mle
    }
    c_d[[i]] <- mk_draws(gl, ct_v, "temp")
    c_s[[i]] <- mk_summ(gl, ct_mle, stats::quantile(ct_v, qs, names = FALSE),
                        c("temp_median", "temp_lower", "temp_upper"))

    if (isTRUE(lethal)) {
      draw_rate <- function() exp(stats::runif(length(z_v), log(TC_rate_range[1L]),
                                                log(TC_rate_range[2L])))
      if (is.null(seed)) {
        rate <- draw_rate()
      } else {
        had_seed <- exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)
        if (had_seed) old_seed <- get(".Random.seed", envir = .GlobalEnv)
        rate <- local({
          on.exit(if (had_seed) assign(".Random.seed", old_seed, envir = .GlobalEnv)
                  else if (exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE))
                    rm(".Random.seed", envir = .GlobalEnv), add = TRUE)
          set.seed(seed)
          draw_rate()
        })
      }
      if (identical(mode, "absolute")) {
        ctmax_1h <- ctr_v - z_v * log10(60 / fit$tref) -
          z_v * stats::qlogis((p - low_v) / (up_v - low_v)) / k_v
        ctmax_1h_mle <- ctr_mle - z_mle * log10(60 / fit$tref) -
          z_mle * stats::qlogis((p - low_mle) / (up_mle - low_mle)) / k_mle
      } else {
        ctmax_1h <- ctr_v - z_v * log10(60 / fit$tref)
        ctmax_1h_mle <- ctr_mle - z_mle * log10(60 / fit$tref)
      }
      tc_v <- ctmax_1h + z_v * log10(rate / 100)
      rate_mid <- sqrt(prod(TC_rate_range))
      tc_mle <- ctmax_1h_mle + z_mle * log10(rate_mid / 100)
      t_d[[i]] <- mk_draws(gl, tc_v, "temp", extra = list(log10_rate = log10(rate)))
      t_s[[i]] <- mk_summ(gl, tc_mle, stats::quantile(tc_v, qs, names = FALSE),
                          c("temp_median", "temp_lower", "temp_upper"))
    }
  }

  bind <- function(l) tibble::as_tibble(do.call(rbind, l))
  out <- list(
    z     = list(draws = bind(z_d), summary = bind(z_s)),
    CTmax = list(draws = bind(c_d), summary = bind(c_s)),
    T_crit = if (isTRUE(lethal)) list(draws = bind(t_d), summary = bind(t_s)) else NULL,
    meta = list(
      target_surv = if (identical(mode, "relative")) "relative" else sprintf("p=%.3f", p),
      mode = mode, p = p, lethal = lethal, TC_rate_range = TC_rate_range,
      by = if (grouped) by_names else NULL,
      nboot = nrow(R), level = level, tref = fit$tref,
      duration_unit = meta$duration_unit %||% NULL,
      input_duration_unit = meta$input_duration_unit %||% NULL
    )
  )
  class(out) <- c("freq_tdt", "list")
  out
}

#' @export
print.freq_tdt <- function(x, ...) {
  unit <- x$meta$duration_unit %||% "time units"
  cat(sprintf("<freq_tdt> %s threshold; %d bootstrap replicates; CTmax at tref = %g %s%s\n",
              x$meta$target_surv, x$meta$nboot,
              x$meta$tref, unit,
              if (isTRUE(x$meta$lethal)) "; T_crit included" else ""))
  cat("  $z, $CTmax", if (!is.null(x$T_crit)) ", $T_crit" else "", " (each $draws + $summary)\n", sep = "")
  invisible(x)
}

# ---- accessors (analogues of bayesTLS get_*_summary / get_*_draws) ------------

stop_if_not_freq_tdt <- function(et) {
  if (!is.list(et) || is.null(et$z) || is.null(et$CTmax))
    cli::cli_abort("{.arg et} must be an {.fn extract_tdt} result (with {.field $z} and {.field $CTmax}).")
}

#' Accessors for an extract_tdt() result
#'
#' Analogues of the bayesTLS `get_*_summary` / `get_*_draws` accessors. `*_summary`
#' returns the maximum-likelihood point estimate (in the compatibility-named
#' `*_median` column) and its bootstrap-percentile interval. `*_draws` returns
#' one derived estimate from each parametric-bootstrap refit; these are resampled
#' frequentist estimates, not posterior draws.
#'
#' @param et An [extract_tdt()] result.
#' @return A tibble (see [extract_tdt()] for the column contract).
#' @examples
#' \donttest{
#' raw <- simulate_tls(family = "binomial", CTmax = 36, z = 4, seed = 1)
#' dat <- standardize_data(
#'   raw, temp = "temp", duration = "duration",
#'   n_total = "total", n_surv = "survived", duration_unit = "minutes"
#' )
#' fit <- fit_4pl(dat, family = "binomial", t_ref = 60, quiet = TRUE)
#' tdt <- extract_tdt(fit, nboot = 10, seed = 1)
#' get_z_summary(tdt)
#' get_ctmax_draws(tdt)
#' }
#' @name tdt-accessors
NULL

#' @rdname tdt-accessors
#' @export
get_z_summary <- function(et) { stop_if_not_freq_tdt(et); et$z$summary }

#' @rdname tdt-accessors
#' @export
get_z_draws <- function(et) { stop_if_not_freq_tdt(et); et$z$draws }

#' @rdname tdt-accessors
#' @export
get_ctmax_summary <- function(et) { stop_if_not_freq_tdt(et); et$CTmax$summary }

#' @rdname tdt-accessors
#' @export
get_ctmax_draws <- function(et) {
  stop_if_not_freq_tdt(et)
  d <- et$CTmax$draws
  names(d)[names(d) == "temp"] <- "CTmax"
  d
}

#' @rdname tdt-accessors
#' @export
get_tcrit_summary <- function(et) {
  stop_if_not_freq_tdt(et)
  if (is.null(et$T_crit))
    cli::cli_abort("This {.fn extract_tdt} result has no T_crit; call with {.code lethal = TRUE}.")
  et$T_crit$summary
}

#' @rdname tdt-accessors
#' @export
get_tcrit_draws <- function(et) {
  stop_if_not_freq_tdt(et)
  if (is.null(et$T_crit))
    cli::cli_abort("This {.fn extract_tdt} result has no T_crit; call with {.code lethal = TRUE}.")
  d <- et$T_crit$draws
  names(d)[names(d) == "temp"] <- "T_crit"
  d
}
