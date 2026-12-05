test_that("tls maps legacy mode and p onto target_surv", {
  raw <- simulate_tls(family = "binomial", CTmax = 36, z = 4, seed = 721)
  standardized <- standardize_data(
    raw, temp = "temp", duration = "duration", n_total = "total",
    n_surv = "survived", duration_unit = "minutes"
  )
  fit <- suppressWarnings(fit_4pl(
    standardized, family = "binomial", t_ref = 60, quiet = TRUE
  ))

  modern_absolute <- tls(fit, target_surv = 0.5, nboot = 20, seed = 11)
  legacy_absolute <- tls(fit, mode = "absolute", p = 0.5,
                         nboot = 20, seed = 11)
  legacy_p <- tls(fit, p = 0.5, nboot = 20, seed = 11)
  expect_equal(get_tls_est(legacy_absolute), get_tls_est(modern_absolute))
  expect_equal(get_tls_est(legacy_p), get_tls_est(modern_absolute))

  modern_relative <- tls(fit, target_surv = "relative", nboot = 20, seed = 12)
  legacy_relative <- tls(fit, mode = "relative",
                         nboot = 20, seed = 12)
  expect_equal(get_tls_est(legacy_relative), get_tls_est(modern_relative))
  expect_error(tls(fit, mode = "relative", p = 0.5),
               "p has no effect")
  expect_error(tls(fit, target_surv = 0.9, mode = "absolute", p = 0.5),
               "target_surv or its legacy")
  expect_error(tls(fit, target_surv = 0.9, p = 0.5),
               "target_surv or its legacy")
})

test_that("tls explains recognized Bayesian-only and unknown arguments", {
  raw <- simulate_tls(family = "binomial", CTmax = 36, z = 4, seed = 722)
  standardized <- standardize_data(
    raw, temp = "temp", duration = "duration", n_total = "total",
    n_surv = "survived", duration_unit = "minutes"
  )
  fit <- fit_4pl(standardized, family = "binomial", t_ref = 60,
                 quiet = TRUE)
  expect_error(tls(fit, ndraws = 100),
               "bayesTLS arguments are not used by freqTLS")
  expect_error(tls(fit, unfamiliar_option = TRUE),
               "not recognized by freqTLS")
})

test_that("tls rejects invalid interval methods before bootstrap routing", {
  raw <- simulate_tls(family = "binomial", CTmax = 36, z = 4, seed = 725)
  standardized <- standardize_data(
    raw, temp = "temp", duration = "duration", n_total = "total",
    n_surv = "survived", duration_unit = "minutes"
  )
  fit <- suppressWarnings(fit_4pl(
    standardized, family = "binomial", t_ref = 60, quiet = TRUE
  ))

  expect_error(tls(fit, target_surv = "absolute", method = "nonsense",
                   nboot = 5, seed = 17), "method")
  expect_error(tls(fit, lethal = TRUE, method = "nonsense",
                   nboot = 5, seed = 18), "method")
})

test_that("tls rejects malformed lethal flags", {
  raw <- simulate_tls(family = "binomial", CTmax = 36, z = 4, seed = 727)
  standardized <- standardize_data(
    raw, temp = "temp", duration = "duration", n_total = "total",
    n_surv = "survived", duration_unit = "minutes"
  )
  fit <- fit_4pl(standardized, family = "binomial", t_ref = 60,
                 method = "wald", quiet = TRUE)

  for (bad_lethal in list("yes", c(TRUE, FALSE), NA, 1, logical())) {
    expect_error(
      tls(fit, lethal = bad_lethal, method = "wald"),
      "single non-missing logical value"
    )
  }
})

