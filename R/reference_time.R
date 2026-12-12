tls_summary_reference <- function(t_ref, fit) {
  t_ref <- t_ref %||% fit$tref
  if (!is.numeric(t_ref) || length(t_ref) != 1L || !is.finite(t_ref) || t_ref <= 0) {
    cli::cli_abort("{.arg t_ref} must be one finite positive duration in minutes.")
  }
  t_ref
}

tls_reference_wald <- function(fit, cell, z, shift, estimate, level) {
  cov <- fit$vcov
  if (is.null(cov) || !isTRUE(fit$convergence$pdHess)) return(rep(NA_real_, 2L))
  ct <- which(names(fit$par) == "beta_CT")[cell]
  logz <- which(names(fit$par) == "beta_logz")[cell]
  grad <- c(1, -shift * z)
  idx <- c(ct, logz)
  variance <- drop(crossprod(grad, cov[idx, idx, drop = FALSE] %*% grad))
  if (!is.finite(variance) || variance < 0) return(rep(NA_real_, 2L))
  critical <- stats::qt((1 + level) / 2, df = tls_ci_df(fit))
  estimate + c(-1, 1) * critical * sqrt(variance)
}

tls_refit_at_reference <- function(fit, t_ref) {
  data <- fit$tmb_inputs$data
  if (!is.null(fit$re_logz) || !tls_shared_midpoint_predictors(fit$fixed_terms) || !(tls_is_constant_design(data$X_CT) || tls_is_onehot(data$X_CT)) ||
      !identical(unname(data$X_CT), unname(data$X_logz))) {
    cli::cli_abort(c(
      "Profile intervals at a new reference duration require matched cell-mean designs and no random effects on log z.",
      i = "Use {.code method = 'wald'} or {.code method = 'bootstrap'}."
    ))
  }
  parameters <- tls_mle_par_list(fit, fit$tmb_inputs$parameters)
  parameters$beta_CT <- parameters$beta_CT -
    exp(parameters$beta_logz) * log10(t_ref / fit$tref)
  data$log10_tref <- log10(t_ref)
  random <- unique(vapply(tls_re_blocks(fit), function(block) block$b_name, character(1)))
  engine <- fit_tls_engine(data, parameters, map = fit$tmb_inputs$map,
                           random = if (length(random)) random else NULL)
  objective <- engine$opt$objective
  if (!isTRUE(engine$convergence$code == 0L) || !is.finite(objective) ||
      abs(objective + as.numeric(fit$logLik)) > 1e-3) {
    cli::cli_abort(c(
      "The transformed-reference profile refit did not reproduce the fitted likelihood.",
      i = "Inspect the original fit with {.fn check_tls}, or use Wald or bootstrap intervals."
    ))
  }
  fit$tref <- t_ref
  fit$estimates <- tls_estimates(
    engine, fit$family, fit$group_levels, data$X_low, data$X_up, data$X_logk,
    re_ct_terms = fit$re_ct_terms
  )
  fit$par <- engine$par
  fit$opt <- engine$opt
  fit$obj <- engine$obj
  fit$sdreport <- engine$sdreport
  fit$vcov <- tls_internal_vcov(engine)
  fit$tmb_inputs <- engine$tmb_inputs
  fit$logLik <- -objective
  fit$convergence <- engine$convergence
  fit
}

tls_observed_cell_design <- function(fit, source_data, by) {
  design <- fit$tmb_inputs$data
  vars <- unique(unlist(lapply(fit$fixed_terms, function(formula) {
    all.vars(tls_formula_rhs(formula))
  })))
  if (is.null(source_data) || nrow(source_data) != nrow(design$X_CT) ||
      !length(vars) || !all(vars %in% names(source_data))) return(NULL)
  categorical <- vapply(source_data[vars], function(x) {
    is.factor(x) || is.character(x) || is.logical(x)
  }, logical(1))
  if (!all(categorical)) return(NULL)
  by <- by %||% vars
  if (!setequal(by, vars)) return(NULL)
  labels <- source_data[by]
  first <- which(!duplicated(labels))
  list(labels = labels[first, , drop = FALSE], by = by,
       CTmax = design$X_CT[first, , drop = FALSE],
       log_z = design$X_logz[first, , drop = FALSE])
}

tls_wald_observed_cells <- function(fit, cells, quantities, t_ref, level) {
  ct <- which(names(fit$par) == "beta_CT")
  lz <- which(names(fit$par) == "beta_logz")
  log_z <- drop(cells$log_z %*% fit$par[lz])
  z <- exp(log_z)
  shift <- log10(t_ref / fit$tref)
  cov <- fit$vcov
  critical <- stats::qt((1 + level) / 2, df = tls_ci_df(fit))
  limits <- function(design, idx) {
    if (is.null(cov) || !isTRUE(fit$convergence$pdHess)) {
      return(rep(NA_real_, nrow(design)))
    }
    variance <- rowSums((design %*% cov[idx, idx, drop = FALSE]) * design)
    critical * sqrt(ifelse(variance >= 0, variance, NA_real_))
  }
  parts <- lapply(quantities, function(quantity) {
    if (identical(quantity, "CTmax")) {
      estimate <- drop(cells$CTmax %*% fit$par[ct]) - shift * z
      half_width <- limits(cbind(cells$CTmax, -shift * z * cells$log_z), c(ct, lz))
      lower <- estimate - half_width
      upper <- estimate + half_width
    } else {
      estimate <- z
      half_width <- limits(cells$log_z, lz)
      lower <- exp(log_z - half_width)
      upper <- exp(log_z + half_width)
    }
    tibble::as_tibble(data.frame(cells$labels, quantity = quantity,
                                median = estimate, lower = lower, upper = upper,
                                check.names = FALSE))
  })
  tibble::as_tibble(do.call(rbind, parts))
}


tls_interval_probability <- function(level, probs, level_missing) {
  if (is.null(probs)) return(level)
  if (!level_missing) cli::cli_abort("Supply either {.arg level} or {.arg probs}.")
  if (!is.numeric(probs) || length(probs) != 3L || any(!is.finite(probs)) ||
      probs[1L] <= 0 || probs[1L] >= 0.5 || probs[3L] <= 0.5 || probs[3L] >= 1 ||
      abs(probs[2L] - 0.5) > 1e-8 || abs(sum(probs[c(1L, 3L)]) - 1) > 1e-8) {
    cli::cli_abort("{.arg probs} must be symmetric probabilities around 0.5, within (0, 1).")
  }
  1 - 2 * probs[1L]
}
