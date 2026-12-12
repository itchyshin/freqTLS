test_that("survival bands evaluate group-specific asymptotes and steepness", {
  data <- simulate_tls(
    family = "binomial", group = c("A", "B"),
    CTmax = c(35, 38), z = c(4, 3), low = c(0.05, 0.15),
    up = c(0.90, 0.97), k = c(3, 9),
    times = c(2, 8, 30, 60, 240, 960), tref = 60, seed = 4
  )
  fit <- fit_tls(
    tls_bf(survived | trials(total) ~ time(duration) + temp(temp),
           CTmax ~ group, log_z ~ group, low ~ 0 + group,
           up ~ 0 + group, log_k ~ 0 + group),
    data = data, family = "binomial", tref = 60, quiet = TRUE
  )
  boot <- tls_bootstrap_replicates(fit, nboot = 10, seed = 14)
  draws <- boot$replicates[boot$converged, , drop = FALSE]
  expect_gte(nrow(draws), 2L)

  band <- predict_survival_curves(fit, temps = 36, durations = 60, nboot = 10, seed = 14)
  grid <- band$summary
  expect_equal(grid$group, c("A", "B"))
  expected <- vapply(grid$group, function(g) {
    column <- function(parameter) draws[, paste0(parameter, ":", g)]
    low <- column("low")
    up <- column("up")
    k <- column("k")
    mid <- log10(60) - (36 - column("CTmax")) / column("z")
    prediction <- low + (up - low) * plogis(-k * (log10(60) - mid))
    quantile(prediction, c(0.025, 0.5, 0.975), names = FALSE)
  }, numeric(3))
  expect_equal(as.matrix(grid[4:6]), t(expected), ignore_attr = TRUE)
})
