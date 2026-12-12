make_temp_shape_threshold_data <- function(seed = 1) {
  set.seed(seed)
  d <- expand.grid(
    temp = c(32, 36, 40),
    duration = c(30, 60, 120, 240, 480),
    group = c("A", "B"),
    replicate = seq_len(12)
  )
  d$temp_c <- d$temp - 36
  ctmax <- ifelse(d$group == "A", 35, 37)
  z <- ifelse(d$group == "A", 3.5, 4.5)
  low <- 0.02
  up <- 0.98
  k <- exp(log(4) + 0.25 * d$temp_c +
             ifelse(d$group == "A", -0.1, 0.1))
  mid <- log10(240) - (d$temp - ctmax) / z
  p <- low + (up - low) * stats::plogis(-k * (log10(d$duration) - mid))
  d$total <- 80L
  d$survived <- stats::rbinom(nrow(d), d$total, p)
  d
}

fit_temp_shape_threshold <- function(seed = 1) {
  d <- make_temp_shape_threshold_data(seed)
  fit_tls(
    tls_bf(survived | trials(total) ~ time(duration) + temp(temp),
           CTmax ~ 0 + group, log_z ~ 0 + group,
           log_k ~ temp_c + group),
    data = d, family = "binomial", tref = 240
  )
}

fit_crossed_temp_shape_threshold <- function(seed = 1) {
  set.seed(seed)
  d <- expand.grid(
    temp = c(32, 36, 40), duration = c(60, 120, 240, 480),
    group = c("A", "B"), site = c("X", "Y"), replicate = seq_len(8L)
  )
  d$group <- factor(d$group, levels = c("A", "B"))
  d$site <- factor(d$site, levels = c("X", "Y"))
  d$temp_c <- d$temp - 36
  ctmax <- 35 + ifelse(d$group == "B", 1, 0) + ifelse(d$site == "Y", -1, 0)
  z <- 4 + ifelse(d$group == "B", 0.4, -0.2) + ifelse(d$site == "Y", 0.2, 0)
  k <- exp(log(4) + 0.18 * d$temp_c + ifelse(d$group == "B", 0.12, -0.08))
  mid <- log10(240) - (d$temp - ctmax) / z
  p <- 0.02 + 0.96 * stats::plogis(-k * (log10(d$duration) - mid))
  d$total <- 80L
  d$survived <- stats::rbinom(nrow(d), d$total, p)
  d$temp_c <- NULL
  standardized <- standardize_data(
    d, temp = "temp", duration = "duration", n_total = "total",
    n_surv = "survived", duration_unit = "minutes"
  )
  fit_4pl(standardized, family = "binomial", t_ref = 240,
          ctmax = ~ 0 + group:site, z = ~ 0 + group:site,
          k = ~ temp_c + group, quiet = TRUE)
}

test_that("absolute temperature derivations invert temperature-varying shapes", {
  fit <- fit_temp_shape_threshold(41)
  ct <- derive_ctmax(fit, surv = 0.5, duration = c(60, 240), group = "A")
  p_ct <- predict(fit, data.frame(temp = ct, duration = c(60, 240),
                                 group = "A",
                                 temp_c = ct - fit$prediction_meta$temp_center))
  expect_equal(p_ct, c(0.5, 0.5), tolerance = 1e-6)

  rates <- c(50, 100)
  tcrit <- suppressMessages(derive_tcrit(fit, rate = rates,
                                        group = "B", target_surv = 0.5))
  expect_equal(tcrit[2L], derive_ctmax(fit, surv = 0.5, duration = 60, group = "B"),
               tolerance = 1e-7)
  expect_lt(tcrit[1L], tcrit[2L])
  expect_error(derive_ctmax(fit, surv = 0.5, duration = 60, group = "A",
                            temp_bounds = c(32, 33)), "did not find one")
  expect_error(derive_ctmax(fit, surv = 0.5, duration = 60,
                            group = c("A", "B")), "one non-missing")
  expect_error(derive_tcrit(fit, group = "unknown", target_surv = 0.5),
               "one fitted group level")
})

