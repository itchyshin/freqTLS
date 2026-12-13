#' Fit a single-stage thermal-load-sensitivity model by maximum likelihood
#'
#' `fit_tls()` fits a descending thermal-survival model to binomial or
#' beta-binomial counts, or to continuous proportions with the Beta family.
#' The default mean curve is the four-parameter log-logistic curve; log-normal
#' and two Weibull curves are opt-in alternatives. The model uses `CTmax` (the
#' critical thermal maximum at reference time `tref`) and `z` (thermal
#' sensitivity, degrees Celsius per decade of duration) as direct coordinates,
#' so both headline quantities can be profiled. Survival is a function of
#' `log10(duration)`, with its midpoint moving through `CTmax` and `z`. The
#' default curve preserves the matched bayesTLS benchmark; optional curves use
#' curve-specific steepness scales `k` (see `vignette("model-math")`). The
#' thermal-load-sensitivity modelling framework was introduced by Daniel W. A.
#' Noble, Pieter A. Arnold, Shinichi Nakagawa, and Patrice Pottier in
#' [bayesTLS](https://daniel1noble.github.io/bayesTLS/).
#'
#' There are two equivalent interfaces. In the **column interface**, columns are
#' referenced with tidy evaluation: pass the bare column names of `data` (as in
#' `dplyr`), not strings. In the **formula interface**, pass a [tls_bf()] object
#' as `x` and the data frame as `data`; the brms/drmTMB-style grammar names the
#' response, the two axes, and the `CTmax` / `log_z` predictors. Both interfaces
#' feed the same likelihood engine, so a grouped formula fit and the matching
#' `group =` column fit are numerically identical.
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
#' @param x Either a data frame (column interface) or a `tls_formula` from
#'   [tls_bf()] (formula interface). For back-compatibility the first argument is
#'   still positional, so `fit_tls(my_data, y = survived, ...)` continues to
#'   work.
#' @param data Used only in the formula interface: the data frame the
#'   [tls_bf()] columns are resolved against. Ignored in the column interface
#'   (where the data frame is `x`).
#' @param y <[`data-masked`][rlang::args_data_masking]> Column of successes
#'   (survivors), or, for the `beta` family, the response proportion in
#'   `(0, 1)`.
#' @param n <[`data-masked`][rlang::args_data_masking]> Column of trials (total
#'   individuals). Required for the binomial and beta-binomial families; omit it
#'   for the `beta` family, whose response is already a proportion.
#' @param time <[`data-masked`][rlang::args_data_masking]> Column of exposure
#'   durations in minutes; used as
#'   `log10(duration)` internally.
#' @param temp <[`data-masked`][rlang::args_data_masking]> Column of assay
#'   temperatures (degrees C).
#' @param group <[`data-masked`][rlang::args_data_masking]> Optional grouping
#'   column. When supplied, each group gets its own direct, profile-able `CTmax`
#'   and `z` with shared `low`, `up`, and `k`. Defaults to `NULL` (a single
#'   ungrouped fit).
#' @param left_censored Optional non-missing logical vector marking Beta
#'   observations known only to lie below a detection limit. Supply it together
#'   with `censor_limit`; zero responses are never treated as censored
#'   automatically. On flagged rows `y` is a finite placeholder and the fit
#'   uses the probability below the limit.
#' @param censor_limit Numeric scalar or one value per observation giving the
#'   explicit lower detection limit for `left_censored` Beta observations.
#'   Use `NA` for rows without a limit.
#'   Values must be finite and strictly between 0 and 1.
#' @param bounds Finite ordered lower and upper limits for the asymptotes.
#'   Defaults to `c(0, 1)`.
#' @param fixed_low Optional exact natural-scale value for the constant lower
#'   asymptote. It must stay below the estimated upper band.
#' @param fixed_up Optional exact natural-scale value for the constant upper
#'   asymptote. It must stay above the estimated lower band. Fix both for a 2PL.
#' @param data2 Optional named list of known covariance matrices for formula
#'   terms such as `(1 | gr(species, cov = A))`. Supply each referenced matrix
#'   under its formula name, e.g. `list(A = A)`. Rows and columns must have
#'   matching names that cover all observed levels of the grouping factor.
#'   The fitted variance component multiplies the supplied covariance by
#'   `sigma^2`; the matrix scale is retained.
#' @param family One of `"beta_binomial"` (default), `"binomial"`, or `"beta"`
#'   (a continuous proportion in `(0, 1)`), or a `tls_family` object from
#'   [beta_binomial_tls()] / [binomial_tls()] / [beta_tls()].
#' @param priors Optional data frame of independent Normal penalties on
#'   named fixed coefficients. Columns are `parameter` (CTmax or log_z),
#'   `term` (exact design-matrix column), `mean` and positive `sd`.
#'   `NULL` fits by prior-free maximum likelihood. Penalized fits support
#'   point estimates and point predictions. See `vignette("priors")`.
#' @param curve Mean-survival curve: `"loglogistic"` (default), `"lognormal"`,
#'   `"weibull1"`, or `"weibull2"`. This selects the curve shape independently
#'   of the response family. All curves use `mid` for the halfway point between
#'   `low` and `up`, so `CTmax` and `z` retain their relative-midpoint meaning.
#' @param tref Reference time at which `CTmax` is defined, in minutes. When
#'   `NULL` (the default), it is `60` minutes (one hour). Use
#'   [standardize_data()] to convert a raw duration column before fitting;
#'   bare formula/column data must already use minutes.
#' @param start Optional named list of starting values on the internal
#'   (unconstrained) scale, overriding the defaults. Names must match the
#'   parameters in `src/profile_tls.cpp` (`beta_low`, `beta_up`, `beta_logk`,
#'   `beta_CT`, `beta_logz`, `log_phi`). With no supplied start, an ungrouped
#'   fixed-effect log-logistic count fit can also try a start based on empirical
#'   survival logits when CTmax, z, and k are shared.
#' @param control List of optimiser controls; `optimizer` is passed to
#'   [stats::nlminb()]'s `control`, and `trace` toggles optimiser output.
#'   Optimizer settings must be finite numeric values in their valid ranges;
#'   `scale` may be a positive numeric vector and is passed to `nlminb()`;
#'   `scale.init` is one positive scalar, and `abs.tol = 0` disables the
#'   absolute convergence check. Integer controls must fit R's integer range.
#'   Unrecognised controls and Bayesian
#'   HMC settings such as `adapt_delta` and `max_treedepth` are rejected.
#' @param trace Logical scalar; print optimiser progress. `NA` and non-logical
#'   values are rejected. `TRUE` also enables `control$trace`.
#' @param quiet Logical; if `TRUE`, suppress freqTLS's own data-adequacy and
#'   identifiability diagnostic warnings and messages (the few-groups, beta
#'   boundary-clamp, and same-grouping notes). Genuine errors and optimiser
#'   warnings still surface, and [check_tls()] reports the diagnostics on demand.
#'   Default `FALSE`.
#'
#' @return An object of class `c("profile_tls", "tls_fit")`: a list with the
#'   call, the resolved `family`, `tref`, `group_levels`, a `data_summary`, the
#'   internal-scale estimate `par`, an `estimates` data frame of natural-scale
#'   parameters with standard errors, the `vcov` of the internal coordinates,
#'   the `logLik`, residual `df`, `AIC`, a `convergence` list
#'   (`code`/`pdHess`/`message`), the `name_map`, and the underlying TMB `obj`,
#'   optimiser `opt`, and `sdreport`. `$curve` records the selected mean curve.
#'   For penalized fits, `$priors` records the resolved specification and
#'   `$data_logLik` records the unpenalized marginal log-likelihood at the MAP
#'   estimate. See [diagnose_tdt_fit()] for that diagnostic.
#'
#' @section Before interpretation:
#' Run [check_tls()] on the fitted object. Its help page maps every
#' data-adequacy warning to a concrete design or analysis response.
#' `vignette("profile-likelihood")` explains open profiles and their method-
#' specific fallbacks: bootstrap for fixed-effects fits and Wald for random-
#' effects fits.
#'
#' @seealso [check_tls()], [confint.profile_tls()]
#'
#' @examples
#' d <- simulate_tls(family = "binomial", times = c(30, 60, 120, 240, 480),
#'                   CTmax = 36, z = 4, tref = 60, seed = 1)
#' fit <- fit_tls(d, y = survived, n = total, time = duration, temp = temp,
#'                family = "binomial", tref = 60)
#' fit$estimates
#'
#' # The same fit through the formula interface:
#' fit2 <- fit_tls(
#'   tls_bf(survived | trials(total) ~ time(duration) + temp(temp)),
#'   data = d, family = "binomial", tref = 60
#' )
#'
#' @export
fit_tls <- function(x, y, n, time, temp, group = NULL,
                    family = c("beta_binomial", "binomial", "beta"),
                    tref = NULL, start = NULL, control = list(),
                    trace = FALSE, quiet = FALSE, data = NULL,
                    left_censored = NULL, censor_limit = NULL,
                    bounds = c(0, 1), fixed_low = NULL, fixed_up = NULL,
                    curve = "loglogistic", data2 = NULL, priors = NULL) {
  call <- match.call()
  if (!is.null(data2) &&
      (!is.list(data2) || is.data.frame(data2) ||
       (length(data2) && (is.null(names(data2)) || anyNA(names(data2)) ||
                          any(!nzchar(names(data2))))))) {
    cli::cli_abort("{.arg data2} must be a named list.")
  }
  control <- tdt_validate_optimizer_control(control)
  trace <- tdt_validate_trace(trace)
  left_censored_q <- rlang::enquo(left_censored)
  censor_limit_q <- rlang::enquo(censor_limit)

  fam <- resolve_tls_family(family)
  curve <- tls_validate_curve(curve)
  b4 <- tls_validate_shape_bounds(bounds)
  fixed_low <- tls_validate_fixed_asymptote(fixed_low, "fixed_low", bounds)
  fixed_up <- tls_validate_fixed_asymptote(fixed_up, "fixed_up", bounds)
  if (!is.null(fixed_low) && !is.null(fixed_up) && fixed_low >= fixed_up) {
    cli::cli_abort("Fixed asymptotes must satisfy {.code low < up}.")
  }
  if (!is.null(fixed_low) && is.null(fixed_up) && fixed_low >= b4$up_min) {
    cli::cli_abort("{.arg fixed_low} must stay below the estimated {.arg up} band to preserve {.code low < up}.")
  }
  if (!is.null(fixed_up) && is.null(fixed_low) &&
      fixed_up < b4$low_min + b4$low_w) {
    cli::cli_abort("{.arg fixed_up} must stay above the estimated {.arg low} band to preserve {.code low < up}.")
  }

  # When `quiet`, suppress freqTLS's own diagnostic warnings/messages (run
  # check_tls() for them on demand); genuine errors and optimiser warnings still
  # surface.
  maybe_quiet <- function(expr) {
    if (isTRUE(quiet)) suppressWarnings(suppressMessages(expr)) else expr
  }

  # ---- resolve inputs: formula interface vs. column interface ---------------
  # The first argument `x` is polymorphic: a `tls_formula` from tls_bf() selects
  # the formula interface; a data frame selects the column interface. Both paths
  # converge on the same resolved vectors (y_v/n_v/time_v/temp_v), a `design`
  # list (X_CT/X_logz/levels/grouped), and `group_v` for diagnostics.
  if (inherits(x, "tls_formula")) {
    if (is.null(data)) {
      cli::cli_abort(c(
        "The formula interface needs a {.arg data} frame.",
        i = "Call {.code fit_tls(tls_bf(...), data = your_data, ...)}."
      ))
    }
    spec <- tls_parse_formula(x, data, quiet = quiet)
    tdt_meta <- attr(data, "tdt_meta")
    temp_center <- tdt_meta$temp_mean %||% {
      if (all(c("temp", "temp_c") %in% names(data))) {
        delta <- unique(as.numeric(data$temp) - as.numeric(data$temp_c))
        if (length(delta) == 1L && is.finite(delta)) delta else NULL
      } else NULL
    }
    y_v <- spec$y
    n_v <- spec$n
    time_v <- spec$time
    temp_v <- spec$temp
    # Single-factor grouping (`CTmax ~ group`) reconstructs the per-row labels so
    # the group-aware diagnostics, `diag_data`, and plots match the column
    # interface. A general multi-predictor design has no single grouping label,
    # so this is NULL there; the fit itself is unaffected (it uses the design
    # matrices below).
    group_v <- spec$group
    design <- list(
      X_CT = spec$X_CT, X_logz = spec$X_logz,
      X_low = spec$X_low, X_up = spec$X_up, X_logk = spec$X_logk,
      levels = spec$levels, grouped = spec$grouped,
      temp_variable = spec$temp_variable,
      fixed_terms = spec$fixed_terms,
      shape_terms = spec$shape_terms,
      shape_profileable = spec$shape_profileable,
      fixed_model_terms = spec$fixed_model_terms,
      shape_model_terms = spec$shape_model_terms,
      re = spec$re,
      re_logz = spec$re_logz,
      re_low = spec$re_low,
      re_logk = spec$re_logk
    )
  } else {
    if (!is.data.frame(x)) {
      cli::cli_abort(c(
        "{.arg x} must be a data frame (column interface) or a {.cls tls_formula} from {.fn tls_bf} (formula interface).",
        i = "Got {.cls {class(x)}}."
      ))
    }
    data <- x
    tdt_meta <- attr(data, "tdt_meta")
    temp_center <- NULL

    # ---- tidy-eval the columns ----------------------------------------------
    y_q <- rlang::enquo(y)
    n_q <- rlang::enquo(n)
    time_q <- rlang::enquo(time)
    temp_q <- rlang::enquo(temp)
    group_q <- rlang::enquo(group)

    resolve_column <- function(quo, arg, optional = FALSE) {
      if (rlang::quo_is_missing(quo)) {
        if (isTRUE(optional)) return(NULL)
        example <- names(data)[1L]
        cli::cli_abort(c(
          "{.arg {arg}} must name a column in {.arg data}.",
          i = "Pass a bare column name, for example {.code {arg} = {example}}."
        ))
      }
      label <- rlang::as_label(quo)
      available <- paste(utils::head(names(data), 8L), collapse = ", ")
      tryCatch(
        rlang::eval_tidy(quo, data),
        error = function(e) {
          cli::cli_abort(c(
            "Could not resolve {.arg {arg}} = {.code {label}} in {.arg data}.",
            i = "Pass a bare data-column name. Available columns include: {.val {available}}."
          ))
        }
      )
    }

    y_v <- resolve_column(y_q, "y")
    n_v <- resolve_column(n_q, "n", optional = TRUE)
    time_v <- resolve_column(time_q, "time")
    temp_v <- resolve_column(temp_q, "temp")
    group_v <- if (rlang::quo_is_null(group_q)) {
      NULL
    } else {
      rlang::eval_tidy(group_q, data)
    }

    design <- build_tls_design(group_v, length(y_v))
  }

  resolve_optional <- function(quo, arg) {
    if (rlang::quo_is_null(quo)) return(NULL)
    tryCatch(
      rlang::eval_tidy(quo, data),
      error = function(e) {
        cli::cli_abort(c(
          "Could not resolve {.arg {arg}} in {.arg data}.",
          i = "Pass a bare data-column name, or a numeric scalar for {.arg censor_limit}."
        ))
      }
    )
  }
  left_censored_v <- resolve_optional(left_censored_q, "left_censored")
  censor_limit_v <- resolve_optional(censor_limit_q, "censor_limit")

  tref <- tls_resolve_tref(tref, tdt_meta)

  # `n` (trials) is optional for the beta family, whose response is already a
  # proportion: supply a dummy the beta likelihood ignores. The count families
  # still require it, with a clear error rather than a cryptic eval failure.
  n_obs <- length(y_v)
  if (is.null(n_v)) {
    if (identical(fam$family, "beta")) {
      n_v <- rep(1, n_obs)
    } else {
      cli::cli_abort("{.arg n} (trials) is required for the {.val {fam$family}} family.")
    }
  }

  for (nm in c("y", "n", "time", "temp")) {
    v <- get(paste0(nm, "_v"))
    if (!is.numeric(v)) {
      cli::cli_abort("Column {.arg {nm}} must be numeric.")
    }
  }
  lengths_ok <- all(c(length(n_v), length(time_v), length(temp_v)) == n_obs)
  if (!lengths_ok) {
    cli::cli_abort("{.arg y}, {.arg n}, {.arg time}, and {.arg temp} must have equal length.")
  }
  has_censor_flag <- !is.null(left_censored_v)
  has_censor_limit <- !is.null(censor_limit_v)
  if (!identical(has_censor_flag, has_censor_limit)) {
    cli::cli_abort("Supply {.arg left_censored} and {.arg censor_limit} together.")
  }
  if (has_censor_flag) {
    if (!identical(fam$family, "beta")) {
      cli::cli_abort("Left censoring is supported only with {.val family = \"beta\"}.")
    }
    if (!is.logical(left_censored_v) || length(left_censored_v) != n_obs ||
        anyNA(left_censored_v)) {
      cli::cli_abort("{.arg left_censored} must be a non-missing logical vector with one value per observation.")
    }
    censor_limit_v <- tls_validate_censor_limit(
      censor_limit_v, n_obs, left_censored_v
    )
    if (anyNA(y_v) || anyNA(n_v) || anyNA(time_v) || anyNA(temp_v)) {
      cli::cli_abort("{.arg y}, {.arg n}, {.arg time}, and {.arg temp} must not contain missing values.")
    }
    if (any(left_censored_v & !is.finite(y_v))) {
      cli::cli_abort("Flagged {.arg y} responses must be finite placeholder values.")
    }
    if (any(left_censored_v & tls_below_censor_limit(censor_limit_v, y_v))) {
      cli::cli_abort("For each left-censored observation, {.arg y} must be at or below {.arg censor_limit}; its response is a placeholder.")
    }
    if (any(!left_censored_v & tls_below_censor_limit(y_v, censor_limit_v))) {
      cli::cli_abort(c(
        "An exact Beta response is below its declared detection limit.",
        i = "Mark below-limit rows as {.arg left_censored} and supply a finite placeholder response."
      ))
    }
    censor_limit_v[is.na(censor_limit_v)] <- 0
  } else {
    left_censored_v <- rep(FALSE, n_obs)
    censor_limit_v <- rep(0, n_obs)
  }
  if (anyNA(y_v) || anyNA(n_v) || anyNA(time_v) || anyNA(temp_v)) {
    cli::cli_abort("{.arg y}, {.arg n}, {.arg time}, and {.arg temp} must not contain missing values.")
  }
  if (any(time_v <= 0)) {
    cli::cli_abort("{.arg time} (duration) must be strictly positive (it is log10-transformed).")
  }
  if (identical(fam$family, "beta")) {
    n_bad <- sum(y_v < 0 | y_v > 1)
    if (n_bad > 0L) {
      cli::cli_abort(c(
        "For the {.val beta} family the response must be a proportion in [0, 1].",
        i = "Found {n_bad} value{?s} outside [0, 1]; rescale the response to a proportion."
      ))
    }
    on_boundary <- (y_v <= 0 | y_v >= 1) & !left_censored_v
    if (any(on_boundary)) {
      eps <- 1e-6
      impossible_upper_clamp <- on_boundary & y_v >= 1 & has_censor_flag &
        censor_limit_v > 1 - eps
      if (any(impossible_upper_clamp)) {
        cli::cli_abort(c(
          "The exact boundary response at row {which(impossible_upper_clamp)[1]} cannot be clamped above its detection limit.",
          i = "Provide an exact interior measurement, or use {.fn standardize_data} with a smaller valid {.arg proportion_eps} if measurement precision supports it."
        ))
      }
      n_clamped <- sum(on_boundary)
      y_v[on_boundary] <- pmin(pmax(y_v[on_boundary], eps), 1 - eps)
      if (!isTRUE(quiet)) {
        cli::cli_warn(c(
          "Clamped {n_clamped} boundary proportion{?s} (exactly 0 or 1) to ({eps}, {1 - eps}) for the beta likelihood.",
          i = "The beta density is undefined at 0 and 1; clamp inward, or model bounded counts with {.code family = \"beta_binomial\"}."
        ))
      }
    }
  } else if (any(y_v < 0) || any(n_v <= 0) || any(y_v > n_v)) {
    cli::cli_abort("Counts must satisfy {.code 0 <= y <= n} with {.code n > 0}.")
  }

  # ---- data-adequacy diagnostics --------------------------------------------
  # Emitted before fitting; the post-fit checks (7-8) are surfaced by
  # check_tls(). Never silent.
  maybe_quiet(check_tls_data(y = y_v, n = n_v, time = time_v, temp = temp_v,
                             group = group_v,
                             left_censored = left_censored_v,
                             censor_limit = censor_limit_v,
                             family_code = fam$family_code))

  # ---- design matrices ------------------------------------------------------
  ng <- length(design$levels)

  log_time <- log10(time_v)
  log10_tref <- log10(tref)

  # Random intercepts on CTmax and/or log_z (formula `(1|group)`); NULL for the
  # column interface and any fixed-only fit. Each `re_index*` is 0-based, length
  # n_obs. When a block is absent its b vector is empty and its log_sd is mapped
  # out, so the fit is byte-identical to the fixed-effects model; `random` names
  # only the active blocks (NULL when there are none).
  re_ct_terms <- lapply(tls_re_terms(design$re), tls_resolve_re_covariance, data2 = data2)
  re_spec <- if (length(re_ct_terms) <= 1L) {
    if (length(re_ct_terms)) re_ct_terms[[1L]] else NULL
  } else re_ct_terms
  re_logz_spec <- tls_resolve_re_covariance(design$re_logz, data2)
  re_random <- character(0)
  re_index_CT <- matrix(-1L, nrow = n_obs, ncol = max(1L, length(re_ct_terms)))
  re_sd_index_CT <- integer(0)
  b_CT_start <- numeric(0)
  log_sd_CT_start <- numeric(0)
  if (length(re_ct_terms)) {
    offset <- 0L
    for (j in seq_along(re_ct_terms)) {
      term <- re_ct_terms[[j]]
      re_index_CT[, j] <- as.integer(term$index) + offset
      re_sd_index_CT <- c(re_sd_index_CT, rep.int(j - 1L, term$n))
      b_CT_start <- c(b_CT_start, rep(0, term$n))
      offset <- offset + term$n
    }
    log_sd_CT_start <- rep(0, length(re_ct_terms))
    re_random <- c(re_random, "b_CT")
  }
  # Retain the first-term alias for internal compatibility with single-term tools.
  re_index <- if (length(re_ct_terms)) as.integer(re_ct_terms[[1L]]$index) else rep(0L, n_obs)

  if (is.null(re_logz_spec)) {
    re_index_logz <- rep(0L, n_obs)
    b_logz_start <- numeric(0)
  } else {
    re_index_logz <- as.integer(re_logz_spec$index)
    b_logz_start <- rep(0, re_logz_spec$n)
    re_random <- c(re_random, "b_logz")
  }
  # Random intercepts on the shape coordinates low / log_k (not the upper asymptote
  # `up`, which has no random-intercept term). Same byte-identical guard: an empty b_*
  # vector + a mapped log_sd_* when the block is absent.
  re_low_spec <- design$re_low
  if (is.null(re_low_spec)) {
    re_index_low <- rep(0L, n_obs)
    b_low_start <- numeric(0)
  } else {
    re_index_low <- as.integer(re_low_spec$index)
    b_low_start <- rep(0, re_low_spec$n)
    re_random <- c(re_random, "b_low")
  }
  re_logk_spec <- design$re_logk
  if (is.null(re_logk_spec)) {
    re_index_logk <- rep(0L, n_obs)
    b_logk_start <- numeric(0)
  } else {
    re_index_logk <- as.integer(re_logk_spec$index)
    b_logk_start <- rep(0, re_logk_spec$n)
    re_random <- c(re_random, "b_logk")
  }
  if (length(re_random) == 0L) re_random <- NULL

  # Shape-parameter designs (low, up via disjoint bounds, log_k). Intercept-only
  # by default (a single column of ones) so the fit is byte-identical to the
  # shared-shape model; the formula interface may supply grouped shape designs.
  X_shape_default <- matrix(1, nrow = n_obs, ncol = 1L,
                            dimnames = list(NULL, "all"))
  X_low <- design$X_low %||% X_shape_default
  X_up <- design$X_up %||% X_shape_default
  X_logk <- design$X_logk %||% X_shape_default
  # Each shape sub-parameter may now have an independent design width (e.g. a
  # continuous covariate on `log_k` only); the engine handles them separately.
  n_low <- ncol(X_low)
  n_up <- ncol(X_up)
  n_logk <- ncol(X_logk)

  fixed_low_v <- !is.null(fixed_low)
  fixed_up_v <- !is.null(fixed_up)
  if ((fixed_low_v && (!tls_is_constant_design(X_low) || !is.null(re_low_spec))) ||
      (fixed_up_v && !tls_is_constant_design(X_up))) {
    cli::cli_abort("Fixed asymptotes require a constant design.")
  }
  tmb_data <- list(
    y = as.numeric(y_v),
    n = as.numeric(n_v),
    left_censored = as.integer(left_censored_v),
    censor_limit = as.numeric(censor_limit_v),
    log_time = as.numeric(log_time),
    temp = as.numeric(temp_v),
    X_CT = design$X_CT,
    X_logz = design$X_logz,
    X_low = X_low,
    X_up = X_up,
    X_logk = X_logk,
    low_shared = as.integer(tls_is_constant_design(X_low)),
    up_shared = as.integer(tls_is_constant_design(X_up)),
    logk_shared = as.integer(tls_is_constant_design(X_logk)),
    family_code = fam$family_code,
    curve_code = tls_curve_code(curve),
    log10_tref = log10_tref,
    low_min = b4$low_min, low_w = b4$low_w,
    up_min = b4$up_min, up_w = b4$up_w,
    fixed_low = as.integer(fixed_low_v),
    fixed_low_value = if (fixed_low_v) fixed_low else 0,
    fixed_up = as.integer(fixed_up_v),
    fixed_up_value = if (fixed_up_v) fixed_up else 1,
    re_index = re_index,
    re_index_CT = re_index_CT,
    re_sd_index_CT = re_sd_index_CT,
    n_re_CT_terms = as.integer(length(re_ct_terms)),
    re_index_logz = re_index_logz,
    re_index_low = re_index_low,
    re_index_logk = re_index_logk
  )

  structured_CT <- which(vapply(re_ct_terms, function(term) {
    !is.null(term$covariance_chol)
  }, logical(1)))
  log_sd_logz_start <- 0
  if (length(structured_CT)) {
    tmb_data$re_covariance_chol_CT <- re_ct_terms[[structured_CT]]$covariance_chol
    tmb_data$re_covariance_CT_term <- structured_CT - 1L
    tmb_data$re_covariance_CT_offset <- match(structured_CT - 1L, re_sd_index_CT) - 1L
    # Initialise on the scale of the group deviations for any matrix units.
    log_sd_CT_start[structured_CT] <- -log(max(abs(tmb_data$re_covariance_chol_CT)))
  }
  if (!is.null(re_logz_spec$covariance_chol)) {
    tmb_data$re_covariance_chol_logz <- re_logz_spec$covariance_chol
    log_sd_logz_start <- -log(max(abs(tmb_data$re_covariance_chol_logz)))
  }

  priors <- tls_resolve_fixed_priors(priors, design)
  if (!is.null(priors)) {
    tmb_data$prior_index <- priors$index
    tmb_data$prior_is_logz <- as.integer(priors$parameter == "log_z")
    tmb_data$prior_mean <- priors$mean
    tmb_data$prior_sd <- priors$sd
  }

  # ---- starting values ------------------------------------------------------
  parameters <- tls_default_start(
    temp_v,
    X_CT = design$X_CT,
    X_logz = design$X_logz,
    X_low = X_low,
    X_up = X_up,
    X_logk = X_logk,
    bounds = b4
  )
  if (!identical(curve, "loglogistic")) {
    shift <- log(tls_curve_midpoint_slope_multiplier("loglogistic") /
                 tls_curve_midpoint_slope_multiplier(curve))
    if (tls_is_constant_design(X_logk) || tls_is_onehot(X_logk)) {
      parameters$beta_logk <- parameters$beta_logk + shift
    } else {
      intercept <- which(colnames(X_logk) == "(Intercept)")
      if (length(intercept) == 1L) {
        parameters$beta_logk[intercept] <-
          parameters$beta_logk[intercept] + shift
      }
    }
  }
  if (!is.null(start)) {
    if (!is.list(start)) cli::cli_abort("{.arg start} must be a named list.")
    parameters[names(start)] <- start[names(start)]
  }
  # Random-intercept parameters appended after any `start` override so the
  # documented `start` names are unaffected: b_CT / b_logz (possibly empty) and
  # their log SDs.
  parameters$b_CT <- b_CT_start
  parameters$log_sd_CT <- log_sd_CT_start  # one log-SD per crossed CTmax grouping
  parameters$b_logz <- b_logz_start
  parameters$log_sd_logz <- log_sd_logz_start
  parameters$b_low <- b_low_start
  parameters$log_sd_low <- 0
  parameters$b_logk <- b_logk_start
  parameters$log_sd_logk <- 0

  # ---- map (fix log_phi out for the binomial family) ------------------------
  map <- list()
  if (fixed_low_v) map$beta_low <- factor(rep(NA, length(parameters$beta_low)))
  if (fixed_up_v) map$beta_up <- factor(rep(NA, length(parameters$beta_up)))
  if (fam$family_code == 0L) {
    map$log_phi <- factor(NA)
  }
  # No RE on a block: fix its log SD (its b vector is empty, nothing to
  # integrate). With an RE, the log SD is free and the b vector is the random
  # effect (named in `re_random`).
  if (length(re_ct_terms) == 0L) {
    map$log_sd_CT <- factor(integer(0))
  }
  if (is.null(re_logz_spec)) {
    map$log_sd_logz <- factor(NA)
  }
  if (is.null(re_low_spec)) {
    map$log_sd_low <- factor(NA)
  }
  if (is.null(re_logk_spec)) {
    map$log_sd_logk <- factor(NA)
  }

  control$trace <- isTRUE(control$trace) || trace

  # ---- fit ------------------------------------------------------------------
  alternative_start <- NULL
  if (is.null(start) && !length(re_random) && fam$family_code < 2L &&
      identical(curve, "loglogistic") &&
      all(vapply(list(design$X_CT, design$X_logz, X_logk),
                 tls_is_constant_design, logical(1)))) {
    alternative_start <- tls_count_midpoint_start(y_v, n_v, time_v, temp_v, tref)
  }
  engine <- fit_tls_engine(
    tmb_data = tmb_data,
    parameters = parameters,
    map = map,
    control = control,
    random = re_random,
    alternative_start = alternative_start
  )

  name_map <- tls_name_map(design$levels, fam, X_low, X_up, X_logk,
                           design$X_CT, design$X_logz)

  # number of free parameters (df = length of optimised par)
  df <- length(engine$par)
  logLik_val <- -engine$opt$objective
  if (!is.null(priors)) {
    coefficients <- list(CTmax = engine$par[names(engine$par) == "beta_CT"],
                         log_z = engine$par[names(engine$par) == "beta_logz"])
    values <- vapply(seq_len(nrow(priors)), function(i) {
      coefficients[[priors$parameter[i]]][priors$index[i] + 1L]
    }, numeric(1))
    logLik_val <- logLik_val + sum(0.5 * ((values - priors$mean) / priors$sd)^2)
  }
  aic_val <- if (is.null(priors)) -2 * logLik_val + 2 * df else NA_real_

  estimates <- tls_estimates(engine, fam, design$levels, X_low, X_up, X_logk,
                             re_ct_terms = re_ct_terms)
  if (!is.null(priors)) estimates$std.error[] <- NA_real_
  vcov_mat <- if (is.null(priors)) tls_internal_vcov(engine)

  # Beta-binomial weak-dispersion advisory. When overdispersion is mild (phi
  # large, approaching the binomial limit) phi is weakly identified and its
  # relative SE blows up. The PROFILE interval for CTmax / z can then under-cover,
  # because the profiled-out phi runs to the binomial limit and the interval goes
  # too narrow; the joint Wald interval propagates flat-phi uncertainty and had
  # better coverage in tested designs, but this is not a guarantee for arbitrary
  # designs. Advisory; gated by
  # `quiet`. (Relative SE of phi is the delta-method SE of log phi.)
  if (is.null(priors) && !isTRUE(quiet) && isTRUE(fam$family_code == 1L)) {
    phi_rel_se <- tls_phi_rel_se(estimates)
    if (is.finite(phi_rel_se) && phi_rel_se > 1) {
      cli::cli_warn(c(
        "The beta-binomial dispersion {.code phi} is weakly identified (relative SE {round(phi_rel_se, 1)}): the data are close to binomial.",
        i = "A {.strong profile} confidence interval for {.code CTmax} / {.code z} can under-cover in this regime; the default fallback routes supported targets to Wald intervals as a heuristic, not a coverage guarantee.",
        i = "If overdispersion is negligible, {.code family = \"binomial\"} may be the better model."
      ))
    }
  }

  data_summary <- list(
    n_obs = n_obs,
    n_exact = sum(!left_censored_v),
    n_left_censored = sum(left_censored_v),
    mean_exact_proportion = if (identical(fam$family, "beta") &&
                                any(!left_censored_v)) {
      mean(y_v[!left_censored_v])
    } else {
      NA_real_
    },
    n_groups = ng,
    grouped = design$grouped,
    temp_range = range(temp_v),
    time_range = range(time_v),
    n_temps = length(unique(temp_v)),
    n_times = length(unique(time_v)),
    total_trials = sum(n_v),
    total_successes = sum(y_v)
  )

  fit <- list(
    call = call,
    family = fam,
    curve = curve,
    tref = tref,
    group_levels = design$levels,
    fixed_levels = list(CTmax = colnames(design$X_CT),
                        log_z = colnames(design$X_logz)),
    fixed_design_shared = tls_shared_midpoint_design(design$X_CT, design$X_logz) &&
      tls_shared_midpoint_predictors(design$fixed_terms),
    # Per-shape right-hand sides for rebuilding shape designs from newdata in
    # predict() (NULL for the column interface, whose shapes are intercept-only).
    fixed_terms = design$fixed_terms,
    shape_terms = design$shape_terms,
    shape_profileable = design$shape_profileable %||%
      list(low = TRUE, up = TRUE, log_k = TRUE),
    fixed_model_terms = design$fixed_model_terms,
    shape_model_terms = design$shape_model_terms,
    prediction_meta = list(
      temp_center = temp_center,
      temp_variable = design$temp_variable %||% NULL
    ),
    re = re_spec,
    re_ct_terms = re_ct_terms,
    re_logz = re_logz_spec,
    re_low = re_low_spec,
    re_logk = re_logk_spec,
    data_summary = data_summary,
    par = engine$par,
    estimates = estimates,
    vcov = vcov_mat,
    logLik = logLik_val,
    data_logLik = logLik_val,
    priors = priors,
    df = df,
    AIC = aic_val,
    convergence = list(
      code = engine$convergence$code,
      pdHess = engine$convergence$pdHess,
      message = engine$convergence$message,
      optimizer = engine$convergence$optimizer
    ),
    name_map = name_map,
    obj = engine$obj,
    opt = engine$opt,
    sdreport = engine$sdreport,
    # Clean TMB inputs for map-refit profiling.
    tmb_inputs = engine$tmb_inputs,
    # Retained for the post-fit identifiability diagnostics (check_tls()).
    diag_data = list(
      y = as.numeric(y_v), n = as.numeric(n_v),
      time = as.numeric(time_v), temp = as.numeric(temp_v),
      group = group_v,
      left_censored = left_censored_v,
      censor_limit = censor_limit_v
    )
  )
  class(fit) <- c("profile_tls", "tls_fit")
  fit
}

