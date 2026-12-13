# The bayesTLS-analogue fitting facade. fit_4pl() shares bayesTLS::fit_4pl()'s
# user-facing API (the direct CTmax/z formula interface, `by`, `threshold`,
# `t_ref`, asymptote bounds, and `family`) but fits by maximum likelihood through
# the freqTLS TMB engine (fit_tls) and returns a `freq_tls` workflow object that the quantity
# analogues (tls / extract_tdt / predict_*) read. The supported surface is similar to,
# but not a drop-in replacement for, bayesTLS.

#' Build a freqTLS 4PL formula from the direct CTmax/z interface
#'
#' Translates the bayesTLS-style direct-mode arguments (`ctmax`, `z`, `up`,
#' `low`, `k`, `by`) into the engine's [tls_bf()] `tls_formula` object. Supplying
#' a `ctmax` and/or `z` formula is the direct parameterisation. Alternatively,
#' use `by` for a separate CTmax and z at each observed combination of
#' moderators. Omitted shapes then have their own intercept and temperature
#' slope in each observed combination.
#'
#' Following the freqTLS constant-shape invariant, the asymptotes and steepness
#' (`up`, `low`, `k`) default to **shared** (`~ 1`) so the temperature effect runs
#' through the midpoint (CTmax / z) only; pass an explicit formula to let a shape
#' vary. `ctmax` and `z` accept independent fixed-effect designs.
#' Supported random intercepts go inside the `ctmax`/`z`/`low`/`k` formulas;
#' `up` random effects are not supported. For example,
#' `ctmax = ~ 1 + (1 | batch)` keeps the same intercept-only fixed design as the
#' default `z = ~ 1` while adding a `CTmax` random intercept.
#'
#' @param ctmax,z,up,low,k One-sided formulas (or `NULL`). `ctmax`/`z` set the
#'   CTmax and thermal-sensitivity structures. The formulas can have different
#'   fixed predictors. The `up`, `low`, and `k` formulas set the 4PL shape. Random intercepts
#'   are supported on `ctmax`, `z`, `low`, and `k`, but not `up`.
#' @param by Optional character vector of moderator column names. Use it in
#'   place of `ctmax` and `z` formulas. Explicit shape formulas still take precedence.
#' @param temp_effects For the midpoint shorthand, names of coordinates that
#'   vary with temperature. Include `"mid"` to estimate thermal sensitivity.
#'   For example, `"mid"` shares all three shapes across temperature. Omitted
#'   shapes named in the vector gain a `temp_c` slope. Explicit shape formulas
#'   and the `by` shorthand take precedence. Direct mode uses its formulas.
#' @param random_effects Optional character vector of midpoint random-intercept
#'   grouping columns or terms such as `"(1 | batch)"`. With shared z, these
#'   are expressed as CTmax random intercepts. In direct mode or with `by`, use
#'   an explicit `ctmax` formula to specify the desired variance structure.
#' @param family `"beta_binomial"`, `"binomial"`, or `"beta"` (selects the
#'   response idiom: `n_surv | trials(n_total)` for counts, bare `survival` for
#'   the continuous-proportion beta family).
#' @return A `tls_formula` object (as built by [tls_bf()]).
#' @seealso [fit_4pl()], [tls_bf()], [standardize_data()]
#' @examples
#' make_4pl_formula()
#' make_4pl_formula(by = "population", family = "binomial")
#' @export
make_4pl_formula <- function(ctmax = NULL, z = NULL, up = NULL, low = NULL,
                             k = NULL, by = NULL, family = "beta_binomial",
                             temp_effects = NULL, random_effects = NULL) {
  tls_validate_fit_by(by)
  direct <- !is.null(ctmax) || !is.null(z)
  if (direct && !is.null(by)) {
    cli::cli_abort("{.arg by} cannot be combined with explicit {.arg ctmax} or {.arg z} formulas.")
  }
  if (!is.null(random_effects)) {
    if (!is.character(random_effects) || anyNA(random_effects) ||
        any(!nzchar(trimws(random_effects)))) {
      cli::cli_abort("{.arg random_effects} must name grouping columns or contain random-intercept terms.")
    }
    if (length(random_effects) && (direct || !is.null(by))) {
      cli::cli_abort(c(
        "{.arg random_effects} requires the midpoint shorthand with shared {.code z}.",
        i = "Put random intercepts inside explicit formulas instead, for example {.code ctmax = ~ 1 + (1 | batch)}. To vary both coordinates by a group, use {.code ctmax = ~ 0 + group + (1 | batch), z = ~ 0 + group}."
      ))
    }
  }
  if (!is.null(temp_effects)) {
    if (direct || !is.null(by)) {
      cli::cli_warn("{.arg temp_effects} is ignored when using explicit {.arg ctmax} or {.arg z} formulas or {.arg by}.")
    } else if (!is.character(temp_effects) || anyNA(temp_effects) ||
               !all(temp_effects %in% c("low", "up", "k", "mid")) ||
               !"mid" %in% temp_effects) {
      cli::cli_abort("{.arg temp_effects} must include {.val mid}, with optional {.val low}, {.val up}, or {.val k}.")
    }
  }
  fam_name <- if (is.character(family)) family[1L] else family$family
  rhs <- function(f, default = "1") {
    if (is.null(f)) return(default)
    if (!inherits(f, "formula"))
      cli::cli_abort(c("{.arg ctmax}/{.arg z}/{.arg up}/{.arg low}/{.arg k} must be one-sided formulas or {.code NULL}.",
                       x = "Got {.cls {class(f)}}."))
    paste(deparse(f[[length(f)]]), collapse = " ")
  }
  shape_defaults <- c(low = "1", up = "1", k = "1")
  if (!is.null(by)) {
    cell <- as.call(c(list(quote(tls_by_cells)), lapply(by, as.name)))
    cell <- deparse1(cell, backtick = TRUE)
    cell_rhs <- paste0("0 + ", cell)
    ctmax <- z <- stats::as.formula(paste("~", cell_rhs))
    shape_defaults[] <- paste0(cell_rhs, " + ", cell, ":temp_c")
  } else if (!direct) {
    shape_defaults[names(shape_defaults) %in% temp_effects] <- "temp_c"
    if (length(random_effects)) {
      bars <- tdt_format_random_effects(random_effects)
      ctmax <- stats::as.formula(paste("~ 1 +", paste(bars, collapse = " + ")))
    }
  }
  resp <- if (identical(fam_name, "beta"))
    "survival ~ time(duration) + temp(temp)"
  else
    "n_surv | trials(n_total) ~ time(duration) + temp(temp)"
  structure(
    list(
      response = stats::as.formula(resp),
      sub_formulas = list(
        low   = stats::as.formula(paste("low   ~", rhs(low, shape_defaults[["low"]]))),
        up    = stats::as.formula(paste("up    ~", rhs(up, shape_defaults[["up"]]))),
        log_k = stats::as.formula(paste("log_k ~", rhs(k, shape_defaults[["k"]]))),
        CTmax = stats::as.formula(paste("CTmax ~", rhs(ctmax))),
        log_z = stats::as.formula(paste("log_z ~", rhs(z)))
      ),
      env = parent.frame()
    ),
    class = "tls_formula"
  )
}

