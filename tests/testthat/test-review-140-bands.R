review_band_fixture <- function(grouped = FALSE) {
  cells <- expand.grid(
    degrees = seq(26, 46, by = 2), duration = c(2, 8, 30, 60, 240, 960),
    stage = c("stageAdult", "stageJuvenile"),
    KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE
  )
  cells$stage <- factor(cells$stage)
  hot <- cells$degrees - 36
  juvenile <- cells$stage == "stageJuvenile"
  ct <- if (grouped) 35 + 3 * juvenile else 36
  low <- plogis(-1.7 + 0.11 * hot) / 2
  up <- 0.5 + plogis(1.7 - 0.10 * hot) / 2
  k <- exp(1.7 + 0.035 * hot + 0.24 * juvenile * grouped)
  mid <- log10(60) - (cells$degrees - ct) / 4
  cells$total <- 300L
  cells$survived <- round(cells$total * (low + (up - low) *
    plogis(-k * (log10(cells$duration) - mid))))
  cells
}

review_band_fit <- function(grouped = FALSE) {
  d <- review_band_fixture(grouped)
  if (grouped) {
    fit_tls(tls_bf(survived | trials(total) ~ time(duration) + temp(degrees),
                   CTmax ~ stage, log_z ~ stage, low ~ I(degrees - 36),
                   up ~ I(degrees - 36), log_k ~ stage * I(degrees - 36)),
            data = d, family = "binomial", tref = 60, quiet = TRUE)
  } else {
    fit_tls(tls_bf(survived | trials(total) ~ time(duration) + temp(degrees),
                   low ~ I(degrees - 36), up ~ I(degrees - 36),
                   log_k ~ I(degrees - 36)),
            data = d, family = "binomial", tref = 60, quiet = TRUE)
  }
}

test_that("surface quantiles use temperature-specific parameters from the same refits", {
  fit <- review_band_fit()
  boot <- tls_bootstrap_replicates(fit, nboot = 12, seed = 431)
  draws <- boot$replicates[boot$converged, , drop = FALSE]
  expect_gte(nrow(draws), 2L)

  temps <- c(32, 38, 43)
  durations <- c(8, 60, 240)
  band <- predict_survival_curves(fit, temps, durations, nboot = 12, seed = 431)
  grid <- band$summary
  d <- grid$temp - 36
  bounds <- fit$tmb_inputs$data
  expected <- vapply(seq_len(nrow(draws)), function(i) {
    b <- draws[i, ]
    low <- bounds$low_min + bounds$low_w *
      plogis(b["low:(Intercept)"] + b["low:I(degrees - 36)"] * d)
    up <- bounds$up_min + bounds$up_w *
      plogis(b["up:(Intercept)"] + b["up:I(degrees - 36)"] * d)
    k <- exp(b["k:(Intercept)"] + b["k:I(degrees - 36)"] * d)
    mid <- log10(60) - (grid$temp - b["CTmax"]) / b["z"]
    low + (up - low) * plogis(-k * (log10(grid$duration) - mid))
  }, numeric(nrow(grid)))
  probs <- c(0.025, 0.5, 0.975)
  direct <- t(apply(expected, 1L, stats::quantile, probs, names = FALSE))
  expect_equal(as.matrix(grid[3:5]), direct, ignore_attr = TRUE, tolerance = 1e-8)
  expect_equal(band$meta$nboot_requested, 12L)
  expect_equal(band$meta$n_usable, nrow(draws))
  expect_equal(band$meta$n_failed, 12L - nrow(draws))
})

