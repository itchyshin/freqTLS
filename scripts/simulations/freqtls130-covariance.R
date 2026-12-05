# Maintainer-run study. See freqtls130-covariance.md for the design and commands.
scenarios <- data.frame(
  name = c("identity", "nonidentity", "small"),
  groups = c(48L, 48L, 8L),
  rho = c(0, 0.45, 0.45),
  scheduled = c(200L, 200L, 30L)
)
truth <- c(CTmax = 36, z = 4, low = 0.07, up = 0.94, k = 4.8,
           sigma_CTmax = 0.85, sigma_logz = 0.21)
temperatures <- seq(30, 42, by = 2)
durations <- 60 * 2^(-3:3)
trials_per_cell <- 36L
target_names <- c("CTmax", "z")

replicate_seeds <- function() {
  set.seed(130149L, kind = "Mersenne-Twister", normal.kind = "Inversion",
           sample.kind = "Rejection")
  sample.int(.Machine$integer.max, sum(scenarios$scheduled))
}

scenario_ids <- function(scenario) {
  selected <- match(scenario, scenarios$name)
  if (is.na(selected)) stop("Unknown scenario: ", scenario)
  seq_len(scenarios$scheduled[selected]) +
    sum(scenarios$scheduled[seq_len(selected - 1L)])
}

simulate_replicate <- function(scenario, seed) {
  set.seed(seed, kind = "Mersenne-Twister", normal.kind = "Inversion",
           sample.kind = "Rejection")
  design <- scenarios[match(scenario, scenarios$name), ]
  index <- seq_len(design$groups)
  species <- sprintf("sp%02d", index)
  A <- design$rho^abs(outer(index, index, "-"))
  dimnames(A) <- list(species, species)
  L <- t(chol(A))
  b_CT <- drop(L %*% stats::rnorm(design$groups, sd = truth[["sigma_CTmax"]]))
  b_logz <- drop(L %*% stats::rnorm(design$groups, sd = truth[["sigma_logz"]]))
  d <- freqTLS::simulate_tls(
    temps = temperatures, times = durations, reps = 1L, n = trials_per_cell,
    CTmax = truth[["CTmax"]] + b_CT, z = exp(log(truth[["z"]]) + b_logz),
    low = truth[["low"]], up = truth[["up"]], k = truth[["k"]],
    group = species, family = "binomial", tref = 60
  )
  d$species <- factor(d$group, levels = species)
  list(data = d, A = A, b_CT = stats::setNames(b_CT, species),
       b_logz = stats::setNames(b_logz, species))
}

record_stage <- function(expr) {
  notices <- character()
  started <- proc.time()[["elapsed"]]
  value <- tryCatch(
    withCallingHandlers(
      expr,
      warning = function(w) {
        notices <<- c(notices, conditionMessage(w))
        invokeRestart("muffleWarning")
      },
      message = function(m) {
        notices <<- c(notices, conditionMessage(m))
        invokeRestart("muffleMessage")
      }
    ),
    error = identity
  )
  failed <- inherits(value, "error")
  list(value = if (!failed) value, error = if (failed) conditionMessage(value),
       notices = notices, seconds = proc.time()[["elapsed"]] - started)
}

empty_profile <- function(status = "not_run") {
  data.frame(lower = NA_real_, upper = NA_real_, method = NA_character_,
             status = status, valid = FALSE)
}

extract_profile <- function(fit, target) {
  ci <- stats::confint(fit, parm = target, level = 0.95, method = "profile",
                       fallback = FALSE)
  required <- c("parameter", "method", "conf.status", "conf.low", "conf.high")
  if (!all(required %in% names(ci)) || nrow(ci) != 1L ||
      !identical(as.character(ci$parameter), target)) {
    stop("Unexpected profile interval output for ", target)
  }
  valid <- identical(ci$method, "profile") && identical(ci$conf.status, "ok") &&
    all(is.finite(c(ci$conf.low, ci$conf.high))) && ci$conf.low < ci$conf.high
  data.frame(lower = ci$conf.low, upper = ci$conf.high, method = ci$method,
             status = ci$conf.status, valid = valid)
}