#' Fit the 4PL thermal-load-sensitivity model by maximum likelihood (TMB)
#'
#' The frequentist analogue of `bayesTLS::fit_4pl()`. Consumes [standardize_data()]
#' output and fits the single-stage 4PL thermal-load-sensitivity model, parameterised
#' directly in CTmax and thermal sensitivity (z), via the freqTLS TMB engine.
#' Returns a `freq_tls` workflow object; uncertainty (Wald / profile / bootstrap)
#' is computed on demand by the quantity analogues ([tls()], `confint()`).
#'
#' @section Experimental software:
#' **Use freqTLS at your own risk.** Results and APIs may be incorrect or
#' change. Users are responsible for checking their data, design, model
#' specification, convergence, identifiability, diagnostics, and
#' interpretation. Important analyses should be independently refitted and
#' cross-checked with [bayesTLS](https://daniel1noble.github.io/bayesTLS/)
#' ([source repository](https://github.com/daniel1noble/bayesTLS)). Agreement
#' is a cross-check, not proof of correctness; shared data or model errors can
#' make both packages agree.
#'
#' @param data Output of [standardize_data()]. The current function records
#'   input units there; for data created by an older release with a non-minute
#'   standardized-unit marker, `fit_4pl()` converts durations to minutes and
#'   reports the conversion. Beta data standardized by bayesTLS 1.3.0 can
#'   supply the `censored` column and lower `detection_limit` metadata for the
#'   same left-censored likelihood.
#' @param ctmax,z,up,low,k,by Direct-mode formula interface; see
#'   [make_4pl_formula()]. `by` gives fixed cell means for both `ctmax` and `z`.
#'   When `ctmax` and `z` are both supplied, their fixed-effect right-hand sides
#'   may use different fixed predictors. Their optional random-intercept
#'   terms may differ.
#' @param threshold `"relative"` (default; CTmax/z at the curve midpoint) or
#'   `"absolute"` (at the `p`-survival level). The fitting backbone currently
#'   accepts only `"relative"`; obtain absolute-threshold quantities post fit
#'   with [tls()] and `target_surv = "absolute"`.
#' @param p Survival level for the absolute threshold (default 0.5).
#' @param t_ref Positive reference exposure time at which CTmax is reported,
#'   in minutes. When `NULL` (the default), it is `60` minutes (one hour).
#'   [standardize_data()] converts the input duration to minutes; supply a
#'   numeric value such as `240` for a non-hour reference.
#' @param bounds Finite ordered range for estimated asymptotes, contained in
#'   `[0, 1]`. Defaults to `c(0, 1)`. The bayesTLS aliases `lower` and `upper`
#'   can set either endpoint separately; they cannot be combined with a custom
#'   `bounds` value.
#' @param fixed_low Optional exact value for the constant lower asymptote. It
#'   must lie in `bounds` and remain below the estimated upper band. This and
#'   the other asymptote controls are trailing named arguments, preserving the
#'   existing positional interface.
#' @param fixed_up Optional exact value for the constant upper asymptote. It
#'   must lie in `bounds` and remain above the estimated lower band. Fix both to
#'   fit a two-parameter logistic curve.
#' @param data2 Named list containing known covariance matrices referenced by
#'   `gr(group, cov = A)` in `ctmax` or `z`.
#' @param compat Defaults to `"freqTLS"`. With `"bayesTLS_1.3.0"`, omitted
#'   shapes gain a `temp_c` slope. They inherit the fixed predictors from
#'   `ctmax`, or from `z` when `ctmax` is omitted, crossed with `temp_c`.
#'   An explicit formula or fixed asymptote takes precedence.
#' @inheritParams make_4pl_formula
#' @param lower,upper Optional bayesTLS-compatible aliases for the lower and
#'   upper endpoints of `bounds`; omitted endpoints retain 0 and 1. These
#'   aliases cannot be combined with a non-default `bounds` value.
#' @param fix_asymptotes Bayesian-style asymptote pinning. `TRUE` fixes both
#'   to the padded edges of the disjoint bands; `"low"` or `"up"` fixes one,
#'   and a named numeric vector fixes selected values within their bands.
#' @param family `"beta_binomial"` (default for counts), `"binomial"`, or
#'   `"beta"`. `NULL` picks beta for a proportion response, else beta-binomial.
#' @param method Default interval method for downstream extraction
#'   (`"profile"`, `"wald"`, or `"bootstrap"`); stored in the object.
#' @param priors Optional Normal penalties on named fixed coefficients, as in
#'   [fit_tls()]. See `vignette("priors")`.
#' @param curve The mean-curve family, as in [fit_tls()].
#' @param start Initial values passed to the engine [fit_tls()].
#' @param control A list containing optional `optimizer` controls for
#'   [stats::nlminb()] and an optional logical `trace` flag. Optimizer settings
#'   must be finite numeric values in their valid ranges; `scale` may be a
#'   positive numeric vector passed to `nlminb()`, while `scale.init` is a
#'   scalar. `abs.tol = 0` disables the absolute convergence check. Integer
#'   controls must fit R's integer range. Bayesian HMC controls such as
#'   `adapt_delta` and
#'   `max_treedepth` are rejected because freqTLS does not run a sampler.
#' @param trace Logical scalar; print optimiser progress. `NA` and non-logical
#'   values are rejected.
#' @param quiet Logical; suppress diagnostic messages and warnings from the
#'   underlying fit when `TRUE`.
#' @param ... Recognized bayesTLS-only fitting arguments are rejected with
#'   guidance because freqTLS does not run Bayesian sampling. Use formulas for
#'   random-intercept structure and `start`, `control`, and `quiet` for the
#'   maximum-likelihood optimizer.
#' @return A `freq_tls` workflow with `$call`, `$fit` (the engine fit), `$data`,
#'   `$formula`, and `$meta` (threshold, t_ref, bounds, temp_mean, response_type,
#'   family, grouped, moderators, method).
#' @section Matching a grouped constant-shape fit:
#' Use explicit cell-mean formulas for the midpoint coordinates and set all
#' three shape formulas to `~ 1` in both packages. For example,
#' `bayesTLS::fit_4pl(std, ctmax = ~ 0 + group, z = ~ 0 + group, low = ~ 1, up = ~ 1, k = ~ 1)`
#' matches the corresponding constant-shape specification in freqTLS.
#'
#' @section Before interpretation:
#' Run [check_tls()] before interpreting the fit. It gives a concrete recovery
#' action for each data-adequacy warning; `vignette("profile-likelihood")`
#' explains open profiles and the fit-specific bootstrap / Wald fallback.
#'
#' @seealso [standardize_data()], [make_4pl_formula()], [fit_tls()], [check_tls()]
#' @examples
#' raw <- simulate_tls(family = "binomial", times = c(30, 60, 120, 240, 480),
#'                     CTmax = 36, z = 4, tref = 60, seed = 1)
#' dat <- standardize_data(
#'   raw, temp = "temp", duration = "duration",
#'   n_total = "total", n_surv = "survived", duration_unit = "minutes"
#' )
#' fit <- fit_4pl(
#'   dat, family = "binomial", t_ref = 60, method = "wald", quiet = TRUE
#' )
#' coef(fit)
#' fit_2pl <- fit_4pl(
#'   dat, family = "binomial", t_ref = 60, fixed_low = 0, fixed_up = 1,
#'   quiet = TRUE
#' )
#' @export
fit_4pl <- function(data,
                    ctmax = NULL, z = NULL, up = NULL, low = NULL, k = NULL,
                    by = NULL,
                    threshold = c("relative", "absolute"),
                    p = 0.5, t_ref = NULL, bounds = c(0, 1),
                    family = NULL,
                    method = c("profile", "wald", "bootstrap"),
                    start = NULL, control = list(), trace = FALSE,
                    quiet = FALSE, ...,
                    fixed_low = NULL, fixed_up = NULL,
                    fix_asymptotes = NULL,
                    lower = NULL, upper = NULL, data2 = NULL,
                    compat = c("freqTLS", "bayesTLS_1.3.0"),
                    temp_effects = NULL, random_effects = NULL,
                    curve = "loglogistic", priors = NULL) {
  call <- match.call()
  compat <- match.arg(compat)
  dots <- list(...)
  control <- tdt_validate_optimizer_control(control)
  trace <- tdt_validate_trace(trace)
  if (length(dots)) {
    dot_names <- names(dots)
    if (is.null(dot_names)) dot_names <- rep("", length(dots))
    recognised <- c("prior", "chains",
                    "iter", "warmup", "cores",
                    "seed", "backend", "init", "file", "file_refit",
                    "fit", "mid", "censored")
    supplied_recognised <- unique(dot_names[nzchar(dot_names) &
                                               dot_names %in% recognised])
    if (length(supplied_recognised)) {
      cli::cli_abort(c(
        "Recognized bayesTLS fitting arguments are not used by freqTLS: {.val {supplied_recognised}}.",
        i = "freqTLS fits by maximum likelihood. Put supported random intercepts inside the ctmax, z, low, or k formulas; use bounds and fixed_low/fixed_up for asymptotes; use start and control for optimization."
      ))
    }
    unknown <- unique(dot_names[!nzchar(dot_names) | !dot_names %in% recognised])
    if (length(unknown)) {
      unknown[!nzchar(unknown)] <- "<unnamed>"
      cli::cli_abort("Argument{?s} {.val {unknown}} not recognized by freqTLS.")
    }
  }
  if (!is.null(lower) || !is.null(upper)) {
    default_bounds <- is.numeric(bounds) && length(bounds) == 2L &&
      all(is.finite(bounds)) && identical(as.numeric(bounds), c(0, 1))
    if (!default_bounds) {
      cli::cli_abort(c(
        "{.arg lower}/{.arg upper} cannot be combined with {.arg bounds}.",
        i = "Supply one bound specification."
      ))
    }
    for (nm in c("lower", "upper")) {
      value <- if (nm == "lower") lower else upper
      if (!is.null(value) &&
          (!is.numeric(value) || length(value) != 1L || !is.finite(value) ||
           value < 0 || value > 1)) {
        cli::cli_abort("{.arg {nm}} must be one finite number in [0, 1].")
      }
    }
    bounds <- c(
      if (is.null(lower)) bounds[[1L]] else lower,
      if (is.null(upper)) bounds[[2L]] else upper
    )
    if (bounds[[1L]] >= bounds[[2L]]) {
      cli::cli_abort(paste0(
        "Mapped {.arg lower}/{.arg upper} values must define a ",
        "finite, strictly ordered range."
      ))
    }
  }
  threshold <- match.arg(threshold)
  method <- match.arg(method)
  if (!is.numeric(p) || length(p) != 1L || !is.finite(p) || p <= 0 || p >= 1) {
    cli::cli_abort("{.arg p} must be one finite survival probability strictly between 0 and 1.")
  }

  meta_in <- attr(data, "tdt_meta")
  if (is.null(meta_in))
    cli::cli_abort(c(
      "{.arg data} must be the output of {.fn standardize_data}.",
      i = "Call {.code fit_4pl(standardize_data(raw, ...), ...)}."
    ))

  duration_unit <- meta_in$duration_unit
  if (is.null(duration_unit)) {
    cli::cli_abort("Standardized data must record their duration unit. Recreate them with {.fn standardize_data}.")
  }
  if (!identical(duration_unit, "minutes")) {
    multiplier <- tls_minutes_multiplier(duration_unit)
    cli::cli_inform("Converting standardized {.val {duration_unit}} durations to minutes for {.fn fit_4pl}.")
    data$duration <- data$duration * multiplier
    data$logd <- log10(data$duration)
    meta_in$duration_unit <- "minutes"
    attr(data, "tdt_meta") <- meta_in
  }
  t_ref <- tls_resolve_tref(t_ref, meta_in)

  if (is.null(family))
    family <- if (identical(meta_in$response_type, "proportion"))
      "beta" else "beta_binomial"
  fam_name <- if (is.character(family)) family[1L] else family$family

  if (!identical(threshold, "relative"))
    cli::cli_abort(c(
      "{.code threshold = \"absolute\"} is not yet wired into the TMB backbone.",
      i = "Fit with {.code threshold = \"relative\"} (the default), then use {.fn extract_tdt} with {.code target_surv = \"absolute\"} for post-fit absolute-threshold quantities."
    ))

  fixed_from_compat <- tls_resolve_fix_asymptotes(fix_asymptotes, bounds)
  if ((!is.null(fixed_from_compat$low) || !is.null(fixed_from_compat$up)) &&
      (!is.null(fixed_low) || !is.null(fixed_up))) {
    cli::cli_abort("{.arg fix_asymptotes} cannot be combined with {.arg fixed_low} or {.arg fixed_up}.")
  }
  if (!is.null(fixed_from_compat$low)) fixed_low <- fixed_from_compat$low
  if (!is.null(fixed_from_compat$up)) fixed_up <- fixed_from_compat$up
  censoring <- tls_workflow_censoring(data, meta_in)
  left_censored_arg <- censoring$left_censored
  censor_limit_arg <- censoring$censor_limit

  tls_validate_fit_by(by)
  if (length(by)) tdt_check_columns(data, by, "moderator columns")
  direct <- !is.null(ctmax) || !is.null(z)
  if (identical(compat, "bayesTLS_1.3.0") && is.null(by) &&
      (direct || is.null(temp_effects))) {
    inherited <- tls_compat_shape_formula(ctmax %||% z, data)
    if (is.null(low) && is.null(fixed_low)) low <- inherited
    if (is.null(up) && is.null(fixed_up)) up <- inherited
    if (is.null(k)) k <- inherited
  }
  if (is.null(low) && !is.null(fixed_low)) low <- ~1
  if (is.null(up) && !is.null(fixed_up)) up <- ~1
  ff <- make_4pl_formula(
    ctmax = ctmax, z = z, up = up, low = low, k = k, by = by, family = fam_name,
    temp_effects = temp_effects, random_effects = random_effects
  )
  fit <- fit_tls(ff, data = data, family = fam_name, tref = t_ref,
                 start = start, control = control, trace = trace, quiet = quiet,
                 left_censored = left_censored_arg,
                 censor_limit = censor_limit_arg,
                 bounds = bounds, fixed_low = fixed_low,
                 fixed_up = fixed_up, data2 = data2, curve = curve, priors = priors)

  moderators <- by
  if (is.null(moderators) && direct) {
    fixed_vars <- unique(unlist(lapply(fit$fixed_terms, all.vars)))
    moderators <- setdiff(fixed_vars, c("temp_c", "temp"))
    if (!length(moderators)) moderators <- NULL
  }
  out <- list(
    call = call,
    fit = fit,
    data = data,
    formula = ff,
    meta = list(
      threshold     = threshold,
      p             = p,
      t_ref         = t_ref,
      bounds        = bounds,
      fixed_low     = fixed_low,
      fixed_up      = fixed_up,
      fix_asymptotes = c(
        if (!is.null(fixed_low)) c(low = fixed_low),
        if (!is.null(fixed_up)) c(up = fixed_up)
      ),
      temp_mean     = meta_in$temp_mean,
      duration_unit = meta_in$duration_unit,
      input_duration_unit = meta_in$input_duration_unit,
      response_type = meta_in$response_type,
      family        = fam_name,
      grouped       = isTRUE(fit$data_summary$grouped),
      moderators    = moderators,
      method        = method
    )
  )
  class(out) <- "freq_tls"
  out
}

