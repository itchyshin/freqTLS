make_bootstrap_inversion_data <- function(seed = 1L) {
  set.seed(seed)
  d <- expand.grid(
    temp = c(32, 36, 40), duration = c(60, 120, 240, 480),
    group = c("A", "B"), site = c("X", "Y"), replicate = seq_len(8L)
  )
  d$group <- factor(d$group, levels = c("A", "B"))
  d$site <- factor(d$site, levels = c("X", "Y"))
  temp_c <- d$temp - 36
  ctmax <- 35 + ifelse(d$group == "B", 1, 0) + ifelse(d$site == "Y", -1, 0)
  z <- 4 + ifelse(d$group == "B", 0.4, -0.2) + ifelse(d$site == "Y", 0.2, 0)
  k <- exp(log(4) + 0.18 * temp_c + ifelse(d$group == "B", 0.12, -0.08))
  mid <- log10(240) - (d$temp - ctmax) / z
  p <- 0.02 + 0.96 * stats::plogis(-k * (log10(d$duration) - mid))
  d$total <- 80L
  d$survived <- stats::rbinom(nrow(d), d$total, p)
  standardize_data(
    d, temp = "temp", duration = "duration", n_total = "total",
    n_surv = "survived", duration_unit = "minutes"
  )
}

fit_bootstrap_inversion_fixture <- function(seed = 1L) {
  fit_tls(
    tls_bf(
      survived | trials(total) ~ time(duration) + temp(temp),
      CTmax ~ 0 + group:site, log_z ~ 0 + group:site,
      low ~ 0 + group, up ~ 0 + site, log_k ~ temp_c + group + site
    ),
    data = make_bootstrap_inversion_data(seed),
    family = "binomial", tref = 240, quiet = TRUE
  )
}

test_that("bootstrap inversion predictions use draw-specific crossed and shape coefficients", {
  fit <- fit_bootstrap_inversion_fixture(51L)
  draw <- stats::setNames(fit$estimates$estimate, fit$estimates$parameter)
  cell_level <- fit$group_levels[
    grepl("groupB", fit$group_levels) & grepl("siteY", fit$group_levels)
  ]
  ct_name <- paste0("CTmax:", cell_level)
  z_name <- intersect(paste0(c("z", "log_z"), ":", cell_level), names(draw))
  low_name <- "low:B"
  up_name <- "up:Y"
  expect_length(cell_level, 1L)
  expect_length(ct_name, 1L)
  expect_length(z_name, 1L)
  expect_length(low_name, 1L)
  expect_length(up_name, 1L)

  draw[[ct_name]] <- draw[[ct_name]] + 1
  draw[[z_name]] <- draw[[z_name]] * 1.25
  draw[[low_name]] <- 0.14
  draw[[up_name]] <- 0.86
  draw_fit <- freqTLS:::tls_fit_with_boot_draw(fit, draw)
  nd <- data.frame(
    temp = 36, duration = 240,
    group = factor("B", levels = c("A", "B")),
    site = factor("Y", levels = c("X", "Y"))
  )
  pars <- freqTLS:::tls_predict_pars(draw_fit, nd)

  expect_equal(pars$CTmax, unname(draw[[ct_name]]), tolerance = 1e-8)
  expect_equal(pars$z, unname(draw[[z_name]]), tolerance = 1e-8)
  expect_equal(pars$low, unname(draw[[low_name]]), tolerance = 1e-8)
  expect_equal(pars$up, unname(draw[[up_name]]), tolerance = 1e-8)

  target <- 0.43
  mle_root <- freqTLS:::tls_absolute_threshold_root(
    fit, target, duration = 240, bounds = fit$data_summary$temp_range,
    cell = list(group = nd$group, site = nd$site)
  )
  draw_root <- freqTLS:::tls_absolute_threshold_root(
    draw_fit, target, duration = 240, bounds = fit$data_summary$temp_range,
    cell = list(group = nd$group, site = nd$site)
  )
  expect_gt(abs(draw_root - mle_root), 0.5)
  nd$temp <- draw_root
  expect_equal(
    as.numeric(predict(draw_fit, nd)),
    target, tolerance = 1e-6
  )
})

