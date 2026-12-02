test_that("fit_4pl explains recognized Bayesian-only fitting arguments", {
  expect_error(
    fit_4pl(NULL, chains = 2),
    "bayesTLS fitting arguments are not used by freqTLS.*chains"
  )
  expect_error(
    fit_4pl(NULL, random_effects = "plant"),
    "bayesTLS fitting arguments are not used by freqTLS.*random_effects"
  )
  expect_error(
    fit_4pl(NULL, temp_effects = c("low", "up")),
    "bayesTLS fitting arguments are not used by freqTLS.*temp_effects"
  )
})

test_that("fit_4pl rejects Bayesian HMC controls and keeps optimizer controls", {
  raw <- simulate_tls(family = "binomial", seed = 727)
  data <- standardize_data(
    raw, temp = "temp", duration = "duration", n_total = "total",
    n_surv = "survived", duration_unit = "minutes"
  )

  expect_error(
    fit_4pl(data, family = "binomial", control = list(adapt_delta = 0.99)),
    "Bayesian HMC control.*adapt_delta"
  )
  expect_error(
    fit_4pl(data, family = "binomial", control = list(max_treedepth = 15L)),
    "Bayesian HMC control.*max_treedepth"
  )
  expect_error(
    fit_4pl(data, family = "binomial", control = list(unrecognized = 1)),
    "control.*not recognized by freqTLS"
  )
  expect_error(
    fit_4pl(data, family = "binomial",
            control = list(optimizer = list(adapt_delta = 0.99))),
    "optimizer.*not recognized by stats::nlminb"
  )
  expect_error(
    fit_tls(
      data, y = survived, n = total, time = duration, temp = temp,
      family = "binomial", tref = 60,
      control = list(adapt_delta = 0.99), quiet = TRUE
    ),
    "Bayesian HMC control.*adapt_delta"
  )
  expect_error(
    fit_4pl(data, family = "binomial", trace = "yes"),
    "trace.*must be one non-missing logical value"
  )
  expect_error(
    fit_tls(
      data, y = survived, n = total, time = duration, temp = temp,
      family = "binomial", tref = 60, trace = 1, quiet = TRUE
    ),
    "trace.*must be one non-missing logical value"
  )
  expect_error(
    fit_4pl(data, family = "binomial",
            control = list(optimizer = list(iter.max = "many"))),
    "optimizer control.*iter.max.*finite numeric"
  )
  expect_error(
    fit_4pl(data, family = "binomial",
            control = list(optimizer = list(trace = -1))),
    "optimizer control.*trace.*non-negative integer"
  )
  expect_error(
    fit_4pl(data, family = "binomial",
            control = list(optimizer = list(scale.init = c(1, 2)))),
    "scale.init.*one finite numeric value"
  )
  expect_error(
    fit_4pl(data, family = "binomial",
            control = list(optimizer = list(iter.max = 2147483648))),
    "iter.max.*integer range"
  )
  duplicate_controls <- structure(
    list(list(), list()), names = c("optimizer", "optimizer")
  )
  expect_error(
    fit_4pl(data, family = "binomial", control = duplicate_controls),
    "Duplicate control name.*optimizer"
  )
  expect_no_error(fit_4pl(
    data, family = "binomial", method = "wald", quiet = TRUE,
    control = list(optimizer = list(abs.tol = 0, scale = c(1, 2),
                                    scale.init = 1))
  ))

  fit <- suppressWarnings(fit_4pl(
    data, family = "binomial", control = list(optimizer = list(iter.max = 300)),
    quiet = TRUE
  ))
  expect_identical(fit$fit$convergence$code, 0L)
})

test_that("fit_4pl names unsupported arguments instead of leaking dots", {
  expect_error(
    fit_4pl(NULL, unknown_option = TRUE),
    "unknown_option.*not recognized by freqTLS"
  )
})

