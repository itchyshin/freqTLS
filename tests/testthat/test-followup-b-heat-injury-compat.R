test_that("heat-injury aliases match freqTLS arguments", {
  raw <- simulate_tls(family = "binomial", CTmax = 36, z = 4, seed = 701)
  std <- standardize_data(
    raw, temp = "temp", duration = "duration", n_total = "total",
    n_surv = "survived", duration_unit = "minutes"
  )
  fit <- fit_4pl(std, family = "binomial", t_ref = 60, quiet = TRUE)
  time_min <- seq(0, 120, by = 10)
  trace_min <- data.frame(time = time_min, temp = 34 + time_min / 30)
  trace_hours <- transform(trace_min, time = time / 60)

  expect_equal(
    predict_heat_injury(fit, trace_min),
    predict_heat_injury(fit, trace_hours, trace_unit = "hours")
  )
  expect_equal(
    predict_heat_injury(fit, trace_min, t_c = 35),
    predict_heat_injury(fit, trace_min, T_c = 35)
  )
  expect_equal(
    predict_heat_injury(fit, trace_min),
    predict_heat_injury(fit, trace_min, target_surv = "relative")
  )
  expect_equal(
    predict_heat_injury(fit, trace_min, target_surv = 0.5),
    predict_heat_injury(fit, trace_min, target_surv = "absolute")
  )
  expect_error(predict_heat_injury(fit, trace_min, t_c = 35, T_c = 36),
               "cannot both be supplied")
})

test_that("heat-injury aliases preserve repair and reversibility behavior", {
  raw <- simulate_tls(family = "binomial", CTmax = 36, z = 4, seed = 702)
  std <- standardize_data(
    raw, temp = "temp", duration = "duration", n_total = "total",
    n_surv = "survived", duration_unit = "minutes"
  )
  fit <- fit_4pl(std, family = "binomial", t_ref = 60, quiet = TRUE)
  trace <- data.frame(time = seq(0, 120, by = 10),
                      temp = c(39, 39, 39, 39, 39, 39, 34, 34, 34, 34, 34, 34, 34))
  repair <- list(r_ref = 0.1 / 60, t_a = 50000, t_al = 50000, t_ah = 50000,
                 t_l = 280, t_h = 320, t_ref = 298)
  repair_bayes <- list(r_ref = 0.1, TA = 50000, TAL = 50000, TAH = 50000,
                       TL = 280, TH = 320, TREF = 298)
  repair_bayes_lower <- list(r_ref = 0.1, t_a = 50000, t_al = 50000,
                             t_ah = 50000, t_l = 280, t_h = 320, t_ref = 298)

  expect_equal(
    suppressWarnings(predict_heat_injury(fit, trace, repair = repair)),
    suppressWarnings(predict_heat_injury(fit, trace, repair = TRUE,
                                         repair_pars = repair_bayes))
  )
  expect_equal(predict_heat_injury(fit, trace),
               predict_heat_injury(fit, trace, repair = FALSE))
  expect_equal(suppressWarnings(predict_heat_injury(
    fit, trace, repair_pars = repair_bayes
  )), suppressWarnings(predict_heat_injury(
    fit, trace, repair = TRUE, repair_pars = repair_bayes
  )))
  expect_equal(suppressWarnings(predict_heat_injury(
    fit, trace, repair_pars = repair_bayes_lower
  )), suppressWarnings(predict_heat_injury(
    fit, trace, repair = TRUE, repair_pars = repair_bayes
  )))
  expect_error(predict_heat_injury(fit, trace,
                                   repair = as.list(c(repair_bayes,
                                                      t_a = 50000))),
               "Uppercase Bayesian")
  expect_error(predict_heat_injury(fit, trace, repair = TRUE),
               "supply.*repair_pars")
  celsius_repair <- repair_bayes
  celsius_repair$TL <- 17
  expect_error(predict_heat_injury(fit, trace, repair = TRUE,
                                   repair_pars = celsius_repair),
               "Kelvin")
  expect_equal(
    predict_heat_injury(fit, trace, irreversible = FALSE),
    predict_heat_injury(fit, trace, irreversible_mortality = FALSE)
  )
  expect_error(predict_heat_injury(fit, trace, irreversible = FALSE,
                                   irreversible_mortality = TRUE),
               "disagree")
  expect_error(predict_heat_injury(fit, trace, irreversible = TRUE,
                                   irreversible_mortality = FALSE),
               "disagree")
  expect_error(predict_heat_injury(fit, trace, repair = FALSE,
                                   repair_pars = repair_bayes),
               "cannot be supplied")
  expect_error(predict_heat_injury(fit, trace, trace_unit = "fortnights"),
               "Cannot convert")
  expect_error(predict_heat_injury(fit, trace, repair = repair,
                                   repair_pars = repair_bayes),
               "cannot both be supplied")
})

