args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 2L, grepl("^[[:xdigit:]]{40}$", args[[2L]]))
out <- normalizePath(args[[1L]], mustWork = TRUE)
driver <- "scripts/simulations/freqtls130-covariance.R"
source(driver)
manifest <- readRDS(file.path(out, "manifest.rds"))$identity
stopifnot(identical(manifest$source_id, args[[2L]]),
          identical(manifest$package_version, "1.3.0"),
          identical(manifest$driver_md5, unname(tools::md5sum(driver))))
checks <- lapply(c("identity", "nonidentity", "small"), function(scenario) {
  result <- summarize_scenario(read_checkpoints(out, scenario), scenario)
  cat("\n", scenario, "\n", sep = "")
  print(result)
  stopifnot(result$progress[["checkpointed"]] == result$progress[["scheduled"]])
  if (scenario != "small") stopifnot(identical(result$gate, "pass"))
  result
})
cat("COVARIANCE_RECOVERY_GATES_OK\n")
