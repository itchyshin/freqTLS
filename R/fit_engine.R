# Validate the only optimizer controls consumed by the shared TMB engine.
tdt_validate_trace <- function(trace) {
  if (!is.logical(trace) || length(trace) != 1L || is.na(trace)) {
    cli::cli_abort("{.arg trace} must be one non-missing logical value.")
  }
  trace
}

tdt_validate_optimizer_control <- function(control) {
  if (is.null(control)) control <- list()
  if (!is.list(control)) {
    cli::cli_abort("{.arg control} must be a named list.")
  }
  control_names <- names(control)
  if (anyDuplicated(control_names)) {
    duplicate_names <- unique(control_names[duplicated(control_names)])
    cli::cli_abort("Duplicate control name{?s}: {.val {duplicate_names}}.")
  }
  if (length(control) &&
      (is.null(control_names) || any(!nzchar(control_names)))) {
    cli::cli_abort("Every element in {.arg control} must have a name.")
  }
  hmc_controls <- intersect(control_names, c("adapt_delta", "max_treedepth"))
  if (length(hmc_controls)) {
    cli::cli_abort(c(
      "Recognized Bayesian HMC control{?s} in {.arg control} are not used by freqTLS: {.val {hmc_controls}}.",
      i = "freqTLS uses maximum likelihood. Put supported optimizer settings in {.code control = list(optimizer = list(...))}."
    ))
  }
  unknown_controls <- setdiff(control_names, c("optimizer", "trace"))
  if (length(unknown_controls)) {
    cli::cli_abort(
      "Argument{?s} {.val {unknown_controls}} in {.arg control} not recognized by freqTLS."
    )
  }
  if ("trace" %in% control_names &&
      (!is.logical(control$trace) || length(control$trace) != 1L ||
       is.na(control$trace))) {
    cli::cli_abort("{.arg control$trace} must be one non-missing logical value.")
  }
  if ("optimizer" %in% control_names && !is.null(control$optimizer)) {
    if (!is.list(control$optimizer)) {
      cli::cli_abort("{.arg control$optimizer} must be a named list.")
    }
    optimizer_names <- names(control$optimizer)
    if (anyDuplicated(optimizer_names)) {
      duplicate_names <- unique(optimizer_names[duplicated(optimizer_names)])
      cli::cli_abort("Duplicate optimizer control name{?s}: {.val {duplicate_names}}.")
    }
    if (length(control$optimizer) &&
        (is.null(optimizer_names) || any(!nzchar(optimizer_names)))) {
      cli::cli_abort("Every element in {.arg control$optimizer} must have a name.")
    }
    allowed_optimizer_controls <- c(
      "eval.max", "iter.max", "trace", "abs.tol", "rel.tol", "x.tol",
      "xf.tol", "step.min", "step.max", "sing.tol", "scale.init", "diff.g",
      "scale"
    )
    unknown_optimizer_controls <- setdiff(
      optimizer_names, allowed_optimizer_controls
    )
    if (length(unknown_optimizer_controls)) {
      cli::cli_abort(
        "optimizer control{?s} {.val {unknown_optimizer_controls}} not recognized by stats::nlminb."
      )
    }
    for (name in optimizer_names) {
      value <- control$optimizer[[name]]
      if (name == "scale.init" && length(value) != 1L) {
        cli::cli_abort("optimizer control {.val scale.init} must be one finite numeric value.")
      }
      valid_shape <- if (name == "scale") length(value) > 0L else
        length(value) == 1L
      if (!is.numeric(value) || !valid_shape || any(!is.finite(value))) {
        cli::cli_abort(c(
          "optimizer control {.val {name}} must contain finite numeric value{?s}.",
          i = "Use one value, except {.arg scale}, which is expanded to the parameter vector."
        ))
      }
      if (name %in% c("eval.max", "iter.max")) {
        if (any(value < 1) || any(value != floor(value)) ||
            any(value > .Machine$integer.max)) {
          cli::cli_abort(
            "optimizer control {.val {name}} must contain positive integer value{?s} within the R integer range."
          )
        }
      } else if (name == "trace") {
        if (value < 0 || value != floor(value) ||
            value > .Machine$integer.max) {
          cli::cli_abort(
            "optimizer control {.val {name}} must be a non-negative integer within the R integer range."
          )
        }
      } else if (name == "abs.tol") {
        if (any(value < 0)) {
          cli::cli_abort("optimizer control {.val abs.tol} must be non-negative.")
        }
      } else if (any(value <= 0)) {
        cli::cli_abort(
          "optimizer control {.val {name}} must contain positive value{?s}."
        )
      }
    }
  }
  control
}

