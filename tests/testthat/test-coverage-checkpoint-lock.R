coverage_acquire_run_lock <- freqTLS:::coverage_acquire_run_lock
coverage_canonical_output_path <- freqTLS:::coverage_canonical_output_path
coverage_write_checkpoint <- freqTLS:::coverage_write_checkpoint
coverage_checkpoint_metadata_matches <-
  freqTLS:::coverage_checkpoint_metadata_matches
coverage_failure_counts <- freqTLS:::coverage_failure_counts
coverage_interval_available <- freqTLS:::coverage_interval_available
coverage_bootstrap_counts_valid <- freqTLS:::coverage_bootstrap_counts_valid

test_that("coverage output locks have one explicit owner", {
  out <- file.path(tempdir(), paste0("coverage-lock-", Sys.getpid(), ".rds"))
  lock <- paste0(out, ".lock")
  on.exit(unlink(lock, recursive = TRUE), add = TRUE)
  unlink(lock, recursive = TRUE)
  release <- coverage_acquire_run_lock(out)
  expect_true(dir.exists(lock))
  expect_match(paste(readLines(file.path(lock, "owner")), collapse = " "),
               paste0("pid=", Sys.getpid()))
  expect_error(coverage_acquire_run_lock(out), "lock already exists")
  release()
  expect_false(dir.exists(lock))
  release_again <- coverage_acquire_run_lock(out)
  release_again()
})

test_that("coverage checkpoints replace through a unique temporary file", {
  skip_on_os("windows")
  out <- file.path(tempdir(), paste0("coverage-checkpoint-", Sys.getpid(), ".rds"))
  on.exit(unlink(out), add = TRUE)
  coverage_write_checkpoint(list(value = 1L), out)
  coverage_write_checkpoint(list(value = 2L), out)
  expect_identical(readRDS(out), list(value = 2L))
  expect_length(list.files(dirname(out),
                           pattern = paste0("^", basename(out), "[.]tmp-")), 0L)
})

test_that("coverage output aliases resolve to one canonical path", {
  root <- tempfile("coverage-path-")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  nested <- file.path(root, "nested")
  dir.create(nested)
  direct <- file.path(nested, "output.rds")
  aliased <- file.path(root, "nested", "..", "nested", "output.rds")
  expect_identical(coverage_canonical_output_path(direct),
                   coverage_canonical_output_path(aliased))

  skip_on_os("windows")
  target <- file.path(nested, "target.rds")
  link <- file.path(nested, "output-link.rds")
  saveRDS(list(value = 1L), target)
  expect_true(file.symlink(target, link))
  expect_identical(coverage_canonical_output_path(link),
                   coverage_canonical_output_path(target))
})

test_that("coverage output rejects dangling symbolic links", {
  skip_on_os("windows")
  root <- tempfile("coverage-dangling-link-")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  target <- file.path(root, "future-output.rds")
  link <- file.path(root, "output-link.rds")
  expect_true(file.symlink(basename(target), link))
  expect_error(coverage_canonical_output_path(link), "dangling symbolic link")
})

test_that("coverage resume checks source and runtime fingerprints", {
  expected <- list(
    runner_sha256 = "runner", coverage_helper_sha256 = "helper",
    candidate_base_sha = "candidate", r_version = "4.6.0",
    r_platform = "aarch64-apple-darwin23", rng_kind = "Mersenne-Twister/Inversion/Rejection"
  )
  expect_true(coverage_checkpoint_metadata_matches(expected, expected))
  changed_helper <- expected
  changed_helper$coverage_helper_sha256 <- "changed-helper"
  expect_false(coverage_checkpoint_metadata_matches(expected, changed_helper))
  missing_helper <- expected[names(expected) != "coverage_helper_sha256"]
  expect_false(coverage_checkpoint_metadata_matches(missing_helper, expected))
  changed_rng <- expected
  changed_rng$rng_kind <- "different-rng"
  expect_false(coverage_checkpoint_metadata_matches(expected, changed_rng))
  expect_false(coverage_checkpoint_metadata_matches(NULL, expected))
})
