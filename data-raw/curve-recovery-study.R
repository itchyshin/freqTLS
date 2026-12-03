# Focused recovery and interval-availability study for the four mean curves.
#
# Run with:
#   FREQTLS_CURVE_RECOVERY_NSIM=100 \
#   FREQTLS_CURVE_RECOVERY_OUT=/private/path/curve-recovery.rds \
#   Rscript data-raw/curve-recovery-study.R
#
# This study is diagnostic rather than a release-level coverage certification.
# It retains failed fits and unavailable intervals in the requested denominator
# and reports interval-conditional coverage with exact binomial confidence
# intervals. CTmax and z use both Wald and profile-t intervals; other supported
# parameters use Wald intervals. The log-logistic curve remains the only
# bayesTLS-matched configuration.

suppressMessages(devtools::load_all(".", quiet = TRUE))

curves <- c("loglogistic", "lognormal", "weibull1", "weibull2")
families <- c("binomial", "beta_binomial", "beta")
parameters <- c("low", "up", "k", "CTmax", "z", "phi")
profile_parameters <- c("CTmax", "z")
nominal <- 0.95
nsim <- as.integer(Sys.getenv("FREQTLS_CURVE_RECOVERY_NSIM", "100"))
seed0 <- as.integer(Sys.getenv("FREQTLS_CURVE_RECOVERY_SEED", "20261203"))
if (length(nsim) != 1L || is.na(nsim) || nsim < 1L) {
  stop("FREQTLS_CURVE_RECOVERY_NSIM must be a positive integer.")
}
if (length(seed0) != 1L || is.na(seed0)) {
  stop("FREQTLS_CURVE_RECOVERY_SEED must be an integer.")
}

truth <- c(low = 0.08, up = 0.92, k = 4, CTmax = 36, z = 4, phi = 20)
temps <- seq(32, 40, by = 2)
times <- c(15, 30, 60, 120, 240)
reps <- 4L
n_per_observation <- 80L
tref <- 60

fit_once <- function(dat, family, curve) {
  if (family == "beta") {
    fit_tls(dat, y = prop, time = duration, temp = temp,
            family = family, tref = tref, curve = curve, quiet = TRUE)
  } else {
    fit_tls(dat, y = survived, n = total, time = duration, temp = temp,
            family = family, tref = tref, curve = curve, quiet = TRUE)
  }
}

safe_confint <- function(fit, parm, method) {
  args <- list(object = fit, parm = parm, method = method, level = nominal)
  if (method == "profile") args$fallback <- FALSE
  tryCatch(
    suppressWarnings(do.call(stats::confint, args)),
    error = function(e) NULL
  )
}

raw_rows <- list()
row_id <- 0L
started <- proc.time()[["elapsed"]]
for (curve_index in seq_along(curves)) {
  curve <- curves[[curve_index]]
  for (family_index in seq_along(families)) {
    family <- families[[family_index]]
    pars <- if (family == "binomial") setdiff(parameters, "phi") else parameters
    methods <- c("wald", "profile")
    for (replicate in seq_len(nsim)) {
      seed <- seed0 + (curve_index - 1L) * length(families) * nsim +
        (family_index - 1L) * nsim + replicate
      sim_args <- list(
        family = family, curve = curve, temps = temps, times = times,
        reps = reps, n = n_per_observation, low = truth[["low"]],
        up = truth[["up"]], k = truth[["k"]], CTmax = truth[["CTmax"]],
        z = truth[["z"]], tref = tref, seed = seed
      )
      if (family != "binomial") sim_args$phi <- truth[["phi"]]
      dat <- do.call(simulate_tls, sim_args)
      fit_result <- tryCatch(
        list(fit = fit_once(dat, family, curve), error = NA_character_),
        error = function(e) list(fit = NULL, error = conditionMessage(e))
      )
      fit <- fit_result$fit
      fit_error <- fit_result$error
      fit_ok <- !is.null(fit) && isTRUE(fit$convergence$code == 0L) &&
        isTRUE(fit$convergence$pdHess)
      estimate_table <- if (fit_ok) fit$estimates else NULL
      wald <- if (fit_ok) safe_confint(fit, pars, "wald") else NULL
      profile <- if (fit_ok) safe_confint(fit, profile_parameters, "profile") else NULL

      for (parameter in pars) {
        estimate <- if (!is.null(estimate_table)) {
          estimate_table$estimate[match(parameter, estimate_table$parameter)]
        } else NA_real_
        requested_methods <- if (parameter %in% profile_parameters) {
          methods
        } else {
          "wald"
        }
        for (method in requested_methods) {
          ci_table <- if (method == "wald") wald else profile
          ci_index <- if (!is.null(ci_table)) {
            match(parameter, ci_table$parameter)
          } else NA_integer_
          finite_limits <- !is.na(ci_index) &&
            is.finite(ci_table$conf.low[[ci_index]]) &&
            is.finite(ci_table$conf.high[[ci_index]])
          interval_status <- if (is.na(ci_index)) {
            if (fit_ok) "interval_error" else if (is.na(fit_error)) {
              "fit_failed"
            } else {
              "fit_error"
            }
          } else {
            as.character(ci_table$conf.status[[ci_index]])
          }
          returned <- if (!is.na(ci_index)) {
            as.character(ci_table$method[[ci_index]])
          } else {
            NA_character_
          }
          lower <- if (finite_limits) ci_table$conf.low[[ci_index]] else NA_real_
          upper <- if (finite_limits) ci_table$conf.high[[ci_index]] else NA_real_
          ci_available <- finite_limits && identical(returned, method) &&
            identical(interval_status, "ok")
          row_id <- row_id + 1L
          raw_rows[[row_id]] <- data.frame(
            curve = curve, family = family, replicate = replicate, seed = seed,
            fit_ok = fit_ok, fit_error = fit_error,
            parameter = parameter, truth = truth[[parameter]],
            estimate = as.numeric(estimate), method_requested = method,
            method_returned = returned,
            conf_status = interval_status, interval_available = ci_available,
            conf_low = lower, conf_high = upper,
            covered = if (ci_available) lower <= truth[[parameter]] &&
              upper >= truth[[parameter]] else NA,
            stringsAsFactors = FALSE
          )
        }
      }
      if (replicate %% 25L == 0L || replicate == nsim) {
        message(sprintf("curve=%s family=%s replicate=%d/%d", curve,
                        family, replicate, nsim))
      }
    }
  }
}

