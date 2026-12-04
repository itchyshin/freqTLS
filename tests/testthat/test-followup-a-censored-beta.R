make_censored_beta_data <- function(grouped = FALSE, seed = 130) {
  if (grouped) {
    dat <- simulate_tls(
      family = "beta", CTmax = c(35, 37), z = c(4, 4), phi = 40,
      group = c("A", "B"), reps = 3, seed = seed
    )
  } else {
    dat <- simulate_tls(
      family = "beta", CTmax = 36, z = 4, phi = 40,
      reps = 3, seed = seed
    )
  }
  dat$censor_limit <- 0.2
  dat$left_censored <- dat$prop <= dat$censor_limit
  dat$prop[dat$left_censored] <- 0
  dat
}

fit_censored_beta <- function(dat, ...) {
  fit_tls(
    dat, y = prop, time = duration, temp = temp, family = "beta", tref = 1,
    quiet = TRUE, ...
  )
}

beta_nll_r <- function(par, fit, dat) {
  get_par <- function(nm) unname(par[grepl(paste0("^", nm), names(par))])
  tmb <- fit$tmb_inputs$data
  low_eta <- as.numeric(tmb$X_low %*% get_par("beta_low"))
  up_eta <- as.numeric(tmb$X_up %*% get_par("beta_up"))
  logk <- as.numeric(tmb$X_logk %*% get_par("beta_logk"))
  CT <- as.numeric(tmb$X_CT %*% get_par("beta_CT"))
  logz <- as.numeric(tmb$X_logz %*% get_par("beta_logz"))
  low <- tmb$low_min + tmb$low_w * plogis(low_eta)
  up <- tmb$up_min + tmb$up_w * plogis(up_eta)
  z <- exp(logz)
  mid <- tmb$log10_tref - (tmb$temp - CT) / z
  p <- low + (up - low) * plogis(-exp(logk) * (tmb$log_time - mid))
  p <- pmin(pmax(p, 1e-12), 1 - 1e-12)
  phi <- exp(get_par("log_phi"))
  a <- pmax(p * phi, 1e-8)
  b <- pmax((1 - p) * phi, 1e-8)
  loglik <- ifelse(
    dat$left_censored,
    pbeta(tmb$censor_limit, a, b, log.p = TRUE),
    dbeta(dat$prop, a, b, log = TRUE)
  )
  -sum(loglik)
}

finite_difference_gradient <- function(par, fn, step = 1e-5) {
  vapply(seq_along(par), function(i) {
    hi <- lo <- par
    hi[i] <- hi[i] + step
    lo[i] <- lo[i] - step
    (fn(hi) - fn(lo)) / (2 * step)
  }, numeric(1))
}

test_that("left-censored Beta uses the log-CDF and retains exact Beta rows", {
  dat <- make_censored_beta_data()
  expect_gt(sum(dat$left_censored), 0L)

  fit <- fit_censored_beta(dat, left_censored = left_censored,
                           censor_limit = censor_limit)
  expect_identical(fit$convergence$code, 0L)
  expect_true(isTRUE(fit$convergence$pdHess))
  expect_identical(fit$tmb_inputs$data$left_censored,
                   as.integer(dat$left_censored))
  expect_equal(fit$tmb_inputs$data$censor_limit, dat$censor_limit)

  r_nll <- function(par) beta_nll_r(par, fit, dat)
  expect_equal(as.numeric(fit$obj$fn(fit$par)), r_nll(fit$par),
               tolerance = 1e-9)
  expect_equal(as.numeric(fit$obj$gr(fit$par)),
               finite_difference_gradient(fit$par, r_nll),
               tolerance = 2e-4)
  expect_equal(unname(fit$obj$he(fit$par)),
               unname(stats::optimHess(fit$par, r_nll)),
               tolerance = 2e-2)

  recovered <- stats::setNames(fit$estimates$estimate,
                               fit$estimates$parameter)
  expect_lt(abs(recovered[["CTmax"]] - 36), 1)
  expect_lt(abs(recovered[["z"]] - 4), 1.5)
  expect_lt(abs(log(recovered[["phi"]] / 40)), 0.6)
})

test_that("exact Beta observations below a declared detection limit are rejected", {
  dat <- make_censored_beta_data()
  dat$left_censored[] <- FALSE
  dat$prop[[1L]] <- 0.01

  expect_error(
    fit_censored_beta(dat, left_censored = left_censored,
                      censor_limit = censor_limit),
    "exact.*below.*detection limit"
  )
})

