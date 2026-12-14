## Publication plots for freqTLS fits (Phase 4, Florence-owned).
##
## The Confidence Eye is freqTLS's default uncertainty display
## It replaces posterior-density visuals: freqTLS
## intervals are likelihood *confidence* intervals, so all wording is
## "confidence". The lens
## geometry adapts gllvmTMB's `.eye_polygon_df()` and
## `plot_loadings_confidence_eye()` (GPL-3; provenance in inst/COPYRIGHTS),
## including the honest fallback that refuses to draw a lens when no finite
## (lower, upper) interval exists -- here keyed off `conf.status` from the
## profile path so a non-closing profile renders a hollow point, never a
## fabricated closed eye.

#' Horizontal eye-ribbon coordinates for a bounded confidence lens
#'
#' Adapted from gllvmTMB's `.eye_polygon_df()` and drmTMB's corpairs eye (GPL-3;
#' see `inst/COPYRIGHTS`). For each item, builds a SHORT, WIDE horizontal lens
#' lying along a forest-plot row: the x-extent is exactly the confidence
#' interval `[lower, upper]`, and the lens half-height is a cosine taper that is
#' tallest at the estimate and falls to zero at each bound (asymmetry-aware).
#' The shallow horizontal aspect (height << width) is what makes it read as a
#' confidence *interval* rather than a posterior density / violin.
#'
#' Items with a missing or degenerate `(lower, upper)` emit no ribbon -- their
#' hollow point is drawn by the caller (the honest non-closing fallback).
#'
#' @param df Data frame with columns `estimate`, `lower`, `upper`, and `row`
#'   (the integer y-position of the forest row).
#' @param half_height Peak half-height of the lens at the estimate, in row units
#'   (default `0.22`).
#' @param n Vertex count along the interval (default `80`).
#' @return A long data frame with columns `.id`, `x`, `ymin`, `ymax`.
#' @keywords internal
#' @noRd
tls_eye_ribbon_df <- function(df, half_height = 0.22, n = 80L) {
  needed <- c("estimate", "lower", "upper", "row")
  if (!all(needed %in% names(df))) {
    cli::cli_abort("{.code df} must have columns {.code {needed}}.")
  }
  eps <- .Machine$double.eps * 10
  out_list <- vector("list", nrow(df))
  for (i in seq_len(nrow(df))) {
    est <- df$estimate[i]
    lo <- df$lower[i]
    hi <- df$upper[i]
    ry <- df$row[i]
    # Skip non-drawable items (open or degenerate interval): the hollow point
    # is drawn by geom_point. This is the honest fallback.
    if (is.na(lo) || is.na(hi) || is.na(est) || (hi - lo) < eps) {
      next
    }
    # Cosine half-height: tallest at the ESTIMATE, zero at each bound
    # (asymmetry-aware). Shallow + horizontal => reads as an interval, never a
    # posterior density.
    x_seq <- seq(lo, hi, length.out = n)
    d_lo <- max(est - lo, .Machine$double.eps)
    d_hi <- max(hi - est, .Machine$double.eps)
    frac <- ifelse(x_seq <= est, (est - x_seq) / d_lo, (x_seq - est) / d_hi)
    frac <- pmin(pmax(frac, 0), 1)
    w <- half_height * cos((pi / 2) * frac)
    out_list[[i]] <- data.frame(.id = i, x = x_seq, ymin = ry - w, ymax = ry + w)
  }
  out_list <- out_list[!vapply(out_list, is.null, logical(1))]
  if (length(out_list) == 0L) {
    return(data.frame(.id = integer(0), x = numeric(0),
                      ymin = numeric(0), ymax = numeric(0)))
  }
  do.call(rbind, out_list)
}