tls_validate_fit_by <- function(by) {
  if (!is.null(by) && (!is.character(by) || !length(by) || anyNA(by) ||
                      any(!nzchar(by)) || anyDuplicated(by))) {
    cli::cli_abort("{.arg by} must name one or more distinct, non-missing moderator columns.")
  }
}

# Cross fixed midpoint predictors with temperature without carrying their
# random intercepts onto the shape coordinates.
tls_compat_shape_formula <- function(midpoint, data) {
  if (is.null(midpoint)) return(~temp_c)
  if (!inherits(midpoint, "formula")) {
    cli::cli_abort("{.arg ctmax} and {.arg z} must be one-sided formulas or {.code NULL}.")
  }
  terms <- tls_flatten_plus(tls_formula_rhs(midpoint))
  terms <- terms[!vapply(terms, tls_is_re_bar, logical(1))]
  if (!length(terms)) return(~temp_c)
  fixed <- stats::terms(stats::reformulate(vapply(terms, deparse1, character(1))))
  labels <- attr(fixed, "term.labels")
  if (!length(labels)) return(~temp_c)
  variable <- all.vars(fixed)
  single_factor <- length(labels) == 1L && identical(labels, variable) &&
    (is.factor(data[[variable]]) || is.character(data[[variable]]))
  rhs <- paste(labels, collapse = " + ")
  if (attr(fixed, "intercept") == 0L || single_factor) {
    stats::as.formula(paste0("~ 0 + ", rhs, " + temp_c:(", rhs, ")"))
  } else {
    stats::as.formula(paste0("~ (", rhs, ") * temp_c"))
  }
}

