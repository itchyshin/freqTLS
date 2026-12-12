# Compare matched matrix-backed fits without using manuscript data.
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 3L, args[[1L]] %in% c("structure", "bayes", "compare"))
mode <- args[[1L]]
bayes_source <- normalizePath(args[[2L]], mustWork = TRUE)
outdir <- normalizePath(args[[3L]], mustWork = TRUE)

simulate_matched <- function() {
  set.seed(13047)
  species <- sprintf("sp%02d", 1:16)
  distance <- abs(outer(seq_along(species), seq_along(species), "-"))
  A <- 0.45 ^ distance
  dimnames(A) <- list(species, species)
  L <- t(chol(A))
  b_ct <- drop(L %*% rnorm(length(species), sd = 0.85))
  b_logz <- drop(L %*% rnorm(length(species), sd = 0.19))
  data <- expand.grid(
    temp = seq(30, 42, by = 2), duration = c(15, 30, 60, 120, 240, 480),
    species = species
  )
  g <- match(data$species, species)
  eta <- 4.8 * (log10(data$duration / 60) +
                (data$temp - 36 - b_ct[g]) / (4 * exp(b_logz[g])))
  data$total <- 60L
  data$survived <- rbinom(nrow(data), data$total, 0.07 + 0.87 * plogis(-eta))
  list(data = data, A = A)
}

pkgload::load_all(bayes_source, attach = FALSE, quiet = TRUE)
stopifnot(packageVersion("bayesTLS") == "1.3.0")
fixture <- simulate_matched()
saved <- file.path(outdir, "bayes-matched.rds")

if (mode %in% c("structure", "bayes")) {
  ready <- bayesTLS::standardize_data(
    fixture$data, temp = "temp", duration = "duration", n_total = "total",
    n_surv = "survived", random_effects = "species", duration_unit = "minutes"
  )
  stopifnot(nrow(ready) == nrow(fixture$data))
  workflow <- bayesTLS::fit_4pl(
    ready, ctmax = ~1 + (1 | gr(species, cov = A)),
    z = ~1 + (1 | gr(species, cov = A)),
    low = ~1, up = ~1, k = ~1, t_ref = 60, threshold = "relative",
    family = stats::binomial(link = "identity"), data2 = list(A = fixture$A),
    chains = 4, iter = 2000, warmup = 1000, cores = 2, seed = 13047,
    fit = mode == "bayes"
  )
  print(workflow$formula)
  if (mode == "structure") {
    stopifnot(is.null(workflow$fit))
    cat("BAYESTLS_COVARIANCE_FORMULA_OK\n")
  } else {
    checks <- bayesTLS::diagnose_tdt_fit(workflow)
    print(checks)
    stopifnot(isTRUE(checks$all_pass))
    posterior <- bayesTLS::tls(workflow, params = c("ctmax", "z"),
                              re_formula = NA, ndraws = NULL, t_ref = 60)
    stopifnot(nrow(posterior$summary) == 2L)
    saveRDS(list(summary = posterior$summary, diagnostics = checks,
                 fixture = fixture, fit_data = ready), saved)
    cat("BAYESTLS_COVARIANCE_COMPARATOR_OK\n")
  }
} else {
  recorded <- readRDS(saved)
  stopifnot(identical(recorded$fixture, fixture), isTRUE(recorded$diagnostics$all_pass))
  suppressPackageStartupMessages(library(freqTLS))
  stopifnot(packageVersion("freqTLS") == "1.3.0")
  native <- freqTLS::fit_4pl(
    recorded$fit_data, ctmax = ~1 + (1 | gr(species, cov = A)),
    z = ~1 + (1 | gr(species, cov = A)),
    low = ~1, up = ~1, k = ~1, t_ref = 60, threshold = "relative",
    family = "binomial", data2 = list(A = fixture$A), quiet = TRUE
  )
  diagnostics <- freqTLS::diagnose_tdt_fit(native)
  stopifnot(isTRUE(diagnostics$all_pass))
  profile <- freqTLS::tls(native, params = c("ctmax", "z"), method = "profile")
  stopifnot(all(profile$meta$methods == "profile"), all(profile$meta$conf.status == "ok"))
  paired <- merge(profile$summary, recorded$summary, by = "quantity",
                  suffixes = c(".freq", ".bayes"))
  stopifnot(nrow(paired) == 2L)
  print(paired)
  write.csv(paired, file.path(outdir, "paired-population.csv"), row.names = FALSE)
  cat("COVARIANCE_BAYESTLS_COMPARISON_OK\n")
}
