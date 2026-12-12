test_that("freqTLS shares the nlme ranef generic", {
  expect_identical(freqTLS::ranef, nlme::ranef)
  model <- nlme::lme(distance ~ age, random = ~ 1 | Subject, data = nlme::Orthodont)
  expect_identical(freqTLS::ranef(model), nlme::ranef(model))
})

test_that("parameter tables reject unsupported interval methods", {
  expect_error(tdt_parameter_table(NULL, method = "bootstrap"), "Bootstrap")
  expect_error(tdt_parameter_table(NULL, method = "typo"), "arg")
})

test_that("plot readers accept object and retain the legacy fit argument", {
  for (reader in list(plot_survival_curves, plot_tdt_curve)) {
    expect_error(reader(object = list()), "profile_tls")
    expect_message(try(reader(fit = list()), silent = TRUE), "deprecated")
    expect_error(reader(object = list(), fit = list()), "Supply only")
  }
})

test_that("plot readers guide users of incompatible prediction objects", {
  predictions <- list(summary = data.frame(temp = 36, duration_median = 60))
  expect_error(plot_tdt_curve(predictions), "bayesTLS::plot_tdt_curve")
  expect_error(plot_survival_curves(predictions), "bayesTLS::plot_survival_curves")
  expect_error(plot_heat_injury(predictions), "bayesTLS::plot_heat_injury")
  expect_error(heat_injury_envelope(predictions), "profile_tls")
})

test_that("summary readers reject unknown and random-effect groups", {
  raw <- simulate_tls(family = "binomial", times = c(30, 60, 120, 240, 480),
                      tref = 60, seed = 42, re_sd = 1.5, n_re_groups = 6,
                      re_group_name = "colony")
  dat <- standardize_data(raw, temp = "temp", duration = "duration",
                          n_total = "total", n_surv = "survived",
                          duration_unit = "minutes")
  fit <- fit_4pl(dat, ctmax = ~ 1 + (1 | colony), z = ~ 1, quiet = TRUE)
  for (reader in list(tls, extract_tdt, predict_survival_curves)) {
    expect_error(reader(fit, by = "colony"), "random-effect groups")
    expect_error(reader(fit, by = "not_a_column"), "outside the fitted grouping")
  }
})

test_that("the default critical damage rate is the geometric midpoint", {
  raw <- simulate_tls(family = "binomial", times = c(30, 60, 120, 240, 480),
                      tref = 60, seed = 42)
  fit <- fit_tls(raw, y = survived, n = total, time = duration, temp = temp,
                 family = "binomial", tref = 60, quiet = TRUE)
  expect_equal(suppressMessages(derive_tcrit(fit)),
               suppressMessages(derive_tcrit(fit, rate = sqrt(0.1))))
})

test_that("changing the reference time preserves the likelihood and transforms CTmax", {
  raw <- simulate_tls(family = "binomial", CTmax = 36, z = 4,
                      times = c(30, 60, 120, 240, 480), tref = 60, seed = 19)
  fit <- fit_tls(raw, y = survived, n = total, time = duration, temp = temp,
                 family = "binomial", tref = 60, quiet = TRUE)
  expected <- unname(coef(fit)[["CTmax"]] - coef(fit)[["z"]] * log10(4))
  wald <- tls(fit, t_ref = 240, params = "ctmax", method = "wald")
  expect_equal(wald$summary$median, expected, tolerance = 1e-9)
  expect_lt(wald$summary$lower, expected)
  expect_gt(wald$summary$upper, expected)
  expect_equal(wald$meta$t_ref, 240)
  profiled <- tls(fit, t_ref = 240, params = "ctmax", method = "profile")
  expect_equal(profiled$meta$t_ref, 240)
  expect_equal(profiled$meta$tref, 60)
  expect_equal(wald$meta$tref, 60)
  expect_output(print(wald), "240 minutes")
  recoded <- freqTLS:::tls_refit_at_reference(fit, 240)
  expect_equal(as.numeric(logLik(recoded)), as.numeric(logLik(fit)), tolerance = 1e-7)
  expect_equal(unname(coef(recoded)[["CTmax"]]), expected, tolerance = 1e-5)
  original <- suppressWarnings(extract_tdt(fit, nboot = 5, seed = 10))
  shifted <- suppressWarnings(extract_tdt(fit, nboot = 5, seed = 10, t_ref = 240))
  expect_equal(shifted$CTmax$draws$temp,
               original$CTmax$draws$temp - original$z$draws$z * log10(4))
})