test_that("fit_4pl translates grouped count and fixed-asymptote controls exactly", {
  raw <- simulate_tls(
    family = "beta_binomial", group = c("A", "B"),
    CTmax = c(35, 37), z = c(3.5, 4.5), phi = 60, seed = 721
  )
  data <- standardize_data(
    raw, temp = "temp", duration = "duration", n_total = "total",
    n_surv = "survived", duration_unit = "hours"
  )
  bounds <- c(0.01, 0.99)
  facade <- suppressWarnings(fit_4pl(
    data, by = "group", family = "beta_binomial", t_ref = 60,
    bounds = bounds, fixed_low = 0.02, fixed_up = 0.98,
    method = "wald", quiet = TRUE
  ))
  expected_formula <- tls_bf(
    n_surv | trials(n_total) ~ time(duration) + temp(temp),
    CTmax ~ 0 + group, log_z ~ 0 + group
  )
  direct <- suppressWarnings(fit_tls(
    expected_formula, data = data, family = "beta_binomial", tref = 60,
    bounds = bounds, fixed_low = 0.02, fixed_up = 0.98, quiet = TRUE
  ))

  expect_equal(facade$fit$estimates, direct$estimates, tolerance = 1e-10)
  expect_equal(as.numeric(logLik(facade)), as.numeric(logLik(direct)),
               tolerance = 1e-10)
  expect_identical(facade$fit$tmb_inputs$data$X_CT,
                   direct$tmb_inputs$data$X_CT)
  expect_identical(facade$fit$tmb_inputs$data$X_logz,
                   direct$tmb_inputs$data$X_logz)
  expect_equal(facade$fit$tmb_inputs$data$log_time,
               log10(raw$duration * 60), tolerance = 1e-12)
  expect_equal(facade$fit$tmb_inputs$data$log10_tref, log10(60))
  expect_identical(facade$fit$bounds, direct$bounds)
  expect_identical(facade$fit$tmb_inputs$data$fixed_low, 1L)
  expect_identical(facade$fit$tmb_inputs$data$fixed_up, 1L)
  expect_equal(facade$fit$tmb_inputs$data$fixed_low_value, 0.02)
  expect_equal(facade$fit$tmb_inputs$data$fixed_up_value, 0.98)
  expect_identical(facade$meta$t_ref, 60)
  expect_identical(facade$meta$method, "wald")
  expect_identical(unname(summary(facade)$model_formulas),
                   c("~ 1", "~ 1", "~ 1"))
})

test_that("fit_4pl forwards the censored Beta response and shape formula", {
  raw <- simulate_tls(family = "beta", phi = 80, seed = 722)
  raw$left <- FALSE
  raw$limit <- 0.25
  raw$prop[seq_len(3L)] <- 0.2
  raw$left[seq_len(3L)] <- TRUE
  raw$prop[!raw$left] <- pmax(raw$prop[!raw$left], 0.3)
  data <- standardize_data(
    raw, temp = "temp", duration = "duration", proportion = "prop",
    left_censored = "left", censor_limit = "limit", duration_unit = "hours"
  )
  expect_true(attr(data, "tdt_meta")$has_left_censoring)
  facade <- suppressWarnings(fit_4pl(
    data, family = "beta", t_ref = 60, k = ~ temp_c, quiet = TRUE
  ))
  expected_formula <- tls_bf(
    survival ~ time(duration) + temp(temp),
    CTmax ~ 1, log_z ~ 1, log_k ~ temp_c
  )
  direct <- suppressWarnings(fit_tls(
    expected_formula, data = data, family = "beta", tref = 60,
    left_censored = data$left_censored, censor_limit = data$censor_limit,
    quiet = TRUE
  ))

  expect_equal(facade$fit$estimates, direct$estimates, tolerance = 1e-10)
  expect_equal(as.numeric(logLik(facade)), as.numeric(logLik(direct)),
               tolerance = 1e-10)
  expect_identical(facade$fit$tmb_inputs$data$left_censored,
                   direct$tmb_inputs$data$left_censored)
  expect_identical(facade$fit$tmb_inputs$data$censor_limit,
                   direct$tmb_inputs$data$censor_limit)
  expect_identical(facade$fit$tmb_inputs$data$X_logk,
                   direct$tmb_inputs$data$X_logk)
})

