test_that("simulation draws correlated CTmax and log_z group effects", {
  for (rho in c(-0.65, 0.65)) {
    dat <- simulate_tls(
      temps = 36, times = 1, reps = 1, re_sd = 1.2,
      re_sd_z = 0.25, re_rho = rho, n_re_groups = 1500, tref = 1, seed = 812
    )
    truth <- attr(dat, "truth")
    expect_equal(stats::cor(truth$b, truth$b_logz), rho, tolerance = 0.06)
    expect_equal(stats::sd(truth$b), 1.2, tolerance = 0.07)
    expect_equal(stats::sd(truth$b_logz), 0.25, tolerance = 0.07)
    expect_identical(truth$re_rho, rho)
    ct <- truth$CTmax + truth$b[as.character(dat$group)]
    z <- truth$z * exp(truth$b_logz[as.character(dat$group)])
    p <- truth$low + (truth$up - truth$low) *
      stats::plogis(-truth$k * (dat$temp - ct) / z)
    expect_equal(dat$p, unname(p), tolerance = 1e-12)
  }
})

test_that("zero correlation leaves the seeded simulation unchanged", {
  args <- list(re_sd = 1, re_sd_z = 0.3, re_sd_low = 0.2,
               n_re_groups = 6, seed = 271)
  expect_identical(do.call(simulate_tls, args),
                   do.call(simulate_tls, c(args, list(re_rho = 0))))
})

test_that("simulation validates the correlation and both marginal scales", {
  for (rho in list(NA_real_, Inf, c(0, 0.5), "0.5", 1, -1)) {
    expect_error(simulate_tls(re_cor = rho), "re_cor.*between -1 and 1")
  }
  for (sd in list(NULL, 0, NA_real_, Inf)) {
    expect_error(
      simulate_tls(re_sd = 1, re_sd_z = sd, re_cor = 0.4, n_re_groups = 5),
      "re_sd.*re_sd_z.*positive"
    )
  }
})
