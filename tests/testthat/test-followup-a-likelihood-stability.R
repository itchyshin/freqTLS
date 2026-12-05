stability_objective <- function(p, phi, limit = NULL, y = 8, n = 20,
                                family_code = if (is.null(limit)) 1L else 2L) {
  n_rows <- length(p)
  censored <- if (is.null(limit)) rep(FALSE, n_rows) else !is.na(limit)
  intercept <- matrix(1, n_rows, 1)
  data <- list(
    y = ifelse(censored, 0, y), n = rep_len(n, n_rows),
    left_censored = as.integer(censored),
    censor_limit = ifelse(censored, limit, 0),
    log_time = -qlogis(p), temp = rep(0, n_rows),
    X_CT = intercept, X_logz = intercept, X_low = intercept,
    X_up = intercept, X_logk = intercept,
    low_shared = 1L, up_shared = 1L, logk_shared = 1L,
    family_code = family_code, log10_tref = 0,
    low_min = 0, low_w = 0.5, up_min = 0.5, up_w = 0.5,
    fixed_low = 1L, fixed_low_value = 0,
    fixed_up = 1L, fixed_up_value = 1,
    re_index = 0L, re_index_CT = matrix(integer(), n_rows, 0),
    re_sd_index_CT = integer(), n_re_CT_terms = 0L,
    re_index_logz = 0L, re_index_low = 0L, re_index_logk = 0L
  )
  parameters <- list(
    beta_low = 0, beta_up = 0, beta_logk = 0, beta_CT = 0,
    beta_logz = 0, log_phi = log(phi),
    b_CT = numeric(), log_sd_CT = numeric(),
    b_logz = numeric(), log_sd_logz = 0,
    b_low = numeric(), log_sd_low = 0,
    b_logk = numeric(), log_sd_logk = 0
  )
  fixed <- c("beta_low", "beta_up", "beta_logk", "beta_logz",
             "log_sd_logz", "log_sd_low", "log_sd_logk")
  map <- stats::setNames(lapply(fixed, function(x) factor(NA)), fixed)
  TMB::MakeADFun(data, parameters, map = map, DLL = "freqTLS", silent = TRUE)
}

stability_reference_gradient <- function(reference, par, step = 1e-5) {
  vapply(seq_along(par), function(i) {
    h <- rep(0, length(par))
    h[i] <- step
    (reference(par + h) - reference(par - h)) / (2 * step)
  }, numeric(1))
}

test_that("censored Beta CDF and score match pbeta away from and across old switches", {
  cases <- rbind(
    # At the old total-shape and minimum-shape cutoffs.
    c(0.00101,   99999, -7.5),
    c(0.00101,  100001, -7.5),
    c(0.00099,  100001, -7.5),
    # On either side of the old eight-standard-deviation cutoff.
    c(0.00101,  100001, -7.99),
    c(0.00101,  100001, -8.01),
    c(0.99899,  100001,  7.5),
    c(0.3,      400000,  0.6),
    c(0.3,      400000, -0.00501),
    c(0.3,      400000, -0.00499),
    c(0.4,      800000,  0),
    c(0.5,     1000000,  0),
    c(0.7,     1000000, -40),
    c(0.3,           2,  0)
  )
  cases[, 3] <- cases[, 1] + cases[, 3] *
    sqrt(cases[, 1] * (1 - cases[, 1]) / (cases[, 2] + 1))
  cases <- rbind(cases,
    c(10.4 / 15.4, 15.4, 0.4),
    c(0.5 / 128,   128,  0.15),
    c(39.999 / 128, 128, 0.35),
    c(40.001 / 128, 128, 0.35),
    c(0.3,       1e-21,  0.85)
  )
  for (i in seq_len(nrow(cases))) {
    p <- cases[i, 1]
    phi <- cases[i, 2]
    limit <- cases[i, 3]
    obj <- stability_objective(p, phi = 10, limit)
    par <- obj$par
    par[["log_phi"]] <- log(phi)
    reference <- function(par) {
      prob <- plogis(qlogis(p) + par[["beta_CT"]])
      precision <- exp(par[["log_phi"]])
      -pbeta(limit, max(prob * precision, 1e-8),
             max((1 - prob) * precision, 1e-8), log.p = TRUE)
    }
    label <- paste("p =", p, "phi =", phi, "limit =", signif(limit, 8))
    value <- obj$fn(par)
    score <- as.numeric(obj$gr(par))
    expected_score <- stability_reference_gradient(reference, par)
    expect_true(abs(value - reference(par)) < 2e-8, info = label)
    expect_true(all(abs(score - expected_score) < 2e-6 * (1 + abs(expected_score))),
                info = label)
    expect_true(all(is.finite(obj$he(par))), info = label)
  }
})

