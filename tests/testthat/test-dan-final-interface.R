dan_final_fit <- function() {
  d <- simulate_tls(family = "binomial", tref = 60, seed = 31)
  fit_tls(d, y = survived, n = total, time = duration, temp = temp,
          family = "binomial", tref = 60, quiet = TRUE)
}

test_that("reporting entry points accept object and message for old named fit", {
  fit <- dan_final_fit()
  readers <- list(check_tls, get_ctmax, get_shape, get_z,
                  plot_confidence_eye, plot_survival_surface, tidy_parameters)
  for (reader in readers) {
    expect_error(reader(object = fit, fit = fit), "Supply only.*object")
    expect_message(legacy <- reader(fit = fit), "deprecated.*Use.*object")
    expect_no_message(current <- reader(object = fit))
    if (!inherits(current, "ggplot")) expect_equal(legacy, current)
  }
})

test_that("heat injury reports omitted units once and accepts explicit hours", {
  fit <- dan_final_fit()
  trace <- data.frame(time = c(0, 1, 2), temp = c(35, 36, 37))
  expect_message(implicit <- predict_heat_injury(fit, trace), "Assuming trace time is in minutes")
  expect_no_message(hours <- predict_heat_injury(fit, trace, trace_unit = "hours"))
  expect_equal(implicit$time_min, trace$time)
  expect_equal(hours$time_min, 60 * trace$time)
  expect_message(heat_injury_envelope(fit, trace, nboot = 6, seed = 31), "Assuming trace time is in minutes")
  expect_message(plot_heat_injury(fit, trace, nboot = 6, seed = 31), "Assuming trace time is in minutes")
  expect_no_message(plot_heat_injury(hours))
})
