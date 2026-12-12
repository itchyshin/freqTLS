test_that("threshold aliases preserve the relative midpoint and absolute thresholds", {
  d <- simulate_tls(family = "binomial", low = 0.1, up = 0.8,
                    CTmax = 36, z = 4, tref = 60, seed = 14)
  fit <- suppressWarnings(fit_tls(
    d, y = survived, n = total, time = duration, temp = temp,
    family = "binomial", tref = 60, fixed_low = 0.1, fixed_up = 0.8
  ))

  expect_equal(derive_lt(fit, temp = 36), derive_lt(fit, 0.45, 36))
  expect_equal(derive_lt(fit, temp = 36, target_surv = "absolute"),
               derive_lt(fit, 0.5, 36))
  expect_error(derive_lt(fit, NULL, 36, target_surv = 0.6), "p.*target_surv")
  expect_equal(derive_ctmax(fit, durations = c(60, 120), target_surv = "relative"),
               derive_ctmax(fit, NULL, c(60, 120)))
  expect_equal(derive_ctmax(fit, durations = c(60, 120), target_surv = "absolute"),
               derive_ctmax(fit, 0.5, c(60, 120)))
  expect_equal(derive_ctmax(fit, target_surv = 0.6), derive_ctmax(fit, 0.6))
  expect_error(derive_ctmax(fit, NULL, target_surv = 0.6), "surv.*target_surv")
  expect_error(derive_ctmax(fit, duration = NULL, durations = 60),
               "duration.*durations")
  expect_equal(suppressMessages(derive_tcrit(fit, target_surv = "relative")),
               suppressMessages(derive_tcrit(fit)))
  expect_equal(suppressMessages(derive_tcrit(fit, target_surv = "absolute")),
               suppressMessages(derive_tcrit(fit, target_surv = 0.5)))

  expect_error(derive_lt(fit, temp = 36, by = "site"), "by.*predictor.*group")
  expect_error(derive_ctmax(fit, by = "site"), "by.*predictor.*group")
  expect_error(derive_tcrit(fit, by = "site"), "by.*predictor.*group")
})

test_that("point surfaces accept durations and distinguish group levels from columns", {
  d <- simulate_tls(family = "binomial", group = c("A", "B"),
                    CTmax = c(34, 38), z = c(3, 5), tref = 60, seed = 3)
  d$site <- d$group
  fit <- suppressWarnings(fit_tls(
    d, y = survived, n = total, time = duration, temp = temp,
    group = site, family = "binomial", tref = 60
  ))
  expected <- predict_survival_surface(fit, 36, c(60, 120))

  expect_identical(predict_survival_surface(fit, 36, durations = c(60, 120)),
                   expected)
  expect_identical(
    predict_survival_surface(fit, 36, durations = c(60, 120), by = "site"),
    expected
  )
  expect_identical(
    predict_survival_surface(fit, 36, durations = c(60, 120), by = "site", group = "A"),
    expected[expected$group == "A", , drop = FALSE]
  )
  expect_error(predict_survival_surface(fit, 36, times = NULL, durations = 60),
               "times.*durations")
  expect_error(predict_survival_surface(fit, 36, times = 60, by = "A"),
               "by.*group")
})

test_that("parameter extractors accept symmetric probabilities", {
  d <- simulate_tls(family = "binomial", CTmax = 36, z = 4, tref = 60, seed = 14)
  fit <- suppressWarnings(fit_tls(
    d, y = survived, n = total, time = duration, temp = temp,
    family = "binomial", tref = 60
  ))
  readers <- list(tidy_parameters, get_ctmax, get_z, get_shape)
  for (read in readers) {
    expect_equal(read(fit, probs = c(0.1, 0.5, 0.9)), read(fit, TRUE, 0.8))
    expect_error(read(fit, conf.level = 0.95, probs = c(0.1, 0.5, 0.9)),
                 "conf.level.*probs")
    expect_error(read(fit, probs = c(0.1, 0.5, 0.8)), "symmetric")
  }
})