test_that("censored Beta likelihood is smooth at a symmetric mean", {
  obj <- stability_objective(0.5, phi = 640000, limit = 0.5)
  score <- obj$gr(obj$par)
  hessian <- obj$he(obj$par)
  expect_equal(obj$fn(obj$par), log(2), tolerance = 1e-12)
  expect_lt(abs(score[2]), 1e-9)
  expect_gt(score[1], 0)
  # At the symmetric mean, the CDF's second derivative along CTmax is zero.
  expect_equal(hessian[1, 1], score[1]^2, tolerance = 1e-9)
})

test_that("censored Beta likelihood is finite near a concentrated mean close to one", {
  limit <- 1 - 1e-11
  obj <- stability_objective(limit, phi = 1e17, limit)
  p <- obj$report()$p_fitted
  phi <- exp(obj$par[["log_phi"]])
  expected <- -pbeta(limit, p * phi, (1 - p) * phi, log.p = TRUE)
  expect_equal(obj$fn(obj$par), expected, tolerance = 1e-8)
  expect_true(all(is.finite(obj$gr(obj$par))))
  expect_true(all(is.finite(obj$he(obj$par))))
})

test_that("censored Beta Hessian stays finite at a tiny valid detection limit", {
  cases <- list(
    c(p = 0.05, phi = 10, limit = 1e-10),
    c(p = 0.5, phi = 100, limit = 1e-155)
  )
  for (case in cases) {
    p <- case[["p"]]
    limit <- case[["limit"]]
    obj <- stability_objective(p, phi = case[["phi"]], limit = limit)
    reference <- function(par) {
      prob <- plogis(qlogis(p) + par[["beta_CT"]])
      precision <- exp(par[["log_phi"]])
      -pbeta(limit, prob * precision, (1 - prob) * precision, log.p = TRUE)
    }
    label <- paste(names(case), signif(case, 6), collapse = ", ")
    expect_equal(obj$fn(obj$par), reference(obj$par),
                 tolerance = 1e-9, info = label)
    expect_equal(as.numeric(obj$gr(obj$par)),
                 stability_reference_gradient(reference, obj$par),
                 tolerance = 2e-6, info = label)
    expect_equal(unname(obj$he(obj$par)),
                 unname(stats::optimHess(obj$par, reference)),
                 tolerance = 2e-5, info = label)
  }
})

test_that("saturated inverse logits retain finite likelihood curvature", {
  obj <- stability_objective(0.5, phi = 10, y = 0, n = 20)
  for (shift in c(-710, 710)) {
    par <- obj$par
    par[["beta_CT"]] <- shift
    label <- paste("beta_CT =", shift)
    expect_true(is.finite(obj$fn(par)), info = label)
    expect_true(all(is.finite(obj$gr(par))), info = label)
    expect_true(all(is.finite(obj$he(par))), info = label)
  }
})

test_that("exact Beta density and score remain accurate at large phi", {
  cases <- rbind(
    c(p = 0.5, y = 0.5, phi = 10),
    c(p = 0.5, y = 0.5, phi = 31.999),
    c(p = 0.5, y = 0.5, phi = 32.001),
    c(p = 0.5, y = 0.5, phi = 1e6),
    c(p = 0.5, y = 0.5, phi = 1e12),
    c(p = 0.5, y = 0.5, phi = 1e17),
    c(p = 0.3, y = 0.3 - 2e-9, phi = 1e17),
    c(p = 1e-10, y = 2e-10, phi = 2e10),
    c(p = 1e-10, y = 2e-10, phi = 10)
  )
  for (i in seq_len(nrow(cases))) {
    case <- cases[i, ]
    obj <- stability_objective(case[["p"]], phi = 10, y = case[["y"]],
                               family_code = 2L)
    par <- obj$par
    par[["log_phi"]] <- log(case[["phi"]])
    p <- obj$report(par)$p_fitted
    y <- case[["y"]]
    reference <- function(log_phi) {
      phi <- exp(log_phi)
      -dbeta(y, max(1e-8, p * phi), max(1e-8, (1 - p) * phi), log = TRUE)
    }
    log_phi <- par[["log_phi"]]
    step <- 1e-4
    score <- (reference(log_phi + step) - reference(log_phi - step)) / (2 * step)
    if (case[["phi"]] == 1e17 && p != y) {
      # At this precision, rounding the asymmetric shapes makes finite
      # differences noisy. Integrate the derivative of the Bernoulli
      # divergence in y and use the Stirling score, whose remainder is
      # O(1 / phi) at these fixed interior probabilities.
      delta <- y - p
      integral <- stats::integrate(function(s) {
        location <- p + s * delta
        s / (location * (1 - location))
      }, 0, 1)$value
      score <- exp(log_phi) * delta^2 * integral - 0.5
    }
    label <- paste(names(case), case, collapse = ", ")
    expect_equal(obj$fn(par), reference(log_phi), tolerance = 2e-8, info = label)
    index <- match("log_phi", names(par))
    expect_equal(obj$gr(par)[index], score, tolerance = 2e-7, info = label)
    expect_true(all(is.finite(obj$he(par))), info = label)
  }
})

