args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 2L)
pkgload::load_all(args[[1L]], quiet = TRUE)
loadNamespace("bayesTLS", lib.loc = args[[2L]])
raw <- freqTLS::simulate_tls(
  group = c("f", "m"), CTmax = c(36, 38), z = c(4, 5),
  family = "binomial", seed = 12
)
names(raw)[names(raw) == "group"] <- "sex"
standardize <- function(fun) fun(raw, temp = "temp", duration = "duration",
                                n_total = "total", n_surv = "survived",
                                duration_unit = "minutes")
freq_data <- standardize(freqTLS::standardize_data)
bayes_data <- standardize(bayesTLS::standardize_data)
fit <- freqTLS::fit_4pl(freq_data, by = "sex", family = "binomial", quiet = TRUE)
bayes <- bayesTLS::fit_4pl(bayes_data, by = "sex", family = "binomial", fit = FALSE)
same_span <- function(X, Y) {
  stopifnot(nrow(X) == nrow(Y), qr(X)$rank == qr(Y)$rank,
            qr(cbind(X, Y))$rank == qr(X)$rank)
  qr(X)$rank
}
freq <- fit$fit$tmb_inputs$data
for (roles in list(c("X_low", "lowraw"), c("X_up", "upraw"), c("X_logk", "logk"))) {
  rhs <- stats::delete.response(stats::terms(bayes$formula$pforms[[roles[2L]]]))
  X <- stats::model.matrix(rhs, bayes$data)
  cat(roles[1L], "matched rank", same_span(freq[[roles[1L]]], X), "\n")
}
rhs <- stats::delete.response(stats::terms(bayes$formula$pforms[["mid"]]))
X <- stats::model.matrix(rhs, bayes$data)
combined <- cbind(freq$X_CT, freq$X_logz * bayes$data$temp_c)
cat("Midpoint design matched rank", same_span(combined, X), "\n")
freq_compat <- freqTLS::fit_4pl(
  freq_data, ctmax = ~ 0 + sex, z = ~ 0 + sex, compat = "bayesTLS_1.3.0",
  family = "binomial", quiet = TRUE
)
bayes_direct <- bayesTLS::fit_4pl(
  bayes_data, ctmax = ~ 0 + sex, z = ~ 0 + sex,
  family = "binomial", fit = FALSE
)
for (roles in list(c("X_low", "lowraw"), c("X_up", "upraw"), c("X_logk", "logk"))) {
  rhs <- stats::delete.response(stats::terms(bayes_direct$formula$pforms[[roles[2L]]]))
  X <- stats::model.matrix(rhs, bayes_direct$data)
  cat("Preset", roles[1L], "matched rank",
      same_span(freq_compat$fit$tmb_inputs$data[[roles[1L]]], X), "\n")
}
stopifnot(isTRUE(all.equal(as.numeric(logLik(fit)), as.numeric(logLik(freq_compat)),
                            tolerance = 1e-6)))
cat("PINNED_COMPARATOR_DESIGNS_OK\n")