# Translate the bayesTLS 1.3.0 standardized-data convention at the workflow
# boundary. Both input formats signpost the same fitted lower-tail likelihood.
tls_workflow_censoring <- function(data, meta) {
  native <- meta[["has_left_censoring"]]
  legacy <- meta[["censored"]]
  spec <- meta[["detection_limit"]]
  flags <- data[["censored"]]
  for (field in c("has_left_censoring", "censored")) {
    value <- meta[[field]]
    if (!is.null(value) &&
        (!is.logical(value) || length(value) != 1L || is.na(value))) {
      cli::cli_abort("Standardized data have invalid {.field {field}} metadata; recreate them with {.fn standardize_data}.")
    }
  }

  native_columns <- c("left_censored", "censor_limit")
  has_native <- native_columns %in% names(data)
  if (is.null(native) && any(has_native)) {
    cli::cli_abort(c(
      "Standardized data contain censoring-named columns but no censoring metadata.",
      i = "Recreate the data with the current {.fn standardize_data} and supply {.arg left_censored} and {.arg censor_limit} explicitly."
    ))
  }
  out <- list(left_censored = NULL, censor_limit = NULL)
  if (isTRUE(native)) {
    if (!all(has_native)) {
      cli::cli_abort("Standardized data record left censoring but are missing {.field left_censored} or {.field censor_limit}.")
    }
    out <- as.list(data[native_columns])
  }

  flagged <- (is.character(flags) || is.factor(flags)) &&
    any(flags %in% c("left", "right", "interval"))
  if (!isTRUE(legacy) && is.null(spec) && !flagged) return(out)
  if ((is.character(flags) || is.factor(flags)) &&
      any(flags %in% c("right", "interval"))) {
    cli::cli_abort("Right and interval censoring are not supported by freqTLS.")
  }
  if (!isTRUE(legacy) || is.null(spec)) {
    cli::cli_abort(c(
      "The bayesTLS standardized censoring flags need {.field censored} and {.field detection_limit} metadata.",
      i = "Recreate the data with {.fn standardize_data} using the instrument's lower {.arg detection_limit}."
    ))
  }
  if (!(is.character(flags) || is.factor(flags)) || length(flags) != nrow(data) ||
      !all(flags %in% c("left", "none"))) {
    cli::cli_abort("The bayesTLS {.field censored} column must mark every observation as {.val left} or {.val none}.")
  }
  left <- flags == "left"
  limit <- tls_resolve_lower_detection_limit(spec, data)
  if (isTRUE(native) &&
      (!identical(out$left_censored, left) ||
       !isTRUE(all.equal(out$censor_limit, limit, check.attributes = FALSE)))) {
    cli::cli_abort("The freqTLS and bayesTLS censoring flags or detection limits conflict in the standardized data.")
  }
  list(left_censored = left, censor_limit = limit)
}