test_that("mixed exact and censored Beta rows retain both contributions", {
  obj <- stability_objective(
    p = c(0.5, 0.5), phi = 1e17, limit = c(NA_real_, 0.5), y = c(0.5, 0)
  )
  reference <- function(log_phi) {
    shape <- exp(log_phi) / 2
    -dbeta(0.5, shape, shape, log = TRUE) - pbeta(0.5, shape, shape, log.p = TRUE)
  }
  log_phi <- obj$par[["log_phi"]]
  step <- 1e-4
  score <- (reference(log_phi + step) - reference(log_phi - step)) / (2 * step)
  expect_equal(obj$fn(obj$par), reference(log_phi), tolerance = 2e-8)
  expect_equal(obj$gr(obj$par)[match("log_phi", names(obj$par))], score,
               tolerance = 2e-7)
  expect_true(all(is.finite(obj$he(obj$par))))
})

test_that("beta-binomial value and score approach the binomial limit at large phi", {
  p <- 0.4
  y <- 8
  n <- 20
  obj <- stability_objective(p, phi = 10, y = y, n = n)
  # Independent finite-product formula with both floored shapes.
  reference <- function(par) {
    prob <- plogis(qlogis(p) + par[["beta_CT"]])
    phi <- exp(par[["log_phi"]])
    a <- max(prob * phi, 1e-8)
    b <- max((1 - prob) * phi, 1e-8)
    corrections <- function(m, shape) sum(log1p((seq_len(m) - 1) / shape))
    -dbinom(y, n, a / (a + b), log = TRUE) -
      corrections(y, a) - corrections(n - y, b) + corrections(n, a + b)
  }
  # Evaluate the same tape at the floor, at ordinary and intermediate phi,
  # around the large-shape evaluation cutoff, and at the binomial limit.
  for (phi in c(1e-21, 1e-8, 10, 39.999, 40.001, 19999.99, 20000.01,
                1e6, 1e14, 1e15, 1e16, 1e17)) {
    par <- obj$par
    par[["log_phi"]] <- log(phi)
    label <- paste("phi =", phi)
    expect_true(abs(obj$fn(par) - reference(par)) < 2e-10, info = label)
    expect_true(all(abs(as.numeric(obj$gr(par)) -
                          stability_reference_gradient(reference, par)) < 2e-7),
                info = label)
    expect_true(all(is.finite(obj$he(par))), info = label)
  }
  expect_equal(obj$fn(par), -dbinom(y, n, p, log = TRUE), tolerance = 1e-12)
  expect_lt(abs(obj$gr(par)[match("log_phi", names(par))]), 1e-12)
})

test_that("beta-binomial evaluation preserves fractional and endpoint counts", {
  p <- 0.4
  n <- 1
  for (y in c(0, 0.3, 1)) {
    obj <- stability_objective(p, phi = 25, y = y, n = n)
    log_choose <- lgamma(n + 1) - lgamma(y + 1) - lgamma(n - y + 1)
    for (phi in c(25, 1e17)) {
      par <- obj$par
      par[["log_phi"]] <- log(phi)
      a <- p * phi
      b <- (1 - p) * phi
      expected <- if (phi == 25) {
        -log_choose - lbeta(y + a, n - y + b) + lbeta(a, b)
      } else {
        -log_choose - y * log(p) - (n - y) * log1p(-p)
      }
      expect_equal(obj$fn(par), expected, tolerance = 2e-12)
      expect_true(all(is.finite(obj$he(par))))
    }
  }
})
