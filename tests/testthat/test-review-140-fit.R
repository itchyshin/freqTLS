test_that("the default fit escapes the poor simulated binomial mode", {
  d <- simulate_tls(
    CTmax = 41, z = 4, times = c(30, 60, 120, 240, 480), tref = 60,
    family = "binomial", seed = 1
  )
  fit <- function(...) {
    fit_tls(d, y = survived, n = total, time = duration, temp = temp,
            family = "binomial", tref = 60, quiet = TRUE, ...)
  }

  expect_no_warning(default <- fit())
  explicit <- fit(start = list(beta_CT = 41, beta_logz = log(4)))
  expect_equal(as.numeric(logLik(default)), -123.8381, tolerance = 1e-6)
  expect_equal(as.numeric(logLik(default)), as.numeric(logLik(explicit)),
               tolerance = 1e-7)
  expect_true(default$convergence$pdHess)
  expect_equal(default$convergence$code, 0L)
  expect_equal(explicit$tmb_inputs$parameters$beta_CT, 41)
  expect_equal(explicit$tmb_inputs$parameters$beta_logz, log(4))
})

review_140_beta_data <- function() {
  data.frame(
    temperature = rep(c(37, 40, 43), each = 5),
    exposure = rep(c(15, 30, 60, 120, 240), 3),
    reading = c(.95, .85, .72, .62, .44, .82, .77, .55, .43, .15,
                .4, .2, .081 / .81, 0, 0),
    instrument_limit = c(NA, rep(.1, 14))
  )
}

test_that("a lower instrument limit censors only values genuinely below it", {
  raw <- review_140_beta_data()
  d <- standardize_data(raw, temp = "temperature", duration = "exposure",
                        proportion = "reading", duration_unit = "minutes",
                        detection_limit = "instrument_limit")
  expect_identical(which(d$left_censored), c(14L, 15L))
  expect_identical(d$survival[13], raw$reading[13])
  expect_equal(d$survival[14:15], rep(.1, 2))
  expect_true(is.na(d$censor_limit[1]))

  workflow <- fit_4pl(d, t_ref = 60, quiet = TRUE)
  limits <- workflow$fit$tmb_inputs$data$censor_limit
  expect_identical(workflow$fit$data_summary$n_left_censored, 2L)
  expect_identical(limits[1], 0)
  expect_equal(limits[-1], rep(.1, 14))
  expect_identical(summary(workflow)$call[[1L]], quote(fit_4pl))
  expect_identical(summary(workflow)$duration_unit, "minutes")
  expect_equal(summary(workflow)$temp_mean, mean(raw$temperature))

  expect_error(
    standardize_data(raw, temp = "temperature", duration = "exposure",
                     proportion = "reading", duration_unit = "minutes",
                     detection_limit = c(lower = .1, upper = .9)),
    "Right censoring"
  )
})

test_that("bayesTLS standardized data carry their declared censoring into the fit", {
  raw <- review_140_beta_data()
  d <- standardize_data(raw, temp = "temperature", duration = "exposure",
                        proportion = "reading", duration_unit = "minutes",
                        detection_limit = .1)
  source <- d
  source$censored <- ifelse(source$left_censored, "left", "none")
  source$survival_recorded <- raw$reading
  source$left_censored <- NULL
  source$censor_limit <- NULL
  meta <- attr(d, "tdt_meta")
  meta$has_left_censoring <- NULL
  meta$censored <- TRUE
  meta$detection_limit <- .1
  attr(source, "tdt_meta") <- meta

  native <- fit_4pl(d, t_ref = 60, quiet = TRUE)
  translated <- fit_4pl(source, t_ref = 60, quiet = TRUE)
  expect_equal(logLik(translated), logLik(native), tolerance = 1e-10)
  expect_identical(translated$fit$data_summary$n_left_censored, 2L)

  conflicted <- source
  conflicted$left_censored <- !d$left_censored
  conflicted$censor_limit <- d$censor_limit
  attr(conflicted, "tdt_meta")$has_left_censoring <- TRUE
  expect_error(fit_4pl(conflicted, t_ref = 60, quiet = TRUE), "conflict")
  source$censored[1L] <- "right"
  expect_error(fit_4pl(source, t_ref = 60, quiet = TRUE), "Right.*censoring")
})