#' Confidence-Eye (or line) display of headline confidence intervals
#'
#' `plot_confidence_eye()` draws the freqTLS Confidence Eye for one or more
#' parameters (`CTmax`, `z`, or any other [confint.profile_tls()]
#' target, including grouped names). It is a horizontal forest display: each
#' parameter (and group level) is a row, the parameter value runs along the
#' x-axis, and the confidence interval is a short, wide pale lens with a
#' hollow point estimate. The shallow horizontal lens reads as a confidence
#' *interval*. The layout follows the gllvmTMB / drmTMB
#' Confidence-Eye contract.
#'
#' @details
#' ## Honest fallback for open profiles
#' When a profile does not close (`conf.status` is `"open_lower"`,
#' `"open_upper"`, `"open_both"`, or a bound is `NA`), no lens is drawn for that
#' row: a hollow point marks the estimate and the subtitle flags the open
#' interval. The eye is never fabricated from an open profile. A
#' `"wald_fallback"` interval (e.g. `up`) still gets a lens, with the source
#' noted in the caption. Rows from non-monotone, failed, or optimizer-mismatched
#' profiles are shown in orange with a status note; inspect `conf.status` and the
#' profile curve before interpreting them.
#'
#' ## Raw data
#' With `raw_data = TRUE`, the observed assay temperatures are drawn as a rug
#' beneath a temperature-scale row (`CTmax`). This optional diagnostic shows the
#' data support and flags extrapolation when `CTmax` sits outside the assayed
#' range; it is off by default because assay temperatures do not support `z`.
#'
#' Parameters on different scales (temperature for `CTmax`, a positive
#' multiplier for `z`) are stacked in separate panels with a free x-axis.
#'
#' @param object A `profile_tls` fit from [fit_tls()].
#' @param fit Deprecated name for `object`.
#' @param parm Character vector of target parameter names. Defaults to
#'   `c("CTmax", "z")`. Grouped names (e.g.
#'   `"CTmax:larva"`) are accepted.
#' @param method One of `"profile"` (default), `"wald"`, or `"bootstrap"`;
#'   forwarded to [confint.profile_tls()].
#' @param level Confidence level (default `0.95`).
#' @param style One of `"eye"` (default; pale horizontal lens + hollow point) or
#'   `"line"` (a confidence-interval bar with caps + hollow point, no lens).
#' @param raw_data Logical; overlay observed assay temperatures as a rug on
#'   temperature-scale rows (default `FALSE`).
#' @param annotate Logical; add the plot title (default `FALSE`). Status
#'   subtitles for open profiles and random-effects Wald routing are always
#'   retained.
#' @param legend Logical; show the interval-status legend (default `FALSE`).
#' @param fallback,nboot,boot_seed,cores Forwarded to [confint.profile_tls()]:
#'   control the fit-specific fallback for non-closing profiles (bootstrap for
#'   fixed-effects fits, Wald for random-effects fits), make bootstrap runs
#'   reproducible, and parallelise their refits. Defaults `TRUE`, `1000`,
#'   `NULL`, and `1`.
#' @param ... Reserved; must be empty.
#'
#' @return A `ggplot` object.
#'
#' @examples
#' d <- simulate_tls(family = "binomial", times = c(30, 60, 120, 240, 480),
#'                   CTmax = 36, z = 4, tref = 60, seed = 1)
#' fit <- fit_tls(d, y = survived, n = total, time = duration, temp = temp,
#'                family = "binomial", tref = 60)
#' plot_confidence_eye(fit, parm = c("CTmax", "z"))
#'
#' @export
plot_confidence_eye <- function(object, parm = c("CTmax", "z"),
                                method = c("profile", "wald", "bootstrap"),
                                level = 0.95,
                                style = c("eye", "line"),
                                raw_data = FALSE, annotate = FALSE,
                                legend = FALSE,
                                fallback = TRUE, nboot = 1000L,
                                boot_seed = NULL, cores = 1L, ..., fit) {
  fit <- tls_plot_object(object, fit)
  dots <- list(...)
  if (length(dots) > 0L) {
    cli::cli_abort("{.arg ...} is reserved; pass only documented arguments.")
  }
  if (inherits(fit, "freq_tls")) fit <- fit$fit
  if (!inherits(fit, "profile_tls")) {
    cli::cli_abort("{.arg fit} must be a {.cls profile_tls} fit from {.fn fit_tls}.")
  }
  if (!requireNamespace("ggplot2", quietly = TRUE)) {
    cli::cli_abort("{.pkg ggplot2} is required for {.fn plot_confidence_eye}.")
  }
  method <- match.arg(method)
  style <- match.arg(style)
  if (!is.logical(raw_data) || length(raw_data) != 1L || is.na(raw_data)) {
    cli::cli_abort("{.arg raw_data} must be TRUE or FALSE.")
  }
  if (!is.logical(annotate) || length(annotate) != 1L || is.na(annotate)) {
    cli::cli_abort("{.arg annotate} must be TRUE or FALSE.")
  }
  if (!is.logical(legend) || length(legend) != 1L || is.na(legend)) {
    cli::cli_abort("{.arg legend} must be TRUE or FALSE.")
  }
  # The Confidence Eye stays on Wald for random-effects fits: a profile under the
  # RE re-runs the Laplace at every grid point for every parameter, which defeats
  # the eye's role as a quick visual. The profile interval is available directly
  # via confint(fit, method = "profile").
  if (tls_has_re(fit) && !identical(method, "wald")) {
    cli::cli_inform(c(
      "i" = "The Confidence Eye uses Wald intervals for random-effects fits (fast).",
      "i" = "Use {.code confint(fit, method = \"profile\")} for the profile interval."
    ))
    method <- "wald"
  }
  # An RE-fit eye drawn on Wald (whether forced above or requested) carries an
  # on-figure note that the profile-likelihood interval is one call away, so the
  # narrower interval is never shown without that signpost.
  re_wald <- tls_has_re(fit) && identical(method, "wald")
  if (!is.character(parm) || length(parm) == 0L) {
    cli::cli_abort("{.arg parm} must be a non-empty character vector of target names.")
  }

  # For a grouped fit, expand a bare grouped target (e.g. "CTmax") to its
  # per-group names ("CTmax:<level>") so each group gets its own forest row.
  glevels <- fit$group_levels
  if (isTRUE(fit$data_summary$grouped) || length(glevels) > 1L) {
    grouped_bases <- c("CTmax", "z", "log_z")
    parm <- unlist(lapply(parm, function(p) {
      if (p %in% grouped_bases) paste0(p, ":", glevels) else p
    }), use.names = FALSE)
  }

  # Confidence intervals for the requested targets. Profiling may warn (open
  # intervals) or message (`up` Wald fallback); those are honest signals, so we
  # do not silence them here.
  ci <- confint(fit, parm = parm, level = level, method = method,
                fallback = fallback, nboot = nboot, boot_seed = boot_seed,
                cores = cores)

  # Base parameter (facet) and group level (forest row) from e.g. "CTmax:larva".
  parts <- strsplit(as.character(ci$parameter), ":", fixed = TRUE)
  ci$.base <- vapply(parts, `[`, character(1), 1L)
  ci$.grp <- vapply(parts, function(s) if (length(s) > 1L) s[[2L]] else "",
                    character(1))
  ci$.facet <- factor(ci$.base, levels = unique(ci$.base))
  grpf <- factor(ci$.grp, levels = unique(ci$.grp))
  ci$.row <- as.integer(grpf)
  row_breaks <- seq_along(levels(grpf))
  row_labels <- levels(grpf)

  # Reliability colour: honest about interval status.
  status <- ci$conf.status
  rel <- rep("confidence interval", nrow(ci))
  rel[status %in% c("open_lower", "open_upper", "open_both")] <- "interval open"
  rel[status == "wald_fallback"] <- "Wald/delta interval"
  rel[status == "bootstrap"] <- "bootstrap interval"
  irregular <- status %in% c("invalid_center", "optimizer_mismatch",
                             "optimization_failed", "non_monotone")
  rel[irregular] <- "profile needs inspection"
  missing_limits <- is.na(ci$conf.low) | is.na(ci$conf.high)
  rel[missing_limits & !irregular] <- "interval open"
  ci$.reliability <- factor(
    rel,
    levels = c("interval open", "Wald/delta interval", "bootstrap interval",
               "profile needs inspection", "confidence interval")
  )
  fill_pal <- c(
    "interval open"          = "#d6604d",
    "Wald/delta interval"    = "#377eb8",
    "bootstrap interval"     = "#8073ac",
    "profile needs inspection" = "#e08214",
    "confidence interval" = "#1b7837"
  )

  drawable <- is.finite(ci$conf.low) & is.finite(ci$conf.high)
  any_open <- any(rel == "interval open")
  none_drawable <- !any(drawable)

  g <- ggplot2::ggplot(ci, ggplot2::aes(x = .data$estimate, y = .data$.row))

  # Raw data: observed assay temperatures as a rug on temperature-scale rows.
  if (isTRUE(raw_data) && "CTmax" %in% levels(ci$.facet) &&
      !is.null(fit$diag_data$temp)) {
    rug_df <- data.frame(x = sort(unique(fit$diag_data$temp)))
    rug_df$.facet <- factor("CTmax", levels = levels(ci$.facet))
    g <- g + ggplot2::geom_rug(
      data = rug_df, mapping = ggplot2::aes(x = .data$x),
      sides = "b", alpha = 0.5, colour = "grey45", inherit.aes = FALSE
    )
  }

  if (identical(style, "eye") && !none_drawable) {
    # Shallow horizontal lens per facet (reads as an interval, not a density).
    rib_list <- lapply(split(which(drawable), ci$.facet[drawable]), function(idx) {
      d <- data.frame(estimate = ci$estimate[idx], lower = ci$conf.low[idx],
                      upper = ci$conf.high[idx], row = ci$.row[idx])
      rb <- tls_eye_ribbon_df(d)
      if (nrow(rb) == 0L) return(NULL)
      global <- idx[rb$.id]
      rb$.reliability <- ci$.reliability[global]
      rb$.facet <- ci$.facet[global]
      rb$.gid <- paste(as.character(rb$.facet), rb$.id, sep = ".")
      rb
    })
    rib_df <- do.call(rbind, rib_list[!vapply(rib_list, is.null, logical(1))])
    if (!is.null(rib_df) && nrow(rib_df) > 0L) {
      g <- g + ggplot2::geom_ribbon(
        data = rib_df,
        mapping = ggplot2::aes(x = .data$x, ymin = .data$ymin, ymax = .data$ymax,
                               group = .data$.gid, fill = .data$.reliability,
                               colour = .data$.reliability),
        alpha = 0.30, linewidth = 0.45, inherit.aes = FALSE
      )
    }
  }

  if (identical(style, "line")) {
    # Confidence-interval bar with caps for drawable rows only (no lens).
    line_df <- ci[drawable, , drop = FALSE]
    if (nrow(line_df) > 0L) {
      g <- g + ggplot2::geom_errorbar(
        data = line_df,
        mapping = ggplot2::aes(xmin = .data$conf.low, xmax = .data$conf.high,
                               y = .data$.row, colour = .data$.reliability),
        orientation = "y", width = 0.18, linewidth = 0.8, inherit.aes = FALSE
      )
    }
  }

  # Hollow point estimate on top (white interior, coloured stroke), every row.
  # Make an all-open fallback immediately visible without inventing a lens.
  point_size <- if (none_drawable) 4.5 else 3
  centre_df <- ci[drawable, , drop = FALSE]
  g <- g +
    ggplot2::geom_point(
      ggplot2::aes(colour = .data$.reliability),
      shape = 21, fill = "white", size = point_size, stroke = 1
    ) +
    ggplot2::scale_fill_manual(values = fill_pal, name = NULL, drop = TRUE,
                               guide = "none") +
    ggplot2::scale_colour_manual(values = fill_pal, name = NULL, drop = TRUE,
                                 guide = if (isTRUE(legend)) "legend" else "none") +
    ggplot2::scale_y_continuous(breaks = row_breaks, labels = row_labels,
                                expand = ggplot2::expansion(add = 0.6)) +
    ggplot2::facet_wrap(~ .data$.facet, scales = "free_x", ncol = 1L) +
    ggplot2::theme_minimal() +
    ggplot2::theme(
      panel.grid.major.y = ggplot2::element_blank(),
      panel.grid.minor = ggplot2::element_blank()
    )
  # The dark centre mark comes *after* the white hollow estimate, so it remains
  # visible inside the ring. Open profiles never receive it.
  if (nrow(centre_df) > 0L) {
    g <- g + ggplot2::geom_point(
      data = centre_df,
      mapping = ggplot2::aes(x = .data$estimate, y = .data$.row,
                             colour = .data$.reliability),
      shape = 16, size = 1.5, inherit.aes = FALSE
    )
  }

  methods_used <- unique(ci$method)
  src_lab <- if (setequal(methods_used, "wald")) {
    "Wald"
  } else if (setequal(methods_used, "bootstrap")) {
    "parametric bootstrap"
  } else if (setequal(methods_used, "profile")) {
    "profile likelihood"
  } else {
    "profile likelihood (with fallback)"
  }
  shape_lab <- if (identical(style, "line")) "bar = interval" else "lens width = interval"
  rug_lab <- if (isTRUE(raw_data) && "CTmax" %in% levels(ci$.facet)) {
    "; ticks = observed assay temperatures"
  } else {
    ""
  }
  scale_lab <- vapply(levels(ci$.facet), function(parm_name) {
    switch(parm_name,
      CTmax = "CTmax = temperature scale",
      z = "z = degrees per 10-fold change in duration",
      log_z = "log_z = log thermal sensitivity",
      paste0(parm_name, " = native parameter scale")
    )
  }, character(1))
  caption <- sprintf(
    "%d%% confidence intervals (%s); %s; %s; hollow point = estimate%s.",
    round(100 * level), src_lab, paste(scale_lab, collapse = "; "),
    shape_lab, rug_lab
  )
  caption <- paste(strwrap(caption, width = 74L), collapse = "\n")
  subtitle_parts <- character(0)
  if (none_drawable) {
    if (any_open) {
      subtitle_parts <- c(subtitle_parts,
                          "Profile open: no finite interval; hollow points only.")
    } else if (any(irregular)) {
      subtitle_parts <- c(subtitle_parts,
                          "Profile needs inspection: no interval is reported; hollow points only.")
    } else {
      subtitle_parts <- c(subtitle_parts,
                          "No finite interval is available; hollow points only.")
    }
  } else if (any_open) {
    subtitle_parts <- c(subtitle_parts,
                        "Open intervals shown as hollow points without a lens (weakly identified).")
  }
  if (re_wald) {
    subtitle_parts <- c(subtitle_parts,
                        "Wald intervals (random-effects fit); use method = \"profile\" for the profile interval.")
  }
  if (any(irregular)) {
    subtitle_parts <- c(subtitle_parts,
                        "Orange marks a non-success profile status; inspect conf.status and the profile curve.")
  }
  subtitle <- if (length(subtitle_parts)) paste(subtitle_parts, collapse = " ") else NULL
  title <- if (isTRUE(annotate)) "Confidence Eyes for headline parameters" else NULL
  if (!isTRUE(annotate) && !any_open && !none_drawable && !re_wald &&
      !any(irregular)) subtitle <- NULL

  g + ggplot2::labs(
    x = NULL, y = NULL,
    title = title,
    subtitle = subtitle,
    caption = caption
  ) +
    ggplot2::theme(
      plot.caption = ggplot2::element_text(hjust = 0),
      legend.position = if (isTRUE(legend)) "right" else "none",
      plot.margin = ggplot2::margin(5.5, 18, 20, 12)
    )
}