# On a logit scale with asymptotes near 0 and 1, the log-logistic
# curve is approximately linear in log duration and temperature.
# Use empirical logits to seed CTmax, z and k, leaving the likelihood
# and its free asymptotes to the full fit.
tls_count_midpoint_start <- function(y, n, time, temp, tref) {
  temp_center <- stats::median(temp)
  temp_span <- diff(range(temp))
  if (!is.finite(temp_span) || temp_span <= 0) return(NULL)
  t <- log10(time) - log10(tref)
  x <- (temp - temp_center) / temp_span
  if (any(!is.finite(t)) || any(!is.finite(x))) return(NULL)

  # Compute the smoothed logits without subtracting a fraction near one.
  eta <- log(y + 0.5) - log(n - y + 0.5)
  if (any(!is.finite(eta)) || any(!is.finite(n))) return(NULL)
  b <- stats::lm.wfit(cbind(1, t, x), eta, n / max(n))$coefficients
  if (any(!is.finite(b)) || b[2L] >= 0 || b[3L] >= 0) return(NULL)
  ct <- temp_center - b[1L] / b[3L] * temp_span
  z <- b[2L] / b[3L] * temp_span
  k <- -b[2L]
  # A nearly flat empirical axis can otherwise give an extreme start.
  if (any(!is.finite(c(ct, z, k))) || abs(ct - temp_center) > 2 * temp_span ||
      z < temp_span / 100 || z > 10 * temp_span || k < 0.05 || k > 100) {
    return(NULL)
  }
  c(beta_CT = unname(ct), beta_logz = log(unname(z)), beta_logk = log(unname(k)))
}