test_that("extract_tdt validates interval level and lethal rate bounds before bootstrapping", {
  fit <- structure(list(), class = "profile_tls")
  expect_error(extract_tdt(fit, level = -0.5), "level.*single number")
  expect_error(
    extract_tdt(fit, lethal = TRUE, TC_rate_range = c(1, 0.1)),
    "TC_rate_range.*non-decreasing order"
  )
})

test_that("absolute inversion accepts supplied non-temperature shape predictors", {
  fit <- fit_bootstrap_inversion_fixture(53L)
  cell <- list(
    group = factor("B", levels = c("A", "B")),
    site = factor("Y", levels = c("X", "Y"))
  )
  root <- derive_ctmax(
    fit, surv = 0.43, duration = 240, cell = cell,
    temp_bounds = fit$data_summary$temp_range
  )
  nd <- data.frame(
    temp = root, duration = 240,
    group = factor("B", levels = c("A", "B")),
    site = factor("Y", levels = c("X", "Y"))
  )
  expect_equal(as.numeric(predict(fit, nd)), 0.43, tolerance = 1e-6)
  tcrit <- suppressMessages(derive_tcrit(
    fit, rate = 100, target_surv = 0.43, cell = cell
  ))
  expect_equal(as.numeric(predict(fit, data.frame(
    temp = tcrit, duration = 60,
    group = factor("B", levels = c("A", "B")),
    site = factor("Y", levels = c("X", "Y"))
  ))), 0.43, tolerance = 1e-6)
})

test_that("absolute inversion does not let cell values override temperature", {
  fit <- fit_bootstrap_inversion_fixture(54L)
  expect_error(
    derive_ctmax(
      fit, surv = 0.43, duration = 240,
      cell = list(
        group = factor("B", levels = c("A", "B")),
        site = factor("Y", levels = c("X", "Y")),
        temp_c = 0
      ),
      temp_bounds = fit$data_summary$temp_range
    ),
    "temperature.*cell|cell.*temperature"
  )
})

test_that("absolute inversion follows the formula's temperature column", {
  d <- make_bootstrap_inversion_data(55L)
  d$temperature <- d$temp
  fit <- fit_tls(
    tls_bf(
      survived | trials(total) ~ time(duration) + temp(temperature),
      CTmax ~ 0 + group:site, log_z ~ 0 + group:site,
      low ~ 0 + group, up ~ 0 + site, log_k ~ temperature + group
    ),
    data = d, family = "binomial", tref = 240, quiet = TRUE
  )
  cell <- list(
    group = factor("B", levels = c("A", "B")),
    site = factor("Y", levels = c("X", "Y"))
  )
  root <- derive_ctmax(
    fit, surv = 0.43, duration = 240, cell = cell,
    temp_bounds = fit$data_summary$temp_range
  )
  nd <- data.frame(
    temp = root, temperature = root, duration = 240,
    group = factor("B", levels = c("A", "B")),
    site = factor("Y", levels = c("X", "Y"))
  )
  expect_equal(as.numeric(predict(fit, nd)), 0.43, tolerance = 1e-6)
  expect_error(
    derive_ctmax(
      fit, surv = 0.43, duration = 240,
      cell = c(cell, list(temperature = 37)),
      temp_bounds = fit$data_summary$temp_range
    ),
    "Temperature predictors cannot be supplied"
  )
})