test_that("censoring bounds inform data-adequacy diagnostics", {
  y <- c(0.95, 0.91, 0.93, 0)
  censored <- c(FALSE, FALSE, FALSE, TRUE)
  limits <- c(0, 0, 0, 0.2)
  codes <- suppressWarnings(freqTLS:::check_tls_data(
    y = y, n = rep(1, length(y)), time = c(1, 2, 4, 8),
    temp = c(30, 32, 34, 36), left_censored = censored,
    censor_limit = limits
  ))

  expect_false("threshold" %in% codes)
  expect_false("low_not_approached" %in% codes)
})

test_that("the binomial-limit warning is specific to beta-binomial fits", {
  args <- list(
    y = c(0.1, 0.3, 0.7, 0.9), n = rep(1, 4),
    time = c(1, 2, 4, 8), temp = c(30, 32, 34, 36), phi = 20000
  )
  beta_codes <- suppressWarnings(do.call(
    freqTLS:::check_tls_data, c(args, list(family_code = 2L))
  ))
  beta_binomial_codes <- suppressWarnings(do.call(
    freqTLS:::check_tls_data, c(args, list(family_code = 1L))
  ))

  expect_false("phi_binomial_limit" %in% beta_codes)
  expect_true("phi_binomial_limit" %in% beta_binomial_codes)
})

test_that("fully left-censored assays trigger an adequacy warning", {
  design <- expand.grid(
    temp = seq(30, 42, by = 2), time = c(30, 60, 120, 240, 480)
  )
  expect_warning(
    codes <- freqTLS:::check_tls_data(
      y = rep(0, nrow(design)), n = rep(1, nrow(design)),
      time = design$time, temp = design$temp,
      left_censored = rep(TRUE, nrow(design))
    ),
    "Every observation is left-censored"
  )
  expect_true("all_left_censored" %in% codes)
})

test_that("left-censored Beta log-CDF stays finite in an underflow tail", {
  fit <- fit_censored_beta(make_censored_beta_data(seed = 129),
                           left_censored = left_censored,
                           censor_limit = censor_limit)
  inputs <- fit$tmb_inputs
  data <- inputs$data
  n_obs <- length(data$y)
  data$y <- rep(0, n_obs)
  data$left_censored <- rep(1L, n_obs)
  data$censor_limit <- rep(0.001, n_obs)
  data$temp <- rep(36, n_obs)
  data$log_time <- rep(-qlogis((0.85 - 0.05) / 0.9) / 5, n_obs)

  parameters <- inputs$parameters
  parameters$beta_low <- qlogis((0.05 - data$low_min) / data$low_w)
  parameters$beta_up <- qlogis((0.95 - data$up_min) / data$up_w)
  parameters$beta_logk <- log(5)
  parameters$beta_CT <- 36
  parameters$beta_logz <- log(4)
  parameters$log_phi <- log(1000)

  obj <- TMB::MakeADFun(
    data = data, parameters = parameters, map = inputs$map,
    random = inputs$random, DLL = "freqTLS", silent = TRUE
  )
  reference_nll <- function(par) {
    par_list <- obj$env$parList(par)
    low <- data$low_min + data$low_w * plogis(par_list$beta_low[1])
    up <- data$up_min + data$up_w * plogis(par_list$beta_up[1])
    k <- exp(par_list$beta_logk[1])
    CTmax <- par_list$beta_CT[1]
    z <- exp(par_list$beta_logz[1])
    mid <- data$log10_tref - (data$temp - CTmax) / z
    p <- low + (up - low) * plogis(-k * (data$log_time - mid))
    phi <- exp(par_list$log_phi)
    -sum(pbeta(data$censor_limit, p * phi, (1 - p) * phi,
                log.p = TRUE))
  }

  ref_value <- reference_nll(obj$par)
  expect_true(is.finite(ref_value))
  expect_gt(ref_value / n_obs, 5000)
  expect_equal(obj$fn(obj$par), ref_value, tolerance = 1e-9)
  expect_equal(as.numeric(obj$gr(obj$par)),
               finite_difference_gradient(obj$par, reference_nll),
               tolerance = 2e-4)
  expect_true(all(is.finite(obj$he(obj$par))))
})

