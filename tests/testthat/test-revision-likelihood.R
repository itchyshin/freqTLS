test_that("beta-binomial likelihood uses the floored shapes consistently", {
  n <- 7
  y <- 2
  p <- 0.3
  phi <- 1e-12
  floor <- 1e-8
  a <- max(p * phi, floor)
  b <- max((1 - p) * phi, floor)

  expected <- lchoose(n, y) + lbeta(y + a, n - y + b) - lbeta(a, b)
  gamma_form <- lchoose(n, y) + lgamma(a + b) - lgamma(n + a + b) +
    lgamma(y + a) - lgamma(a) + lgamma(n - y + b) - lgamma(b)

  expect_equal(gamma_form, expected, tolerance = 1e-12)
  expect_true(is.finite(gamma_form))
})

test_that("compiled beta-binomial likelihood matches an independent R calculation", {
  d <- simulate_tls(family = "beta_binomial", CTmax = 36, z = 4,
                    phi = 25, seed = 45)
  fit <- suppressWarnings(fit_tls(d, y = survived, n = total, time = duration,
                                  temp = temp, family = "beta_binomial",
                                  tref = 1, quiet = TRUE))
  est <- stats::setNames(fit$estimates$estimate, fit$estimates$parameter)
  td <- fit$tmb_inputs$data
  for (phi in c(25, 1e-12)) {
    pars <- fit$opt$par
    pars["log_phi"] <- log(phi)
    mid <- log10(fit$tref) - (td$temp - est[["CTmax"]]) / est[["z"]]
    prob <- est[["low"]] + (est[["up"]] - est[["low"]]) *
      stats::plogis(-est[["k"]] * (td$log_time - mid))
    prob <- pmin(pmax(prob, 1e-12), 1 - 1e-12)
    a <- pmax(prob * phi, 1e-8)
    b <- pmax((1 - prob) * phi, 1e-8)
    expected_loglik <- sum(lchoose(td$n, td$y) +
      lbeta(td$y + a, td$n - td$y + b) - lbeta(a, b))
    expect_equal(fit$obj$fn(pars), -expected_loglik, tolerance = 1e-7)
  }
})

test_that("formula predictors with missing values fail before model.matrix drops rows", {
  d <- simulate_tls(family = "binomial", CTmax = 36, z = 4, seed = 41)
  d$ctmax_predictor <- seq_len(nrow(d))
  d$ctmax_predictor[3] <- NA_real_

  expect_error(
    fit_tls(
      tls_bf(
        survived | trials(total) ~ time(duration) + temp(temp),
        CTmax ~ ctmax_predictor
      ),
      data = d, family = "binomial", tref = 1
    ),
    "CTmax.*predictors.*missing|missing values found.*ctmax_predictor"
  )
  expect_true(is.numeric(d$ctmax_predictor))

  d$log_z_predictor <- seq_len(nrow(d))
  d$log_z_predictor[4] <- NA_real_
  expect_error(
    fit_tls(
      tls_bf(
        survived | trials(total) ~ time(duration) + temp(temp),
        log_z ~ log_z_predictor
      ),
      data = d, family = "binomial", tref = 1
    ),
    "log_z.*predictors.*missing|missing values found.*log_z_predictor"
  )

  d$shape_predictor <- seq_len(nrow(d))
  d$shape_predictor[5] <- NA_real_
  expect_error(
    fit_tls(
      tls_bf(
        survived | trials(total) ~ time(duration) + temp(temp),
        low ~ shape_predictor
      ),
      data = d, family = "binomial", tref = 1
    ),
    "low.*predictors.*missing|shape_predictor"
  )
  expect_error(
    fit_tls(
      tls_bf(
        survived | trials(total) ~ time(duration) + temp(temp),
        up ~ shape_predictor
      ),
      data = d, family = "binomial", tref = 1
    ),
    "up.*predictors.*missing|shape_predictor"
  )
  expect_error(
    fit_tls(
      tls_bf(
        survived | trials(total) ~ time(duration) + temp(temp),
        log_k ~ shape_predictor
      ),
      data = d, family = "binomial", tref = 1
    ),
    "log_k.*predictors.*missing|shape_predictor"
  )
  expect_true(is.numeric(d$shape_predictor))
})
