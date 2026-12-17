#' freqTLS: Frequentist Inference for Thermal Load Sensitivity Models
#'
#' `freqTLS` is a maximum-likelihood / profile-likelihood complement to the
#' Bayesian `bayesTLS` package. Its default is the single-stage log-logistic
#' (4PL) thermal-load-sensitivity model; optional log-normal and midpoint-
#' centred Weibull mean curves are also available through `fit_tls()`. TMB
#' fits each model parameterised directly in `CTmax` and `z`
#' (thermal sensitivity). Prior-free maximum likelihood is the default.
#' Prior-free fits support Wald, profile-likelihood and parametric-bootstrap
#' confidence intervals. Optional Normal penalties support MAP point estimates
#' and point predictions. The supported responses are binomial and beta-binomial
#' survival counts and experimental Beta proportions. Formula shape effects,
#' limited random intercepts, and deterministic heat-injury prediction are also
#' experimental; censored-time, hurdle-productivity, posterior, and fitted
#' repair models remain outside freqTLS.
#'
#' @section Experimental software:
#' **Use freqTLS at your own risk.** Results and APIs may be incorrect or
#' change. Users are responsible for checking their data, design, model
#' specification, convergence, identifiability, diagnostics, and
#' interpretation. Important analyses should be independently refitted and
#' cross-checked with the Bayesian sister package
#' [bayesTLS](https://daniel1noble.github.io/bayesTLS/) ([source
#' repository](https://github.com/daniel1noble/bayesTLS)). Agreement is a
#' cross-check, not proof of correctness; shared data or model errors can make
#' both packages agree.
#'
#' @section Credit and origins:
#' The thermal-load-sensitivity modelling framework and the direct mapping from
#' the log-logistic midpoint slope to `z` and `CTmax` are from Noble, Arnold,
#' Nakagawa and Pottier (`bayesTLS`). `freqTLS` contributes the TMB
#' likelihood, the direct `CTmax`/`log_z` reparameterisation,
#' alternative midpoint-centred mean curves, and the profile-likelihood
#' machinery. Exact curve equivalence to `bayesTLS` applies to the log-logistic
#' configuration. Engineering patterns are adapted from `drmTMB`
#' (GPL-3) with attribution in the relevant source files.
#'
#' @keywords internal
#' @importFrom cli cli_abort cli_inform cli_warn
#' @importFrom rlang enquo eval_tidy quo_is_null .data
#' @importFrom stats contrasts<-
#' @importFrom stats AIC coef confint logLik median model.matrix nlminb nobs optim plogis pnorm profile qchisq qlogis qnorm rbeta rbinom relevel setNames terms uniroot vcov
#' @importFrom tibble tibble
#' @importFrom TMB MakeADFun sdreport
#' @importFrom utils packageVersion
#' @useDynLib freqTLS, .registration = TRUE
"_PACKAGE"

## usethis namespace: start
## usethis namespace: end
NULL
