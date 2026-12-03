test_that("profile z intervals are equivariant for each optional mean curve", {
  curves <- c("lognormal", "weibull1", "weibull2")

  for (i in seq_along(curves)) {
    curve <- curves[[i]]
    dat <- simulate_tls(
      family = "binomial", curve = curve,
      temps = seq(32, 40, by = 2), times = c(15, 30, 60, 120, 240),
      reps = 4, n = 80, low = 0.04, up = 0.96, k = 5,
      CTmax = 36, z = 4, tref = 60, seed = 8300 + i
    )
    fit <- fit_tls(
      dat, y = survived, n = total, time = duration, temp = temp,
      family = "binomial", tref = 60, curve = curve, quiet = TRUE
    )

    ci_z <- suppressWarnings(confint(
      fit, "z", method = "profile", npoints = 31, fallback = FALSE
    ))
    ci_log_z <- suppressWarnings(confint(
      fit, "log_z", method = "profile", npoints = 31, fallback = FALSE
    ))

    expect_identical(ci_z$conf.status, "ok", info = curve)
    expect_identical(ci_log_z$conf.status, "ok", info = curve)
    expect_equal(
      c(ci_z$conf.low, ci_z$conf.high),
      exp(c(ci_log_z$conf.low, ci_log_z$conf.high)),
      tolerance = 1e-6,
      info = curve
    )
  }
})
