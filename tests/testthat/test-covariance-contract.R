test_that("matrix-backed intercept syntax is bounded and preserves grouping", {
  d <- data.frame(species = rep(letters[1:3], each = 2),
                  site = rep(1:2, 3), other = rep(1:3, 2))
  get_re <- function(expr, param = "CTmax", multiple = TRUE) {
    tls_extract_re(expr, d, param, quiet = TRUE, allow_multiple = multiple)$re
  }
  re <- get_re(quote(1 + (1 | gr(species, cov = A)) + (1 | site)))
  expect_equal(re[[1]]$covariance_name, "A")
  expect_equal(re[[1]]$group_var, "species")
  expect_equal(re[[1]]$group_levels, letters[1:3])
  expect_null(re[[2]]$covariance_name)
  expect_equal(get_re(quote(1 + (1 | gr(species, cov = A))), "log_z")$covariance_name, "A")
  expect_error(get_re(quote(1 + (1 | gr(species, cov = A))), "low"), "only")
  expect_error(get_re(quote(1 + (1 | gr(species, A)))), "gr\\(group")
  expect_error(get_re(quote(1 + (1 | gr(species, cov = get("A"))))), "bare")
  expect_error(get_re(quote(1 + (temp | gr(species, cov = A)))), "random intercept")
  expect_error(get_re(quote(1 + (1 | gr(species, cov = A)) +
                                (1 | gr(site, cov = B)))), "At most one")
  d$species[1] <- NA
  expect_error(get_re(quote(1 + (1 | gr(species, cov = A)))), "missing")
})

test_that("compatibility units default only when omitted", {
  d <- data.frame(temp = c(30, 31), duration = c(1, 2), y = c(2, 1), n = 2)
  args <- list(data = d, temp = "temp", duration = "duration", n_surv = "y", n_total = "n")
  expect_error(do.call(standardize_data, args), "duration_unit")
  h <- do.call(standardize_data, c(args, list(compat = "bayesTLS_1.3.0")))
  expect_equal(h$duration, c(60, 120))
  m <- do.call(standardize_data, c(args, list(compat = "bayesTLS_1.3.0", duration_unit = "minutes")))
  expect_equal(m$duration, c(1, 2))
  expect_error(do.call(standardize_data, c(args, list(compat = "bayesTLS_1.3.0", duration_unit = NULL))), "duration_unit")
})

test_that("fit_4pl compatibility formulas and data2 preserve explicit choices", {
  d <- data.frame(temp = c(30, 31), duration = c(1, 2), y = c(2, 1), n = 2)
  d <- standardize_data(d, "temp", "duration", n_surv = "y", n_total = "n", duration_unit = "minutes")
  captured <- NULL
  local_mocked_bindings(fit_tls = function(x, ..., tref, data2) {
    captured <<- list(formula = x, tref = tref, data2 = data2)
    stop("captured", call. = FALSE)
  })
  matrices <- list(A = diag(2))
  expect_error(fit_4pl(d, compat = "bayesTLS_1.3.0", data2 = matrices), "captured")
  expect_equal(captured$tref, 60)
  expect_identical(captured$data2, matrices)
  expect_equal(lapply(captured$formula$sub_formulas[c("low", "up", "log_k")], function(x) deparse(x[[3]])), rep(list("temp_c"), 3) |> setNames(c("low", "up", "log_k")))
  expect_error(fit_4pl(d, compat = "bayesTLS_1.3.0", low = ~1, fixed_up = 1, k = ~1, t_ref = 15), "captured")
  expect_equal(captured$tref, 15)
  expect_equal(vapply(captured$formula$sub_formulas[c("low", "up", "log_k")], function(x) deparse(x[[3]]), character(1)), c(low = "1", up = "1", log_k = "1"))
  expect_error(fit_4pl(d), "captured")
  expect_equal(vapply(captured$formula$sub_formulas[c("low", "up", "log_k")], function(x) deparse(x[[3]]), character(1)), c(low = "1", up = "1", log_k = "1"))
})

test_that("named covariance aligns both axes and preserves the supplied scale", {
  labels <- c("s1", "s2", "s3")
  A <- matrix(c(4, 1, 0.2, 1, 2, 0.1, 0.2, 0.1, 1), 3L,
              dimnames = list(labels, labels))
  term <- list(covariance_name = "A", group_var = "species",
               group_levels = c("s2", "s1"))
  resolved <- tls_resolve_re_covariance(
    term, list(A = A[c(3, 1, 2), c(2, 3, 1)])
  )
  expected <- A[term$group_levels, term$group_levels]
  expect_equal(unname(tcrossprod(resolved$covariance_chol)), unname(expected))
  identity <- diag(3)
  dimnames(identity) <- list(labels, labels)
  expect_null(tls_resolve_re_covariance(term, list(A = identity))$covariance_chol)
  expect_error(tls_resolve_re_covariance(term, list(A = A[-2L, -2L])),
               "observed levels.*s2")
})

test_that("invalid covariance matrices fail with matrix and grouping names", {
  levels <- c("s1", "s2")
  term <- list(covariance_name = "A", group_var = "species", group_levels = levels)
  resolve <- function(A) tls_resolve_re_covariance(term, list(A = A))
  label <- function(A) {
    dimnames(A) <- list(levels, levels)
    A
  }
  expect_error(tls_resolve_re_covariance(term, list(B = label(diag(2)))),
               "data2.*A.*species")
  expect_error(resolve(diag(2)), "A.*species")
  expect_error(resolve(label(matrix(c(1, 0, 0, Inf), 2L))), "finite entries")
  expect_error(resolve(label(matrix(c(1, .5, .8, 1), 2L))), "symmetric")
  expect_error(resolve(label(matrix(c(1, 2, 2, 1), 2L))), "positive definite")
  expect_error(resolve(label(diag(c(1, 1e-12)))), "ill-conditioned")
  duplicate <- label(diag(2))
  colnames(duplicate) <- c("s1", "s1")
  expect_error(resolve(duplicate), "unique")
  invalid_extra <- diag(c(1, 1, 0))
  names_all <- c(levels, "extra")
  dimnames(invalid_extra) <- list(names_all, names_all)
  expect_error(resolve(invalid_extra), "positive definite")
})

test_that("the shape preset reproduces explicitly matched formula fits", {
  raw <- simulate_tls(family = "binomial", CTmax = 36, z = 4, seed = 13093)
  raw$duration <- raw$duration / 60
  d <- standardize_data(raw, temp = "temp", duration = "duration",
                        n_total = "total", n_surv = "survived",
                        compat = "bayesTLS_1.3.0")
  preset <- fit_4pl(d, family = "binomial", compat = "bayesTLS_1.3.0",
                   quiet = TRUE)
  explicit <- fit_4pl(d, family = "binomial", t_ref = 60,
                     low = ~temp_c, up = ~temp_c, k = ~temp_c, quiet = TRUE)
  expect_equal(coef(preset), coef(explicit), tolerance = 1e-10)
  expect_equal(logLik(preset), logLik(explicit), tolerance = 1e-10)
})