#' Default starting values on the internal scale
#'
#' @param temp_v Numeric temperature vector (for the `CTmax` start).
#' @param ng Number of groups (length of `beta_CT` / `beta_logz`).
#' @param n_shape Number of shape-design columns (length of `beta_low` /
#'   `beta_up` / `beta_logk`); `1` for the shared-shape default.
#' @return Named list of starts matching `src/profile_tls.cpp` parameters.
#' @keywords internal
#' @noRd
tls_formula_start <- function(X, baseline) {
  out <- rep(0, ncol(X))
  intercept <- which(colnames(X) %in% "(Intercept)")
  if (length(intercept) == 1L) {
    out[intercept] <- baseline
  } else {
    # No-intercept factor designs are one-hot: every level needs the natural
    # baseline. Retain the previous all-baseline behaviour for other
    # no-intercept designs because they have no separate intercept coordinate.
    out[] <- baseline
  }
  out
}

tls_default_start <- function(temp_v, X_CT, X_logz, X_low, X_up, X_logk,
                              bounds = compute_4pl_bounds(0, 1)) {
  # Central-ish asymptote starts (low ~ 0.05, up ~ 0.95) on the disjoint-bounds
  # logit: extreme starts near the interval edges can make the RE Laplace inner
  # solve ill-conditioned and the gradient non-finite at iteration 0.
  # Clamp on the unit interval. A fixed response-scale padding can exceed a
  # valid narrow band and put the starting fraction outside (0, 1).
  start_eps <- 1e-4
  low_fraction <- (0.05 - bounds$low_min) / bounds$low_w
  up_fraction <- (0.95 - bounds$up_min) / bounds$up_w
  beta_low0 <- stats::qlogis(min(max(low_fraction, start_eps), 1 - start_eps))
  beta_up0 <- stats::qlogis(min(max(up_fraction, start_eps), 1 - start_eps))
  list(
    beta_low = tls_formula_start(X_low, beta_low0),
    beta_up = tls_formula_start(X_up, beta_up0),
    beta_logk = tls_formula_start(X_logk, log(5)),
    beta_CT = tls_formula_start(X_CT, stats::median(temp_v)),
    beta_logz = tls_formula_start(X_logz, log(3)),
    log_phi = log(100)
  )
}