test_that("fit_4pl ignores incidental censoring-named raw columns", {
  raw <- simulate_tls(family = "beta", phi = 80, seed = 722)
  raw$left_censored <- FALSE
  raw$censor_limit <- 0.25
  raw$left_censored[[1L]] <- TRUE
  raw$prop[[1L]] <- 0.2
  data <- standardize_data(
    raw, temp = "temp", duration = "duration", proportion = "prop",
    duration_unit = "hours"
  )

  expect_false(attr(data, "tdt_meta")$has_left_censoring)
  expect_silent(fit <- fit_4pl(data, family = "beta", quiet = TRUE))
  expect_identical(fit$fit$tmb_inputs$data$left_censored,
                   rep(0L, nrow(data)))
})

test_that("fit_4pl translates multiple CTmax random intercepts", {
  set.seed(723)
  plant <- factor(rep(sprintf("p%02d", 1:8), each = 6 * 5 * 4))
  meas_day <- factor(rep(rep(sprintf("d%02d", 1:5), each = 6 * 4), times = 8))
  temp <- rep(rep(seq(30, 40, by = 2), each = 4), times = 8 * 5)
  duration <- rep(rep(c(0.25, 0.5, 1, 2), times = 6), times = 8 * 5)
  b_plant <- stats::setNames(stats::rnorm(8, 0, 0.8), levels(plant))
  b_day <- stats::setNames(stats::rnorm(5, 0, 0.4), levels(meas_day))
  midpoint <- -(temp - (36 + b_plant[plant] + b_day[meas_day])) / 4
  probability <- 0.02 + 0.96 / (1 + exp(5 * (log10(duration) - midpoint)))
  raw <- data.frame(
    survived = stats::rbinom(length(probability), 30, probability),
    total = 30, temp = temp, duration = duration,
    plant = plant, meas_day = meas_day
  )
  data <- standardize_data(raw, temp = "temp", duration = "duration",
                           n_total = "total", n_surv = "survived",
                           duration_unit = "hours")
  ctmax_formula <- ~ 1 + (1 | plant) + (1 | meas_day)
  facade <- suppressWarnings(fit_4pl(
    data, ctmax = ctmax_formula, family = "binomial", t_ref = 60,
    method = "wald", quiet = TRUE
  ))
  direct <- suppressWarnings(fit_tls(
    tls_bf(n_surv | trials(n_total) ~ time(duration) + temp(temp),
           CTmax ~ 1 + (1 | plant) + (1 | meas_day), log_z ~ 1),
    data = data, family = "binomial", tref = 60, quiet = TRUE
  ))

  expect_equal(facade$fit$estimates, direct$estimates, tolerance = 1e-10)
  expect_equal(as.numeric(logLik(facade)), as.numeric(logLik(direct)),
               tolerance = 1e-10)
  expect_identical(facade$fit$re_ct_terms, direct$re_ct_terms)
  expect_null(facade$meta$moderators)
  tdt <- suppressWarnings(extract_tdt(facade, nboot = 2, seed = 724))
  expect_gt(nrow(tdt$CTmax$draws), 0L)
  expect_null(tdt$meta$by)
  summary <- suppressWarnings(tls(facade, method = "bootstrap", nboot = 2,
                                  seed = 724))
  expect_identical(summary$meta$method, "bootstrap")
  expect_gt(nrow(summary$summary), 0L)
})

