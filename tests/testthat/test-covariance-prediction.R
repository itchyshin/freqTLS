test_that("conditional prediction selects centered effects from each block", {
  set.seed(547)
  species <- paste0("s", seq_len(10))
  batch <- paste0("b", seq_len(5))
  A <- 0.45 ^ abs(outer(seq_along(species), seq_along(species), "-"))
  dimnames(A) <- list(species, species)
  L <- t(chol(A))
  b_ct <- drop(L %*% rnorm(length(species), sd = 0.8))
  b_logz <- drop(L %*% rnorm(length(species), sd = 0.20))
  b_batch <- rnorm(length(batch), sd = 0.5)
  d <- expand.grid(temp = c(30, 33, 36, 39, 42),
                   duration = c(30, 60, 240, 480),
                   species = species, batch = batch)
  i <- match(d$species, species)
  j <- match(d$batch, batch)
  ct <- 36 + b_ct[i] + b_batch[j]
  z <- 4 * exp(b_logz[i])
  p <- 0.025 + 0.95 * plogis(-5 * (log10(d$duration / 60) + (d$temp - ct) / z))
  d$total <- 60L
  d$survived <- rbinom(nrow(d), d$total, p)

  spec <- tls_bf(survived | trials(total) ~ time(duration) + temp(temp),
                 CTmax ~ 1 + (1 | batch) + (1 | gr(species, cov = A)),
                 log_z ~ 1 + (1 | gr(species, cov = A)))
  fit <- fit_tls(
    spec,
    data = d, family = "binomial", tref = 60, quiet = TRUE,
    data2 = list(A = A)
  )
  nd <- d[c(190, 401, 23, 700), c("temp", "duration", "species", "batch")]
  base <- predict(fit, nd, type = "parameters", re.form = "population")
  conditional <- predict(fit, nd, type = "parameters", re.form = "conditional")
  effects <- ranef(fit)
  deviation <- function(term, values) {
    selected <- effects[effects$term == term, ]
    selected$estimate[match(values, selected$group)]
  }
  ct_expected <- base$CTmax + deviation("CTmax:batch", nd$batch) +
    deviation("CTmax:species", nd$species)
  z_expected <- base$z * exp(deviation("log_z", nd$species))
  expect_equal(conditional$CTmax, ct_expected, tolerance = 1e-10)
  expect_equal(conditional$z, z_expected, tolerance = 1e-10)
  eta <- base$k * (log10(nd$duration / 60) + (nd$temp - ct_expected) / z_expected)
  expect_equal(predict(fit, nd, re.form = "conditional"),
               base$low + (base$up - base$low) * plogis(-eta),
               tolerance = 1e-10)
  nd$species <- "unseen"
  expect_error(predict(fit, nd, re.form = "conditional"), "unseen")
  expect_equal(predict(fit, nd, type = "parameters", re.form = "population"), base)
  expect_message(invisible(capture.output(print(fit))), "Random intercept on CTmax: .*gr")

  shuffled <- fit_tls(
    spec, data = d[rev(seq_len(nrow(d))), ], family = "binomial",
    tref = 60, quiet = TRUE,
    data2 = list(A = A[sample(species), sample(species)])
  )
  expect_equal(as.numeric(logLik(shuffled)), as.numeric(logLik(fit)), tolerance = 1e-8)
  nd$species <- d$species[c(190, 401, 23, 700)]
  expect_equal(predict(shuffled, nd, type = "parameters", re.form = "conditional"),
               conditional, tolerance = 1e-5)

})