test_that("large-shape central Beta CDF uses accurate differentiable approximation", {
  fit <- fit_censored_beta(make_censored_beta_data(seed = 128),
                           left_censored = left_censored,
                           censor_limit = censor_limit)
  make_one_row_obj <- function(limit, phi, p = 0.5) {
    inputs <- fit$tmb_inputs
    data <- inputs$data
    data$y <- 0
    data$left_censored <- 1L
    data$censor_limit <- limit
    data$log_time <- -qlogis((p - 0.05) / 0.9) / 5
    data$temp <- 36
    for (nm in c("X_CT", "X_logz", "X_low", "X_up", "X_logk")) {
      data[[nm]] <- data[[nm]][1L, , drop = FALSE]
    }
    for (nm in c("re_index", "re_index_logz", "re_index_low", "re_index_logk")) {
      data[[nm]] <- data[[nm]][1L]
    }
    parameters <- inputs$parameters
    parameters$beta_low <- qlogis((0.05 - data$low_min) / data$low_w)
    parameters$beta_up <- qlogis((0.95 - data$up_min) / data$up_w)
    parameters$beta_logk <- log(5)
    parameters$beta_CT <- 36
    parameters$beta_logz <- log(4)
    parameters$log_phi <- log(phi)
    TMB::MakeADFun(data = data, parameters = parameters, map = inputs$map,
                   random = inputs$random, DLL = "freqTLS", silent = TRUE)
  }

  symmetric <- make_one_row_obj(limit = 0.5, phi = 640000)
  expect_equal(as.numeric(symmetric$fn(symmetric$par)), log(2), tolerance = 1e-10)
  phi_index <- match("log_phi", names(symmetric$par))
  expect_lt(abs(symmetric$gr(symmetric$par)[phi_index]), 1e-9)

  a <- 120000
  b <- 280000
  phi <- a + b
  p <- a / phi
  sd <- sqrt(a * b / (phi^2 * (phi + 1)))
  limit <- p + 0.6 * sd
  asymmetric <- make_one_row_obj(limit = limit, phi = phi, p = p)
  ref_nll <- function(log_phi) {
    -pbeta(limit, p * exp(log_phi), (1 - p) * exp(log_phi), log.p = TRUE)
  }
  expect_equal(as.numeric(asymmetric$fn(asymmetric$par)), ref_nll(log(phi)),
               tolerance = 1e-7)
  ref_score <- (ref_nll(log(phi) + 1e-4) - ref_nll(log(phi) - 1e-4)) / 2e-4
  expect_equal(unname(asymmetric$gr(asymmetric$par)[phi_index]), ref_score,
               tolerance = 2e-6)
})

test_that("censored Beta print labels exact rows and excludes placeholders", {
  dat <- make_censored_beta_data(seed = 127)
  fit <- fit_censored_beta(dat, left_censored = left_censored,
                           censor_limit = censor_limit)
  cli_output <- character()
  withCallingHandlers(
    print(fit),
    message = function(cnd) {
      cli_output <<- c(cli_output, conditionMessage(cnd))
      invokeRestart("muffleMessage")
    }
  )
  output <- paste(cli_output, collapse = "\n")
  exact_mean <- mean(dat$prop[!dat$left_censored])
  expect_match(output, "Exact-row mean proportion")
  expect_match(output, paste0("from ", sum(!dat$left_censored), " rows"))
  expect_match(output, paste0(sum(dat$left_censored), " left-censored rows"))
  expect_match(output, format(round(exact_mean, 4), nsmall = 4))

  all_censored <- fit
  all_censored$data_summary$n_exact <- 0L
  all_censored$data_summary$n_left_censored <- all_censored$data_summary$n_obs
  all_censored$data_summary$mean_exact_proportion <- NA_real_
  all_cli_output <- character()
  withCallingHandlers(
    print(all_censored),
    message = function(cnd) {
      all_cli_output <<- c(all_cli_output, conditionMessage(cnd))
      invokeRestart("muffleMessage")
    }
  )
  all_output <- paste(all_cli_output, collapse = "\n")
  expect_match(all_output, "no exact-row mean proportion")
})

test_that("uncensored Beta remains identical and both interfaces agree", {
  dat <- simulate_tls(family = "beta", CTmax = 36, z = 4, phi = 40,
                      reps = 3, seed = 131)
  ordinary <- fit_censored_beta(dat)
  explicit_uncensored <- fit_censored_beta(
    dat, left_censored = rep(FALSE, nrow(dat)),
    censor_limit = min(dat$prop) / 2
  )
  expect_identical(ordinary$par, explicit_uncensored$par)
  expect_identical(ordinary$logLik, explicit_uncensored$logLik)

  censored <- make_censored_beta_data(seed = 132)
  column_fit <- fit_censored_beta(censored, left_censored = left_censored,
                                  censor_limit = censor_limit)
  formula_fit <- fit_tls(
    tls_bf(prop ~ time(duration) + temp(temp)), data = censored,
    family = "beta", tref = 1, quiet = TRUE,
    left_censored = left_censored, censor_limit = censor_limit
  )
  expect_equal(column_fit$par, formula_fit$par, tolerance = 1e-10)
})