test_that("fit_4pl retains fixed moderators that also group random intercepts", {
  set.seed(725)
  plant <- factor(rep(sprintf("p%02d", 1:8), each = 6 * 5 * 4))
  meas_day <- factor(rep(rep(sprintf("d%02d", 1:5), each = 6 * 4), times = 8))
  temp <- rep(rep(seq(30, 40, by = 2), each = 4), times = 8 * 5)
  duration <- rep(rep(c(0.25, 0.5, 1, 2), times = 6), times = 8 * 5)
  b_plant <- stats::setNames(stats::rnorm(8, 0, 0.8), levels(plant))
  b_day <- stats::setNames(stats::rnorm(5, 0, 0.4), levels(meas_day))
  midpoint <- -(temp - (36 + b_plant[plant] + b_day[meas_day])) / 4
  probability <- 0.02 + 0.96 / (1 + exp(5 * (log10(duration) - midpoint)))
  raw <- data.frame(
    survived = stats::rbinom(length(probability), 30, probability),
    total = 30, temp = temp, duration = duration,
    plant = plant, meas_day = meas_day
  )
  data <- standardize_data(raw, temp = "temp", duration = "duration",
                           n_total = "total", n_surv = "survived",
                           duration_unit = "hours")
  facade <- suppressWarnings(fit_4pl(
    data, ctmax = ~ 0 + plant + (1 | plant) + (1 | meas_day),
    z = ~ 0 + plant, family = "binomial", t_ref = 60, quiet = TRUE
  ))

  expect_identical(facade$meta$moderators, "plant")
  expect_identical(colnames(facade$fit$tmb_inputs$data$X_CT),
                   colnames(facade$fit$tmb_inputs$data$X_logz))
  summary <- suppressWarnings(tls(facade, method = "bootstrap", nboot = 2,
                                  seed = 725))
  expect_identical(summary$meta$by, "plant")
  expect_true("plant" %in% names(summary$summary))
  expect_setequal(as.character(summary$summary$plant), levels(plant))
})

test_that("fit_4pl translates independent low, up, and k formulas", {
  raw <- simulate_tls(family = "binomial", seed = 724)
  data <- standardize_data(raw, temp = "temp", duration = "duration",
                           n_total = "total", n_surv = "survived",
                           duration_unit = "hours")
  facade <- suppressWarnings(fit_4pl(
    data, ctmax = ~1, z = ~1, low = ~temp_c, up = ~temp_c,
    k = ~temp_c, family = "binomial", t_ref = 60, quiet = TRUE
  ))
  direct <- suppressWarnings(fit_tls(
    tls_bf(n_surv | trials(n_total) ~ time(duration) + temp(temp),
           CTmax ~1, log_z ~1, low ~temp_c, up ~temp_c, log_k ~temp_c),
    data = data, family = "binomial", tref = 60, quiet = TRUE
  ))

  expect_equal(facade$fit$estimates, direct$estimates, tolerance = 1e-10)
  expect_equal(as.numeric(logLik(facade)), as.numeric(logLik(direct)),
               tolerance = 1e-10)
  for (design in c("X_low", "X_up", "X_logk")) {
    expect_identical(facade$fit$tmb_inputs$data[[design]],
                     direct$tmb_inputs$data[[design]])
  }
})

test_that("fit_4pl maps bayesTLS lower and upper aliases to bounds", {
  raw <- simulate_tls(family = "binomial", seed = 726)
  data <- standardize_data(
    raw, temp = "temp", duration = "duration", n_total = "total",
    n_surv = "survived", duration_unit = "hours"
  )

  alias_fit <- suppressWarnings(fit_4pl(
    data, family = "binomial", lower = 0.01, upper = 0.99,
    method = "wald", quiet = TRUE
  ))
  bounds_fit <- suppressWarnings(fit_4pl(
    data, family = "binomial", bounds = c(0.01, 0.99),
    method = "wald", quiet = TRUE
  ))

  expect_identical(alias_fit$meta$bounds, c(0.01, 0.99))
  expect_equal(alias_fit$fit$estimates, bounds_fit$fit$estimates,
               tolerance = 1e-10)
  expect_equal(as.numeric(logLik(alias_fit)), as.numeric(logLik(bounds_fit)),
               tolerance = 1e-10)
  lower_fit <- suppressWarnings(fit_4pl(
    data, family = "binomial", lower = 0.01, method = "wald", quiet = TRUE
  ))
  upper_fit <- suppressWarnings(fit_4pl(
    data, family = "binomial", upper = 0.99, method = "wald", quiet = TRUE
  ))
  expect_identical(lower_fit$meta$bounds, c(0.01, 1))
  expect_identical(upper_fit$meta$bounds, c(0, 0.99))
  expect_error(
    fit_4pl(data, bounds = c(0.02, 0.98), lower = 0.01, quiet = TRUE),
    "lower.*upper.*cannot be combined with.*bounds"
  )
})