#' Build the natural-scale estimates table from the sdreport
#'
#' Reads the `ADREPORT`ed natural-scale parameters (and standard errors when
#' the `sdreport` succeeded) into a tidy table keyed by the human-facing
#' parameter names.
#'
#' @param engine The list returned by `fit_tls_engine()`.
#' @param fam The resolved `tls_family`.
#' @param group_levels Character vector of `CTmax` / `log_z` group levels.
#' @param X_low,X_up,X_logk The shape design matrices (used to classify each
#'   shape as a scalar, a one-hot grouping, or a general/continuous design).
#' @return A data frame with `parameter`, `group`, `estimate`, `std.error`.
#' @keywords internal
#' @noRd
tls_estimates <- function(engine, fam, group_levels, X_low, X_up, X_logk,
                           re_ct_terms = list()) {
  # Re-pin the objective at the MLE before reading the report: TMB::sdreport()
  # (run by the engine just before this) can leave the AD object at a non-optimal
  # parameter, and report() reads the current parameters. obj$fn(opt$par) restores
  # the optimum; for a random-effects fit it also re-solves the inner problem so
  # the report reflects the conditional modes. (opt$par is the fixed-effect MLE;
  # for a no-RE fit this reproduces the previous report(par) exactly.)
  engine$obj$fn(engine$opt$par)
  rep <- engine$obj$report()
  X_CT <- engine$tmb_inputs$data$X_CT
  X_logz <- engine$tmb_inputs$data$X_logz
  paired_levels <- if (tls_shared_midpoint_design(X_CT, X_logz)) group_levels

  # Link-scale coefficient vectors (for general shape designs whose per-column
  # natural report values are not meaningful -- a slope cannot be back-transformed).
  beta_of <- function(nm) {
    p <- engine$opt$par
    unname(p[names(p) == nm])
  }

  # Shape rows, classified by each design's own columns:
  #   scalar  (1 col)         -> the natural shared value, SE from the report block;
  #   one-hot (grouped)       -> natural per-group, named by the group columns;
  #   general (continuous)    -> LINK-scale coefficients (beta_*), named by the
  #                              design columns, SE from the sdreport FIXED block.
  shape_rows <- function(natural, beta_name, X, rep_vals, beta_vals) {
    nc <- ncol(X)
    if (tls_is_constant_design(X)) {
      data.frame(parameter = natural, group = NA_character_,
                 estimate = as.numeric(rep_vals[1L]), .se_block = "report",
                 .se_name = natural, .idx = 1L, stringsAsFactors = FALSE)
    } else if (tls_is_onehot(X)) {
      data.frame(parameter = paste0(natural, ":", colnames(X)),
                 group = colnames(X), estimate = as.numeric(rep_vals),
                 .se_block = "report", .se_name = natural, .idx = seq_len(nc),
                 stringsAsFactors = FALSE)
    } else {
      data.frame(parameter = paste0(natural, ":", colnames(X)),
                 group = NA_character_, estimate = as.numeric(beta_vals),
                 .se_block = "fixed", .se_name = beta_name, .idx = seq_len(nc),
                 stringsAsFactors = FALSE)
    }
  }
  rows <- list(
    shape_rows("low", "beta_low",  X_low,  rep$low, beta_of("beta_low")),
    shape_rows("up",  "beta_up",  X_up,  rep$up,  beta_of("beta_up")),
    shape_rows("k",   "beta_logk", X_logk, rep$k,   beta_of("beta_logk"))
  )

  ct_coordinates <- tls_midpoint_coordinates("CTmax", X_CT, paired_levels)
  z_coordinates <- tls_midpoint_coordinates("z", X_logz, paired_levels)
  rows <- c(rows, list(
    data.frame(
      parameter = ct_coordinates$parameter, group = ct_coordinates$group,
      estimate = as.numeric(rep$beta_CT), .se_block = "report",
      .se_name = "beta_CT", .idx = seq_len(ncol(X_CT)), stringsAsFactors = FALSE
    ),
    data.frame(
      parameter = z_coordinates$parameter, group = z_coordinates$group,
      estimate = if (z_coordinates$transformed_z) as.numeric(rep$z_group) else
        beta_of("beta_logz"),
      .se_block = if (z_coordinates$transformed_z) "report" else "fixed",
      .se_name = if (z_coordinates$transformed_z) "z_group" else "beta_logz",
      .idx = seq_len(ncol(X_logz)), stringsAsFactors = FALSE
    )
  ))

  if (fam$family_code >= 1L) {
    rows <- c(rows, list(
      data.frame(parameter = "phi", group = NA_character_, estimate = rep$phi,
                 .se_block = "report", .se_name = "phi", .idx = 1L,
                 stringsAsFactors = FALSE)
    ))
  }
  # Random-intercept SDs, present only when the fit has the corresponding RE term.
  if (!is.null(rep$sigma_CT)) {
    ct_terms <- tls_re_terms(re_ct_terms)
    sigma_names <- if (length(ct_terms) <= 1L) "sigma_CTmax" else
      paste0("sigma_CTmax:", vapply(ct_terms, `[[`, character(1), "group_var"))
    rows <- c(rows, list(data.frame(
      parameter = sigma_names, group = NA_character_,
      estimate = as.numeric(rep$sigma_CT), .se_block = "report",
      .se_name = "sigma_CT", .idx = seq_along(sigma_names),
      stringsAsFactors = FALSE
    )))
  }
  if (!is.null(rep$sigma_logz)) {
    rows <- c(rows, list(
      data.frame(parameter = "sigma_logz", group = NA_character_,
                 estimate = rep$sigma_logz, .se_block = "report",
                 .se_name = "sigma_logz", .idx = 1L, stringsAsFactors = FALSE)
    ))
  }
  if (!is.null(rep$sigma_low)) {
    rows <- c(rows, list(
      data.frame(parameter = "sigma_low", group = NA_character_,
                 estimate = rep$sigma_low, .se_block = "report",
                 .se_name = "sigma_low", .idx = 1L, stringsAsFactors = FALSE)
    ))
  }
  if (!is.null(rep$sigma_logk)) {
    rows <- c(rows, list(
      data.frame(parameter = "sigma_logk", group = NA_character_,
                 estimate = rep$sigma_logk, .se_block = "report",
                 .se_name = "sigma_logk", .idx = 1L, stringsAsFactors = FALSE)
    ))
  }

  est <- do.call(rbind, rows)

  # Standard errors: the report (ADREPORT) block for natural-scale values, the
  # fixed (parameter) block for general link-scale coefficients.
  est$std.error <- NA_real_
  sdr <- engine$sdreport
  if (!is.null(sdr)) {
    sv_rep <- summary(sdr, select = "report")
    sv_fix <- tryCatch(summary(sdr, select = "fixed"), error = function(e) NULL)
    for (i in seq_len(nrow(est))) {
      sv <- if (identical(est$.se_block[i], "fixed")) sv_fix else sv_rep
      if (is.null(sv)) next
      hits <- which(rownames(sv) == est$.se_name[i])
      if (length(hits) >= est$.idx[i]) {
        est$std.error[i] <- sv[hits[est$.idx[i]], "Std. Error"]
      }
    }
  }

  rownames(est) <- NULL
  est[, c("parameter", "group", "estimate", "std.error")]
}

#' Variance-covariance of the internal coordinates
#'
#' @param engine The list returned by `fit_tls_engine()`.
#' @return The fixed-effect vcov matrix, or `NULL` if the `sdreport` failed.
#' @keywords internal
#' @noRd
tls_internal_vcov <- function(engine) {
  sdr <- engine$sdreport
  if (is.null(sdr)) return(NULL)
  vc <- tryCatch(sdr$cov.fixed, error = function(e) NULL)
  vc
}
