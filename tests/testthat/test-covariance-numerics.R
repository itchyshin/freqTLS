test_that("structured CTmax and log_z match a dense Gaussian joint objective", {
  n_rows <- 4
  intercept <- matrix(1, n_rows, 1)
  A_CT <- matrix(c(1.4, 0.45, 0.45, 0.8), 2, 2)
  A_logz <- matrix(c(0.7, -0.2, -0.2, 1.5), 2, 2)
  data <- list(
    y = c(9, 8, 4, 1), n = rep(10, n_rows),
    left_censored = rep(0L, n_rows), censor_limit = rep(0, n_rows),
    log_time = log10(c(9, 30, 80, 200)), temp = c(34, 37, 38, 39),
    X_CT = intercept, X_logz = intercept, X_low = intercept,
    X_up = intercept, X_logk = intercept,
    low_shared = 1L, up_shared = 1L, logk_shared = 1L,
    family_code = 0L, log10_tref = log10(60),
    low_min = 0, low_w = 0.5, up_min = 0.5, up_w = 0.5,
    fixed_low = 1L, fixed_low_value = 0, fixed_up = 1L, fixed_up_value = 1,
    # One independent CTmax term precedes the structured term in b_CT.
    re_index = c(0L, 0L, 1L, 1L),
    re_index_CT = cbind(c(0L, 0L, 1L, 1L), c(2L, 3L, 2L, 3L)),
    re_sd_index_CT = c(0L, 0L, 1L, 1L), n_re_CT_terms = 2L,
    re_index_logz = c(1L, 0L, 0L, 1L), re_index_low = 0L, re_index_logk = 0L,
    re_covariance_CT_term = 1L, re_covariance_CT_offset = 2L,
    re_covariance_chol_CT = t(chol(A_CT)),
    re_covariance_chol_logz = t(chol(A_logz))
  )
  parameters <- list(
    beta_low = 0, beta_up = 0, beta_logk = log(2), beta_CT = 39,
    beta_logz = log(4), log_phi = 0,
    b_CT = c(-0.1, 0.3, 0.4, -0.6), log_sd_CT = log(c(0.5, 0.7)),
    b_logz = c(0.13, -0.24), log_sd_logz = log(0.3),
    b_low = numeric(), log_sd_low = 0, b_logk = numeric(), log_sd_logk = 0
  )
  obj <- TMB::MakeADFun(data, parameters, DLL = "freqTLS", silent = TRUE)
  gaussian_nll <- function(b, Sigma) {
    (length(b) * log(2 * pi) +
       as.numeric(determinant(Sigma, logarithm = TRUE)$modulus) +
       drop(crossprod(b, solve(Sigma, b)))) / 2
  }
  prob <- function(par) {
    b_CT <- par[names(par) == "b_CT"]
    b_logz <- par[names(par) == "b_logz"]
    CTmax <- par[["beta_CT"]] + rowSums(matrix(
      b_CT[1L + data$re_index_CT], nrow = n_rows
    ))
    z <- exp(par[["beta_logz"]] + b_logz[1L + data$re_index_logz])
    mid <- data$log10_tref - (data$temp - CTmax) / z
    plogis(-exp(par[["beta_logk"]]) * (data$log_time - mid))
  }
  reference <- function(par) {
    b_CT <- par[names(par) == "b_CT"]
    sd_CT <- exp(par[names(par) == "log_sd_CT"])
    b_logz <- par[names(par) == "b_logz"]
    sd_logz <- exp(par[["log_sd_logz"]])
    -sum(dbinom(data$y, data$n, prob(par), log = TRUE)) -
      sum(dnorm(b_CT[1:2], sd = sd_CT[[1L]], log = TRUE)) +
      gaussian_nll(b_CT[3:4], sd_CT[[2L]]^2 * A_CT) +
      gaussian_nll(b_logz, sd_logz^2 * A_logz)
  }
  expect_equal(obj$fn(obj$par), reference(obj$par), tolerance = 1e-12)
  step <- 1e-5
  ref_gradient <- vapply(seq_along(obj$par), function(i) {
    h <- numeric(length(obj$par))
    h[i] <- step
    (reference(obj$par + h) - reference(obj$par - h)) / (2 * step)
  }, numeric(1))
  expect_equal(as.numeric(obj$gr(obj$par)), ref_gradient, tolerance = 1e-7)

  report <- obj$report(obj$par)
  expect_equal(report$p_fitted, unname(prob(obj$par)), tolerance = 1e-12)
  expect_identical(report$b_CT, parameters$b_CT)
  expect_identical(report$b_logz, parameters$b_logz)
})