test_that("midpoint formulas can use separate fixed-effect designs", {
  d <- simulate_tls(
    temps = seq(37, 45, by = 2), times = c(15, 30, 60, 120, 240),
    tref = 60, CTmax = c(40, 42), z = 4, group = c("a", "b"), seed = 17
  )
  fit <- fit_tls(
    tls_bf(survived | trials(total) ~ time(duration) + temp(temp),
           CTmax ~ group, log_z ~ 1),
    data = d, family = "binomial", tref = 60, quiet = TRUE,
    start = list(beta_CT = c(40, 42), beta_logz = log(4))
  )
  expect_true(fit$convergence$pdHess)
  expect_identical(fit$fixed_levels, list(CTmax = c("a", "b"), log_z = "all"))
  expect_identical(tail(names(coef(fit)), 3), c("CTmax:a", "CTmax:b", "z"))
  expect_equal(unname(coef(fit)[c("CTmax:a", "CTmax:b")]), c(40, 42),
               tolerance = 0.01)
  expect_equal(unname(coef(fit)["z"]), 4, tolerance = 0.08)
  expect_true(all(is.finite(predict(fit, newdata = d[1:4, ]))))

  d$size <- ifelse(d$group == "a", -1, 1)
  inverse <- fit_tls(
    tls_bf(survived | trials(total) ~ time(duration) + temp(temp),
           CTmax ~ 1, log_z ~ size),
    data = d, family = "binomial", tref = 60, quiet = TRUE,
    start = list(beta_CT = 41, beta_logz = c(log(4), 0))
  )
  expect_identical(tail(names(coef(inverse)), 3),
                   c("CTmax", "log_z:(Intercept)", "log_z:size"))
  expect_equal(unname(coef(inverse)["log_z:size"]),
               unname(inverse$par[names(inverse$par) == "beta_logz"][2]))
  expect_true(all(is.finite(predict(inverse, newdata = d[1:4, ]))))
})

review_140_workflow_data <- function() {
  d <- simulate_tls(
    temps = seq(36, 44, by = 2), times = c(15, 30, 60, 120, 240), tref = 60,
    CTmax = c(39, 40, 41), z = c(3, 4, 5), group = c("A", "B", "C"),
    seed = 600
  )
  d$site <- ifelse(d$group == "C", "site2", "site1")
  d$sex <- ifelse(d$group == "A", "m", "f")
  standardize_data(d, temp = "temp", duration = "duration", n_total = "total",
                   n_surv = "survived", duration_unit = "minutes")
}

test_that("by uses observed cells and cell-specific default shape slopes", {
  d <- review_140_workflow_data()
  by <- c("site", "sex")
  ff <- make_4pl_formula(by = by, family = "binomial")
  model <- freqTLS:::tls_parse_formula(ff, d, quiet = TRUE)
  expect_identical(colnames(model$X_CT), c("site1:f", "site1:m", "site2:f"))
  expect_identical(model$X_logz, model$X_CT)
  for (design in list(model$X_low, model$X_up, model$X_logk)) {
    expect_equal(ncol(design), 6L)
    expect_equal(unname(design[, 1:3]), unname(model$X_CT))
    expect_equal(unname(design[, 4:6]), unname(model$X_CT * d$temp_c))
  }

  fit <- fit_4pl(
    d, by = by, low = ~1, up = ~1, family = "binomial", method = "wald",
    quiet = TRUE, start = list(beta_CT = c(40, 39, 41), beta_logz = log(c(4, 3, 5)))
  )
  expect_identical(fit$meta$moderators, by)
  expect_true(all(is.finite(predict(fit, d[1:3, ], type = "survival"))))
  cells <- tls(fit)$summary
  expect_equal(nrow(cells), 6L)
  expect_equal(nrow(unique(cells[by])), 3L)
  expect_error(fit_4pl(d, by = by, ctmax = ~site, quiet = TRUE),
               "by.*cannot be combined with explicit")
  expect_error(predict(fit, transform(d[1, ], site = "site2", sex = "m"),
                       type = "survival"), "new level")
})

test_that("compatibility shapes inherit fixed terms and keep overrides", {
  d <- review_140_workflow_data()
  fit <- fit_4pl(
    d, ctmax = ~group, z = ~group, compat = "bayesTLS_1.3.0",
    low = ~1, fixed_up = 1, family = "binomial", quiet = TRUE
  )
  expect_identical(fit$fit$shape_terms$low, ~1, ignore_formula_env = TRUE)
  expect_equal(ncol(fit$fit$tmb_inputs$data$X_up), 1L)
  expect_equal(ncol(fit$fit$tmb_inputs$data$X_logk), 6L)
  newdata <- data.frame(temp = 40, duration = 60, group = "A")
  expect_true(is.finite(predict(fit, newdata, type = "survival")))

  inherited <- freqTLS:::tls_compat_shape_formula(~group + (1 | sex), d)
  expect_setequal(all.vars(inherited), c("group", "temp_c"))
  expect_false(freqTLS:::tls_contains_random_bar(inherited))
})

test_that("midpoint shorthand translates supported inputs and explains correlation", {
  ff <- make_4pl_formula(
    temp_effects = "mid", random_effects = "batch", family = "binomial"
  )
  expect_match(deparse1(ff$sub_formulas$CTmax), "(1 | batch)", fixed = TRUE)
  expect_match(deparse1(ff$sub_formulas$log_k), "~ 1", fixed = TRUE)
  expect_warning(make_4pl_formula(ctmax = ~1, temp_effects = "mid"),
                 "temp_effects.*ignored")
  expect_error(make_4pl_formula(ctmax = ~1, random_effects = "batch"),
               "random_effects.*midpoint shorthand")
  expect_error(make_4pl_formula(temp_effects = "up"), "must include.*mid")
  d <- review_140_workflow_data()
  expect_error(
    fit_4pl(d, ctmax = ~ 1 + (1 | q | site), family = "binomial", quiet = TRUE),
    "cross-coordinate correlation"
  )
})