tls_plot_durations <- function(times, durations) {
  if (!is.null(times) && !is.null(durations)) {
    cli::cli_abort("Supply either {.arg times} or {.arg durations}.")
  }
  durations %||% times
}

tls_plot_object <- function(object, fit) {
  if (!missing(fit)) {
    if (!missing(object)) {
      cli::cli_abort("Supply only {.arg object}. The {.arg fit} argument is deprecated.")
    }
    cli::cli_inform("The {.arg fit} argument is deprecated. Use {.arg object}.")
    return(fit)
  }
  object
}
#' Plot fitted survival curves against duration
#'
#' `plot_survival_curves()` draws the fitted survival probability as a function
#' of exposure duration (on a log10 x-axis), one curve per temperature, with the
#' observed survival proportions overlaid as points. For a grouped fit the
#' curves are faceted by group.
#'
#' @param object A `profile_tls` fit from [fit_tls()] or workflow object from
#'   [fit_4pl()], or a band object from [predict_survival_curves()].
#' @param temps Numeric vector of temperatures to draw curves for. Defaults to
#'   the distinct observed temperatures (capped at a readable number).
#' @param durations Durations in minutes. Supply either `durations` or `times`.
#' @param times Numeric vector of durations to evaluate the smooth curve over.
#'   Defaults to a log-spaced sequence over the observed duration range.
#' @param ... Reserved; must be empty.
#' @param fit Deprecated name for `object`.
#'
#' @return A `ggplot` object.
#'
#' @examples
#' d <- simulate_tls(family = "binomial", times = c(30, 60, 120, 240, 480),
#'                   CTmax = 36, z = 4, tref = 60, seed = 1)
#' dat <- standardize_data(d, temp = "temp", duration = "duration",
#'   n_total = "total", n_surv = "survived", duration_unit = "minutes")
#' fit <- fit_4pl(dat, family = "binomial", t_ref = 60,
#'   method = "wald", quiet = TRUE)
#' plot_survival_curves(fit)
#'
#' @export
plot_survival_curves <- function(object, temps = NULL, times = NULL, ..., fit, durations = NULL) {
  fit <- tls_plot_object(object, fit)
  times <- tls_plot_durations(times, durations)
  dots <- list(...)
  if (length(dots) > 0L) {
    cli::cli_abort("{.arg ...} is reserved; pass only documented arguments.")
  }
  if (inherits(fit, "freq_surv_curves")) {
    if (!is.null(temps) || !is.null(times)) {
      cli::cli_abort("Set {.arg temps} and {.arg durations} when computing the survival bands.")
    }
    return(tls_plot_survival_bands(fit))
  }
  duration_unit <- NULL
  if (inherits(fit, "freq_tls")) {
    duration_unit <- fit$meta$duration_unit
    fit <- fit$fit
  }
  if (!inherits(fit, "profile_tls")) {
    cli::cli_abort(c(
      "{.arg object} must be a {.cls freq_tls} workflow or {.cls profile_tls} fit.",
      i = "Pass a freqTLS fit or bands from {.fn freqTLS::predict_survival_curves}. Plot bayesTLS predictions with {.fn bayesTLS::plot_survival_curves}."
    ))
  }
  if (!requireNamespace("ggplot2", quietly = TRUE)) {
    cli::cli_abort("{.pkg ggplot2} is required for {.fn plot_survival_curves}.")
  }

  obs <- fit$diag_data
  grouped <- isTRUE(fit$data_summary$grouped)
  ds <- fit$data_summary

  obs_temps <- sort(unique(obs$temp))
  if (is.null(temps)) {
    # Cap the legend at a readable number of temperatures.
    temps <- if (length(obs_temps) > 7L) {
      obs_temps[round(seq(1, length(obs_temps), length.out = 7L))]
    } else {
      obs_temps
    }
  }
  if (is.null(times)) {
    times <- 10^seq(log10(ds$time_range[1L]), log10(ds$time_range[2L]),
                    length.out = 80L)
  }

  levels_g <- fit$group_levels

  # Smooth fitted curves.
  curve_grid <- expand.grid(temp = temps, duration = times,
                            KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE)
  build_curve <- function(lev) {
    nd <- curve_grid
    if (grouped) nd$group <- lev
    out <- curve_grid
    out$survival <- predict(fit, nd, type = "survival")
    if (grouped) out$group <- lev
    out
  }
  curve_df <- if (grouped) {
    do.call(rbind, lapply(levels_g, build_curve))
  } else {
    build_curve(NA_character_)
  }
  curve_df$temp_f <- factor(curve_df$temp)

  # Observed survival proportions.
  obs_df <- data.frame(
    temp = obs$temp,
    duration = obs$time,
    survival = obs$y / obs$n,
    stringsAsFactors = FALSE
  )
  if (grouped) obs_df$group <- as.character(obs$group)
  obs_df <- obs_df[obs_df$temp %in% temps, , drop = FALSE]
  obs_df$temp_f <- factor(obs_df$temp, levels = levels(curve_df$temp_f))

  p <- ggplot2::ggplot(
    curve_df,
    ggplot2::aes(x = .data$duration, y = .data$survival,
                 colour = .data$temp_f, group = .data$temp_f)
  ) +
    ggplot2::geom_line(linewidth = 0.8) +
    ggplot2::geom_point(
      data = obs_df,
      mapping = ggplot2::aes(x = .data$duration, y = .data$survival,
                             colour = .data$temp_f),
      shape = 16, size = 1.4, alpha = 0.7, inherit.aes = FALSE
    ) +
    ggplot2::scale_x_log10() +
    ggplot2::coord_cartesian(ylim = c(0, 1)) +
    ggplot2::scale_colour_viridis_d(name = "Temp (\u00b0C)", option = "C",
                                    end = 0.9) +
    ggplot2::theme_minimal() +
    ggplot2::labs(
      x = sprintf("Exposure duration (%s; log scale)", duration_unit %||% "input units"),
      y = "Survival probability",
      title = "Fitted survival vs duration",
      caption = sprintf(
        "Fitted %s survival; points are observed proportions. CTmax defined at tref = %s %s.",
        fit$curve %||% "log-logistic",
        format(fit$tref), duration_unit %||% "input units"
      )
    )

  if (grouped) {
    p <- p + ggplot2::facet_wrap(~ .data$group)
  }
  p
}

