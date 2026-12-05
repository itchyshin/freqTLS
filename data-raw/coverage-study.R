# Confidence-interval coverage study for freqTLS (maintainer-run; no Stan).
#
# Simulates datasets at known (CTmax, z) values under both families, fits each by
# ML, and requests 95% intervals with method = "profile". The default fallback
# can route intervals to Wald or bootstrap, so coverage is also summarized by
# the method and status actually returned. A clean, source-pinned run is needed
# for candidate-specific calibration claims. Results are saved to
# inst/extdata/coverage_results.rds and summarized in the profile-likelihood
# vignette. Re-run with: Rscript data-raw/coverage-study.R
suppressMessages(devtools::load_all(".", quiet = TRUE))

nsim  <- 200L
level <- 0.95
seed0 <- 20260616L
truth <- list(CTmax = 36, z = 4, low = 0.02, up = 0.98, k = 5)

covers <- function(ci, target) {
  if (is.null(ci) || !is.finite(ci$conf.low) || !is.finite(ci$conf.high)) {
    return(NA)
  }
  ci$conf.low <= target && ci$conf.high >= target
}
width <- function(ci) if (!is.null(ci) && is.finite(ci$conf.low) && is.finite(ci$conf.high)) ci$conf.high - ci$conf.low else NA_real_
ci_field <- function(ci, field, default) {
  if (is.null(ci) || is.null(ci[[field]]) || !length(ci[[field]]) ||
      is.na(ci[[field]][[1]])) return(default)
  as.character(ci[[field]][[1]])
}

run_one <- function(i, family, phi = NULL) {
  d <- simulate_tls(family = family, CTmax = truth$CTmax, z = truth$z,
                    low = truth$low, up = truth$up, k = truth$k, phi = phi,
                    seed = seed0 + i)
  fit <- tryCatch(suppressWarnings(
    fit_tls(d, y = survived, n = total, time = duration, temp = temp,
            family = family, tref = 1)), error = function(e) NULL)
  if (is.null(fit) || isTRUE(fit$convergence$code != 0)) return(NULL)
  ci <- function(p) tryCatch(suppressWarnings(
    confint(fit, p, level = level, method = "profile", fallback = TRUE)),
    error = function(e) NULL)
  cC <- ci("CTmax"); cZ <- ci("z")
  data.frame(
    i = i,
    ctmax_cov = covers(cC, truth$CTmax), ctmax_width = width(cC),
    ctmax_low = if (is.null(cC)) NA_real_ else cC$conf.low,
    ctmax_high = if (is.null(cC)) NA_real_ else cC$conf.high,
    ctmax_method = ci_field(cC, "method", "unavailable"),
    ctmax_status = ci_field(cC, "conf.status", "unavailable"),
    z_cov = covers(cZ, truth$z), z_width = width(cZ),
    z_low = if (is.null(cZ)) NA_real_ else cZ$conf.low,
    z_high = if (is.null(cZ)) NA_real_ else cZ$conf.high,
    z_method = ci_field(cZ, "method", "unavailable"),
    z_status = ci_field(cZ, "conf.status", "unavailable"),
    ctmax_open = ci_field(cC, "conf.status", "unavailable") %in%
      c("open_lower", "open_upper", "open_both"),
    z_open = ci_field(cZ, "conf.status", "unavailable") %in%
      c("open_lower", "open_upper", "open_both")
  )
}

message("coverage study: binomial ...")
res_binom <- do.call(rbind, lapply(seq_len(nsim), run_one, family = "binomial"))
message("coverage study: beta_binomial ...")
res_bb <- do.call(rbind, lapply(seq_len(nsim), run_one, family = "beta_binomial", phi = 50))

summ <- function(r, fam) data.frame(
  family = fam, n_converged = nrow(r),
  n_failed = nsim - nrow(r),
  CTmax_coverage = mean(r$ctmax_cov, na.rm = TRUE),
  CTmax_available = sum(is.finite(r$ctmax_low) & is.finite(r$ctmax_high)),
  CTmax_median_width = median(r$ctmax_width, na.rm = TRUE),
  z_coverage = mean(r$z_cov, na.rm = TRUE),
  z_available = sum(is.finite(r$z_low) & is.finite(r$z_high)),
  z_median_width = median(r$z_width, na.rm = TRUE),
  open_profiles = mean(r$ctmax_open | r$z_open, na.rm = TRUE))
coverage <- rbind(summ(res_binom, "binomial"), summ(res_bb, "beta_binomial"))
print(coverage)

by_method <- function(r, fam, target) {
  method <- r[[paste0(target, "_method")]]
  status <- r[[paste0(target, "_status")]]
  groups <- split(seq_len(nrow(r)), interaction(method, status, drop = TRUE))
  do.call(rbind, lapply(groups, function(ix) {
    cov <- r[[paste0(target, "_cov")]][ix]
    lo <- r[[paste0(target, "_low")]][ix]
    hi <- r[[paste0(target, "_high")]][ix]
    data.frame(
      family = fam, target = target, method = method[ix[1]],
      status = status[ix[1]], n = length(ix),
      n_available = sum(is.finite(lo) & is.finite(hi)),
      coverage = mean(cov, na.rm = TRUE),
      median_width = median(r[[paste0(target, "_width")]][ix], na.rm = TRUE)
    )
  }))
}
routes <- rbind(
  by_method(res_binom, "binomial", "ctmax"),
  by_method(res_binom, "binomial", "z"),
  by_method(res_bb, "beta_binomial", "ctmax"),
  by_method(res_bb, "beta_binomial", "z")
)
print(routes)

git_commit <- system2("git", c("rev-parse", "HEAD"), stdout = TRUE,
                      stderr = FALSE)
git_status <- system2("git", c("status", "--porcelain"), stdout = TRUE,
                      stderr = FALSE)

out <- list(
  meta = list(
    summary_schema = 2L,
    status_definition = "open_lower/open_upper/open_both only",
    nsim = nsim, level = level, seed = seed0, truth = truth,
    date = as.character(Sys.Date()), requested_method = "profile",
    fallback = TRUE, source_commit = git_commit[[1]],
    source_dirty = length(git_status) > 0L,
    R = R.version.string, TMB = as.character(utils::packageVersion("TMB")),
    note = paste(
      "Empirical coverage of intervals requested with method = profile.",
      "Read by returned method and status; fallback intervals are not pure profiles."
    )
  ),
  coverage = coverage,
  by_method = routes,
  raw = list(binomial = res_binom, beta_binomial = res_bb))
dir.create("inst/extdata", recursive = TRUE, showWarnings = FALSE)
saveRDS(out, "inst/extdata/coverage_results.rds")
cat("saved inst/extdata/coverage_results.rds\n")
