tls_summary_fit <- function(parameter, estimate, cell = NULL) {
  if (is.null(cell)) {
    design <- matrix(1, nrow = 2L)
    group_levels <- NULL
  } else {
    cells <- unique(cell)
    design <- diag(length(cells))
    colnames(design) <- cells
    group_levels <- sub("^group", "", cells)
  }
  structure(
    list(estimates = tibble::tibble(parameter = parameter, estimate = estimate,
                                    group = cell %||% NA_character_),
         convergence = list(pdHess = TRUE),
         group_levels = group_levels, tref = 60,
         tmb_inputs = list(data = list(X_CT = design, X_logz = design))),
    class = "profile_tls"
  )
}

tls_summary_tdt <- function(target_surv) {
  list(
    meta = list(target_surv = target_surv,
                z_definition = "relative-midpoint thermal sensitivity"),
    z = list(summary = data.frame(z_median = 4, z_lower = 3, z_upper = 5),
             draws = data.frame(.draw = 1:2, z = c(3, 5))),
    CTmax = list(summary = data.frame(temp_median = 36, temp_lower = 35,
                                      temp_upper = 37),
                 draws = data.frame(.draw = 1:2, temp = c(35, 37)))
  )
}

test_that("tls keeps each group interval and status when one profile bootstraps", {
  fit <- tls_summary_fit(c("CTmax:groupA", "CTmax:groupB", "z:groupA", "z:groupB"),
                         c(36, 38, 4, 5), rep(c("groupA", "groupB"), 2L))
  ci <- tibble::tibble(
    parameter = c("z:groupB", "CTmax:groupB", "CTmax:groupA", "z:groupA"),
    conf.low = c(4.2, 37, NA_real_, 3), conf.high = c(6.3, 39, NA_real_, 6),
    method = c("profile", "bootstrap", "profile", "profile"),
    conf.status = c("ok", "bootstrap", "invalid_center", "ok")
  )
  bootstrap_args <- NULL
  extra_bootstrap <- FALSE
  testthat::local_mocked_bindings(
    confint = function(object, parm, level, method, nboot = NULL, boot_seed = NULL) {
      bootstrap_args <<- list(nboot = nboot, seed = boot_seed)
      ci
    },
    extract_tdt = function(...) {
      extra_bootstrap <<- TRUE
      tls_summary_tdt("relative")
    },
    .package = "freqTLS"
  )

  out <- tls(fit, nboot = 31, seed = 12)
  expect_identical(out$summary$group, c("A", "B", "A", "B"))
  expect_identical(out$summary$quantity, c("CTmax", "CTmax", "z", "z"))
  expect_identical(out$summary$median, c(36, 38, 4, 5))
  expect_identical(out$summary$lower, c(NA_real_, 37, 3, 4.2))
  expect_identical(out$summary$upper, c(NA_real_, 39, 6, 6.3))
  expect_identical(out$meta$method, "mixed")
  expect_identical(out$meta$methods[["CTmax:groupB"]], "bootstrap")
  expect_identical(out$meta$conf.status[["CTmax:groupA"]], "invalid_center")
  expect_identical(out$meta$z_definition, "relative-midpoint thermal sensitivity")
  expect_null(out$draws)
  expect_false(extra_bootstrap)
  expect_identical(bootstrap_args, list(nboot = 31, seed = 12))
  printed <- paste(capture.output(print(out)), collapse = "\n")
  expect_match(printed, "CTmax:groupA", fixed = TRUE)
  expect_match(printed, "invalid_center", fixed = TRUE)
  expect_match(printed, "CTmax:groupB", fixed = TRUE)
  expect_match(printed, "bootstrap", fixed = TRUE)
})

test_that("tls labels absolute CTmax alongside relative-midpoint z", {
  fit <- tls_summary_fit(c("CTmax", "z"), c(36, 4))
  z_definition <- "relative-midpoint thermal sensitivity"
  testthat::local_mocked_bindings(
    extract_tdt = function(...) tls_summary_tdt("p=0.500"),
    .package = "freqTLS"
  )

  out <- tls(fit, target_surv = "absolute")
  expect_identical(out$meta$mode, "p=0.500")
  expect_identical(out$meta$z_definition, z_definition)
  expect_identical(get_tls_est(out, what = "draws", params = "CTmax")$value,
                   c(35, 37))
  output <- capture.output(print(out))[1L]
  expect_match(output, "CTmax at p=0.500 threshold", fixed = TRUE)
  expect_match(output, paste0("z (", z_definition, ")"), fixed = TRUE)
  expect_false(any(grepl("p=0.500", capture.output(print(
    tls_z(fit, target_surv = "absolute")
  )), fixed = TRUE)))
})
