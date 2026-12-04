test_that("censored standardization preserves exact values above the clamp ceiling", {
  raw <- data.frame(
    temp = rep(c(30, 32, 34, 36), each = 3),
    duration = rep(c(1, 2, 4), times = 4),
    value = rep(c(0.9999, 0.5, 0.4), 4),
    censored = rep(c(FALSE, FALSE, TRUE), 4),
    limit = rep(c(0.9995, 0.2, 0.5), 4)
  )

  standardized <- standardize_data(
    raw, temp = "temp", duration = "duration", proportion = "value",
    left_censored = "censored", censor_limit = "limit",
    duration_unit = "hours"
  )

  expect_equal(standardized$survival[1], 0.9999)
  expect_gte(standardized$survival[1], standardized$censor_limit[1])
  expect_equal(standardized$survival[3], 0.4)
  expect_true(standardized$left_censored[3])
  expect_equal(standardized$survival[3], raw$value[3])
  expect_no_error(fit_4pl(standardized, family = "beta", t_ref = 60,
                          method = "wald", quiet = TRUE))
})

test_that("censored standardization rejects an impossible upper endpoint clamp", {
  raw <- data.frame(temp = c(30, 32, 34), duration = c(1, 2, 4),
                    value = c(1, 0.5, 0.4), censored = c(FALSE, FALSE, TRUE),
                    limit = c(0.9995, 0.2, 0.5))

  expect_error(standardize_data(
    raw, temp = "temp", duration = "duration", proportion = "value",
    left_censored = "censored", censor_limit = "limit",
    duration_unit = "hours", proportion_eps = 0.001
  ), "cannot be clamped above its detection limit")
})

test_that("direct censored Beta fitting clamps only exact boundary rows", {
  dat <- simulate_tls(
    family = "beta", times = rep(c(1, 2, 4, 8), length.out = 12),
    CTmax = 36, z = 4, phi = 40, seed = 141
  )
  dat$prop[1] <- 1
  dat$prop[2] <- 5e-7
  dat$left_censored <- rep(c(FALSE, FALSE, TRUE), length.out = nrow(dat))
  dat$censor_limit <- rep(1e-8, nrow(dat))
  dat$censor_limit[2] <- 1e-7
  dat$censor_limit[dat$left_censored] <- 0.2
  dat$prop[dat$left_censored] <- 5e-7

  fit <- fit_tls(dat, y = prop, time = duration, temp = temp,
                 family = "beta", tref = 1, quiet = TRUE,
                 left_censored = left_censored,
                 censor_limit = censor_limit)

  expect_equal(fit$tmb_inputs$data$y[1], 1 - 1e-6)
  expect_equal(fit$tmb_inputs$data$y[2], 5e-7)
  expect_equal(fit$tmb_inputs$data$y[3], 5e-7)
  expect_identical(fit$tmb_inputs$data$left_censored[3], 1L)
})

test_that("direct censored Beta fitting rejects an endpoint clamp below its limit", {
  dat <- simulate_tls(
    family = "beta", times = rep(c(1, 2, 4, 8), length.out = 12),
    CTmax = 36, z = 4, phi = 40, seed = 142
  )
  dat$prop[1] <- 1
  dat$left_censored <- rep(FALSE, nrow(dat))
  dat$censor_limit <- pmax(1e-8, pmin(dat$prop / 2, 0.1))
  dat$censor_limit[1] <- 0.9999995

  expect_error(
    fit_tls(dat, y = prop, time = duration, temp = temp,
            family = "beta", tref = 1, quiet = TRUE,
            left_censored = left_censored, censor_limit = censor_limit),
    "cannot be clamped above its detection limit"
  )
})