fit_replicate <- function(scenario, id, seed) {
  started <- proc.time()[["elapsed"]]
  result <- list(scenario = scenario, id = id, seed = seed, qualified = FALSE,
                 fit_status = "not_run", optimizer = NULL, log_likelihood = NA_real_,
                 estimates = stats::setNames(rep(NA_real_, length(truth)), names(truth)),
                 profiles = stats::setNames(lapply(target_names, function(x) empty_profile()),
                                            target_names),
                 stages = list(), host = Sys.info()[["nodename"]])
  finish <- function(result) {
    result$seconds <- proc.time()[["elapsed"]] - started
    result
  }

  generated <- record_stage(simulate_replicate(scenario, seed))
  result$stages$data <- generated[names(generated) != "value"]
  if (!is.null(generated$error)) {
    result$fit_status <- "data_error"
    return(finish(result))
  }
  result$effects <- generated$value[c("b_CT", "b_logz")]
  fitted <- record_stage({
    sim <- generated$value
    model <- freqTLS::tls_bf(
      survived | trials(total) ~ time(duration) + temp(temp),
      CTmax ~ 1 + (1 | gr(species, cov = A)),
      log_z ~ 1 + (1 | gr(species, cov = A))
    )
    fit <- freqTLS::fit_tls(model, data = sim$data, family = "binomial",
                           tref = 60, data2 = list(A = sim$A))
    list(fit = fit, estimates = stats::coef(fit)[names(truth)],
         log_likelihood = as.numeric(stats::logLik(fit)))
  })
  result$stages$fit <- fitted[names(fitted) != "value"]
  if (!is.null(fitted$error)) {
    result$fit_status <- "fit_error"
    return(finish(result))
  }
  fit <- fitted$value$fit
  result$optimizer <- fit$convergence
  result$estimates[] <- fitted$value$estimates
  result$log_likelihood <- fitted$value$log_likelihood
  result$fit_status <- if (!isTRUE(fit$convergence$code == 0L)) {
    "optimizer_failed"
  } else if (!isTRUE(fit$convergence$pdHess)) {
    "non_pd_hessian"
  } else if (!is.finite(result$log_likelihood) || any(!is.finite(result$estimates)) ||
             any(result$estimates[c("z", "k", "sigma_CTmax", "sigma_logz")] <= 0)) {
    "invalid_estimates"
  } else {
    "ok"
  }
  result$qualified <- identical(result$fit_status, "ok")
  if (result$qualified) {
    for (target in target_names) {
      profiled <- record_stage(extract_profile(fit, target))
      result$profiles[[target]] <- if (is.null(profiled$error)) {
        profiled$value
      } else {
        empty_profile("profile_error")
      }
      result$stages[[target]] <- profiled[names(profiled) != "value"]
    }
  }
  finish(result)
}

checkpoint_path <- function(out, scenario, id) {
  file.path(out, sprintf("%s-%03d.rds", scenario, id))
}

# A hard link publishes a complete file and cannot overwrite another worker's
# result. Schedule disjoint shards so each replicate is computed only once.
publish_checkpoint <- function(value, path) {
  tmp <- tempfile(".checkpoint-", tmpdir = dirname(path))
  on.exit(unlink(tmp))
  saveRDS(value, tmp)
  if (!suppressWarnings(file.link(tmp, path)) && !file.exists(path)) {
    stop("Cannot publish checkpoint. Use a filesystem supporting hard links: ", path)
  }
  invisible(readRDS(path))
}

checkpoint_matches <- function(row, scenario, id, seed) {
  identical(row$scenario, scenario) && identical(row$id, id) &&
    identical(row$seed, seed)
}

read_checkpoints <- function(out, scenario) {
  ids <- seq_along(scenario_ids(scenario))
  seeds <- replicate_seeds()[scenario_ids(scenario)]
  paths <- vapply(ids, function(id) checkpoint_path(out, scenario, id), character(1))
  lapply(which(file.exists(paths)), function(i) {
    result <- readRDS(paths[[i]])
    if (!checkpoint_matches(result, scenario, ids[[i]], seeds[[i]])) {
      stop("Mismatched checkpoint: ", paths[[i]])
    }
    result
  })
}

build_identity <- function(source_id, script) {
  library_path <- getNamespaceInfo(asNamespace("freqTLS"), "path")
  files <- list.files(library_path, all.files = TRUE, recursive = TRUE)
  hashes <- unname(tools::md5sum(file.path(library_path, files)))
  if (anyNA(hashes)) stop("Could not fingerprint the installed freqTLS package")
  list(
    source_id = source_id, driver_md5 = unname(tools::md5sum(script)),
    package_md5 = stats::setNames(hashes, files),
    package_version = as.character(utils::packageVersion("freqTLS")),
    TMB_version = as.character(utils::packageVersion("TMB")),
    R = R.version.string, platform = R.version$platform
  )
}

run_shard <- function(out, scenario, first, last, source_id, script) {
  ids <- scenario_ids(scenario)
  if (is.na(first) || is.na(last) || first < 1L || last > length(ids) ||
      last < first || !nzchar(source_id)) {
    stop("Specify a valid shard range and a source identity.")
  }
  if (!"data2" %in% names(formals(freqTLS::fit_tls))) {
    stop("Install the candidate freqTLS build providing fit_tls(data2 = ...).")
  }
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  manifest_path <- file.path(out, "manifest.rds")
  identity <- build_identity(source_id, script)
  manifest <- if (file.exists(manifest_path)) {
    readRDS(manifest_path)
  } else {
    publish_checkpoint(list(identity = identity, session = utils::sessionInfo()),
                       manifest_path)
  }
  if (!identical(manifest$identity, identity)) {
    stop("Build or driver differs from the checkpoint manifest. Use a new directory.")
  }
  seeds <- replicate_seeds()[ids]
  for (id in seq.int(first, last)) {
    path <- checkpoint_path(out, scenario, id)
    seed <- seeds[[id]]
    if (!file.exists(path)) {
      result <- publish_checkpoint(fit_replicate(scenario, id, seed), path)
      message(scenario, " ", id, ": ", result$fit_status, " (",
              round(result$seconds, 2), " s), profiles ",
              paste(vapply(result$profiles, function(x) x$status, ""), collapse = ", "))
    } else {
      result <- readRDS(path)
    }
    if (!checkpoint_matches(result, scenario, id, seed)) {
      stop("Mismatched checkpoint: ", path)
    }
  }
}