test_that("heat-injury envelope and plot forward compatibility aliases", {
  raw <- simulate_tls(family = "binomial", CTmax = 36, z = 4, seed = 703)
  std <- standardize_data(
    raw, temp = "temp", duration = "duration", n_total = "total",
    n_surv = "survived", duration_unit = "minutes"
  )
  fit <- fit_4pl(std, family = "binomial", t_ref = 60, quiet = TRUE)
  trace <- data.frame(time = seq(0, 60, by = 10),
                      temp = c(38, 38, 38, 38, 34, 34, 34))
  trace_hours <- transform(trace, time = time / 60)
  repair_pars <- list(r_ref = 0.1, TA = 50000, TAL = 50000, TAH = 50000,
                      TL = 280, TH = 320, TREF = 298)
  minutes <- suppressWarnings(heat_injury_envelope(
    fit, trace, target_surv = "absolute", T_c = 32, repair = TRUE,
    repair_pars = repair_pars, nboot = 20, seed = 8
  ))
  hours <- suppressWarnings(heat_injury_envelope(
    fit, trace_hours, target_surv = 0.5, t_c = 32, repair = TRUE,
    repair_pars = repair_pars, trace_unit = "hours",
    nboot = 20, seed = 8
  ))
  expect_equal(minutes, hours)
  expect_s3_class(suppressWarnings(plot_heat_injury(
    fit, trace_hours, target_surv = "absolute", T_c = 32, repair = TRUE,
    repair_pars = repair_pars, trace_unit = "hours", nboot = 20, seed = 8
  )), "ggplot")
})

test_that("heat-injury aliases preserve grouped trajectory labels", {
  raw_a <- simulate_tls(family = "binomial", CTmax = 34, z = 4, seed = 704)
  raw_b <- simulate_tls(family = "binomial", CTmax = 38, z = 4, seed = 705)
  raw_a$group <- "A"
  raw_b$group <- "B"
  raw <- rbind(raw_a, raw_b)
  std <- standardize_data(
    raw, temp = "temp", duration = "duration", n_total = "total",
    n_surv = "survived", duration_unit = "minutes"
  )
  fit <- fit_4pl(std, by = "group", family = "binomial", t_ref = 60,
                 quiet = TRUE)
  trace <- data.frame(time = seq(0, 60, by = 10),
                      temp = c(38, 38, 38, 38, 34, 34, 34))
  trace_hours <- transform(trace, time = time / 60)
  point <- lapply(c("A", "B"), function(g) {
    native <- predict_heat_injury(fit, trace, group = g)
    converted <- predict_heat_injury(fit, trace_hours, group = g,
                                     trace_unit = "hours")
    expect_equal(native, converted)
    native
  })
  expect_false(isTRUE(all.equal(point[[1]]$survival, point[[2]]$survival)))
  bands <- lapply(c("A", "B"), function(g) {
    suppressWarnings(heat_injury_envelope(
      fit, trace_hours, group = g, target_surv = "relative",
      trace_unit = "hours", nboot = 20, seed = 9
    ))
  })
  expect_equal(bands[[1]]$survival, point[[1]]$survival)
  expect_equal(bands[[2]]$survival, point[[2]]$survival)
})
