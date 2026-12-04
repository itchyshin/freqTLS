make_followup_b_stat_regression_data <- function(seed = 611) {
  dat <- simulate_tls(
    temps = seq(30, 42, by = 2), times = c(30, 60, 120, 240, 480),
    reps = 3, n = 50, CTmax = 36, z = 4, family = "binomial",
    tref = 60, seed = seed
  )
  standardize_data(
    dat, temp = "temp", duration = "duration", n_total = "total",
    n_surv = "survived", duration_unit = "minutes"
  )
}

test_that("profiled low stays on the fitted bounded response scale", {
  dat <- make_followup_b_stat_regression_data()
  fit <- fit_4pl(dat, family = "binomial", bounds = c(0, 0.8),
                 t_ref = 60, quiet = TRUE)
  low <- fit$fit$estimates$estimate[fit$fit$estimates$parameter == "low"]
  prof <- profile(fit$fit, "low", npoints = 15L)

  expect_equal(prof$estimate, low, tolerance = 1e-10)
  expect_gte(prof$conf.low, 0)
  expect_lte(prof$conf.high, 0.8)
  expect_true(all(prof$profile_value >= 0 & prof$profile_value <= 0.8))
})

test_that("fixed asymptote confidence intervals return the fixed values", {
  dat <- make_followup_b_stat_regression_data(612)
  fit <- fit_4pl(dat, family = "binomial", fixed_low = 0.12,
                 fixed_up = 0.86, quiet = TRUE)

  ci <- confint(fit$fit, method = "profile", fallback = FALSE)
  low <- ci[ci$parameter == "low", , drop = FALSE]
  up <- ci[ci$parameter == "up", , drop = FALSE]
  expect_equal(low$estimate, 0.12)
  expect_equal(low$conf.low, 0.12)
  expect_equal(low$conf.high, 0.12)
  expect_equal(low$conf.status, "fixed")
  expect_equal(up$estimate, 0.86)
  expect_equal(up$conf.low, 0.86)
  expect_equal(up$conf.high, 0.86)
  expect_equal(up$conf.status, "fixed")

  tidy <- tidy_parameters(fit$fit, method = "wald")
  tidy_low <- tidy[tidy$parameter == "low", , drop = FALSE]
  tidy_up <- tidy[tidy$parameter == "up", , drop = FALSE]
  expect_equal(tidy_low$estimate, 0.12)
  expect_equal(tidy_low$conf.low, 0.12)
  expect_equal(tidy_low$conf.high, 0.12)
  expect_identical(tidy_low$interval_type, "fixed")
  expect_equal(tidy_up$estimate, 0.86)
  expect_equal(tidy_up$conf.low, 0.86)
  expect_equal(tidy_up$conf.high, 0.86)
  expect_identical(tidy_up$interval_type, "fixed")
})

test_that("valid narrow asymptote bounds produce finite starting values", {
  dat <- make_followup_b_stat_regression_data(613)
  fit <- fit_4pl(dat, family = "binomial", bounds = c(0.9, 0.9041),
                 t_ref = 60, quiet = TRUE)

  expect_equal(fit$fit$convergence$code, 0L)
  expect_true(all(is.finite(fit$fit$par)))
  expect_true(all(is.finite(fit$fit$estimates$estimate)))
})

test_that("random-intercept SD Wald limits match the tidy extractor", {
  dat <- simulate_tls(
    temps = seq(30, 42, by = 2), times = c(30, 60, 120, 240, 480),
    reps = 3, n = 30, CTmax = 36, z = 4, family = "binomial",
    re_sd = 1, n_re_groups = 8L, re_group_name = "colony",
    tref = 60, seed = 614
  )
  fit <- fit_tls(
    tls_bf(survived | trials(total) ~ time(duration) + temp(temp),
           CTmax ~ 1 + (1 | colony)),
    data = dat, family = "binomial", tref = 60, quiet = TRUE
  )
  ci <- confint(fit, parm = "sigma_CTmax", method = "wald")
  tidy <- tidy_parameters(fit, conf.int = TRUE)
  tidy <- tidy[tidy$parameter == "sigma_CTmax", , drop = FALSE]

  expect_equal(unname(ci$conf.low), unname(tidy$conf.low), tolerance = 1e-10)
  expect_equal(unname(ci$conf.high), unname(tidy$conf.high), tolerance = 1e-10)
})
