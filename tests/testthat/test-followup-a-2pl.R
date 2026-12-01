make_2pl_standardized_data <- function(seed = 91) {
  d <- simulate_tls(family = "binomial", low = 0.02, up = 0.98, seed = seed)
  standardize_data(
    d, temp = "temp", duration = "duration", n_total = "total",
    n_surv = "survived", duration_unit = "minutes"
  )
}

test_that("fit_4pl supports fixed asymptotes for a 2PL model", {
  d <- make_2pl_standardized_data()
  fit <- fit_4pl(d, family = "binomial", fixed_low = 0, fixed_up = 1,
                 bounds = c(0, 1), quiet = TRUE)
  free <- fit_4pl(d, family = "binomial", quiet = TRUE)
  expect_s3_class(fit, "freq_tls")
  expect_equal(fit$meta$bounds, c(0, 1))
  expect_equal(fit$fit$estimates$estimate[fit$fit$estimates$parameter == "low"], 0)
  expect_equal(fit$fit$estimates$estimate[fit$fit$estimates$parameter == "up"], 1)
  expect_false(any(c("beta_low", "beta_up") %in% names(coef(fit$fit))))
  expect_equal(fit$fit$df, free$fit$df - 2L)
  expect_identical(free$meta$bounds, c(0, 1))
  e <- stats::setNames(fit$fit$estimates$estimate,
                       fit$fit$estimates$parameter)
  mid <- log10(fit$fit$tref) - (36 - e[["CTmax"]]) / e[["z"]]
  expected <- stats::plogis(-e[["k"]] * (log10(60) - mid))
  expect_equal(predict(fit, data.frame(temp = 36, duration = 60)), expected,
               tolerance = 1e-8)
  expect_s3_class(tls(fit), "freq_tls_summary")
})

test_that("either asymptote can be fixed while the other remains estimated", {
  d <- make_2pl_standardized_data(94)
  low_fixed <- fit_4pl(d, family = "binomial", fixed_low = 0.02, quiet = TRUE)
  up_fixed <- fit_4pl(d, family = "binomial", fixed_up = 0.98, quiet = TRUE)
  expect_equal(low_fixed$fit$estimates$estimate[
    low_fixed$fit$estimates$parameter == "low"], 0.02)
  expect_equal(up_fixed$fit$estimates$estimate[
    up_fixed$fit$estimates$parameter == "up"], 0.98)
  expect_lt(low_fixed$fit$estimates$estimate[
    low_fixed$fit$estimates$parameter == "up"], 1)
  expect_gt(up_fixed$fit$estimates$estimate[
    up_fixed$fit$estimates$parameter == "low"], 0)
})

test_that("two valid interior asymptotes can be fixed together", {
  raw <- simulate_tls(
    temps = seq(30, 42, by = 2), times = c(0.5, 1, 2, 4, 8),
    reps = 10, n = 100, family = "binomial", low = 0.61, up = 0.84,
    k = 5, CTmax = 36, z = 4, tref = 1, seed = 96
  )
  d <- standardize_data(
    raw, temp = "temp", duration = "duration", n_total = "total",
    n_surv = "survived", duration_unit = "hours"
  )
  fit <- fit_4pl(d, family = "binomial", t_ref = 60, fixed_low = 0.61,
                 fixed_up = 0.84, quiet = TRUE)
  expect_identical(fit$fit$convergence$code, 0L)
  expect_true(isTRUE(fit$fit$convergence$pdHess))
  expect_equal(fit$fit$estimates$estimate[
    fit$fit$estimates$parameter == "low"], 0.61)
  expect_equal(fit$fit$estimates$estimate[
    fit$fit$estimates$parameter == "up"], 0.84)
  expect_equal(fit$fit$estimates$estimate[
    fit$fit$estimates$parameter == "CTmax"], 36, tolerance = 0.3)
  expect_equal(fit$fit$estimates$estimate[
    fit$fit$estimates$parameter == "z"], 4, tolerance = 0.5)
})

test_that("explicit bounds constrain estimated asymptotes without changing defaults", {
  d <- simulate_tls(family = "binomial", low = 0.25, up = 0.75, seed = 92)
  d <- standardize_data(
    d, temp = "temp", duration = "duration", n_total = "total",
    n_surv = "survived", duration_unit = "minutes"
  )
  bounded <- fit_4pl(d, family = "binomial", bounds = c(0.2, 0.8), quiet = TRUE)
  estimates <- bounded$fit$estimates
  low <- estimates$estimate[estimates$parameter == "low"]
  up <- estimates$estimate[estimates$parameter == "up"]
  expect_gte(low, 0.2)
  expect_lte(up, 0.8)
  expect_lt(low, up)
  expect_identical(bounded$meta$bounds, c(0.2, 0.8))
})

test_that("fixed asymptotes require constant shapes and valid ordered values", {
  d <- make_2pl_standardized_data(93)
  expect_error(fit_4pl(d, fixed_low = 0.9, fixed_up = 0.8), "low < up")
  expect_error(fit_4pl(d, fixed_low = -0.1), "inside bounds")
  expect_error(fit_4pl(d, fixed_low = 0.8), "estimated `up` band")
  expect_error(fit_4pl(d, low = ~ temp, fixed_low = 0.1), "constant design")
})

test_that("fit_4pl matches bayesTLS fix_asymptotes endpoint semantics", {
  d <- make_2pl_standardized_data(95)
  fit <- fit_4pl(d, family = "binomial", fix_asymptotes = TRUE, quiet = TRUE)
  expect_equal(fit$fit$estimates$estimate[
    fit$fit$estimates$parameter == "low"], 0.001)
  expect_equal(fit$fit$estimates$estimate[
    fit$fit$estimates$parameter == "up"], 0.999)
  expect_named(fit$meta$fix_asymptotes, c("low", "up"))
  expect_error(fit_4pl(d, fixed_low = 0.1, fix_asymptotes = TRUE),
               "cannot be combined")
  expect_error(fit_4pl(d, fix_asymptotes = "k"), "Only")

  low_only <- fit_4pl(d, family = "binomial", fix_asymptotes = "low",
                      quiet = TRUE)
  up_only <- fit_4pl(d, family = "binomial", fix_asymptotes = "up",
                     quiet = TRUE)
  expect_equal(low_only$meta$fix_asymptotes, c(low = 0.001))
  expect_equal(up_only$meta$fix_asymptotes, c(up = 0.999))

  pinned <- fit_4pl(d, family = "binomial",
                    fix_asymptotes = c(low = 0, up = 1), quiet = TRUE)
  expect_equal(pinned$meta$fix_asymptotes, c(low = 0.001, up = 0.999))
  expect_error(fit_4pl(d, fix_asymptotes = c(low = 0.5)),
               "lower disjoint band")
})
