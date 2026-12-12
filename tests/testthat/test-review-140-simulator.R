test_that("the simulator defaults and output order match the minute-scale interface", {
  d <- simulate_tls(reps = 2, seed = 6)
  truth <- attr(d, "truth")
  expect_identical(truth$tref, 60)
  expect_identical(truth$z, 4)
  expect_identical(truth$times, c(30, 60, 120, 240, 480))
  expect_identical(names(d), c("temp", "duration", "p", "total", "survived"))
  expect_equal(d$temp[1:12], rep(c(30, 32), c(10, 2)))
  expect_equal(d$duration[1:12], c(rep(truth$times, each = 2), 30, 30))
  expect_equal(d$p[d$temp == 36 & d$duration == 60], rep(0.5, 2))

  d <- simulate_tls(n_re_groups = 2, re_group_name = "species", seed = 6)
  expect_identical(names(d), c("species", "temp", "duration", "p", "total", "survived"))
  expect_identical(levels(d$species), c("species1", "species2"))
  expect_true(all(attr(d, "truth")$b == 0))
  expect_true(all(attr(d, "truth")$b_logz == 0))

  d <- simulate_tls(group = c("B", "A"), family = "beta", phi = 30, seed = 6)
  expect_identical(names(d), c("group", "temp", "duration", "p", "prop"))
  expect_identical(unique(as.character(d$group)), c("B", "A"))
})

test_that("frequentist positional calls retain their seeded cell values", {
  # The final positional argument was the original scalar re_cor.
  d <- suppressMessages(simulate_tls(
    c(36, 38), c(1, 2), 1, 20, 0.02, 0.98, 5, 36, 3, NULL,
    "binomial", NULL, 1, 0.2, NULL, NULL, 3, "colony", 1, 181,
    "loglogistic", 0.4
  ))
  expect_identical(d$survived, c(8L, 3L, 1L, 0L, 13L, 2L, 1L, 0L, 14L, 9L, 3L, 0L))
  expect_equal(unname(attr(d, "truth")$b),
               c(-0.410695725705708, 0.131611193323187, 0.546447847677731))
  expect_equal(unname(attr(d, "truth")$b_logz),
               c(0.277758455698603, 0.150870649431679, 0.100272225766793))

  args <- list(re_sd = 0.7, re_sd_z = 0.1, n_re_groups = 3, seed = 12)
  expect_message(old <- do.call(simulate_tls, c(args, list(re_cor = 0.4))), "re_rho")
  current <- do.call(simulate_tls, c(args, list(re_rho = 0.4)))
  expect_identical(old$survived, current$survived)
  expect_identical(attr(old, "truth")$b, attr(current, "truth")$b)
  expect_identical(attr(old, "truth")$re_cor, 0.4)
  expect_error(do.call(simulate_tls, c(args, list(re_cor = 0.4, re_rho = 0.4))),
               "re_cor.*re_rho")
})

test_that("both exact boundary asymptotes can generate survival data", {
  d <- simulate_tls(low = 0, up = 1, temps = 36, times = c(1e-100, 60, 1e100),
                    reps = 1, seed = 1)
  expect_equal(d$p, c(1, 0.5, 0), tolerance = 1e-12)
  expect_identical(d$survived[c(1, 3)], c(20L, 0L))
  expect_error(simulate_tls(low = -0.01), "0 <= low < up <= 1")
  expect_error(simulate_tls(low = 0.6, up = 0.5), "0 <= low < up <= 1")
  expect_error(simulate_tls(up = 1.01), "0 <= low < up <= 1")
})

test_that("group covariance and independent deviations add on the linked scales", {
  levels <- c("species B", "species A")
  A <- matrix(c(1.3, 0.7, 0.7, 0.8), 2, dimnames = list(levels, levels))
  # A fixed seed also checks that matching covariance names reorders columns safely.
  args <- list(temps = 36, times = 60, reps = 1, re_sd = 0.8, re_sd_z = 0.2,
               re_rho = 0.6, re_sd_ind = 0.5, re_sd_z_ind = 0.3, re_rho_ind = -0.5)
  d <- do.call(simulate_tls, c(args, list(re_cor = A[, rev(levels)], seed = 81)))
  truth <- attr(d, "truth")
  expect_identical(levels(d$group), levels)
  expect_identical(truth$re_cor, A)
  expect_equal(truth$b, truth$b_cor + truth$b_ind)
  expect_equal(truth$b_logz, truth$b_logz_cor + truth$b_logz_ind)
  eta <- -truth$k * unname(truth$b) / (truth$z * exp(unname(truth$b_logz)))
  expect_equal(d$p, truth$low + (truth$up - truth$low) * plogis(-eta))
  expect_error(simulate_tls(re_cor = A, n_re_groups = 3), "does not match")
  expect_error(simulate_tls(re_cor = matrix(c(1, 0, 1, 1), 2)), "symmetric")
  expect_error(simulate_tls(re_cor = matrix(c(1, 2, 2, 1), 2)), "positive semidefinite")
  expect_error(simulate_tls(re_sd_ind = 0.5, n_re_groups = 2), "requires .*re_cor")

  lone_z <- simulate_tls(re_cor = A, re_sd_z = 0.3, seed = 81)
  zero_ct <- simulate_tls(re_cor = A, re_sd_z = 0.3, re_rho = 0.6, seed = 81)
  expect_identical(attr(lone_z, "truth")$b_logz, attr(zero_ct, "truth")$b_logz)

  # Small repeated draws check the joint distribution, including that the
  # independent term attenuates the between-group covariance correlation.
  withr::local_seed(481)
  draws <- replicate(1500, {
    t <- attr(do.call(simulate_tls, c(args, list(re_cor = A))), "truth")
    c(t$b, t$b_logz)
  })
  cross <- args$re_sd * args$re_sd_z * args$re_rho
  cross_ind <- args$re_sd_ind * args$re_sd_z_ind * args$re_rho_ind
  expected <- rbind(
    cbind(args$re_sd^2 * A + diag(args$re_sd_ind^2, 2),
          cross * A + diag(cross_ind, 2)),
    cbind(cross * A + diag(cross_ind, 2),
          args$re_sd_z^2 * A + diag(args$re_sd_z_ind^2, 2))
  )
  expect_lt(max(abs(stats::cov(t(draws)) - expected)), 0.13)
})
