# Dan's count-model assay-edge and reference-time cases.
# Omit a checkout argument to use the installed package.
args <- commandArgs(trailingOnly = TRUE)
if (length(args)) {
  pkgload::load_all(args[[1L]], quiet = TRUE)
} else {
  suppressPackageStartupMessages(library(freqTLS))
}
cases <- rbind(expand.grid(CTmax = c(32, 42, 43, 44), seed = seq_len(10), t_ref = 60),
               data.frame(CTmax = 33, seed = seq_len(10), t_ref = 240))
results <- lapply(seq_len(nrow(cases)), function(i) {
  case <- cases[i, ]
  d <- simulate_tls(CTmax = case$CTmax, z = 4, temps = 33:43,
                    times = c(30, 60, 120, 240, 480), tref = 60,
                    family = "binomial", seed = case$seed)
  d <- standardize_data(d, temp = "temp", duration = "duration", n_total = "total",
                        n_surv = "survived", duration_unit = "minutes")
  fit_one <- function(start = NULL) {
    tryCatch(fit_4pl(d, family = "binomial", t_ref = case$t_ref, start = start,
                    quiet = TRUE), error = identity)
  }
  automatic <- fit_one()
  warm <- fit_one(list(beta_CT = case$CTmax - 4 * log10(case$t_ref / 60),
                       beta_logz = log(4)))
  value <- function(fit) if (inherits(fit, "error")) NA_real_ else as.numeric(logLik(fit))
  pd <- function(fit) !inherits(fit, "error") && isTRUE(fit$fit$convergence$pdHess)
  cbind(case, default_loglik = value(automatic), warm_loglik = value(warm),
        default_pd = pd(automatic), warm_pd = pd(warm))
})
result <- do.call(rbind, results)
print(result, row.names = FALSE)
valid <- with(result, is.finite(default_loglik) & is.finite(warm_loglik))
better_warm <- with(result, sum(valid & warm_loglik - default_loglik > 0.001))
cat("Attempted:", nrow(result), "Finite paired fits:", sum(valid),
    "Warm fit materially better:", better_warm,
    "Automatic Hessians PD:", sum(result$default_pd), "\n")
stopifnot(all(valid), better_warm == 0L, all(result$default_pd))
cat("OPTIMIZER_EDGE_REPLAY_OK\n")