test_that("named identity blocks give the same Laplace fit as independent blocks", {
  dat <- expand.grid(duration = c(5, 20, 60, 240), temp = c(34, 37, 40),
                     species = factor(letters[1:6]), batch = factor(1:3))
  b_CT <- c(-0.8, 0.2, 0.7, -0.4, 0.5, -0.2)
  b_logz <- c(-0.19, 0.04, 0.21, -0.10, 0.15, -0.11)
  CTmax <- 38 + b_CT[dat$species] + c(-0.3, 0.35, -0.05)[dat$batch]
  z <- 4 * exp(b_logz[dat$species])
  mid <- log10(60) - (dat$temp - CTmax) / z
  dat$total <- 40
  dat$survived <- round(dat$total * plogis(-3 * (log10(dat$duration) - mid)))
  lev <- rev(levels(dat$species))
  A <- diag(length(lev))
  dimnames(A) <- list(lev, lev)

  independent <- fit_tls(
    tls_bf(survived | trials(total) ~ time(duration) + temp(temp),
           CTmax ~ 1 + (1 | batch) + (1 | species), log_z ~ 1 + (1 | species)),
    data = dat, family = "binomial", tref = 60,
    fixed_low = 0, fixed_up = 1, quiet = TRUE
  )
  identity <- fit_tls(
    tls_bf(survived | trials(total) ~ time(duration) + temp(temp),
           CTmax ~ 1 + (1 | batch) + (1 | gr(species, cov = A)),
           log_z ~ 1 + (1 | gr(species, cov = A))),
    data = dat, data2 = list(A = A), family = "binomial", tref = 60,
    fixed_low = 0, fixed_up = 1, quiet = TRUE
  )

  expect_identical(identity$tmb_inputs, independent$tmb_inputs)
  expect_identical(coef(identity), coef(independent))
  expect_identical(logLik(identity), logLik(independent))
  expect_identical(vcov(identity), vcov(independent))
  expect_null(identity$re_ct_terms[[2L]]$covariance_chol)
  expect_null(identity$re_logz$covariance_chol)
})

test_that("an unused level's scale cannot hide asymmetry in observed levels", {
  levels <- c("a", "b", "unused")
  A <- diag(c(1, 1, 1e10))
  dimnames(A) <- list(levels, levels)
  term <- list(covariance_name = "A", group_var = "species",
               group_levels = levels[1:2])

  A["a", "b"] <- 0.5
  expect_error(tls_resolve_re_covariance(term, list(A = A)), "must be symmetric")

  A["b", "a"] <- 0.5 + 1e-9
  resolved <- tls_resolve_re_covariance(term, list(A = A))
  expected <- A[1:2, 1:2]
  expect_equal(tcrossprod(resolved$covariance_chol),
               (expected + t(expected)) / 2, tolerance = 1e-12)
})

test_that("uniform matrix scaling changes the fitted multiplier on either coordinate", {
  species <- letters[1:10]
  dat <- expand.grid(duration = c(10, 30, 60, 180, 360),
                     temp = c(30, 34, 38, 42), species = species)
  A <- 0.3^abs(outer(seq_along(species), seq_along(species), "-"))
  dimnames(A) <- list(species, species)
  row <- match(dat$species, species)
  set.seed(41)
  truth <- drop(t(chol(A)) %*% rnorm(length(species), 0, 0.7))
  dat$total <- 60

  for (coordinate in c("CTmax", "log_z")) {
    formula <- if (coordinate == "CTmax") {
      tls_bf(survived | trials(total) ~ time(duration) + temp(temp),
             CTmax ~ 1 + (1 | gr(species, cov = A)))
    } else {
      tls_bf(survived | trials(total) ~ time(duration) + temp(temp),
             log_z ~ 1 + (1 | gr(species, cov = A)))
    }
    sigma <- if (coordinate == "CTmax") "sigma_CTmax" else "sigma_logz"
    CTmax <- if (coordinate == "CTmax") 38 + truth[row] else 38
    z <- if (coordinate == "log_z") 4 * exp(0.4 * truth[row]) else 4
    p <- plogis(-4 * (log10(dat$duration / 60) + (dat$temp - CTmax) / z))
    dat$survived <- rbinom(nrow(dat), dat$total, p)
    fit_with <- function(scale) {
      fit_tls(formula, data = dat, data2 = list(A = scale * A),
              family = "binomial", tref = 60, fixed_low = 0, fixed_up = 1,
              quiet = TRUE)
    }
    fitted_sd <- function(fit) {
      fit$estimates$estimate[fit$estimates$parameter == sigma]
    }
    base <- fit_with(1)
    expect_gt(fitted_sd(base), 0.05)
    expect_true(base$convergence$pdHess)

    for (scale in c(1e-200, 1e-12, 1e12, 1e200)) {
      scaled <- fit_with(scale)
      expect_equal(as.numeric(logLik(scaled)), as.numeric(logLik(base)),
                   tolerance = 1e-8)
      expect_equal(fitted_sd(scaled) * sqrt(scale), fitted_sd(base),
                   tolerance = 1e-5)
      expect_equal(ranef(scaled)$estimate, ranef(base)$estimate, tolerance = 1e-5)
      expect_true(scaled$convergence$pdHess)
    }
  }
})
