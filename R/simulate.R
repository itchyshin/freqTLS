#' Simulate survival-count data from a thermal-load-sensitivity model
#'
#' `simulate_tls()` computes survival probabilities on a grid of temperatures,
#' exposure durations, and replicates from a thermal-load-sensitivity model.
#' It draws binomial or beta-binomial counts or Beta proportions from the
#' selected mean curve. The `truth` attribute records the parameters used.
#'
#' @details
#' ## The `phi` convention
#' For the beta-binomial family, `phi` is the **sum of the Beta shape
#' parameters**. For each observation the simulator draws
#' `prob <- rbeta(1, p * phi, (1 - p) * phi)`, then
#' `rbinom(1, size = n, prob = prob)`. The Beta mean is `p` and its variance is
#' `p (1 - p) / (phi + 1)`, so **larger `phi` means less overdispersion** and the
#' binomial is recovered as `phi -> Inf`. This matches the engine's
#' parameterisation in [beta_binomial_tls()].
#'
#' @param temps Numeric vector of assay temperatures (degrees C).
#' @param times Numeric vector of exposure durations in minutes.
#' @param reps Number of replicate observations per temperature-by-duration
#'   cell (per group).
#' @param n Number of individuals per observation (binomial size).
#' @param low,up Lower and upper survival asymptotes (`0 <= low < up <= 1`). A
#'   scalar (shared) or, for a grouped simulation, one value per group.
#' @param k Steepness of the logistic on the `log10(duration)` scale (`k > 0`). A
#'   scalar (shared) or, for a grouped simulation, one value per group. Its
#'   scale is curve-specific when `curve` is not `"loglogistic"`.
#' @param CTmax Critical thermal maximum at `tref`. A scalar (ungrouped) or, for
#'   a grouped simulation, a vector with one value per group.
#' @param z Thermal sensitivity (`z > 0`). A scalar or, when grouped, a vector
#'   with one value per group.
#' @param phi Dispersion (sum of Beta shapes); `NULL` for the binomial family.
#'   Required when `family = "beta_binomial"` or `family = "beta"`.
#' @param family One of `"binomial"`, `"beta_binomial"`, or `"beta"` (a
#'   continuous proportion returned in a `prop` column).
#' @param curve Mean-survival curve: `"loglogistic"` (default), `"lognormal"`,
#'   `"weibull1"`, or `"weibull2"`.
#' @param group Optional **atomic** vector of group labels (character, factor,
#'   or numeric). When supplied, `CTmax` and `z` must each be either a single
#'   scalar (shared across groups) or a vector with one value per *distinct*
#'   group level, in the order the levels first appear. Passing a list (for
#'   example `group = list(A = list(CTmax = 34))`) is an error: use the parallel
#'   vector API instead, e.g.
#'   `simulate_tls(group = c("A", "B"), CTmax = c(34, 38), z = c(3, 5))`.
#' @param re_sd Optional standard deviation of a **random intercept on `CTmax`**.
#'   Supply `n_re_groups` or a matrix in `re_cor` to define the groups.
#'   Each group's data use `CTmax_g = CTmax + b_g`. Without a matrix, the
#'   `b_g` have standard deviation `re_sd` and are independent across groups.
#'   This is the data-generating analogue of `CTmax ~ 1 + (1 | group)`.
#'   `CTmax` and `z` must be scalars and `group` must be omitted.
#'   The realised deviations are returned in `attr(data, "truth")$b`.
#' @param re_sd_z Optional standard deviation of a **random intercept on
#'   `log(z)`**. Each group's data use `z_g = exp(log(z) + c_g)`. This is the
#'   data-generating analogue of `log_z ~ 1 + (1 | group)`. The deviations
#'   can share a grouping with the `CTmax` deviations. Their realised values
#'   are returned in `attr(data, "truth")$b_logz`.
#' @param re_rho Correlation between a group's deviations on `CTmax` and
#'   `log(z)`, from -1 to 1. Defaults to zero.
#' @param re_cor Optional positive semidefinite correlation or covariance
#'   matrix among groups for the `CTmax` and `log(z)` deviations. Its
#'   dimensions determine the number of groups and its row names, when given,
#'   determine their labels. A diagonal entry other than one scales that
#'   group's variance. For existing calls, a scalar `re_cor` is accepted
#'   with a message directing users to `re_rho`.
#' @param re_sd_ind,re_sd_z_ind,re_rho_ind Standard deviations for `CTmax`
#'   and `log(z)` and their within-group correlation for the independent
#'   deviations added to the matrix-correlated deviations. Require a matrix
#'   in `re_cor` when nonzero. These arguments control simulation.
#' @param re_sd_low,re_sd_logk Optional standard deviations of **random
#'   intercepts on the lower asymptote `low` (logit scale)** and on the steepness
#'   **`log(k)`** — the shape-coordinate analogues of `re_sd` / `re_sd_z`
#'   (`low_g = plogis(qlogis(low) + d_g)`, `k_g = exp(log(k) + e_g)`; `up` tracks
#'   `low` by a fixed head-room fraction). The simulator can generate these
#'   deviations alongside `re_sd` / `re_sd_z`; realised deviations are in
#'   `attr(, "truth")$b_low` / `$b_logk`.
#' @param n_re_groups Number of random-effect groups. Adds a group column even
#'   when all deviations are zero. Defaults to the size of `re_cor` when a
#'   matrix is supplied.
#' @param re_group_name Name of the random grouping column (default `"group"`).
#'   When the matrix supplies no group labels, this name prefixes the numbered
#'   group levels.
#' @param tref Reference time at which `CTmax` is defined, in minutes. The
#'   default is `60`, with durations `c(30, 60, 120, 240, 480)`.
#' @param seed Optional integer seed for reproducibility.
#'
#' @return A base `data.frame` with the group column first when grouped,
#'   followed by `temp`, `duration`, and survival probability `p`. The count
#'   families add `total` and `survived`. The Beta family adds `prop`.
#'   Rows are ordered by group, temperature, duration, and replicate, using
#'   their input order. The `truth` attribute records the data-generating
#'   parameters. For random groups it includes total deviations `b` and
#'   `b_logz`, their matrix-correlated components `b_cor` and `b_logz_cor`,
#'   and their additive independent components `b_ind` and `b_logz_ind`.
#'
#' @examples
#' d <- simulate_tls(family = "binomial", CTmax = 36, z = 4, seed = 1)
#' head(d)
#' attr(d, "truth")$CTmax
#'
#' @export
simulate_tls <- function(temps = seq(30, 42, by = 2),
                         times = c(30, 60, 120, 240, 480),
                         reps = 3, n = 20,
                         low = 0.02, up = 0.98, k = 5,
                         CTmax = 36, z = 4, phi = NULL,
                         family = c("binomial", "beta_binomial", "beta"),
                         group = NULL, re_sd = NULL, re_sd_z = NULL,
                         re_sd_low = NULL, re_sd_logk = NULL,
                         n_re_groups = NULL,
                         re_group_name = "group", tref = 60, seed = NULL,
                         curve = "loglogistic", re_cor = NULL, re_rho = 0,
                         re_sd_ind = 0, re_sd_z_ind = 0, re_rho_ind = 0) {
  family <- match.arg(family)
  curve <- tls_validate_curve(curve)

  finite_real <- function(x) {
    is.numeric(x) && !is.complex(x) && all(is.finite(x))
  }
  single_real <- function(x) length(x) == 1L && finite_real(x)

  # Keep the old scalar argument in its original position for existing calls.
  legacy_re_cor <- NULL
  if (!is.null(re_cor) && !is.matrix(re_cor)) {
    if (!single_real(re_cor) || abs(re_cor) >= 1) {
      cli::cli_abort("{.arg re_cor} must be a group matrix or a finite legacy scalar strictly between -1 and 1.")
    }
    if (!missing(re_rho)) {
      cli::cli_abort("Supply either a scalar {.arg re_cor} or {.arg re_rho} for within-group correlation.")
    }
    legacy_re_cor <- re_rho <- re_cor
    re_cor <- NULL
  }

  if (!is.null(legacy_re_cor) && legacy_re_cor != 0 &&
      (!single_real(re_sd) || !single_real(re_sd_z) || re_sd <= 0 || re_sd_z <= 0)) {
    cli::cli_abort("Nonzero scalar {.arg re_cor} requires {.arg re_sd} and {.arg re_sd_z} to be positive and finite.")
  }
  if (!is.null(legacy_re_cor)) {
    cli::cli_inform("Use {.arg re_rho} for within-group correlation. A matrix in {.arg re_cor} describes correlation among groups.")
  }

  sds <- list(re_sd = re_sd, re_sd_z = re_sd_z, re_sd_low = re_sd_low,
              re_sd_logk = re_sd_logk, re_sd_ind = re_sd_ind, re_sd_z_ind = re_sd_z_ind)
  for (nm in names(sds)) {
    sd <- sds[[nm]]
    if (!is.null(sd) && (!single_real(sd) || sd < 0)) {
      cli::cli_abort("{.arg {nm}} must be a single non-negative number.")
    }
  }
  for (nm in c("re_rho", "re_rho_ind")) {
    rho <- get(nm)
    if (!single_real(rho) || abs(rho) > 1) {
      cli::cli_abort("{.arg {nm}} must be a finite number between -1 and 1.")
    }
  }
  if (!single_real(re_sd_ind) || !single_real(re_sd_z_ind)) {
    cli::cli_abort("{.arg re_sd_ind} and {.arg re_sd_z_ind} must be single non-negative numbers.")
  }
  has_independent <- re_sd_ind > 0 || re_sd_z_ind > 0
  if ((has_independent || re_rho_ind != 0) && is.null(re_cor)) {
    cli::cli_abort("The additive independent part requires a matrix in {.arg re_cor}.")
  }

  if (!is.null(n_re_groups) &&
      (!single_real(n_re_groups) || n_re_groups < 1 ||
       n_re_groups > .Machine$integer.max || n_re_groups != floor(n_re_groups))) {
    cli::cli_abort("A random intercept requires {.arg n_re_groups} to be a positive whole number.")
  }
  if (!is.null(re_cor) && !is.null(n_re_groups) && n_re_groups != nrow(re_cor)) {
    cli::cli_abort("{.arg n_re_groups} does not match the number of rows in {.arg re_cor}.")
  }
  has_random <- !is.null(n_re_groups) || !is.null(re_cor)
  if (!has_random && any(unlist(sds) > 0)) {
    cli::cli_abort("A random intercept requires {.arg n_re_groups} or a matrix in {.arg re_cor}.")
  }

  if (!is.null(seed)) set.seed(seed)
  if (!finite_real(CTmax) || !finite_real(z)) {
    cli::cli_abort("{.arg CTmax} and {.arg z} must be numeric and finite.")
  }
  if (!finite_real(k) || !single_real(tref) || any(k <= 0) || any(z <= 0) || tref <= 0) {
    cli::cli_abort("{.arg k}, {.arg z}, and {.arg tref} must be positive and finite.")
  }
  if (family %in% c("beta_binomial", "beta") && is.null(phi)) {
    cli::cli_abort("{.arg phi} is required for the {.val {family}} family.")
  }

  grouped <- !is.null(group)
  if (grouped) {
    if (!is.atomic(group) || is.list(group)) {
      cli::cli_abort(c(
        "{.arg group} must be an atomic vector of group labels, not a {.cls {class(group)[1]}}.",
        i = 'Use the parallel vector API, e.g. {.code simulate_tls(group = c("A", "B"), CTmax = c(34, 38), z = c(5, 3))}.',
        i = "Each of {.arg CTmax} and {.arg z} is then a scalar (shared) or one value per group."
      ))
    }
    if (anyNA(group)) {
      cli::cli_abort("{.arg group} must not contain missing values.")
    }
    if (has_random) {
      cli::cli_abort(c(
        "The random-effect grouping cannot be combined with fixed {.arg group}.",
        i = "Use {.arg group} for fixed per-group values or {.arg n_re_groups} / {.arg re_cor} for random groups."
      ))
    }
  }

  # The fixed-group vectors use levels in their order of first appearance.
  levels_g <- if (grouped) unique(as.character(group)) else "all"
  ng <- length(levels_g)

  CTmax <- tls_recycle_param(CTmax, ng, "CTmax", grouped)
  z <- tls_recycle_param(z, ng, "z", grouped)
  low <- tls_recycle_param(low, ng, "low", grouped)
  up <- tls_recycle_param(up, ng, "up", grouped)
  k <- tls_recycle_param(k, ng, "k", grouped)
  if (!finite_real(low) || !finite_real(up) || !all(low >= 0 & up <= 1 & low < up)) {
    cli::cli_abort("Asymptotes must satisfy {.code 0 <= low < up <= 1}.")
  }

  truth <- list(
    family = family,
    curve = curve,
    low = if (grouped) stats::setNames(low, levels_g) else low[1],
    up = if (grouped) stats::setNames(up, levels_g) else up[1],
    k = if (grouped) stats::setNames(k, levels_g) else k[1],
    CTmax = if (grouped) stats::setNames(CTmax, levels_g) else CTmax[1],
    z = if (grouped) stats::setNames(z, levels_g) else z[1],
    phi = phi, tref = tref, grouped = grouped, group_levels = levels_g,
    temps = temps, times = times, reps = reps, n = n
  )

  if (has_random) {
    if (!is.character(re_group_name) || length(re_group_name) != 1L ||
        is.na(re_group_name) || !nzchar(re_group_name) ||
        re_group_name %in% c("temp", "duration", "p", "total", "survived", "prop")) {
      cli::cli_abort("{.arg re_group_name} must be a non-empty name distinct from the observation columns.")
    }
    if (!is.null(re_cor)) {
      re_cor <- tls_sim_group_covariance(re_cor, re_group_name)
      n_re_groups <- nrow(re_cor)
    }
    ng <- as.integer(n_re_groups)
    levels_g <- if (is.null(re_cor)) paste0(re_group_name, seq_len(ng)) else rownames(re_cor)
    zero <- numeric(ng)
    # Draw independent components only for the requested coordinates in the
    # original freqTLS order to preserve seeded draws for existing designs.
    draw_sd <- function(sd) if (is.null(sd)) zero else stats::rnorm(ng, 0, sd)
    draw_pair <- function(sd_ct, sd_logz, rho, covariance = NULL) {
      if ((sd_ct %||% 0) == 0 || (sd_logz %||% 0) == 0) rho <- 0
      if (is.null(covariance) && rho == 0) {
        return(list(ct = draw_sd(sd_ct), logz = draw_sd(sd_logz)))
      }
      if (is.null(covariance)) {
        u <- stats::rnorm(ng)
        v <- stats::rnorm(ng)
      } else {
        uv <- tryCatch(
          MASS::mvrnorm(2L, mu = zero, Sigma = covariance, tol = 1e-8),
          error = function(e) {
            cli::cli_abort("{.arg re_cor} must be positive semidefinite.", parent = e)
          }
        )
        u <- uv[1L, ]
        v <- uv[2L, ]
      }
      list(ct = (sd_ct %||% 0) * u,
           logz = (sd_logz %||% 0) * (rho * u + sqrt(1 - rho^2) * v))
    }

    cor_part <- draw_pair(re_sd, re_sd_z, re_rho, re_cor)
    ind_part <- draw_pair(re_sd_ind, re_sd_z_ind, re_rho_ind)
    b_ct <- cor_part$ct + ind_part$ct
    b_logz <- cor_part$logz + ind_part$logz
    b_low <- draw_sd(re_sd_low)
    b_logk <- draw_sd(re_sd_logk)
    named <- function(v) stats::setNames(v, levels_g)

    truth$group_levels <- levels_g
    truth <- c(truth, list(
      re_sd = re_sd, re_sd_z = re_sd_z, re_sd_low = re_sd_low,
      re_sd_logk = re_sd_logk, n_re_groups = ng, re_group_name = re_group_name,
      re_rho = re_rho,
      re_cor = if (is.null(legacy_re_cor) || legacy_re_cor == 0) re_cor else legacy_re_cor,
      re_sd_ind = re_sd_ind, re_sd_z_ind = re_sd_z_ind, re_rho_ind = re_rho_ind,
      b = named(b_ct), b_logz = named(b_logz), b_low = named(b_low), b_logk = named(b_logk),
      b_cor = named(cor_part$ct), b_logz_cor = named(cor_part$logz),
      b_ind = named(ind_part$ct), b_logz_ind = named(ind_part$logz)
    ))

    CTmax <- CTmax + b_ct
    # Avoid a log or logit round-trip when the corresponding effect is absent.
    z <- if (!is.null(re_sd_z) || re_sd_z_ind > 0) exp(log(z) + b_logz) else rep(z, ng)
    k <- if (!is.null(re_sd_logk)) exp(log(k) + b_logk) else rep(k, ng)
    if (is.null(re_sd_low)) {
      low <- rep(low, ng)
      up <- rep(up, ng)
    } else {
      gap_frac <- (up - low) / (1 - low)
      low <- stats::plogis(stats::qlogis(low) + b_low)
      up <- low + (1 - low) * gap_frac
    }
  }

  grid <- expand.grid(temp = temps, duration = times, rep = seq_len(reps),
                      KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE)
  log_time <- log10(grid$duration)
  log10_tref <- log10(tref)
  # Draw in the historical temperature-fastest grid, then present the rows
  # in the comparator's replicate-fastest grid without reassigning the draws.
  grid_order <- as.vector(aperm(
    array(seq_len(nrow(grid)), c(length(temps), length(times), reps)),
    c(3L, 2L, 1L)
  ))
  group_name <- if (has_random) re_group_name else "group"
  group_labels <- if (has_random) factor(levels_g, levels = levels_g) else levels_g
  build_one <- function(gi) {
    mid <- log10_tref - (grid$temp - CTmax[gi]) / z[gi]
    p <- tls_curve_mean(k[gi] * (log_time - mid), low[gi], up[gi], curve)
    prob <- if (family == "binomial") p else stats::rbeta(nrow(grid), p * phi, (1 - p) * phi)
    out <- data.frame(temp = grid$temp, duration = grid$duration, p = p)
    if (family == "beta") {
      out$prop <- prob
    } else {
      out$total <- n
      out$survived <- stats::rbinom(nrow(grid), size = n, prob = prob)
    }
    if (has_random || grouped) {
      out[[group_name]] <- group_labels[gi]
      out <- out[, c(group_name, setdiff(names(out), group_name))]
    }
    out[grid_order, , drop = FALSE]
  }

  dat <- do.call(rbind, lapply(seq_len(ng), build_one))
  rownames(dat) <- NULL
  attr(dat, "truth") <- truth
  dat
}