raw <- do.call(rbind, raw_rows)
key <- interaction(raw$curve, raw$family, raw$parameter,
                   raw$method_requested, drop = TRUE, lex.order = TRUE)
summary_rows <- lapply(split(raw, key), function(d) {
  estimates <- d$estimate[d$fit_ok & is.finite(d$estimate)]
  point_truth <- unique(d$truth)
  interval_rows <- d$interval_available
  n_available <- sum(interval_rows)
  n_covered <- sum(d$covered, na.rm = TRUE)
  coverage_ci <- if (n_available > 0L) {
    stats::binom.test(n_covered, n_available)$conf.int
  } else {
    c(NA_real_, NA_real_)
  }
  statuses <- table(d$conf_status, useNA = "ifany")
  data.frame(
    curve = d$curve[[1L]], family = d$family[[1L]],
    parameter = d$parameter[[1L]], method = d$method_requested[[1L]],
    truth = point_truth[[1L]], n_requested = nrow(d),
    n_fit_ok = sum(d$fit_ok), n_interval = n_available,
    n_covered = n_covered,
    coverage = if (n_available > 0L) n_covered / n_available else NA_real_,
    coverage_low = coverage_ci[[1L]], coverage_high = coverage_ci[[2L]],
    interval_availability = n_available / nrow(d),
    bias = if (length(estimates)) mean(estimates - point_truth[[1L]]) else NA_real_,
    rmse = if (length(estimates)) sqrt(mean((estimates - point_truth[[1L]])^2)) else NA_real_,
    median_width = if (n_available) median(d$conf_high[interval_rows] -
                                             d$conf_low[interval_rows]) else NA_real_,
    statuses = paste(names(statuses), as.integer(statuses), sep = "=", collapse = ";"),
    stringsAsFactors = FALSE
  )
})
summary <- do.call(rbind, summary_rows)
rownames(summary) <- NULL
elapsed <- proc.time()[["elapsed"]] - started
output <- Sys.getenv("FREQTLS_CURVE_RECOVERY_OUT", "")
if (!nzchar(output)) {
  output <- file.path(tempdir(), "freqtls-curve-recovery-study.rds")
}
dir.create(dirname(output), recursive = TRUE, showWarnings = FALSE)
saveRDS(list(
  meta = list(curves = curves, families = families, nsim = nsim,
              seed0 = seed0, truth = truth, temps = temps, times = times,
              reps = reps, n_per_observation = n_per_observation,
              tref = tref, nominal = nominal, elapsed_seconds = elapsed,
              R = R.version.string, TMB = as.character(utils::packageVersion("TMB"))),
  raw = raw,
  summary = summary
), output)
cat("CURVE_RECOVERY_STUDY_OK\n")
cat("OUTPUT:", normalizePath(output), "\n")
cat("ELAPSED_SECONDS:", round(elapsed, 1), "\n")
print(summary, row.names = FALSE)
