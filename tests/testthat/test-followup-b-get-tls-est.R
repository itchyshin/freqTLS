test_that("get_tls_est exposes bootstrap summaries and paired draws", {
  d <- simulate_tls(family = "binomial", CTmax = 36, z = 4, seed = 101)
  std <- standardize_data(d, temp = "temp", duration = "duration",
                          n_total = "total", n_surv = "survived",
                          duration_unit = "minutes")
  fit <- fit_4pl(std, family = "binomial", t_ref = 60, quiet = TRUE)
  warning_text <- character()
  withCallingHandlers(
    out <- tls(fit, method = "bootstrap", nboot = 12, seed = 5),
    warning = function(w) {
      warning_text <<- c(warning_text, conditionMessage(w))
      invokeRestart("muffleWarning")
    }
  )
  expect_true(any(grepl("unavailable below 20 usable refits", warning_text,
                        fixed = TRUE)))
  expect_true(all(is.na(out$summary$lower) & is.na(out$summary$upper)))
  expect_true(all(out$meta$interval_counts$n_usable == 12L))
  summary <- get_tls_est(out)
  draws <- get_tls_est(out, what = "draws")
  ct <- get_tls_est(out, what = "draws", params = "ctmax")
  expect_true(all(c("quantity", "median", "lower", "upper") %in% names(summary)))
  expect_true(all(c("quantity", ".draw", "value") %in% names(draws)))
  expect_setequal(unique(draws$quantity), c("z", "CTmax"))
  expect_setequal(unique(ct$quantity), "CTmax")
  expect_equal(nrow(ct), 12L)
  expect_equal(length(unique(ct$.draw)), 12L)
})

test_that("get_tls_est reports when profile or Wald results have no draws", {
  d <- simulate_tls(family = "binomial", CTmax = 36, z = 4, seed = 102)
  std <- standardize_data(d, temp = "temp", duration = "duration",
                          n_total = "total", n_surv = "survived",
                          duration_unit = "minutes")
  fit <- fit_4pl(std, family = "binomial", t_ref = 60, quiet = TRUE)
  out <- tls(fit, method = "wald")
  expect_error(get_tls_est(out, what = "draws"), "method = \\\"bootstrap\\\"")
  expect_error(get_tls_est(list(summary = data.frame())), "result from")
})

test_that("get_tls_est rejects a generic tls object and invalid mixed selections", {
  bayes_style_tls <- structure(
    list(draws = tibble::tibble(quantity = "CTmax", value = 36)),
    class = c("tls", "list")
  )
  expect_error(get_tls_est(bayes_style_tls, what = "draws"),
               "freq_tls_summary")

  d <- simulate_tls(family = "binomial", CTmax = 36, z = 4, seed = 103)
  std <- standardize_data(d, temp = "temp", duration = "duration",
                          n_total = "total", n_surv = "survived",
                          duration_unit = "minutes")
  fit <- fit_4pl(std, family = "binomial", t_ref = 60, quiet = TRUE)
  out <- suppressWarnings(tls(fit, method = "bootstrap", nboot = 8, seed = 6))
  expect_error(get_tls_est(out, params = c("CTmax", "typo")),
               "Unknown.*typo")
})

test_that("get_tls_est rejects empty parameter selections", {
  d <- simulate_tls(family = "binomial", CTmax = 36, z = 4, seed = 104)
  std <- standardize_data(d, temp = "temp", duration = "duration",
                          n_total = "total", n_surv = "survived",
                          duration_unit = "minutes")
  fit <- fit_4pl(std, family = "binomial", t_ref = 60, quiet = TRUE)
  out <- tls(fit, method = "wald")

  expect_error(get_tls_est(out, params = ""),
               "params.*non-empty character vector")
})
