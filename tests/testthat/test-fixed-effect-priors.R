prior_test_data <- function(grouped = FALSE) {
  simulate_tls(
    family = "binomial", temps = seq(34, 46, by = 2),
    times = c(15, 30, 60, 120, 240), tref = 60,
    CTmax = if (grouped) c(39, 41) else 40,
    z = 4, group = if (grouped) c("a", "b") else NULL,
    low = 0, up = 1, n = 20, reps = 1, seed = 412
  )
}

prior_test_fit <- function(data, ..., grouped = FALSE) {
  group_values <- if (grouped) data$group else NULL
  fit_tls(data, y = survived, n = total, time = duration, temp = temp,
          group = group_values,
          family = "binomial", tref = 60, fixed_low = 0, fixed_up = 1,
          quiet = TRUE, ...)
}

test_that("omitting priors and explicitly passing NULL give the same inference", {
  for (grouped in c(FALSE, TRUE)) {
    d <- prior_test_data(grouped)
    plain <- prior_test_fit(d, grouped = grouped)
    same <- prior_test_fit(d, grouped = grouped, priors = NULL)

    expect_null(plain$priors)
    expect_null(same$priors)
    expect_identical(coef(plain), coef(same))
    expect_identical(logLik(plain), logLik(same))
    expect_identical(predict(plain, d), predict(same, d))
    expect_equal(confint(plain, method = "wald"), confint(same, method = "wald"))
  }
})

test_that("the TMB objective adds a Normal penalty once per named coefficient", {
  d <- prior_test_data(TRUE)
  fit_model <- function(...) {
    fit_tls(
      tls_bf(survived | trials(total) ~ time(duration) + temp(temp),
             CTmax ~ group, log_z ~ group),
      data = d, family = "binomial", tref = 60, fixed_low = 0, fixed_up = 1,
      quiet = TRUE, ...
    )
  }
  plain <- fit_model()
  # Target the second CTmax coefficient and first log_z coefficient deliberately.
  targets <- data.frame(
    parameter = c("CTmax", "log_z"),
    term = c(plain$fixed_levels$CTmax[[2L]], plain$fixed_levels$log_z[[1L]]),
    mean = c(40, log(3)), sd = c(0.8, 0.3)
  )
  fit <- fit_model(priors = targets)

  expect_equal(fit$priors$index, c(1L, 0L))
  expect_identical(fit$priors$term, targets$term)
  par <- fit$par
  beta_CT <- unname(par[names(par) == "beta_CT"])
  beta_log_z <- unname(par[names(par) == "beta_logz"])
  beta <- c(beta_CT[2L], beta_log_z[1L])
  design <- fit$tmb_inputs$data
  CTmax <- drop(design$X_CT %*% beta_CT)
  z <- exp(drop(design$X_logz %*% beta_log_z))
  midpoint <- log10(60) - (d$temp - CTmax) / z
  p <- plogis(-exp(par[["beta_logk"]]) * (log10(d$duration) - midpoint))
  likelihood <- sum(dbinom(d$survived, d$total, p, log = TRUE))
  penalty <- sum(0.5 * ((beta - targets$mean) / targets$sd)^2)

  expect_true(all(is.finite(p) & p > 0 & p < 1))
  expect_equal(predict(fit, d, type = "survival"), unname(p), tolerance = 1e-10)
  expect_equal(fit$data_logLik, likelihood, tolerance = 1e-8)
  expect_equal(fit$opt$objective, -likelihood + penalty, tolerance = 1e-8)
  expect_equal(fit$obj$fn(par), -likelihood + penalty, tolerance = 1e-8)
})

