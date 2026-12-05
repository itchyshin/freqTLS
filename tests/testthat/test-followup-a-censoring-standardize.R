test_that("standardization does not clamp exact Beta values below their detection limit", {
  raw <- data.frame(
    temp = c(30, 32, 34),
    duration = c(60, 120, 240),
    value = c(0, 0.2, 0.8),
    left = c(FALSE, FALSE, FALSE),
    limit = c(0.0005, 0.0005, 0.0005)
  )

  expect_error(
    standardize_data(
      raw, temp = "temp", duration = "duration", proportion = "value",
      left_censored = "left", censor_limit = "limit",
      duration_unit = "minutes", proportion_eps = 0.001
    ),
    "Exact proportions cannot be below their detection limit"
  )
})

test_that("standardization retains flagged placeholders when epsilon exceeds the limit", {
  raw <- data.frame(
    temp = c(30, 32, 34),
    duration = c(60, 120, 240),
    value = c(0, 0.0005, 0.8),
    left = c(TRUE, FALSE, FALSE),
    limit = c(0.0005, 0.0005, 0.0005)
  )

  standardized <- suppressWarnings(standardize_data(
    raw, temp = "temp", duration = "duration", proportion = "value",
    left_censored = "left", censor_limit = "limit",
    duration_unit = "minutes", proportion_eps = 0.001
  ))

  expect_identical(standardized$left_censored, raw$left)
  expect_equal(standardized$survival[1], 0)
  expect_equal(standardized$survival[2], 0.0005)
})

test_that("an exact Beta value equal to its declared limit is accepted", {
  raw <- data.frame(
    temp = c(30, 32), duration = c(60, 120),
    value = c(0.0005, 0.8), left = c(FALSE, FALSE),
    limit = c(0.0005, 0.0005)
  )
  standardized <- standardize_data(
    raw, temp = "temp", duration = "duration", proportion = "value",
    left_censored = "left", censor_limit = "limit",
    duration_unit = "minutes", proportion_eps = 0.0001
  )
  expect_equal(standardized$survival[1], 0.0005)
})