measure_mean <- function(x) {
  n <- length(x)
  c(value = if (n) mean(x) else NA_real_,
    mcse = if (n > 1L) stats::sd(x) / sqrt(n) else NA_real_)
}

measure_prop <- function(k, n) {
  p <- k / n
  c(value = p, mcse = sqrt(p * (1 - p) / n))
}

summarize_scenario <- function(results, scenario) {
  n <- length(scenario_ids(scenario))
  qualified <- vapply(results, function(x) x$qualified, logical(1))
  profiles_valid <- function(x) {
    vapply(x$profiles, function(p) isTRUE(p$valid), logical(1))
  }
  usable <- sum(vapply(results, function(x) x$qualified && all(profiles_valid(x)),
                       logical(1)))
  fits <- results[qualified]
  errors <- function(target) {
    values <- vapply(fits, function(x) x$estimates[[target]], numeric(1))
    if (target %in% c("sigma_CTmax", "sigma_logz")) {
      return(values^2 - truth[[target]]^2)
    }
    values - truth[[target]]
  }
  bias <- t(vapply(names(truth), function(target) measure_mean(errors(target)),
                   numeric(2)))
  rownames(bias)[match(c("sigma_CTmax", "sigma_logz"), rownames(bias))] <-
    c("var_CTmax", "var_log_z")

  coverage <- t(vapply(target_names, function(target) {
    covers <- vapply(results, function(x) {
      p <- x$profiles[[target]]
      x$qualified && isTRUE(p$valid) && p$lower <= truth[[target]] &&
        truth[[target]] <= p$upper
    }, logical(1))
    measure_prop(sum(covers), n)
  }, numeric(2)))
  available <- vapply(target_names, function(target) {
    sum(vapply(results, function(x) x$qualified && isTRUE(x$profiles[[target]]$valid),
               logical(1)))
  }, integer(1))

  gates <- c(usable = usable / n >= 0.95,
             bias_CTmax = isTRUE(abs(bias["CTmax", "value"]) < 0.25),
             bias_z = isTRUE(abs(bias["z", "value"]) < 0.4),
             coverage_CTmax = coverage["CTmax", "value"] >= 0.90 &&
               coverage["CTmax", "value"] <= 0.99,
             coverage_z = coverage["z", "value"] >= 0.90 &&
               coverage["z", "value"] <= 0.99)
  list(progress = c(scheduled = n, checkpointed = length(results),
                    qualified = length(fits), usable = usable),
       qualified_rate = measure_prop(length(fits), n),
       usable_rate = measure_prop(usable, n), bias = bias,
       interval_available = available, coverage = coverage,
       replicate_seconds = measure_mean(vapply(results, function(x) x$seconds, numeric(1))),
       statuses = c(
         list(fit = table(vapply(results, function(x) x$fit_status, ""))),
         stats::setNames(lapply(target_names, function(target) {
           table(vapply(results, function(x) x$profiles[[target]]$status, ""))
         }), target_names)
       ),
       gate = if (scenario == "small") "descriptive" else
         if (length(results) < n) "incomplete" else if (all(gates)) "pass" else "fail",
       criteria = if (scenario != "small" && length(results) == n) gates)
}

main <- function(args) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  if (length(args) == 6L && identical(args[[1L]], "run")) {
    if (!all(grepl("^[0-9]+$", args[4:5]))) stop("Shard bounds must be integers.")
    run_shard(args[[2L]], args[[3L]], as.integer(args[[4L]]), as.integer(args[[5L]]),
              args[[6L]], script)
  } else if (length(args) == 2L && identical(args[[1L]], "summary")) {
    manifest <- readRDS(file.path(args[[2L]], "manifest.rds"))
    if (!identical(manifest$identity$driver_md5, unname(tools::md5sum(script)))) {
      stop("Driver differs from the checkpoint manifest.")
    }
    print(manifest$identity[c("source_id", "package_version", "TMB_version", "R", "platform")])
    for (scenario in scenarios$name) {
      cat("\n", scenario, "\n", sep = "")
      print(summarize_scenario(read_checkpoints(args[[2L]], scenario), scenario))
    }
  } else {
    stop("Use 'run <out> <scenario> <first> <last> <source-id>' or 'summary <out>'.")
  }
}

if (sys.nframe() == 0L) main(commandArgs(trailingOnly = TRUE))