test_that("temperature-varying heat-injury bands use the complete per-draw trajectories", {
  fit <- review_band_fit()
  boot <- tls_bootstrap_replicates(fit, nboot = 12, seed = 432)
  draws <- boot$replicates[boot$converged, , drop = FALSE]
  expect_gte(nrow(draws), 2L)
  trace <- data.frame(time = c(0, 10, 20, 43, 65, 73),
                      temp = c(30, 38, 35, 40, 36, 42))
  repair <- list(r_ref = 0.01, t_a = 8000, t_al = -50000, t_ah = 80000,
                 t_l = 283, t_h = 313, t_ref = 310)
  for (shape in c("constant", "varying")) {
    point <- suppressWarnings(predict_heat_injury(
      fit, trace, target_surv = 0.7, t_c = 34,
      repair = repair, irreversible = FALSE, shape = shape
    ))
    expect_warning(
      band <- heat_injury_envelope(
        fit, trace, target_surv = 0.7, T_c = 34, repair = repair,
        irreversible = FALSE, shape = shape, nboot = 12, seed = 432
      ),
      "not.*identified"
    )
    expected <- vapply(seq_len(nrow(draws)), function(i) {
      draw_fit <- tls_fit_with_boot_draw(fit, draws[i, ])
      suppressWarnings(predict_heat_injury(
        draw_fit, trace, target_surv = 0.7, t_c = 34,
        repair = repair, irreversible = FALSE, shape = shape
      ))$survival
    }, numeric(nrow(trace)))
    direct <- t(apply(expected, 1L, stats::quantile, c(0.025, 0.975), names = FALSE))
    expect_equal(as.matrix(band[5:6]), direct, ignore_attr = TRUE)
    expect_equal(band$survival, point$survival)
    expect_identical(band$time_min, band$time)
    expect_equal(attr(band, "bootstrap")$n_usable, nrow(draws))
  }
})

test_that("both bands retain the requested denominator and reject unavailable targets", {
  fit <- review_band_fit()
  values <- stats::setNames(fit$estimates$estimate, fit$estimates$parameter)
  draws <- rbind(values, NA_real_, values, values)
  draws[3L, "up:(Intercept)"] <- -4
  draws[4L, "low:(Intercept)"] <- NA_real_
  testthat::local_mocked_bindings(
    tls_bootstrap_replicates = function(...) {
      list(replicates = draws, nboot = nrow(draws),
           converged = c(TRUE, FALSE, TRUE, TRUE))
    }
  )

  surface <- predict_survival_curves(fit, temps = 35, durations = 60, nboot = 4)
  expected <- list(nboot_requested = 4L, n_converged = 3L,
                   n_failed = 1L, n_usable = 2L, n_unusable = 1L)
  expect_equal(surface$meta[names(expected)], expected)

  trace <- data.frame(time = c(0, 20, 50), temp = c(33, 35, 39))
  expect_error(
    heat_injury_envelope(fit, trace, target_surv = 0.8, nboot = 4),
    "not attainable in 1 of 3 converged bootstrap refits"
  )
  relative <- heat_injury_envelope(fit, trace, nboot = 4)
  expect_equal(attr(relative, "bootstrap"), expected)
})

test_that("bands use observed groups and reject unknown groups before bootstrapping", {
  fit <- review_band_fit(grouped = TRUE)
  d <- review_band_fixture(grouped = TRUE)
  temps <- c(32, 40)
  durs <- c(15, 60)
  boot <- tls_bootstrap_replicates(fit, nboot = 12, seed = 434)
  draws <- boot$replicates[boot$converged, , drop = FALSE]
  expect_gte(nrow(draws), 2L)

  by_group <- predict_survival_curves(fit, temps, durs, nboot = 12, seed = 434)
  grid <- by_group$summary
  expect_equal(unique(grid$group), levels(d$stage))
  newdata <- data.frame(temp = grid$temp, duration = grid$duration,
                        group = grid$group, stage = factor(grid$group, levels = levels(d$stage)))
  expected <- vapply(seq_len(nrow(draws)), function(i) {
    predict(tls_fit_with_boot_draw(fit, draws[i, ]), newdata)
  }, numeric(nrow(grid)))
  expect_equal(grid$survival_median, apply(expected, 1L, median))

  trace <- data.frame(time = c(0, 10, 65), temp = c(30, 41, 33))
  group <- levels(d$stage)[1L]
  one <- predict_survival_curves(
    fit, temps, durs, nboot = 12, seed = 434, cell = list(stage = group)
  )
  expect_equal(one$summary, grid[grid$group == group, ])
  point <- predict_heat_injury(fit, trace, group = group, shape = "varying")
  envelope <- heat_injury_envelope(
    fit, trace, shape = "varying", cell = list(stage = group),
    nboot = 12, seed = 434
  )
  expect_equal(envelope$survival, point$survival)

  testthat::local_mocked_bindings(
    tls_bootstrap_replicates = function(...) stop("Bootstrap should not run")
  )
  expect_error(
    predict_survival_curves(fit, temps, durs, cell = list(stage = "unknown")),
    "observed fitted group"
  )
  expect_error(
    heat_injury_envelope(fit, trace, group = "unknown"), "observed fitted group"
  )
  expect_error(
    heat_injury_envelope(fit, trace, group = group, cell = list(stage = levels(d$stage)[2L])),
    "different fitted group levels"
  )
})

