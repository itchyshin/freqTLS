# The shipped case-study datasets (twinned from bayesTLS). Raw form: each needs
# standardize_data() before fitting. These checks pin the column contract the
# case studies and standardize_data() examples rely on.

test_that("all four case-study datasets load with their key columns", {
  spec <- list(
    dsuzukii         = c("temp", "time", "sex", "dead"),
    zebrafish_o2     = c("oxygen", "temp", "duration_min", "n_total", "n_surv"),
    snowgum_psii     = c("Temp", "Time", "recovery", "plant", "fvfm_prop"),
    aphid_tdt        = c("species", "age", "branch", "temp", "duration_min",
                         "n_total", "n_surv")
  )
  for (nm in names(spec)) {
    obj <- get(nm, envir = asNamespace("freqTLS"))
    expect_s3_class(obj, "data.frame")
    expect_gt(nrow(obj), 0L)
    expect_true(all(spec[[nm]] %in% names(obj)),
                info = paste(nm, "missing:",
                             paste(setdiff(spec[[nm]], names(obj)), collapse = ", ")))
  }
})

test_that("the two new datasets carry the documented grouping levels", {
  expect_setequal(levels(factor(zebrafish_o2$oxygen)),
                  c("hypoxia", "normoxia", "hyperoxia"))
  expect_setequal(levels(factor(aphid_tdt$species)),
                  c("M_dirhodum", "R_padi", "S_avenae"))
  expect_true(all(c("heat", "cold") %in% levels(factor(aphid_tdt$branch))))
})

test_that("retired legacy datasets and caches are not installed", {
  datasets <- utils::data(package = "freqTLS")$results[, "Item"]
  expect_false(any(c("shrimp_lethal", "shrimp_sublethal", "zebrafish_lethal") %in% datasets))
  retired_files <- c("data_lethal_TDT_brown_shrimp.csv",
                     "data_sublethal_TDT_brown_shrimp.csv",
                     "data_lethal_TDT_zebrafish.csv",
                     "bayesTLS_benchmark_cache.rds",
                     "case_study_summary_cache.rds", "timing_results.rds",
                     "benchmark_vs_bayes.rds")
  for (file in retired_files) {
    expect_identical(system.file("extdata", file, package = "freqTLS"), "")
  }
  expect_true(nzchar(system.file("extdata", "data_lethal_TDT_zebrafish_oxygen.csv",
                                package = "freqTLS")))
})