test_that("crossed CTmax cells preserve source group predictors in shape inversion", {
  skip_on_cran()
  fit <- fit_crossed_temp_shape_threshold(51)
  cell <- list(group = factor("B", levels = c("A", "B")),
               site = factor("Y", levels = c("X", "Y")))
  temp <- derive_ctmax(
    fit, surv = 0.5, duration = c(60, 240), cell = cell,
    temp_bounds = fit$data_summary$temp_range
  )
  nd <- data.frame(temp = temp, duration = c(60, 240),
                   group = factor(c("B", "B"), levels = c("A", "B")),
                   site = factor(c("Y", "Y"), levels = c("X", "Y")))
  expect_equal(predict(fit, nd), c(0.5, 0.5), tolerance = 1e-6)

  rates <- c(50, 100)
  tcrit <- suppressMessages(derive_tcrit(
    fit, rate = rates, target_surv = 0.5, cell = cell
  ))
  anchor <- derive_ctmax(fit, surv = 0.5, duration = 60, cell = cell)
  grid <- seq(fit$fit$data_summary$temp_range[1L], fit$fit$data_summary$temp_range[2L], length.out = 11)
  log_lt <- function(temperature) {
    pars <- predict(fit, data.frame(temp = temperature,
        group = cell$group, site = cell$site), type = "parameters")
    log10(fit$fit$tref) - (temperature - pars$CTmax) / pars$z +
      qlogis(1 - (0.5 - pars$low) / (pars$up - pars$low)) / pars$k
  }
  z_abs <- mean(-0.002 / (log_lt(grid + 0.001) - log_lt(grid - 0.001)))
  expect_equal(tcrit, anchor + z_abs * log10(rates / 100), tolerance = 1e-7)

  inversion_warnings <- character()
  extracted <- withCallingHandlers(
    extract_tdt(fit, target_surv = 0.5, by = c("group", "site"),
                nboot = 3, seed = 52),
    warning = function(w) {
      inversion_warnings <<- c(inversion_warnings, conditionMessage(w))
      invokeRestart("muffleWarning")
    }
  )
  expect_true(any(grepl("Only 3 of 3 requested bootstrap refits are usable",
                        inversion_warnings, fixed = TRUE)))
  expect_setequal(extracted$CTmax$summary$group, c("A", "B"))
  expect_setequal(extracted$CTmax$summary$site, c("X", "Y"))
  expect_true(any(is.finite(extracted$CTmax$draws$temp)))
  expect_true(all(is.na(extracted$CTmax$summary$temp_lower)))
  expect_true(all(is.na(extracted$CTmax$summary$temp_upper)))
  expect_true(all(extracted$meta$interval_counts$conf.status ==
                    "bootstrap_unstable"))
})

test_that("absolute extraction counts unusable bounded bootstrap inversions", {
  skip_on_cran()
  fit <- fit_temp_shape_threshold(42)
  bounds <- fit$data_summary$temp_range
  edge_p <- predict(fit, data.frame(
    temp = bounds[1L], duration = fit$tref, group = "A",
    temp_c = bounds[1L] - fit$prediction_meta$temp_center
  ))
  target <- as.numeric(edge_p) - 0.001
  out <- suppressWarnings(extract_tdt(
    fit, target_surv = target, lethal = TRUE, TC_rate_range = c(100, 100),
    nboot = 30, seed = 42
  ))
  draws <- out$CTmax$draws
  expect_equal(nrow(draws), 60L)
  expect_equal(out$meta$nboot_requested, 30L)
  expect_equal(out$meta$n_converged, 30L)
  expect_true(".valid" %in% names(draws))
  expect_true("n_unusable_inversions" %in% names(out$meta))
  tc_draws <- out$T_crit$draws
  expect_true(".valid" %in% names(tc_draws))
  expect_equal(out$meta$n_unusable_inversions,
               sum(!draws$.valid) + sum(!tc_draws$.valid))
  expect_gt(out$meta$n_unusable_inversions, 0L)
  expect_equal(sum(!draws$.valid), sum(!is.finite(draws$temp)))
  expect_setequal(out$meta$inversion_counts$group, c("A", "B"))
  expect_setequal(out$meta$inversion_counts$quantity, c("CTmax", "T_crit"))
  expect_equal(sum(out$meta$inversion_counts$n_requested), 120L)
  expect_equal(sum(out$meta$inversion_counts$n_converged), 120L)
  expect_gt(out$meta$n_unusable_inversions, 0L)

  tls_out <- suppressWarnings(tls(
    fit, target_surv = target, nboot = 10, seed = 43
  ))
  tls_draws <- get_tls_est(tls_out, what = "draws", params = "CTmax")
  expect_true(all(c("group", ".draw", "value", "quantity", ".valid") %in%
                    names(tls_draws)))
  expect_equal(nrow(tls_draws), 20L)
  expect_type(tls_draws$.valid, "logical")
})