test_that("bands accept one predictor cell when a shape has its own factor", {
  d <- review_band_fixture()
  fit <- fit_tls(
    tls_bf(survived | trials(total) ~ time(duration) + temp(degrees),
           log_k ~ stage, low ~ I(degrees - 36), up ~ I(degrees - 36)),
    data = d, family = "binomial", tref = 60, quiet = TRUE
  )
  trace <- data.frame(time = c(0, 14, 65), temp = c(34, 39, 33))
  cell <- list(stage = levels(d$stage)[1L])
  values <- stats::setNames(fit$estimates$estimate, fit$estimates$parameter)
  draws <- rbind(values, values)
  testthat::local_mocked_bindings(
    tls_bootstrap_replicates = function(...) {
      list(replicates = draws, nboot = 2L, converged = c(TRUE, TRUE))
    }
  )

  curves <- predict_survival_curves(fit, 34, 60, nboot = 2, cell = cell)
  expect_equal(curves$meta$cell, cell)
  expect_equal(curves$summary$survival_median,
               predict(fit, data.frame(temp = 34, duration = 60, stage = cell$stage)))
  pt <- predict_heat_injury(fit, trace, shape = "varying", cell = cell)
  band <- heat_injury_envelope(fit, trace, nboot = 2, shape = "varying", cell = cell)
  expect_equal(band$conf.low, pt$survival)
  expect_equal(band$conf.high, pt$survival)
  if (requireNamespace("ggplot2", quietly = TRUE)) {
    plotted <- plot_heat_injury(fit, trace, nboot = 2, shape = "varying", cell = cell)
    expect_equal(plotted$data$survival, pt$survival)
  }

  testthat::local_mocked_bindings(
    tls_bootstrap_replicates = function(...) stop("Bootstrap should not run")
  )
  expect_error(predict_survival_curves(fit, 34, 60), "stage")
  expect_error(heat_injury_envelope(fit, trace), "stage")
  expect_error(predict_survival_curves(fit, 34, 60, cell = list(degrees = 32)),
               "cannot override the prediction coordinates")
})

test_that("bands evaluate a crossed predictor cell with independent fixed designs", {
  base <- review_band_fixture()
  d <- rbind(transform(base, site = "north"), transform(base, site = "south"))
  d$site <- factor(d$site)
  south <- d$site == "south"
  juvenile <- d$stage == "stageJuvenile"
  ct <- 35 + juvenile + south + juvenile * south
  z <- 4 + south
  mid <- log10(60) - (d$degrees - ct) / z
  d$survived <- round(d$total * (0.1 + 0.8 *
    plogis(-5 * (log10(d$duration) - mid))))
  fit <- fit_tls(
    tls_bf(survived | trials(total) ~ time(duration) + temp(degrees),
           CTmax ~ stage * site, log_z ~ site, log_k ~ I(degrees - 36)),
    data = d, family = "binomial", tref = 60, quiet = TRUE
  )
  cell <- list(stage = d$stage[which(juvenile)[1L]], site = d$site[which(south)[1L]])
  temps <- c(36, 38)
  duration <- 60
  boot <- tls_bootstrap_replicates(fit, nboot = 8, seed = 435)
  draws <- boot$replicates[boot$converged, , drop = FALSE]
  expect_gte(nrow(draws), 2L)

  surface <- predict_survival_curves(
    fit, temps, duration, nboot = 8, seed = 435, cell = cell
  )
  nd <- data.frame(temp = temps, duration = duration, stage = cell$stage, site = cell$site)
  expected <- vapply(seq_len(nrow(draws)), function(i) {
    predict(tls_fit_with_boot_draw(fit, draws[i, ]), nd)
  }, numeric(length(temps)))
  expect_equal(surface$summary$survival_median, apply(expected, 1L, median))

  trace <- data.frame(time = c(0, 20, 50), temp = c(36, 39, 33))
  envelope <- heat_injury_envelope(fit, trace, nboot = 8, seed = 435,
                                   shape = "varying", cell = cell)
  expected <- vapply(seq_len(nrow(draws)), function(i) {
    predict_heat_injury(tls_fit_with_boot_draw(fit, draws[i, ]),
                        trace, shape = "varying", cell = cell)$survival
  }, numeric(nrow(trace)))
  expect_equal(envelope$conf.low,
               apply(expected, 1L, quantile, probs = 0.025, names = FALSE))
})