test_that("censored Beta inputs are explicit and validated", {
  dat <- make_censored_beta_data()
  expect_error(fit_censored_beta(dat, left_censored = left_censored),
               "Supply.*together")
  expect_error(fit_censored_beta(dat, left_censored = rep(TRUE, 2),
                                 censor_limit = 0.2),
               "one value per observation")
  expect_error(fit_censored_beta(dat, left_censored = c(NA, rep(FALSE, nrow(dat) - 1)),
                                 censor_limit = 0.2),
               "non-missing logical")
  expect_error(fit_censored_beta(dat, left_censored = left_censored,
                                 censor_limit = 1), "strictly in \\(0, 1\\)")
  bad_y <- dat
  bad_y$prop[which(bad_y$left_censored)[1]] <- 0.9
  expect_error(fit_censored_beta(bad_y, left_censored = left_censored,
                                 censor_limit = censor_limit),
               "at or below")
  missing_y <- dat
  missing_y$prop[which(!missing_y$left_censored)[1]] <- NA_real_
  expect_error(fit_censored_beta(missing_y, left_censored = left_censored,
                                 censor_limit = censor_limit),
               "must not contain missing values")

  count <- simulate_tls(family = "binomial", CTmax = 36, z = 4, seed = 133)
  expect_error(
    fit_tls(count, y = survived, n = total, time = duration, temp = temp,
            family = "binomial", tref = 1, quiet = TRUE,
            left_censored = rep(FALSE, nrow(count)), censor_limit = 0.2),
    "only with.*beta"
  )
})

test_that("standardize_data and fit_4pl retain flagged boundary placeholders", {
  dat <- make_censored_beta_data(seed = 134)
  raw <- data.frame(
    temp_celsius = dat$temp, duration_min = dat$duration, value = dat$prop,
    cens = dat$left_censored, limit = dat$censor_limit
  )
  expect_no_warning(standardized <- standardize_data(
    raw, temp = "temp_celsius", duration = "duration_min",
    proportion = "value", left_censored = "cens", censor_limit = "limit",
    duration_unit = "minutes"
  ))
  expect_identical(standardized$left_censored, dat$left_censored)
  expect_true(all(standardized$survival[standardized$left_censored] == 0))
  expect_no_warning(fit_4pl(standardized, t_ref = 1, family = "beta",
                            method = "wald", quiet = TRUE))
})

test_that("bootstrap resamples regenerate censoring and keep replicate rows", {
  applied <- tls_apply_beta_censoring(
    c(0.01, 0.20, 0.21, 0.9), c(0.1, 0.2, 0.2, 0.3)
  )
  expect_identical(applied$left_censored, c(TRUE, TRUE, FALSE, FALSE))
  expect_equal(applied$y[applied$left_censored], c(0.1, 0.2))
  expect_equal(tls_apply_beta_censoring(c(0, 1), c(0, 0)), c(1e-6, 1 - 1e-6))

  fit <- fit_censored_beta(make_censored_beta_data(seed = 135),
                           left_censored = left_censored,
                           censor_limit = censor_limit)
  boot <- tls_bootstrap_replicates(fit, nboot = 4, seed = 136)
  expect_equal(nrow(boot$replicates), 4L)
  expect_length(boot$converged, 4L)
})

test_that("Beta bootstrap preserves exact interiors and respects high limits", {
  applied <- tls_apply_beta_censoring(
    c(5e-7, 0.9999999, 1, 0),
    c(0, 0.9999998, 0.9999998, 0)
  )

  expect_equal(applied$y[1:2], c(5e-7, 0.9999999))
  expect_equal(applied$y[3], 0.9999998)
  expect_equal(applied$y[4], 1e-6)
  expect_false(any(applied$left_censored))
  expect_true(all(applied$y > 0 & applied$y < 1))
  expect_true(all(applied$y >= c(0, 0.9999998, 0.9999998, 0)))
  uncensored <- tls_apply_beta_censoring(c(5e-7, 0.5, 1), c(0, 0, 0))
  expect_equal(uncensored, c(5e-7, 0.5, 1 - 1e-6))
})

test_that("grouped contrast refits receive censoring inputs", {
  dat <- make_censored_beta_data(grouped = TRUE, seed = 137)
  fit <- fit_tls(dat, y = prop, time = duration, temp = temp, group = group,
                 family = "beta", tref = 1, quiet = TRUE,
                 left_censored = left_censored,
                 censor_limit = censor_limit)
  target <- list(ref = "A", alt = "B", which_par = "dCTmax",
                 parm = "dCTmax:A-B")
  contrast <- tls_contrast_refit(fit, target)
  expect_identical(contrast$fit$tmb_inputs$data$left_censored,
                   as.integer(dat$left_censored))
  expect_true(is.finite(contrast$fit$obj$fn(contrast$fit$par)))
})