test_that("tls convenience wrappers forward aliases and reject unsupported options", {
  raw <- simulate_tls(family = "binomial", CTmax = 36, z = 4, seed = 723)
  standardized <- standardize_data(
    raw, temp = "temp", duration = "duration", n_total = "total",
    n_surv = "survived", duration_unit = "minutes"
  )
  fit <- fit_4pl(standardized, family = "binomial", t_ref = 60,
                 quiet = TRUE)

  z_legacy <- tls_z(fit, mode = "absolute", p = 0.5,
                    nboot = 20, seed = 13)
  z_modern <- tls(fit, params = "z", target_surv = 0.5,
                  nboot = 20, seed = 13)
  expect_equal(get_tls_est(z_legacy), get_tls_est(z_modern))
  ct_legacy <- tls_ctmax(
    fit, p = 0.5, nboot = 20, seed = 14
  )
  ct_modern <- tls(fit, params = "ctmax", target_surv = 0.5,
                   nboot = 20, seed = 14)
  expect_setequal(get_tls_est(ct_legacy)$quantity, "CTmax")
  expect_equal(get_tls_est(ct_legacy), get_tls_est(ct_modern))
  tcrit <- tls_tcrit(fit, mode = "absolute", p = 0.5,
                     nboot = 20, seed = 15)
  tcrit_modern <- tls(fit, params = "tcrit", target_surv = 0.5,
                      lethal = TRUE,
                      nboot = 20, seed = 15)
  expect_equal(get_tls_est(tcrit), get_tls_est(tcrit_modern))
  expect_setequal(get_tls_est(tcrit)$quantity, "Tcrit")
  expect_setequal(unique(get_tls_est(tcrit, what = "draws")$quantity),
                  "Tcrit")

  expect_error(tls_z(fit, ndraws = 50),
               "bayesTLS arguments are not used by freqTLS")
  expect_error(tls_ctmax(fit, ndraws = 50),
               "bayesTLS arguments are not used by freqTLS")
  expect_error(tls_tcrit(fit, ndraws = 50),
               "bayesTLS arguments are not used by freqTLS")
})

test_that("tls params accepts Bayesian quantity vectors and Tcrit selection", {
  raw <- simulate_tls(family = "binomial", CTmax = 36, z = 4, seed = 724)
  standardized <- standardize_data(
    raw, temp = "temp", duration = "duration", n_total = "total",
    n_surv = "survived", duration_unit = "minutes"
  )
  fit <- fit_4pl(standardized, family = "binomial", t_ref = 60,
                 quiet = TRUE)
  pair <- tls(fit, params = c("z", "CTmax"), method = "wald")
  expect_setequal(pair$summary$quantity, c("z", "CTmax"))
  expect_error(tls(fit, params = "tcrit"), "requires.*lethal = TRUE")
  tcrit <- tls(fit, params = "tcrit", target_surv = "absolute",
               lethal = TRUE,
               nboot = 20, seed = 16)
  expect_setequal(tcrit$summary$quantity, "Tcrit")
  expect_setequal(unique(get_tls_est(tcrit, what = "draws")$quantity),
                  "Tcrit")
})

test_that("explicit tls quantity selection controls Tcrit inclusion", {
  raw <- simulate_tls(family = "binomial", CTmax = 36, z = 4, seed = 726)
  standardized <- standardize_data(
    raw, temp = "temp", duration = "duration", n_total = "total",
    n_surv = "survived", duration_unit = "minutes"
  )
  fit <- fit_4pl(standardized, family = "binomial", t_ref = 60,
                 method = "wald", quiet = TRUE)

  z_only <- tls(fit, params = "z", lethal = TRUE, method = "wald")
  expect_identical(z_only$summary$quantity, "z")
  expect_identical(z_only$meta$params, "z")
  expect_identical(z_only$meta$method, "wald")

  pair <- tls(fit, params = c("z", "ctmax"), lethal = TRUE,
              method = "wald")
  expect_setequal(pair$summary$quantity, c("z", "CTmax"))
  expect_setequal(pair$meta$params, c("z", "CTmax"))

  all_lethal <- tls(fit, params = "all", lethal = TRUE,
                    nboot = 20, seed = 27)
  expect_setequal(all_lethal$summary$quantity, c("z", "CTmax", "Tcrit"))
  expect_setequal(all_lethal$meta$params, c("z", "CTmax", "Tcrit"))

  named_all_lethal <- tls(fit, params = c(selection = "all"), lethal = TRUE,
                          nboot = 20, seed = 27)
  expect_setequal(named_all_lethal$summary$quantity,
                  c("z", "CTmax", "Tcrit"))
  expect_setequal(named_all_lethal$meta$params,
                  c("z", "CTmax", "Tcrit"))
})
