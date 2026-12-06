test_that("survival bands reject group-specific shapes before bootstrap refits", {
  data <- simulate_tls(
    family = "binomial", group = c("A", "B"),
    CTmax = c(35, 38), z = c(4, 3), low = c(0.05, 0.15),
    up = c(0.90, 0.97), k = c(3, 9), seed = 4
  )
  fit <- fit_tls(
    tls_bf(survived | trials(total) ~ time(duration) + temp(temp),
           CTmax ~ group, log_z ~ group, low ~ 0 + group,
           up ~ 0 + group, log_k ~ 0 + group),
    data = data, family = "binomial", tref = 1, quiet = TRUE
  )
  testthat::local_mocked_bindings(
    tls_bootstrap_replicates = function(...) stop("Bootstrap should not run")
  )
  expect_error(
    predict_survival_curves(fit, temps = 36, durations = 1, nboot = 5),
    "low.*up.*log_k.*varying fixed-effect shape design"
  )
})