test_that("a fixed penalty leaves the Laplace contribution outside the penalty", {
  d <- simulate_tls(
    family = "binomial", temps = seq(34, 44, by = 2),
    times = c(15, 30, 60, 120, 240), tref = 60, CTmax = 39, z = 4,
    n = 20, reps = 1, low = 0, up = 1, re_sd = 1.5, n_re_groups = 8,
    re_group_name = "colony", seed = 101
  )
  target <- data.frame(parameter = "CTmax", term = "all", mean = 42, sd = 0.5)
  fit <- fit_tls(
    tls_bf(survived | trials(total) ~ time(duration) + temp(temp),
           CTmax ~ 1 + (1 | colony)),
    data = d, family = "binomial", tref = 60, fixed_low = 0, fixed_up = 1,
    quiet = TRUE, priors = target
  )
  inputs <- fit$tmb_inputs
  inputs$data[c("prior_index", "prior_is_logz", "prior_mean", "prior_sd")] <- NULL
  unpenalized <- TMB::MakeADFun(
    data = inputs$data, parameters = inputs$parameters, map = inputs$map,
    random = inputs$random, DLL = "freqTLS", silent = TRUE
  )
  expect_identical(inputs$random, "b_CT")
  nll <- unpenalized$fn(fit$par)
  penalty <- 0.5 * ((fit$par[["beta_CT"]] - target$mean) / target$sd)^2
  expect_equal(fit$data_logLik, -as.numeric(nll), tolerance = 1e-7)
  expect_equal(fit$obj$fn(fit$par), nll + penalty, tolerance = 1e-7)

  nd <- d[seq_len(3), ]
  conditional <- predict(fit, nd, re.form = "conditional")
  population <- predict(fit, nd, re.form = "population")
  expect_true(all(is.finite(conditional)))
  expect_true(any(abs(conditional - population) > 1e-4))
})

test_that("a stronger CTmax penalty pulls the point estimate toward its mean", {
  d <- subset(prior_test_data(), temp %in% c(38, 40, 42) & duration <= 120)
  plain <- prior_test_fit(d)
  targets <- data.frame(parameter = "CTmax", term = plain$fixed_levels$CTmax,
                        mean = unname(coef(plain)["CTmax"]) + 1.5, sd = 5)
  weak <- prior_test_fit(d, priors = targets)
  targets$sd <- 0.2
  strong <- prior_test_fit(d, priors = targets)
  distance <- function(fit) abs(unname(coef(fit)["CTmax"]) - targets$mean)

  expect_lt(distance(strong), distance(weak))
  expect_lt(distance(weak), distance(plain))
})

test_that("fit_tls rejects malformed priors and coefficient names", {
  d <- prior_test_data()
  valid <- data.frame(parameter = "CTmax", term = "all", mean = 40, sd = 1)
  invalid <- list(
    list(parameter = "CTmax"),
    valid[c("parameter", "term", "mean")],
    transform(valid, parameter = "phi"),
    transform(valid, term = "not_a_coefficient"),
    transform(valid, mean = Inf),
    transform(valid, mean = "40"),
    transform(valid, sd = 0),
    transform(valid, sd = NA_real_),
    rbind(valid, valid)
  )
  for (priors in invalid) {
    expect_error(prior_test_fit(d, priors = priors), "[Pp]rior")
  }
})

test_that("the workflow keeps point output and guards penalized inference", {
  d <- prior_test_data()
  standardized <- standardize_data(
    d, temp = "temp", duration = "duration", n_total = "total",
    n_surv = "survived", duration_unit = "minutes"
  )
  plain <- fit_4pl(standardized, family = "binomial", t_ref = 60,
                   fixed_low = 0, fixed_up = 1, quiet = TRUE)
  targets <- data.frame(parameter = "CTmax", term = plain$fit$fixed_levels$CTmax,
                        mean = 39, sd = 1)
  workflow <- fit_4pl(standardized, family = "binomial", t_ref = 60,
                     fixed_low = 0, fixed_up = 1, quiet = TRUE, priors = targets)
  low_level <- workflow$fit
  expect_identical(low_level$priors$term, targets$term)
  expect_true(is.finite(low_level$data_logLik))
  expect_output(print(workflow), "penalized \\(MAP\\)")
  expect_output(print(summary(workflow)), "penalized \\(MAP\\)")
  expect_true(all(is.finite(coef(workflow))))
  expect_equal(predict(workflow, d), predict(low_level, d))

  blocked <- "[Pp]enalized|MAP|[Pp]rior"
  for (fit in list(low_level, workflow)) {
    expect_error(confint(fit, method = "wald"), blocked)
    expect_error(vcov(fit), blocked)
    expect_error(logLik(fit), blocked)
    expect_error(AIC(fit), blocked)
    expect_error(tls(fit, method = "profile"), blocked)
    expect_error(tls(fit, method = "bootstrap", nboot = 2), blocked)
    expect_error(extract_tdt(fit, nboot = 2), blocked)
  }
  expect_error(profile(low_level, parm = "CTmax"), blocked)
  expect_error(tidy_parameters(workflow), blocked)
  expect_true(all(is.finite(tidy_parameters(workflow, conf.int = FALSE)$estimate)))
})