test_that("extracted thresholds reach the target for each crossed bootstrap draw", {
  skip_on_cran()
  fit <- fit_4pl(
    make_bootstrap_inversion_data(51L), family = "binomial", t_ref = 240,
    ctmax = ~ 0 + group:site, z = ~ 0 + group:site,
    low = ~ 0 + group:site, k = ~ temp_c + group, quiet = TRUE
  )
  engine <- fit$fit
  fitted <- stats::setNames(engine$estimates$estimate, engine$estimates$parameter)
  ct_name <- "CTmax:groupB:siteY"
  z_name <- "z:groupB:siteY"
  low_name <- "low:groupB:siteY"
  shifted <- fitted
  shifted[[ct_name]] <- shifted[[ct_name]] + 0.9
  shifted[[z_name]] <- shifted[[z_name]] * 1.25
  shifted[[low_name]] <- 0.14
  shifted[["k:temp_c"]] <- shifted[["k:temp_c"]] + 0.05
  # A coefficient can round to the band endpoint in a different cell.
  shifted[["low:groupA:siteX"]] <- engine$tmb_inputs$data$low_min
  draws <- rbind(fitted, shifted)
  local_mocked_bindings(
    tls_bootstrap_replicates = function(...) {
      list(replicates = draws, converged = c(TRUE, TRUE), n_converged = 2L,
           nboot = 2L, param_names = colnames(draws))
    },
    .package = "freqTLS"
  )

  target <- 0.43
  extracted <- suppressWarnings(extract_tdt(
    fit, target_surv = target, by = c("group", "site"), nboot = 2L,
    lethal = TRUE, TC_rate_range = c(75, 75), seed = 52L
  ))

  survival_at_root <- function(roots, duration) {
    cell <- paste0("group", roots$group, ":site", roots$site)
    cell_coef <- function(parameter) {
      column <- match(paste0(parameter, ":", cell), colnames(draws))
      draws[cbind(roots$.draw, column)]
    }
    selected <- draws[roots$.draw, , drop = FALSE]
    mid <- log10(engine$tref) - (roots$temp - cell_coef("CTmax")) / cell_coef("z")
    temp_c <- roots$temp - engine$prediction_meta$temp_center
    k <- exp(selected[, "k:(Intercept)"] + selected[, "k:temp_c"] * temp_c +
               (roots$group == "B") * selected[, "k:groupB"])
    low <- cell_coef("low")
    unname(low + (selected[, "up"] - low) *
             stats::plogis(-k * (log10(duration) - mid)))
  }

  ctmax <- extracted$CTmax$draws
  tcrit <- extracted$T_crit$draws
  expect_equal(ctmax$.draw, rep(1:2, 4L))
  expect_equal(tcrit$.draw, rep(1:2, 4L))
  expect_true(all(ctmax$.valid))
  expect_true(all(tcrit$.valid))
  expect_equal(survival_at_root(ctmax, 240), rep(target, 8L), tolerance = 1e-6)
  by_draw <- extracted$z$draws
  one_hour <- tcrit
  one_hour$temp <- tcrit$temp - by_draw$z * log10(75 / 100)
  expect_equal(survival_at_root(one_hour, 60), rep(target, 8L), tolerance = 1e-6)
})

test_that("absolute threshold extraction recognizes a named temperature axis", {
  d <- make_bootstrap_inversion_data(55L)
  d$temperature <- d$temp
  fit <- fit_tls(
    tls_bf(
      survived | trials(total) ~ time(duration) + temp(temperature),
      CTmax ~ 0 + group, log_z ~ 0 + group, log_k ~ temperature + group
    ),
    data = d, family = "binomial", tref = 240, quiet = TRUE
  )
  fitted <- stats::setNames(fit$estimates$estimate, fit$estimates$parameter)
  local_mocked_bindings(
    tls_bootstrap_replicates = function(...) {
      list(replicates = rbind(fitted, fitted), converged = c(TRUE, TRUE),
           n_converged = 2L, nboot = 2L, param_names = names(fitted))
    },
    .package = "freqTLS"
  )

  extracted <- suppressWarnings(extract_tdt(fit, target_surv = 0.43, nboot = 2L))
  roots <- extracted$CTmax$draws
  expect_equal(
    predict(fit, data.frame(temp = roots$temp, duration = 240, group = roots$group)),
    rep(0.43, nrow(roots)), tolerance = 1e-6
  )
})