test_that("additive cell summaries use the fitted design and full covariance", {
  raw <- simulate_tls(family = "binomial", group = c("A", "B"),
                      CTmax = c(35, 37), z = 4, times = c(30, 60, 120, 240, 480),
                      tref = 60, seed = 19)
  raw$site <- factor(rep(c("north", "south"), length.out = nrow(raw)))
  dat <- standardize_data(raw, temp = "temp", duration = "duration",
                          n_total = "total", n_surv = "survived",
                          duration_unit = "minutes")
  fit <- fit_4pl(dat, ctmax = ~ group + site, z = ~ group + site,
                 family = "binomial", t_ref = 60, quiet = TRUE)
  summary <- tls(fit, by = c("site", "group"), method = "wald")
  ct <- subset(summary$summary, quantity == "CTmax")
  parameters <- predict(fit, transform(ct, temp = 36), type = "parameters")
  expect_equal(nrow(ct), 4)
  expect_equal(ct$median, parameters$CTmax, tolerance = 1e-8)
  expect_true(all(ct$lower < ct$median & ct$upper > ct$median))
})

test_that("the parameter table reports evaluated shapes on the response scale", {
  raw <- simulate_tls(family = "binomial", CTmax = 36, z = 4,
                      times = c(30, 60, 120, 240, 480), tref = 60, seed = 19)
  dat <- standardize_data(raw, temp = "temp", duration = "duration",
                          n_total = "total", n_surv = "survived",
                          duration_unit = "minutes")
  fit <- fit_4pl(dat, k = ~ temp_c, family = "binomial", quiet = TRUE)
  table <- tdt_parameter_table(fit, method = "wald")
  k <- subset(table, parameter == "k")
  expected <- predict(fit, data.frame(temp = fit$meta$temp_mean), type = "parameters")$k
  expect_equal(k$median, expected)
  expect_identical(k$scale, "natural")
  expect_true(k$lower > 0 && k$lower < k$median && k$median < k$upper)
  expect_false(any(startsWith(table$parameter, "k:")))
})

test_that("grouped response-scale shape tables have one group column", {
  raw <- simulate_tls(family = "binomial", group = c("A", "B"),
                      CTmax = c(35, 37), z = c(4, 5), seed = 59)
  dat <- standardize_data(raw, temp = "temp", duration = "duration",
                          n_total = "total", n_surv = "survived",
                          duration_unit = "minutes")
  fit <- fit_4pl(dat, ctmax = ~ 0 + group, z = ~ 0 + group, k = ~ group * temp_c,
                 family = "binomial", quiet = TRUE)
  table <- tdt_parameter_table(fit, method = "wald", by = "group")
  evaluated <- subset(table, parameter == "k")
  expected <- predict(fit, data.frame(temp = fit$meta$temp_mean,
                                     group = evaluated$group), type = "parameters")$k
  expect_setequal(evaluated$group, c("A", "B"))
  expect_identical(sum(names(table) == "group"), 1L)
  expect_equal(evaluated$median, expected)
})

test_that("general log_z coefficients are labelled on their fitted scale", {
  d <- simulate_tls(family = "binomial", seed = 19)
  d$modifier <- rep(c(-1, 0, 1), length.out = nrow(d))
  dat <- standardize_data(d, temp = "temp", duration = "duration",
                          n_total = "total", n_surv = "survived",
                          duration_unit = "minutes")
  fit <- fit_4pl(dat, z = ~ modifier, quiet = TRUE)
  coefficients <- subset(tidy_parameters(fit), startsWith(parameter, "log_z:"))
  table <- subset(tdt_parameter_table(fit, method = "wald"),
                  startsWith(parameter, "log_z:"))
  expect_equal(nrow(coefficients), 2)
  expect_identical(coefficients$scale, c("log", "log"))
  expect_identical(table$scale, coefficients$scale)
  expect_equal(table$median, coefficients$estimate)
})
