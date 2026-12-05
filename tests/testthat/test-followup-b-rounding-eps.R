count_input <- function(n = 3L, mortality = 0.5) {
  data.frame(
    temp = c(30, 32),
    duration = c(60, 120),
    n = rep(n, length.out = 2L),
    mortality = rep(mortality, length.out = 2L)
  )
}

test_that("mortality ties use bayesTLS survivor-first rounding", {
  out <- standardize_data(
    count_input(), temp = "temp", duration = "duration", n_total = "n",
    mortality = "mortality", duration_unit = "minutes"
  )

  # round((1 - 0.5) * 3) is round(1.5), which R rounds to 2 (ties to even).
  # The death-first alternative 3 - round(0.5 * 3) would return 1.
  expect_identical(out$n_surv, c(2L, 2L))
  expect_identical(out$n_dead, c(1L, 1L))
})

test_that("ordinary mortality proportions are converted to survivors", {
  dat <- count_input(n = c(10L, 20L), mortality = c(0.2, 0.75))
  out <- standardize_data(
    dat, temp = "temp", duration = "duration", n_total = "n",
    mortality = "mortality", duration_unit = "minutes"
  )

  expect_identical(out$n_surv, c(8L, 5L))
})

test_that("proportion_eps must be a finite scalar in (0, 0.5)", {
  dat <- data.frame(temp = c(30, 32), duration = c(60, 120), p = c(0, 1))
  bad_eps <- list(0, -0.01, 0.5, 1, NA_real_, Inf, c(0.01, 0.02), "0.01")

  for (eps in bad_eps) {
    expect_error(
      standardize_data(
        dat, temp = "temp", duration = "duration", proportion = "p",
        proportion_eps = eps, duration_unit = "minutes"
      ),
      "proportion_eps.*one finite numeric value"
    )
  }

  expect_warning(
    out <- standardize_data(
      dat, temp = "temp", duration = "duration", proportion = "p",
      proportion_eps = 0.02, duration_unit = "minutes"
    ),
    "clamped 2 of 2 finite proportion values"
  )
  expect_equal(out$survival, c(0.02, 0.98))
  expect_equal(attr(out, "tdt_meta")$proportion_eps, 0.02)
})