tls_plot_survival_bands <- function(object) {
  d <- object$summary
  by <- object$meta$by
  d$.temperature <- factor(d$temp)
  d$.curve <- if (length(by)) {
    interaction(d[c(by, ".temperature")], drop = TRUE)
  } else {
    d$.temperature
  }
  plot <- ggplot2::ggplot(d, ggplot2::aes(
    x = .data$duration, y = .data$survival_median, group = .data$.curve,
    colour = .data$.temperature, fill = .data$.temperature
  )) +
    ggplot2::geom_ribbon(ggplot2::aes(ymin = .data$survival_lower,
                                    ymax = .data$survival_upper),
                         alpha = 0.18, colour = NA) +
    ggplot2::geom_line() +
    ggplot2::scale_x_log10() +
    ggplot2::labs(x = "Duration (minutes)", y = "Predicted response",
                  colour = "Temperature (\u00b0C)", fill = "Temperature (\u00b0C)")
  if (length(by)) plot <- plot + ggplot2::facet_wrap(ggplot2::vars(!!!rlang::syms(by)))
  plot
}

#' Plot the thermal death-time (TDT) curve: survival-threshold time vs temperature
#'
#' `plot_tdt_curve()` draws the duration at which survival crosses a target
#' probability `p` against
#' temperature -- the classic thermal-death-time line, here read directly off the
#' fitted curve via [derive_lt()]. With the default `p = NULL`, each line uses its
#' fitted relative midpoint `(low + up) / 2`, not necessarily absolute 50%
#' survival. Supply a numeric `p` for an absolute survival threshold. Time is
#' shown on a log10 axis. For a grouped fit a line is drawn per group.
#'
#' @param object A `profile_tls` fit from [fit_tls()] or workflow object from
#'   [fit_4pl()]. Workflow objects retain the standardized duration unit.
#' @param p `NULL` (default) for the fitted relative midpoint, or an absolute
#'   target survival probability in `(0, 1)`.
#' @param temps Numeric vector of temperatures. Defaults to a sequence over the
#'   observed temperature range.
#' @param panels Which duration scale to draw: "log" (default), "linear", or
#'   "both". The log default preserves prior freqTLS behavior; bayesTLS defaults
#'   to both panels.
#' @param colour Optional fixed line colour. When NULL (default), grouped fits
#'   use the group colour aesthetic.
#' @param target_surv Alias for p. Accepts a numeric survival probability,
#'   "relative", or "absolute" (which means 0.5).
#' @param ... Reserved; must be empty.
#' @param fit Deprecated name for `object`.
#'
#' @return A ggplot for one panel. For panels = both, returns a patchwork object
#'   when patchwork is installed, or a named list of linear and log ggplots
#'   otherwise.
#'
#' @examples
#' d <- simulate_tls(family = "binomial", times = c(30, 60, 120, 240, 480),
#'                   CTmax = 36, z = 4, tref = 60, seed = 1)
#' dat <- standardize_data(d, temp = "temp", duration = "duration",
#'   n_total = "total", n_surv = "survived", duration_unit = "minutes")
#' fit <- fit_4pl(dat, family = "binomial", t_ref = 60,
#'   method = "wald", quiet = TRUE)
#' plot_tdt_curve(fit)
#'
#' @export
plot_tdt_curve <- function(object, p = NULL, temps = NULL,
                           panels = c("log", "linear", "both"),
                           colour = NULL, target_surv = NULL, ..., fit) {
  fit <- tls_plot_object(object, fit)
  panels <- match.arg(panels)
  if (!is.null(target_surv)) {
    if (!is.null(p)) {
      cli::cli_abort("Supply {.arg p} or {.arg target_surv}, not both.")
    }
    if (is.character(target_surv)) {
      if (length(target_surv) != 1L || is.na(target_surv) ||
          !target_surv %in% c("relative", "absolute")) {
        cli::cli_abort("Character {.arg target_surv} must be {.val relative} or {.val absolute}.")
      }
      p <- if (target_surv == "relative") NULL else 0.5
    } else {
      p <- target_surv
    }
  }
  dots <- list(...)
  if (length(dots) > 0L) {
    cli::cli_abort("{.arg ...} is reserved; pass only documented arguments.")
  }
  duration_unit <- NULL
  if (inherits(fit, "freq_tls")) {
    duration_unit <- fit$meta$duration_unit
    fit <- fit$fit
  }
  if (!inherits(fit, "profile_tls")) {
    cli::cli_abort(c(
      "{.arg object} must be a {.cls freq_tls} workflow or {.cls profile_tls} fit.",
      i = "Supply a freqTLS fit. Plot results of {.fn bayesTLS::derive_tdt_curve} with {.fn bayesTLS::plot_tdt_curve}."
    ))
  }
  if (!requireNamespace("ggplot2", quietly = TRUE)) {
    cli::cli_abort("{.pkg ggplot2} is required for {.fn plot_tdt_curve}.")
  }
  if (!is.null(p) && (!is.numeric(p) || length(p) != 1L || !is.finite(p) ||
                      p <= 0 || p >= 1)) {
    cli::cli_abort("{.arg p} must be {.code NULL} or one absolute survival probability in (0, 1).")
  }
  ds <- fit$data_summary
  if (is.null(temps)) {
    temps <- seq(ds$temp_range[1L], ds$temp_range[2L], length.out = 60L)
  }

  grouped <- isTRUE(fit$data_summary$grouped)
  levels_g <- fit$group_levels

  build_line <- function(lev) {
    grp <- if (grouped) lev else NULL
    target_p <- p
    if (is.null(target_p)) {
      nd <- data.frame(temp = temps)
      if (grouped) nd$group <- grp
      pars <- tls_predict_pars(fit, nd)
      target_p <- (pars$low + pars$up) / 2
    }
    data.frame(
      temp = temps,
      lt = derive_lt(fit, p = target_p, temp = temps, group = grp),
      target_p = target_p,
      group = if (grouped) lev else NA_character_,
      stringsAsFactors = FALSE
    )
  }
  line_df <- if (grouped) {
    do.call(rbind, lapply(levels_g, build_line))
  } else {
    build_line(NA_character_)
  }

  relative_default <- is.null(p)
  aes_line <- if (grouped) {
    ggplot2::aes(x = .data$temp, y = .data$lt,
                 group = .data$group, colour = .data$group)
  } else {
    ggplot2::aes(x = .data$temp, y = .data$lt)
  }

  build_panel <- function(log_scale) {
    line_layer <- if (is.null(colour) && grouped) {
      ggplot2::geom_line(linewidth = 0.9)
    } else {
      ggplot2::geom_line(colour = colour %||% "#146C7C", linewidth = 0.9)
    }
    panel <- ggplot2::ggplot(line_df, aes_line) + line_layer +
      ggplot2::theme_minimal() +
      ggplot2::labs(
        x = "Temperature (\u00b0C)",
        y = if (relative_default) {
          sprintf("Duration to relative midpoint (%s%s)",
                  duration_unit %||% "input units",
                  if (log_scale) "; log scale" else "")
        } else {
          sprintf("Duration to %d%% survival (%s%s)", round(100 * p),
                  duration_unit %||% "input units",
                  if (log_scale) "; log scale" else "")
        },
        title = "Thermal death-time curve",
        caption = paste(strwrap(if (relative_default) {
          sprintf("Duration at each fitted relative midpoint (low + up) / 2, read off the fitted curve midpoint at tref = %s %s.",
                  format(fit$tref), duration_unit %||% "input units")
        } else {
          sprintf("Duration at which fitted survival crosses %.2f (absolute threshold) at tref = %s %s.",
                  p, format(fit$tref), duration_unit %||% "input units")
        }, width = 88L), collapse = "\n")
      ) +
      ggplot2::theme(
        plot.caption = ggplot2::element_text(hjust = 0),
        plot.margin = ggplot2::margin(5.5, 12, 16, 12)
      )
    if (grouped && is.null(colour)) {
      panel <- panel +
        ggplot2::scale_colour_viridis_d(name = NULL, option = "D", end = 0.85)
    }
    if (log_scale) panel <- panel + ggplot2::scale_y_log10()
    panel
  }
  if (panels == "linear") return(build_panel(FALSE))
  if (panels == "log") return(build_panel(TRUE))
  linear <- build_panel(FALSE)
  log <- build_panel(TRUE)
  if (requireNamespace("patchwork", quietly = TRUE)) {
    patchwork::wrap_plots(linear, log, ncol = 2)
  } else {
    list(linear = linear, log = log)
  }
}

