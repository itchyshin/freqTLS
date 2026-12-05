# From the repo root: Rscript --vanilla scripts/simulations/freqtls130-covariance-smoke.R
source("scripts/simulations/freqtls130-covariance.R")

seeds <- replicate_seeds()
stopifnot(length(seeds) == 430L, !anyDuplicated(seeds),
          identical(unlist(lapply(scenarios$name, scenario_ids)), seq_len(430L)))
for (scenario in scenarios$name) {
  id <- scenario_ids(scenario)[[1L]]
  sim <- simulate_replicate(scenario, seeds[[id]])
  A <- sim$A
  d <- sim$data
  levels <- levels(d$species)
  design <- scenarios[scenarios$name == scenario, ]
  expected_n <- design$groups * length(temperatures) * length(durations)
  stopifnot(
    nrow(d) == expected_n,
    identical(dimnames(A), list(levels, levels)),
    isSymmetric(A), all(diag(A) == 1),
    min(eigen(A, symmetric = TRUE, only.values = TRUE)$values) > 0,
    A[1L, 2L] == design$rho, A[1L, 3L] == design$rho^2,
    all(table(d$species, d$temp, d$duration) == 1L),
    all(d$survived == as.integer(d$survived)),
    all(d$total == trials_per_cell), all(d$survived >= 0), all(d$survived <= d$total),
    identical(sim, simulate_replicate(scenario, seeds[[id]]))
  )

  # Undo the Cholesky transform and recover the two independently drawn
  # standard-normal vectors from this seed.
  set.seed(seeds[[id]], kind = "Mersenne-Twister", normal.kind = "Inversion",
           sample.kind = "Rejection")
  independent_ct <- stats::rnorm(design$groups)
  independent_logz <- stats::rnorm(design$groups)
  L <- t(chol(A))
  idx <- as.character(d$species)
  z <- 4 * exp(sim$b_logz[idx])
  CTmax <- 36 + sim$b_CT[idx]
  p <- 0.07 + 0.87 * stats::plogis(-4.8 * (log10(d$duration / 60) +
                                           (d$temp - CTmax) / z))
  stopifnot(
    max(abs(d$p - p)) < 1e-13,
    max(abs(forwardsolve(L, sim$b_CT) / 0.85 - independent_ct)) < 1e-13,
    max(abs(forwardsolve(L, sim$b_logz) / 0.21 - independent_logz)) < 1e-13,
    min(d$p) < 0.11, max(d$p) > 0.90
  )
}

valid_interval <- function(lower, upper) {
  data.frame(lower = lower, upper = upper, method = "profile", status = "ok",
             valid = TRUE)
}
fixture <- function(id) {
  list(scenario = "identity", id = as.integer(id), seed = seeds[[id]],
       estimates = truth, qualified = TRUE, fit_status = "ok", seconds = 1,
       profiles = list(CTmax = valid_interval(35, 37), z = valid_interval(3, 5)))
}

# 190 successes are exactly 95% of scheduled replicates. Leave one interval
# valid when the other fails to exercise the target-specific denominator.
fixture_results <- lapply(seq_len(200L), fixture)
for (id in 191:200) {
  fixture_results[[id]]$profiles$z <- empty_profile("open_upper")
}
fixture_results[[200L]]$qualified <- FALSE
fixture_results[[200L]]$fit_status <- "optimizer_failed"
reported <- summarize_scenario(fixture_results, "identity")
stopifnot(
  identical(reported$gate, "fail"), # 100% coverage would also fail the band.
  reported$criteria["usable"], !reported$criteria["coverage_CTmax"],
  reported$progress["usable"] == 190L, reported$progress["qualified"] == 199L,
  reported$interval_available["CTmax"] == 199L, reported$interval_available["z"] == 190L,
  reported$coverage["CTmax", "value"] == 199 / 200,
  reported$coverage["z", "value"] == 190 / 200,
  reported$coverage["z", "mcse"] == sqrt(0.95 * (1 - 0.95) / 200),
  all(reported$bias[, "value"] == 0),
  identical(summarize_scenario(fixture_results[-200L], "identity")$gate, "incomplete"),
  identical(summarize_scenario(list(), "small")$gate, "descriptive")
)
fixture_results[[199L]]$profiles$CTmax <- valid_interval(30, 33)
stopifnot(identical(summarize_scenario(fixture_results, "identity")$gate, "pass"))

out <- tempfile("freqtls130-covariance-smoke-")
dir.create(out)
tryCatch({
  path <- checkpoint_path(out, "identity", 1L)
  first <- fixture_results[[1L]]
  duplicate <- first
  duplicate$seconds <- 99
  stopifnot(identical(publish_checkpoint(first, path), first),
            identical(publish_checkpoint(duplicate, path), first),
            identical(read_checkpoints(out, "identity"), list(first)))
}, finally = unlink(out, recursive = TRUE))
cat("COVARIANCE_SIMULATION_SMOKE_OK\n")
