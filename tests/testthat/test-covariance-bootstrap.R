test_that("bootstrap random effects use the covariance matrix and existing RNG stream", {
  A <- matrix(c(1.2, 0.55, 0.55, 0.75), 2L)
  L <- t(chol(A))
  set.seed(549)
  expected <- as.numeric(L %*% rnorm(2L, sd = 0.6))
  set.seed(549)
  expect_equal(tls_bootstrap_re_draw(2L, 0.6, L), expected)
  set.seed(550)
  expected_independent <- rnorm(2L, sd = 0.6)
  set.seed(550)
  expect_identical(tls_bootstrap_re_draw(2L, 0.6, NULL), expected_independent)
  set.seed(551)
  draws <- replicate(12000L, tls_bootstrap_re_draw(2L, 0.6, L))
  expect_lt(max(abs(cov(t(draws)) - 0.6^2 * A)), 0.02)
})

test_that("a failed covariance bootstrap refit retains its replicate", {
  d <- simulate_tls(family = "binomial", re_sd = 0.8, n_re_groups = 10, tref = 1, times = c(0.5, 1, 2, 4, 8), z = 3, re_group_name = "colony",
                    seed = 552)
  groups <- levels(factor(d$colony))
  A <- 0.5 ^ abs(outer(seq_along(groups), seq_along(groups), "-"))
  dimnames(A) <- list(groups, groups)
  fit <- fit_tls(
    tls_bf(survived | trials(total) ~ time(duration) + temp(temp),
           CTmax ~ 1 + (1 | gr(colony, cov = A))),
    data = d, family = "binomial", tref = 60, quiet = TRUE, data2 = list(A = A)
  )
  make_objective <- TMB::MakeADFun
  attempts <- 0L
  local_mocked_bindings(
    MakeADFun = function(...) {
      attempts <<- attempts + 1L
      if (attempts == 2L) stop("deliberate failed refit")
      make_objective(...)
    },
    .package = "TMB"
  )
  boot <- tls_bootstrap_replicates(fit, nboot = 5L, seed = 553L)
  expect_identical(attempts, 5L)
  expect_identical(boot$nboot, 5L)
  expect_equal(nrow(boot$replicates), 5L)
  expect_false(boot$converged[2L])
  expect_true(all(is.na(boot$replicates[2L, ])))
  expect_identical(boot$n_converged, sum(boot$converged))
  expect_gte(boot$n_converged, 1L)
})