#' Plot the fitted survival surface over temperature and duration
#'
#' `plot_survival_surface()` draws the fitted survival probability as a filled
#' heatmap over a temperature-by-duration grid, with contour lines, using
#' [predict_survival_surface()]. Duration is on a log10 axis. For a grouped fit
#' the surface is faceted by group.
#'
#' @param fit Deprecated name for `object`.
#' @param object A `profile_tls` fit from [fit_tls()] or workflow object from
#'   [fit_4pl()]. Workflow objects retain the standardized duration unit.
#' @param durations Durations in minutes. Supply either `durations` or `times`.
#' @param temps,times Numeric grids passed to [predict_survival_surface()].
#'   Defaults span the observed ranges.
#' @param contour Logical; overlay contour lines (default `TRUE`).
#' @param ... Reserved; must be empty.
#'
#' @return A `ggplot` object.
#'
#' @examples
#' d <- simulate_tls(family = "binomial", times = c(30, 60, 120, 240, 480),
#'                   CTmax = 36, z = 4, tref = 60, seed = 1)
#' dat <- standardize_data(d, temp = "temp", duration = "duration",
#'   n_total = "total", n_surv = "survived", duration_unit = "minutes")
#' fit <- fit_4pl(dat, family = "binomial", t_ref = 60,
#'   method = "wald", quiet = TRUE)
#' plot_survival_surface(fit)
#'
#' @export
plot_survival_surface <- function(object, temps = NULL, times = NULL,
                                  contour = TRUE, ..., durations = NULL, fit) {
  fit <- tls_plot_object(object, fit)
  times <- tls_plot_durations(times, durations)
  dots <- list(...)
  if (length(dots) > 0L) {
    cli::cli_abort("{.arg ...} is reserved; pass only documented arguments.")
  }
  duration_unit <- NULL
  if (inherits(fit, "freq_tls")) {
    duration_unit <- fit$meta$duration_unit
    fit <- fit$fit
  }
  if (!inherits(fit, "profile_tls")) {
    cli::cli_abort("{.arg fit} must be a {.cls profile_tls} fit from {.fn fit_tls}.")
  }
  if (!requireNamespace("ggplot2", quietly = TRUE)) {
    cli::cli_abort("{.pkg ggplot2} is required for {.fn plot_survival_surface}.")
  }

  surf <- predict_survival_surface(fit, temps = temps, times = times)
  grouped <- isTRUE(fit$data_summary$grouped)

  p <- ggplot2::ggplot(
    surf,
    ggplot2::aes(x = .data$temp, y = .data$duration, z = .data$survival)
  ) +
    ggplot2::geom_raster(ggplot2::aes(fill = .data$survival),
                         interpolate = TRUE) +
    ggplot2::scale_y_log10() +
    ggplot2::scale_fill_viridis_c(name = "Survival", option = "D",
                                  limits = c(0, 1)) +
    ggplot2::theme_minimal() +
    ggplot2::labs(
      x = "Temperature (\u00b0C)",
      y = sprintf("Exposure duration (%s; log scale)", duration_unit %||% "input units"),
      title = "Fitted survival surface",
        caption = sprintf("Fitted %s survival probability. CTmax defined at tref = %s %s.",
                          fit$curve %||% "log-logistic",
                        format(fit$tref), duration_unit %||% "input units")
    )

  if (isTRUE(contour)) {
    p <- p + ggplot2::geom_contour(colour = "white", alpha = 0.5,
                                   linewidth = 0.3)
  }
  if (grouped) {
    p <- p + ggplot2::facet_wrap(~ .data$group)
  }
  p
}