tls_sim_group_covariance <- function(A, group_name) {
  if (!is.numeric(A) || is.complex(A) || nrow(A) == 0L ||
      nrow(A) != ncol(A) || any(!is.finite(A))) {
    cli::cli_abort("{.arg re_cor} must be a non-empty square numeric matrix with finite entries.")
  }
  rows <- rownames(A)
  cols <- colnames(A)
  labels <- rows %||% cols %||% paste0(group_name, seq_len(nrow(A)))
  if (anyNA(labels) || any(!nzchar(labels)) || anyDuplicated(labels) ||
      (!is.null(cols) && (anyDuplicated(cols) || !setequal(labels, cols)))) {
    cli::cli_abort("Row and column names of {.arg re_cor} must be non-empty, unique, and match as sets.")
  }
  if (!is.null(cols)) A <- A[, labels, drop = FALSE]
  if (!isSymmetric(unname(A))) {
    cli::cli_abort("{.arg re_cor} must be symmetric.")
  }
  dimnames(A) <- list(labels, labels)
  A
}

#' Recycle a per-group parameter for `simulate_tls()`
#'
#' A scalar is recycled across all `ng` groups (an explicit "shared" recycle);
#' a length-`ng` vector is matched one-to-one to the (de-duplicated) group
#' levels; any other length is an error, so a mismatched vector cannot silently
#' recycle to the wrong groups.
#'
#' @param value The parameter vector (`CTmax` or `z`).
#' @param ng Number of distinct group levels.
#' @param nm Parameter name, for the error message.
#' @param grouped Whether a grouped simulation was requested.
#' @return A length-`ng` numeric vector.
#' @keywords internal
#' @noRd
tls_recycle_param <- function(value, ng, nm, grouped) {
  len <- length(value)
  if (len == 1L) {
    return(rep(value, ng))
  }
  if (len == ng) {
    return(value)
  }
  if (grouped) {
    cli::cli_abort(c(
      "{.arg {nm}} must be a single scalar or have one value per group.",
      i = "There are {cli::qty(ng)} {ng} distinct group level{?s}, but {.arg {nm}} has length {len}.",
      i = "Pass {.arg {nm}} as a length-{ng} vector aligned with the groups, or a single shared value."
    ))
  }
  cli::cli_abort(c(
    "{.arg {nm}} must be a single value for an ungrouped simulation.",
    i = "Got a length-{len} {.arg {nm}}; supply {.arg group} to simulate per-group values."
  ))
}
