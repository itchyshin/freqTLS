# After Task: few-group interval coverage runner and pilot

## Goal

Make the random-effects interval study use explicit minute units, retain
bootstrap refit counts, keep result files outside package data, and verify the
updated procedure with a small pilot.

## Implemented

The runner now generates its grid in hours, standardizes durations to minutes,
and fits `CTmax` at `tref = 60` minutes. Each result records the requested,
converged, and failed bootstrap refit counts, the runner checksum, candidate
base SHA, worktree state, and session information. A full run requires an
explicit persistent private output path outside the package tree through
`FREQTLS_INTERVAL_COVERAGE_OUT`. It writes an atomic checkpoint after each
replicate and resumes only when runner and package-source fingerprints and the
simulation design match.

The pilot completed in 9.38 minutes. All ten fits converged with positive-
definite Hessians, and all 49 bootstrap refits succeeded for each fit. The two
replicates per group count test the runner and runtime only. They do not support
coverage conclusions.

## Mathematical Contract

The simulation truth is `CTmax = 36` at one hour. Generating durations in hours
and converting both duration and `tref` by 60 preserves every
`log10(duration) - log10(tref)` contrast in the 4PL, so the fitted estimand
remains the one-hour `CTmax` while exercising the documented conversion path.

## Files Changed

`data-raw/re-interval-coverage-study.R`,
`docs/dev-log/simulation-artifacts/few-group-interval-coverage-plan.md`,
`.unlazy/GATES-followup.md`, and
`tests/testthat/test-followup-a-2pl.R`.

## Checks Run

`Rscript data-raw/re-interval-coverage-study.R pilot` completed in 9.38 minutes
and printed `fit_rate = 1` and `pd_hess_rate = 1` for every group count and
interval method. Every `interval_rate` was 1 in this plumbing pilot.

`Rscript -e 'x <- readRDS("/tmp/freqtls-re-interval-pilot-147e15e8b640f.rds"); stopifnot(identical(x$meta$duration_unit, "minutes"), identical(x$meta$reference_time_minutes, 60L), all(x$replicate_results$n_boot_requested == 49L), all(x$replicate_results$n_boot_converged == 49L)); cat("PILOT_SOURCE_AND_OUTPUT_OK\\n")'`
exited 0 and printed `PILOT_SOURCE_AND_OUTPUT_OK`.

`Rscript -e 'parse(file = "data-raw/re-interval-coverage-study.R")'` exited 0.

`env -u FREQTLS_INTERVAL_COVERAGE_OUT Rscript data-raw/re-interval-coverage-study.R full --approved`
failed with the expected message that a private persistent result path is
required. This prevents accidental writes to package data or an ephemeral
temporary directory.

The checkpoint smoke cycle used
`FREQTLS_INTERVAL_COVERAGE_OUT=/tmp/freqtls-re-checkpoint-YfvNYG/smoke.rds Rscript data-raw/re-interval-coverage-study.R smoke --stop-after-one`,
checked the five-row partial checkpoint, then ran
`FREQTLS_INTERVAL_COVERAGE_OUT=/tmp/freqtls-re-checkpoint-YfvNYG/smoke.rds Rscript data-raw/re-interval-coverage-study.R smoke --resume`.
The resumed result had ten rows for two replicates, matching runner and
package-source SHA-256 fingerprints, twenty successful bootstrap refits per
replicate, and no profile grid errors. It printed `CHECKPOINT_RESUME_SMOKE_OK`.

Two negative checks rejected an output path inside the package tree and a
checkpoint created by a different runner fingerprint. Both printed
`OUTPUT_PATH_AND_CHECKPOINT_MISMATCH_REJECTED` after matching the expected
errors.

`Rscript -e 'testthat::test_local(filter = "followup-a-2pl", stop_on_failure = TRUE)'`
passed 30 assertions with no failures, warnings, or skips after the synthetic
data were moved inside the bounds being tested.

The first `Rscript -e 'devtools::test()'` run passed 1,624 assertions but
reported two `NaNs produced` warnings in the bounded-asymptote test. That test
used data generated outside its declared bounds. After aligning its generating
asymptotes with the tested bounds, the full rerun of
`Rscript -e 'devtools::test()'` passed 1,624 assertions with zero failures,
warnings, or skips in 214.2 seconds.

`Rscript -e 'devtools::document()'` exited 0 and regenerated
`man/profile.profile_tls.Rd`. The subsequent `Rscript -e 'devtools::check()'`
built `freqTLS_0.2.0.tar.gz` and completed in 4 minutes 49.5 seconds with 0
errors, 0 warnings, and 0 notes on R 4.6.0, macOS arm64.

`Rscript -e 'pkgdown::check_pkgdown()' && Rscript tools/build-site.R && python3 tools/check-generated-site.py`
completed with `HTML_PAGES=104`, `IMAGES_CHECKED=107`, and
`PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`. The site checker inspected every
generated page and image. `pkgdown::check_pkgdown()` found no problems; Pandoc
printed its existing `--katex` and `--mathjax` deprecation notices.

`git diff --check` exited 0. The Nibi full study remains live as job 29159722.
At the latest check it had completed 184 of 220 replicates in the five-group
condition after 1:44 elapsed, with all observed fits converged and `pdHess = TRUE`. Slurm denied a
non-interrupting request to extend its 15-hour time limit to the partition's
24-hour maximum. The job was left running at its original limit.

## Tests Of The Tests

The 2PL bounds test asserts that the estimated asymptotes remain inside the
requested bands and that `low < up`. Generating the data outside those bands
created a nearly singular fit and two `NaNs produced` warnings. Generating data
with `low = 0.25` and `up = 0.75` inside the tested bands removed those warnings
without relaxing the assertions.

The pilot output check verifies the minute-unit metadata and all 49 successful
bootstrap refits. Its coverage estimates are not used because two replicates
per condition are too few for inference.

## Consistency Audit

The runner, study plan, and pilot output now agree that durations are stored in
minutes and the reference time is 60 minutes. The 4PL and direct `CTmax`/`z`
parameterization are unchanged. The full package check and rendered-site audit
remain required on the frozen candidate.

## GitHub Issue Maintenance

No issue or pull request was changed. Issue #67 remains in the package-fix
workstream, and draft PR #66 remains separate. No public communication was
made.

## What Did Not Go Smoothly

The current full-study job has no intermediate RDS checkpoint, and Slurm denied
the request to extend its time limit. Pilot and live timings suggest that the
five-count full study may exceed the job limit. The first smoke test used four
profile grid points, below the minimum of five. With five points, the profile
call ran. I exported the output-path variable to the validation process before
rerunning the checkpoint cycle; interruption and resume both passed.

## Team Learning

Long simulation runners should checkpoint replicate-level output outside
package data and include units, source checksums, optimizer status, and
bootstrap success counts before the first full run.

## Known Limitations

The full 220-replicate comparison is incomplete. The running job uses the
previous runner copy in its private scratch directory, so the corrected local
runner was verified by the pilot but has not been used for the full study.
Neither the pilot nor the current partial run supports a change to an interval
default.

## Next Actions

Keep Nibi job 29159722 running and monitor its progress. Audit its final output
if it completes. If it reaches its limit first, preserve its log and rerun the
full study on an eligible longer partition with the verified checkpointed
runner; the old job has no recoverable replicate checkpoint. Review the
resulting replicate data before closing G7.
