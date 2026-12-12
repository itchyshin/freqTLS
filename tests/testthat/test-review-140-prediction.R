test_that("heat injury fixes shape at the centering temperature by default", {
  raw <- simulate_tls(family = "binomial", CTmax = 36, z = 4,
                      times = c(30, 60, 120, 240, 480), tref = 60, seed = 19)
  dat <- standardize_data(raw, temp = "temp", duration = "duration",
                          n_total = "total", n_surv = "survived",
                          duration_unit = "minutes")
  fit <- fit_4pl(dat, k = ~ temp_c, family = "binomial", quiet = TRUE)
  pars <- predict(fit, data.frame(temp = fit$meta$temp_mean), type = "parameters")
  trace <- data.frame(time = c(0, 1, 2, 3), temp = c(34, 34, 37, 37))
  constant <- predict_heat_injury(fit, trace, trace_unit = "hours")
  varying <- predict_heat_injury(fit, trace, trace_unit = "hours", shape = "varying")
  expect_equal(constant$time_min, trace$time * 60)
  expect_identical(constant$time, constant$time_min)
  expected <- freqTLS:::tls_injury_traj(
    pars$low, pars$up, pars$k, pars$CTmax, pars$z, fit$fit$tref,
    trace$time * 60, trace$temp, q = 0
  )
  expect_equal(constant$survival, expected$survival)
  expect_false(isTRUE(all.equal(constant$survival, varying$survival)))
})

test_that("an independently grouped z uses the same source labels for point and band predictions", {
  raw <- simulate_tls(family = "binomial", group = c("A", "B"),
                      CTmax = 37, z = c(4, 5), seed = 14)
  raw$site <- raw$group
  dat <- standardize_data(raw, temp = "temp", duration = "duration",
                          n_total = "total", n_surv = "survived",
                          duration_unit = "minutes")
  fit <- fit_4pl(dat, ctmax = ~ 1, z = ~ site, k = ~ site,
                 family = "binomial", quiet = TRUE)
  nd <- data.frame(temp = 37, duration = 120, site = "B")
  expect_equal(predict(fit, nd), predict(fit, transform(nd, group = "B")))
  expect_error(predict(fit, transform(nd, group = "A")), "same\\s+fitted\\s+levels")
  bands <- predict_survival_curves(fit, temps = 37, durations = 120,
                                    cell = list(site = "B"), nboot = 3, seed = 5)
  expect_identical(as.character(bands$summary$site), "B")
  expect_s3_class(plot_survival_curves(fit), "ggplot")
})

test_that("standardized data retain explicit column arguments in curve fitters", {
  raw <- simulate_tls(family = "binomial", seed = 14)
  dat <- standardize_data(raw, temp = "temp", duration = "duration",
                          n_total = "total", n_surv = "survived",
                          duration_unit = "minutes")
  standard_lognormal <- fit_lognormal(dat, family = "binomial", quiet = TRUE)
  expect_s3_class(standard_lognormal, "freq_tls")
  expect_identical(standard_lognormal$fit$curve, "lognormal")
  standard_weibull <- fit_weibull(dat, type = 2, family = "binomial", quiet = TRUE)
  expect_identical(standard_weibull$fit$curve, "weibull2")
  fit <- fit_lognormal(dat, y = n_surv, n = n_total, time = duration, temp = temp,
                       family = "binomial", tref = 60, quiet = TRUE)
  expect_s3_class(fit, "profile_tls")
  positional <- fit_lognormal(dat, n_surv, n_total, duration, temp,
                              family = "binomial", quiet = TRUE)
  expect_s3_class(positional, "profile_tls")
  expect_identical(positional$curve, "lognormal")
  weibull <- fit_weibull(dat, n_surv, n_total, duration, temp,
                         type = 2, family = "binomial", quiet = TRUE)
  expect_s3_class(weibull, "profile_tls")
  expect_identical(weibull$curve, "weibull2")
})

test_that("coincident training partitions retain separate prediction coordinates", {
  raw <- simulate_tls(family = "binomial", group = c("A", "B"),
                      CTmax = c(35, 39), z = c(6, 3), seed = 31)
  raw$stage <- raw$site <- raw$group
  dat <- standardize_data(raw, temp = "temp", duration = "duration",
                          n_total = "total", n_surv = "survived",
                          duration_unit = "minutes")
  fit <- fit_4pl(dat, ctmax = ~ stage, z = ~ site, family = "binomial", quiet = TRUE)
  nd <- data.frame(temp = 37, stage = c("A", "B", "A"), site = c("A", "B", "B"))
  pars <- predict(fit, nd, type = "parameters")
  expect_equal(pars$CTmax[3L], pars$CTmax[1L])
  expect_equal(pars$z[3L], pars$z[2L])
  expect_gt(abs(pars$z[3L] - pars$z[1L]), 0.1)
})

test_that("shared one-column numeric midpoint designs use each prediction row", {
  raw <- simulate_tls(family = "binomial", seed = 12)
  raw$x <- rep(c(0.98, 1.02), length.out = nrow(raw))
  dat <- standardize_data(raw, temp = "temp", duration = "duration",
                          n_total = "total", n_surv = "survived",
                          duration_unit = "minutes")
  fit <- fit_4pl(dat, ctmax = ~ 0 + x, z = ~ 0 + x, family = "binomial", quiet = TRUE)
  nd <- data.frame(temp = 37, x = c(0.98, 1.02))
  params <- predict(fit, nd, type = "parameters")
  internal <- fit$fit$par
  expect_equal(params$CTmax, nd$x * unname(internal["beta_CT"]))
  expect_equal(params$z, exp(nd$x * unname(internal["beta_logz"])))
  expect_error(extract_tdt(fit, nboot = 2), "cell-mean designs")
})

test_that("absolute thresholds accept a falling crossing and reject a rising one", {
  root <- freqTLS:::tls_bounded_root
  expect_true(is.na(root(function(x) x - 0.13, bounds = c(-1, 1), falling = TRUE)))
  expect_equal(root(function(x) (x + 0.4) * (x - 0.1),
                    bounds = c(-1, 1), falling = TRUE), -0.4)
})