#' Fit the freqTLS TMB objective and extract its state
#'
#' Internal engine: assembles the TMB AD function, optimises it with
#' [stats::nlminb()] (falling back to [stats::optim()] with `method = "BFGS"`
#' if `nlminb` fails to converge), refines a nominal solution whose raw
#' gradient remains above `1e-3` with `nloptr`'s preconditioned truncated-Newton
#' method, runs [TMB::sdreport()] for standard errors,
#' and reports convergence with the positive-definite-Hessian flag. This is the
#' single place that talks to `MakeADFun`; [fit_tls()] assembles the data,
#' parameters, and map and hands them here.
#'
#' The structure mirrors the drmTMB fit pipeline
#' (`drmTMB::R/drmTMB.R:350-440`): `MakeADFun` -> optimiser -> `sdreport`
#' wrapped in `tryCatch`, with a convergence state object.
#'
#' @param tmb_data List of `DATA_*` inputs for `src/profile_tls.cpp`.
#' @param parameters List of starting `PARAMETER`/`PARAMETER_VECTOR` values.
#' @param map Named list of `factor()` maps fixing parameters (e.g. `log_phi`
#'   for the binomial family); may be empty.
#' @param control List with optional `optimizer` (passed to `nlminb`'s
#'   `control`) and `trace` (logical; printed optimiser progress).
#' @param alternative_start Named numeric overrides for additional fixed-effect
#'   start on the internal scale, or `NULL`.
#' @return A list with `obj` (the AD function), `opt` (the optimiser result),
#'   `sdreport` (an `sdreport` object or `NULL`), `par` (the named MLE on the
#'   internal scale), and `convergence` (a list with `code`, `pdHess`, and
#'   `message`).
#' @keywords internal
#' @noRd
fit_tls_engine <- function(tmb_data, parameters, map = list(), control = list(),
                           random = NULL, alternative_start = NULL) {
  silent <- !isTRUE(control$trace)

  obj <- TMB::MakeADFun(
    data = tmb_data,
    parameters = parameters,
    map = map,
    random = random,
    DLL = "freqTLS",
    silent = silent
  )

  optimizer_control <- control$optimizer %||% list()
  optimizer_scale <- optimizer_control$scale %||% 1
  optimizer_control$scale <- NULL

  run_nlminb <- function(initial) {
    tryCatch(
      stats::nlminb(
        start = initial,
        objective = obj$fn,
        gradient = obj$gr,
        scale = optimizer_scale,
        control = optimizer_control
      ),
      error = function(e) e
    )
  }
  opt <- run_nlminb(obj$par)
  if (!is.null(alternative_start)) {
    midpoint_start <- alternative_start[names(alternative_start) != "beta_logk"]
    overrides <- list(alternative_start, midpoint_start)
    assay_range <- range(tmb_data$temp)
    span <- diff(assay_range)
    ct <- midpoint_start[["beta_CT"]]
    nearest <- min(max(ct, assay_range[1L]), assay_range[2L])
    if (abs(ct - nearest) > span / 2) {
      edge_start <- midpoint_start
      edge_start[["beta_CT"]] <- ct + sign(nearest - ct) * span / 5
      overrides <- c(overrides, list(edge_start))
    }
    for (start in overrides) {
      candidate_par <- obj$par
      candidate_par[names(start)] <- start
      candidate <- run_nlminb(candidate_par)
      if (!inherits(candidate, "error") &&
          isTRUE(candidate$convergence == 0) && is.finite(candidate$objective)) {
        candidate_better <- inherits(opt, "error") ||
          !isTRUE(opt$convergence == 0) || !is.finite(opt$objective) ||
          candidate$objective < opt$objective - 1e-7 * (1 + abs(opt$objective))
        if (candidate_better) opt <- candidate
      }
    }
  }

  optimizer <- "nlminb"
  # Fall back to BFGS if nlminb errored or did not converge cleanly.
  nlminb_failed <- inherits(opt, "error") ||
    is.null(opt$convergence) || opt$convergence != 0
  if (nlminb_failed) {
    opt_bfgs <- tryCatch(
      stats::optim(
        par = obj$par,
        fn = obj$fn,
        gr = obj$gr,
        method = "BFGS",
        control = list(trace = if (isTRUE(control$trace)) 1L else 0L)
      ),
      error = function(e) e
    )
    if (!inherits(opt_bfgs, "error")) {
      # Normalise optim's result to the nlminb shape (objective / convergence).
      opt <- list(
        par = opt_bfgs$par,
        objective = opt_bfgs$value,
        convergence = opt_bfgs$convergence,
        iterations = opt_bfgs$counts[["function"]],
        message = opt_bfgs$message,
        optimizer = "optim_BFGS"
      )
      optimizer <- "optim_BFGS"
    } else if (inherits(opt, "error")) {
      # Both optimisers errored: surface the nlminb error.
      cli::cli_abort(c(
        "The optimiser failed to fit the model.",
        x = "nlminb error: {conditionMessage(opt)}",
        x = "optim(BFGS) error: {conditionMessage(opt_bfgs)}"
      ))
    }
  }

  # A large formula can satisfy nlminb's relative objective criterion while a
  # few contrast/slope coordinates still have a material raw gradient. Refine
  # only in that case. NLopt may report its generic line-search failure at a
  # stationary point; accept the refinement based on the package's explicit
  # objective/gradient contract, not that status code alone.
  grad_before <- tryCatch(max(abs(obj$gr(opt$par))), error = function(e) Inf)
  if (is.finite(grad_before) && grad_before >= 1e-3) {
    refined <- tryCatch(
      nloptr::nloptr(
        x0 = opt$par,
        eval_f = function(x) list(objective = obj$fn(x), gradient = obj$gr(x)),
        opts = list(
          algorithm = "NLOPT_LD_TNEWTON_PRECOND_RESTART",
          xtol_rel = 1e-12,
          ftol_rel = 1e-14,
          maxeval = 5000L,
          print_level = if (isTRUE(control$trace)) 1L else 0L
        )
      ),
      error = function(e) e
    )
    if (!inherits(refined, "error")) {
      grad_after <- tryCatch(max(abs(obj$gr(refined$solution))),
                             error = function(e) Inf)
      objective_before <- opt$objective %||% opt$value %||% obj$fn(opt$par)
      objective_after <- refined$objective
      objective_ok <- is.finite(objective_after) &&
        objective_after <= objective_before + 1e-7 * (1 + abs(objective_before))
      if (objective_ok && is.finite(grad_after) && grad_after < grad_before) {
        solution <- refined$solution
        names(solution) <- names(opt$par)
        opt <- list(
          par = solution,
          objective = objective_after,
          convergence = if (grad_after < 1e-3) 0L else refined$status,
          iterations = refined$iterations,
          message = paste0(
            "Refined stationary point accepted by the freqTLS objective/gradient ",
            "contract (NLopt status ", refined$status, "); max|gradient| = ",
            signif(grad_after, 4)
          ),
          optimizer = "nloptr_TNEWTON"
        )
        optimizer <- "nloptr_TNEWTON"
      }
    }
  }
  opt$optimizer <- optimizer

  # Pin the AD function to the optimum so REPORT()/last.par.best are consistent.
  obj$fn(opt$par)

  sdr <- tryCatch(
    TMB::sdreport(obj, par.fixed = opt$par),
    error = function(e) e
  )
  if (inherits(sdr, "error")) {
    sd_message <- paste("TMB::sdreport() failed:", conditionMessage(sdr))
    sdr <- NULL
    pdHess <- FALSE
  } else {
    sd_message <- "TMB::sdreport() completed."
    pdHess <- isTRUE(sdr$pdHess)
  }

  code <- opt$convergence %||% NA_integer_
  conv_message <- opt$message %||% NA_character_

  list(
    obj = obj,
    opt = opt,
    sdreport = sdr,
    par = opt$par,
    # Clean inputs retained for profiling (map-refit needs to rebuild the
    # objective with the original data/parameters, not the mutated obj$env).
    tmb_inputs = list(data = tmb_data, parameters = parameters, map = map,
                      random = random),
    convergence = list(
      code = code,
      pdHess = pdHess,
      optimizer = optimizer,
      message = conv_message,
      sdreport_message = sd_message
    )
  )
}