test_that("closed-form absolute inversions stay finite next to an asymptote", {
  low <- 0.125 + 2^-54
  up <- 0.875 + 2^-53
  target <- 0.875
  expect_true(low < target && target < up)
  expect_identical(
    stats::qlogis((target - low) / (up - low)),
    Inf
  )
  expect_true(is.finite(freqTLS:::tls_logit_between(target, low, up)))
  expect_equal(
    freqTLS:::tls_logit_between(target, low, up),
    log(target - low) - log(up - target)
  )

  raw <- simulate_tls(
    family = "binomial", CTmax = 36, z = 4, low = low, up = up,
    times = c(30, 60, 120, 240, 480), reps = 10, n = 60,
    tref = 60, seed = 101
  )
  standardized <- standardize_data(
    raw, temp = "temp", duration = "duration", n_total = "total",
    n_surv = "survived", duration_unit = "minutes"
  )
  fit <- fit_4pl(
    standardized, family = "binomial", t_ref = 60,
    fixed_low = low, fixed_up = up, method = "wald", quiet = TRUE
  )
  expect_true(isTRUE(fit$fit$convergence$pdHess))

  lethal_time <- derive_lt(fit, temp = 36, p = target)
  absolute_ctmax <- derive_ctmax(fit, surv = target, duration = 60)
  absolute_tcrit <- suppressMessages(
    derive_tcrit(fit, rate = 100, target_surv = target)
  )
  expect_true(is.finite(lethal_time))
  expect_true(is.finite(absolute_ctmax))
  expect_equal(absolute_tcrit, absolute_ctmax, tolerance = 1e-10)
  injury <- predict_heat_injury(
    fit,
    data.frame(time = c(0, lethal_time), temp = c(36, 36)),
    target_surv = target
  )
  expect_true(all(is.finite(injury$survival)))
  expect_equal(injury$dose[2L], 1, tolerance = 1e-8)
  expect_equal(injury$survival[2L], target, tolerance = 1e-12)

  extracted <- suppressWarnings(
    extract_tdt(fit, target_surv = target, nboot = 3, seed = 102)
  )
  expect_true(is.finite(extracted$CTmax$summary$temp_median))
  expect_true(all(is.finite(extracted$CTmax$draws$temp)))
  expect_equal(extracted$meta$inversion_counts$n_usable, 3L)
})

test_that("closed-form absolute extraction retains valid refits when one target is unattainable", {
  raw <- simulate_tls(family = "binomial", seed = 73)
  std <- standardize_data(
    raw, temp = "temp", duration = "duration", n_total = "total",
    n_surv = "survived", duration_unit = "minutes"
  )
  fit <- fit_4pl(std, family = "binomial", t_ref = 60, quiet = TRUE)
  estimates <- stats::setNames(fit$fit$estimates$estimate,
                               fit$fit$estimates$parameter)
  replicates <- matrix(rep(estimates, each = 25L), nrow = 25L,
                       dimnames = list(NULL, names(estimates)))
  replicates[1L, "up"] <- 0.4
  local_mocked_bindings(
    tls_bootstrap_replicates = function(fit, nboot = 1000L, seed = NULL,
                                        cores = 1L, trace = FALSE) {
      list(replicates = replicates, converged = rep(TRUE, 25L),
           n_converged = 25L, nboot = 25L,
           param_names = names(estimates))
    },
    .package = "freqTLS"
  )

  warning_text <- character()
  withCallingHandlers(
    out <- extract_tdt(fit, target_surv = 0.5, nboot = 25, seed = 74),
    warning = function(w) {
      warning_text <<- c(warning_text, conditionMessage(w))
      invokeRestart("muffleWarning")
    }
  )
  ctmax_draws <- out$CTmax$draws
  expect_equal(nrow(out$z$draws), 25L)
  expect_equal(nrow(ctmax_draws), 25L)
  expect_true(is.na(ctmax_draws$temp[1L]))
  expect_true(all(is.finite(ctmax_draws$temp[-1L])))
  expect_true(all(is.finite(out$z$draws$z)))
  expect_true(any(grepl("1 of 25 converged bootstrap refits",
                        warning_text, fixed = TRUE)))
  counts <- out$meta$inversion_counts
  expect_identical(counts$quantity, "CTmax")
  expect_equal(counts$n_requested, 25L)
  expect_equal(counts$n_converged, 25L)
  expect_equal(counts$n_usable, 24L)
  expect_equal(counts$n_unusable, 1L)
  expect_equal(out$meta$interval_counts$n_usable[match("CTmax",
    out$meta$interval_counts$quantity)], 24L)
})