#' @export
print.freq_tls <- function(x, ...) {
  m <- x$meta
  cat("<freq_tls>\n")
  cat(sprintf("  Data:    %d rows; %d temperatures; %d durations\n",
              nrow(x$data), length(unique(x$data$temp)),
              length(unique(x$data$duration))))
  cat(sprintf("  T_bar:   %.2f\n", m$temp_mean))
  cat(sprintf("  Family:  %s (%s threshold, t_ref = %g %s)\n",
              m$family, m$threshold, m$t_ref, m$duration_unit %||% "units"))
  if (!is.null(m$moderators))
    cat(sprintf("  By:      %s\n", paste(m$moderators, collapse = ", ")))
  if (!is.null(x$fit$priors)) cat("  Estimation: penalized (MAP)\n")
  conv <- x$fit$convergence
  cat(sprintf("  Fit:     %s (pdHess = %s)%s\n",
              if (isTRUE(conv$code == 0)) "converged" else "NOT converged",
              isTRUE(conv$pdHess),
              if (is.null(x$fit$priors)) paste0("; default CI method = ", m$method) else ""))
  sf <- x$formula$sub_formulas
  formula_text <- function(handle) {
    if (is.null(sf[[handle]])) return("~ 1")
    paste("~", deparse1(sf[[handle]][[3L]]))
  }
  cat(sprintf("  Model:   low %s; up %s; k %s\n",
              formula_text("low"), formula_text("up"), formula_text("log_k")))
  for (detail in tls_fit_print_details(x$fit)) cat("  ", detail, "\n", sep = "")
  invisible(x)
}

