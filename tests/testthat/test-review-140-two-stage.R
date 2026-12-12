review_140_stage1 <- function() {
  data.frame(
    temp = c(30, 32, 34, 36, 38),
    log10_lt50 = c(2.94, 2.46, 2, 1.51, 0.95),
    stage1_ok = TRUE
  )
}

test_that("the stage-two summary always labels the reference duration", {
  stage1 <- review_140_stage1()
  stage2 <- ts_stage2(stage1, t_ref = 90)
  s <- stage2$summary
  expect_identical(s$t_ref, 90)
  expect_identical(names(s)[match("CTmax", names(s)) + 1L], "t_ref")
  expect_equal(s$CTmax, (log10(90) - s$intercept) / s$slope_T)
  expect_null(s[["CTmax_1hr"]])

  hour <- ts_stage2(stage1)$summary
  expect_identical(hour$t_ref, 60)
  expect_null(hour[["CTmax_1hr"]])
  expect_identical(hour$T_crit, s$T_crit)
  for (reference in c(60, 240)) {
    fitted <- ts_stage2(stage1, t_ref = reference)
    delta <- ts_ci(fitted, "delta")
    mvn <- ts_ci(fitted, "mvn", n_sim = 50)
    expect_identical(delta$t_ref, reference)
    expect_identical(mvn$summary_ci$t_ref, reference)
    expect_equal(delta$CTmax$point, fitted$summary$CTmax)
    expect_null(delta[["CTmax_1hr"]])
  }

  short <- ts_stage2(stage1[1:2, ], t_ref = 90)$summary
  expect_identical(short$t_ref, 90)
  expect_true(is.na(short$CTmax))
})

test_that("seeded stage-two MVN draws are reproducible and restore the caller's stream", {
  withr::local_seed(999)
  stage2 <- ts_stage2(review_140_stage1(), t_ref = 90)
  rng <- .Random.seed
  first <- ts_ci(stage2, "mvn", seed = 81)
  expect_identical(.Random.seed, rng)
  expected <- c(3.7962919729312, 4.35568400855872, 33.9540053905641,
                34.1925629910563, 24.2058985120682, 25.0403913684626)
  expect_equal(unname(unlist(first$summary_ci[names(first$summary_ci) != "t_ref"])), expected)

  rm(".Random.seed", envir = .GlobalEnv)
  second <- ts_ci(stage2, "mvn", seed = 81)
  expect_false(exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE))
  expect_identical(second, first)

  set.seed(999)
  caller <- ts_ci(stage2, "mvn", seed = NULL)
  expect_false(identical(.Random.seed, rng))
  set.seed(999)
  expect_identical(ts_ci(stage2, "mvn", seed = NULL), caller)
})