test_that("absolute extraction retains all refits when none reaches the target", {
  raw <- simulate_tls(family = "binomial", seed = 73)
  std <- standardize_data(
    raw, temp = "temp", duration = "duration", n_total = "total",
    n_surv = "survived", duration_unit = "minutes"
  )
  fit <- fit_4pl(std, family = "binomial", t_ref = 60, quiet = TRUE)
  estimates <- stats::setNames(fit$fit$estimates$estimate,
                               fit$fit$estimates$parameter)
  target <- 0.5
  expect_true(estimates[["low"]] < target && estimates[["up"]] > target)
  replicates <- matrix(rep(estimates, each = 25L), nrow = 25L,
                       dimnames = list(NULL, names(estimates)))
  replicates[, "up"] <- (estimates[["low"]] + target) / 2
  local_mocked_bindings(
    tls_bootstrap_replicates = function(fit, nboot = 1000L, seed = NULL,
                                        cores = 1L, trace = FALSE) {
      list(replicates = replicates, converged = rep(TRUE, 25L),
           n_converged = 25L, nboot = 25L,
           param_names = names(estimates))
    },
    .package = "freqTLS"
  )

  warning_text <- character()
  withCallingHandlers(
    out <- extract_tdt(fit, target_surv = target, nboot = 25, seed = 74),
    warning = function(w) {
      warning_text <<- c(warning_text, conditionMessage(w))
      invokeRestart("muffleWarning")
    }
  )

  expect_equal(nrow(out$CTmax$draws), 25L)
  expect_true(all(is.na(out$CTmax$draws$temp)))
  expect_equal(out$meta$inversion_counts$n_usable, 0L)
  expect_equal(out$meta$inversion_counts$n_unusable, 25L)
  ct_interval <- out$meta$interval_counts[
    out$meta$interval_counts$quantity == "CTmax", , drop = FALSE
  ]
  expect_equal(ct_interval$n_usable, 0L)
  expect_identical(ct_interval$conf.status, "bootstrap_unstable")
  expect_true(any(grepl("25 of 25 converged bootstrap refits",
                        warning_text, fixed = TRUE)))
})

test_that("absolute percentile limits are withheld below 20 usable refits", {
  raw <- simulate_tls(family = "binomial", seed = 73)
  std <- standardize_data(
    raw, temp = "temp", duration = "duration", n_total = "total",
    n_surv = "survived", duration_unit = "minutes"
  )
  fit <- fit_4pl(std, family = "binomial", t_ref = 60, quiet = TRUE)
  estimates <- stats::setNames(fit$fit$estimates$estimate,
                               fit$fit$estimates$parameter)
  replicates <- matrix(rep(estimates, each = 25L), nrow = 25L,
                       dimnames = list(NULL, names(estimates)))
  replicates[1:6, "up"] <- 0.4
  local_mocked_bindings(
    tls_bootstrap_replicates = function(fit, nboot = 1000L, seed = NULL,
                                        cores = 1L, trace = FALSE) {
      list(replicates = replicates, converged = rep(TRUE, 25L),
           n_converged = 25L, nboot = 25L,
           param_names = names(estimates))
    },
    .package = "freqTLS"
  )

  warnings <- character()
  withCallingHandlers(
    out <- extract_tdt(fit, target_surv = 0.5, nboot = 25, seed = 74),
    warning = function(w) {
      warnings <<- c(warnings, conditionMessage(w))
      invokeRestart("muffleWarning")
    }
  )
  draws <- out$CTmax$draws
  limits <- out$CTmax$summary
  counts <- out$meta$interval_counts[
    out$meta$interval_counts$quantity == "CTmax", , drop = FALSE
  ]
  inversions <- out$meta$inversion_counts

  expect_equal(sum(is.finite(draws$temp)), 19L)
  expect_true(all(is.na(limits$temp_lower)))
  expect_true(all(is.na(limits$temp_upper)))
  expect_equal(counts$n_usable, 19L)
  expect_equal(counts$n_unusable, 6L)
  expect_identical(counts$conf.status, "bootstrap_unstable")
  expect_equal(inversions$n_usable, 19L)
  expect_equal(inversions$n_unusable, 6L)
  expect_true(any(grepl("Only 19 of 25 requested bootstrap refits are usable",
                        warnings, fixed = TRUE)))
})

test_that("bounded inversion reports when a target is not crossed", {
  expect_true(is.na(freqTLS:::tls_bounded_root(
    function(x) x^2 + 1, target = 0, bounds = c(-1, 1)
  )))
  expect_equal(freqTLS:::tls_bounded_root(
    function(x) x - 0.25, target = 0, bounds = c(-1, 1)
  ), 0.25, tolerance = 1e-10)
  expect_true(is.na(freqTLS:::tls_bounded_root(
    function(x) x^2 - 0.25, target = 0, bounds = c(-1, 1)
  )))
})

test_that("derived group validation rejects unsupported and unknown groups", {
  ungrouped <- list(data_summary = list(grouped = FALSE), group_levels = "all")
  one_level <- list(data_summary = list(grouped = TRUE), group_levels = "A")
  expect_error(freqTLS:::tls_validate_derived_group(ungrouped, "A"),
               "only available for a grouped fit")
  expect_equal(freqTLS:::tls_validate_derived_group(one_level, "A"), "A")
  expect_error(freqTLS:::tls_validate_derived_group(one_level, "B"),
               "one fitted group level")
})