# S3 generics delegate from the freq_tls workflow to its engine fit, so
# coef()/logLik()/vcov()/nobs()/confint()/summary() work on the object
# fit_4pl() returns.

#' @importFrom stats coef
#' @export
coef.freq_tls <- function(object, ...) stats::coef(object$fit, ...)

#' @importFrom stats logLik
#' @export
logLik.freq_tls <- function(object, ...) stats::logLik(object$fit, ...)

#' @importFrom stats vcov
#' @export
vcov.freq_tls <- function(object, ...) stats::vcov(object$fit, ...)

#' @importFrom stats nobs
#' @export
nobs.freq_tls <- function(object, ...) stats::nobs(object$fit, ...)

#' @importFrom stats confint
#' @export
confint.freq_tls <- function(object, ...) stats::confint(object$fit, ...)

#' @export
summary.freq_tls <- function(object, ...) {
  out <- summary(object$fit, ...)
  out$call <- object$call %||% out$call
  out$temp_mean <- object$meta$temp_mean
  out$duration_unit <- object$meta$duration_unit %||% "minutes"
  sf <- object$formula$sub_formulas
  formula_text <- function(handle) {
    if (is.null(sf[[handle]])) return("~ 1")
    paste("~", deparse1(sf[[handle]][[3L]]))
  }
  out$model_formulas <- c(
    low = formula_text("low"), up = formula_text("up"),
    k = formula_text("log_k")
  )
  out
}

#' @export
ranef.freq_tls <- function(object, ...) ranef(object$fit, ...)
