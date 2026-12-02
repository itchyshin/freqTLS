# After-task report: inference repairs and candidate recheck

## Goal

Repair the profile refit, group diagnostics, irregular-profile reporting, and
absolute-threshold metadata findings from independent review. Recheck the
current 0.2.0 package snapshot and rendered site while keeping the full Daniel
revision goal active.

## Implemented

Contrast-profile refits now retain the fitted response, shape design matrices,
bounds, parameter map, starts, and diagnostics. Unsupported random-effect
contrast profiles fail with guidance before creating an incompatible TMB
objective. The 0.5-survival adequacy diagnostic now checks each fitted group.
Profile objects distinguish a non-zero deviance at the fitted center,
optimizer mismatches, failed refits, and non-monotone profiles from a successful
profile. Invalid-center results do not trigger bootstrap fallback, and the
Confidence Eye preserves the inspection status instead of calling the result
an open interval. Absolute-threshold extraction labels `z` as the relative-
midpoint thermal-sensitivity coordinate. Formula error guidance was clarified.
A final test-first pass also added a group-specific warning when every response
in one fitted group is left-censored while other groups have exact data.

## Mathematical contract

The 4PL mean curve and direct `CTmax`/`z` coordinates were not changed. The
profile algorithm remains a likelihood-ratio refit over the existing parameter
coordinates. This phase makes profile validity explicit: the fitted point must
have approximately zero profile deviance before endpoints can be reported.
Group threshold diagnostics use within-group fitted survival. No likelihood,
asymptote, or response-family parameterization changed.

## Files changed

Implementation: `R/confint.R`, `R/diagnostics.R`, `R/extract_tdt.R`,
`R/formula.R`, `R/plotting.R`, and `R/profile.R`.

Tests: `tests/testthat/test-extract-tdt.R`, `test-group.R`, `test-profile.R`,
and new `test-grouped-diagnostics.R`.

Documentation and records: `NEWS.md`, `ROADMAP.md`,
`docs/design/04-profile-likelihood.md`,
`docs/dev-log/known-limitations.md`, regenerated help files, `.unlazy/GATES.md`,
and `.unlazy/GATES-followup.md`.

## Checks run

- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(reporter="summary", stop_on_failure=TRUE)'` exited 0 with `══ DONE ══`. One expected warning comes from the deliberate invalid-center fixture.
- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::check()'` exited 0 with `Status: OK`, zero errors, warnings, or notes.
- The final current-snapshot rerun, `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(reporter="summary", stop_on_failure=TRUE); chk <- devtools::check(document=FALSE); stopifnot(chk$error == 0L, chk$warning == 0L, chk$note == 0L); cat("CURRENT_DIRTY_SNAPSHOT_CHECK_OK\\n")'`, exited 0. The full test suite reached `══ DONE ══`; its sole warning is the deliberate invalid-profile-center regression. `R CMD check --as-cran --no-manual` ended `Status: OK`, with zero errors, warnings, or notes, and the wrapper printed `CURRENT_DIRTY_SNAPSHOT_CHECK_OK`. Log: `/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/current-full-test-check.log`.
- `devtools::document()` exited 0. All 58 help topics passed `tools::checkRd()`.
- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'pkgdown::check_pkgdown()'` exited 0 with `No problems found.`
- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript tools/smoke_installed_s3_load_order.R '/Users/z3437171/Dropbox/Github Local/bayesTLS'` exited 0 after installing the package into a temporary library. Both package load orders printed success markers and the script ended with `INSTALLED_S3_LOAD_ORDER_SMOKE_OK`.
- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript tools/build-site.R .` and `python3 tools/check-generated-site.py` exited 0; the generated site has 104 HTML pages, 107 images, and `PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`.
- The final local site build and visual capture were rerun after correcting the `check_tls()` example to use `tref = 60` in both simulation and fit. `pkgdown::check_pkgdown()` reported `No problems found`; `tools/build-site.R` and `tools/check-generated-site.py` exited 0 with 104 HTML pages, 107 images, and `PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`. The capture ran with a temporary isolated Playwright install at `/tmp/freqtls-playwright-audit`: `PYTHONPATH=/tmp/freqtls-playwright-audit python3 /Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/capture-site-pages.py` reported `SITE_VISUAL_CAPTURE_OK pages=104 failures=0`.
- Independent manifest verification found 104 rows and zero screenshot hash mismatches. I inspected the refreshed `reference/check_tls.html` screenshot: the example now prints `character(0)`, with matched reference times, and the new `all_left_censored_group` recovery guidance is visible. Earlier contact sheets and changed Confidence Eye, profile, extraction, and 404 pages were also visually inspected.
- The current rendered-site stale-term scan returned no matches:
  `rg -n -i -e 'one random intercept' -e 'custom.{0,40}bounds.{0,30}not supported' -e 'bounds.{0,30}not supported' -e 'planned.{0,40}(trace|heat injury|repair)' -e 'in the data.{0,40}duration unit' -e 'Edgeworth' -e 'prefer.{0,40}bootstrap.{0,40}groups' -e 'bootstrap.{0,40}better.{0,40}groups' pkgdown-site --glob '*.html' --glob '*.md' --glob '*.xml'`.
- Status inventory:
  `rg -n -i 'random intercept|group.*threshold|profile|0\.2\.0|beta' README.Rmd ROADMAP.md NEWS.md docs/dev-log/known-limitations.md docs/design/46-capability-matrix.md docs/design/04-profile-likelihood.md _pkgdown.yml`.
  The 0.2.0 capability and profile descriptions are present across these sources. No navigation change was required.
- Interval-language scan:
  `rg -n -i 'posterior|credible' R vignettes README.Rmd docs --glob '!docs/dev-log/after-task/**' --glob '!docs/dev-log/after-phase/**'`.
  Matches are explicit Bayesian comparisons, internal explanations, or
  prohibitions; freqTLS profile and bootstrap intervals remain labelled as
  confidence intervals. The repository-wide pattern is broader than the
  protocol's two-document example because the code and other design notes also
  explain the distinction.
- `git diff --check` passed. Current branch HEAD is `e315c76ddee8be9190e30123efdc4bb9bcde366e`; the worktree remains dirty, so these results do not close frozen-candidate gates G4/G5/G6.

## Tests of the tests

The grouped diagnostic regression failed before the fix when a single group
crossed the threshold but the pooled data did not. The profile regression
failed before the fix because an invalid-center profile invoked bootstrap and
the Confidence Eye categorized the result as an open interval. These assertions
passed after the changes. Existing grouped contrast tests exercise retained
response and shape designs; the previous incompatible path had segfaulted. The
new all-censored-group regression failed first because no group-specific code
was returned, then passed after the diagnostic was added.

## Consistency audit

`NEWS.md`, `ROADMAP.md`, `docs/dev-log/known-limitations.md`,
`docs/design/04-profile-likelihood.md`, help pages, and the generated site agree
on profile status and fallback behavior. `README.Rmd`, the capability matrix,
and `_pkgdown.yml` remain consistent with the 0.2.0 surface. The check log was
not edited because it overlaps open draft PR #66. That PR remains separate.

## GitHub issue maintenance

Read-only checks confirmed issue #67 is still open. No comment, assignment,
mention, or state change was made because external communication has not been
authorized. The regression evidence remains local and does not constitute a
public issue resolution.

## What did not go smoothly

The first invalid-center fix still allowed the generic non-closing fallback to
request bootstrap and mislabeled the Confidence Eye. A new regression exposed
both paths before the follow-up fix. The default Python environment lacked
`playwright`; I installed it in a temporary isolated directory, reran all page
captures, verified their hashes, and inspected the changed help page without
adding a project dependency.

## Team learning

An invalid profile center is a different condition from an open endpoint.
Fallback and visualization code must preserve that distinction end to end,
including when the optimizer or Hessian would otherwise request another
interval method. Keep the rendered-page inventory tied to screenshot hashes so
visual evidence can be checked independently from the HTML validator.

## Known limitations

This is a dirty-snapshot phase report, not release sign-off. Candidate freezing,
exact-candidate checks, the interval-coverage campaign, and remaining paper-
model compatibility work are incomplete. At 2026-12-02 04:36 UTC, DRAC job
`846332` was RUNNING at 14:06:04 elapsed; dependent jobs `846345`-`846348`
remained PENDING. Its latest output reached group 8, replicate 117/220,
corresponding to 557/1,100 datasets across the three current strata; the latest
fits reported `fitted=TRUE` and `pdHess=TRUE`. These are progress counts, not
interval-coverage results. No manuscript, supplement, response-letter, or
reviewer-comment file was opened; all remain offline. The final dirty-snapshot
test suite and source check passed after the grouped-censoring diagnostic and
corrected help example. No public release or external handoff occurred.

## Next actions

1. Finish the remaining package work while preserving file ownership and PR #66 separation.
2. Let the existing DRAC campaign finish; verify its result rows against the pinned source and obtain the required inference review.
3. Freeze one exact candidate and rerun package, installed-package, pkgdown, and complete visual checks on that SHA.
4. Only after package work is complete, conduct the source-pinned private paper review. Keep the review files and notes offline unless separately authorized.

## Subsequent verification update, 2026-12-02

The mortality case-study, case-summary, and bayesTLS comparison vignette had
said that an exact-model bootstrap was unstable or had too few converged
refits, but this repository contained no run record supporting that explanation.
The current examples now say only that they report an ML point estimate and do
not calculate a frequentist interval in the vignette. The Bayesian comparison
is labelled as Bayesian under its separately regularized model.

After these documentation edits, the full test suite and source-package check
were rerun on the dirty snapshot at HEAD
`e315c76ddee8be9190e30123efdc4bb9bcde366e`. The command
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(reporter="summary", stop_on_failure=TRUE); chk <- devtools::check(document=FALSE); stopifnot(chk$error == 0L, chk$warning == 0L, chk$note == 0L); cat("CURRENT_DIRTY_SNAPSHOT_CHECK_OK\n")'` exited 0. Testthat reached `══ DONE ══`; its invalid-center fixture emits one deliberate warning. `R CMD check --as-cran --no-manual` ended `Status: OK` with zero errors, warnings, and notes. The full log is `/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/current-full-test-check-after-mortality-docs.log`.

The deployment-safe full-site command, `python3 tools/check-generated-site.py`,
`pkgdown::check_pkgdown()`, and full-page capture passed. The generated site contains 104 HTML pages and
107 images; all 104 screenshots completed without failures and passed SHA-256
manifest verification. The changed Drosophila mortality page was visually
inspected. A raw `pkgdown::build_site()` attempt bypassed the repository's site
sanitizer and failed the generated-site policy check; rerunning through
`tools/build-site.R` removed internal files and passed. Nothing was uploaded.

The installed-package load-order smoke passed in both package orders. At the latest live DRAC poll, job `846332` was RUNNING at 15:05:45 elapsed with
140/220 datasets complete in the eight-group stratum, or 580/1,100 across the
first three strata. Jobs `846345`-`846348` were pending. This is progress only,
not coverage evidence. The worktree remains dirty; candidate G4/G5, full G7
result review, private manuscript review, and release packet remain open.

## Documentation rendering correction and final dirty-snapshot check, 2026-12-02 06:20 UTC

The last visual pass exposed raw LaTeX delimiters on the `predict()` reference page. In `R/predict.R`, I replaced the `\deqn{}` text with equivalent R notation so the midpoint and survival equations remain readable in both help and pkgdown output. The sanitized site rebuild and `tools/check-generated-site.py` passed with 104 HTML pages, 107 images, and `PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`. I captured and inspected the updated reference page offline; its equations display as inline code. The local 104-page screenshot manifest has zero hash mismatches after updating that page's hash.

On local Apple Silicon macOS, branch `codex/freqtls-020-correctness`, HEAD `e315c76ddee8be9190e30123efdc4bb9bcde366e`, the exact command `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(reporter="summary", stop_on_failure=TRUE); chk <- devtools::check(document=FALSE); stopifnot(chk$error == 0L, chk$warning == 0L, chk$note == 0L); cat("CURRENT_DIRTY_SNAPSHOT_CHECK_OK\\n")'` exited 0. Testthat reached `══ DONE ══`; the invalid-profile-center regression emitted its expected warning. The source package check completed `R CMD check --as-cran --no-manual` with `Status: OK`, zero errors, warnings, and notes. `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'pkgdown::check_pkgdown()'` exited 0 and printed `No problems found.` The full logs are in `/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/`.

This remains dirty-snapshot evidence. The exact candidate has not been frozen, the full interval-coverage study is still running, and the remaining follow-up package work is incomplete. G4/G5 and G7 remain open. Daniel's manuscript and supplement files remain unopened and offline; no external communication, upload, or release action occurred.

At 2026-12-02 06:25 UTC, a live DRAC check showed job `846332` RUNNING at 15:54:28 elapsed. Its output reached group 8 replicate 159/220, or 599/1,100 cumulative datasets; dependent jobs `846345`-`846348` were still PENDING. Recent fits reported convergence and positive-definite Hessians. These counts do not establish interval coverage, so G7 remains open.

The next documentation sweep corrected the getting-started random-effect summary to list `CTmax`, `log_z`, `low`, and `log_k` and to state that `up` accepts fixed but not random effects. The Snow-gum paragraph now follows the component ledger's distinction between recorded CC BY-NC package distribution and unlicensed commercial redistribution or adaptation. After those edits, `devtools::document()` and `pkgdown::check_pkgdown()` passed; the safe site build passed its 104-page/107-image policy check. The full offline capture of all 104 pages completed without failures, and the SHA manifest had zero mismatches. I visually inspected the updated getting-started article and `predict()` help page. No upload occurred.

## Independent review correction and site recheck, 2026-12-02 08:24 UTC

Pat found no blocking workflow confusion. Pat recommended changing a profile-vignette sentence that compared likelihood non-identification with a prior “filling the gap.” The revised sentence now states that freqTLS reports likelihood non-identification and Bayesian estimates and intervals are conditional on the specified prior and model.

Fisher and Rose found that profile-warning item 10 was described too narrowly: the implementation does not directly detect a boundary MLE. It detects a negative profile deviance away from the reported estimate, warns that a refit found a better likelihood, sets `conf.status = "optimizer_mismatch"`, and says the optimum may be a boundary/non-interior solution or an optimizer mismatch. I corrected the code comment and design warning inventory and added assertions for the warning, calibration notice, and status. Fisher confirmed the corrected contract. This does not settle the separate profile-t calibration question; G7 remains open and the interval method/default was not changed.

The full test suite and `R CMD check --as-cran --no-manual` were rerun after the vignette wording edit and before the later comment/design/test-only profile-warning correction. The exact command `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(reporter="summary", stop_on_failure=TRUE); chk <- devtools::check(document=FALSE); stopifnot(chk$error == 0L, chk$warning == 0L, chk$note == 0L); cat("CURRENT_DIRTY_SNAPSHOT_CHECK_OK\n")'` exited 0; testthat reached `══ DONE ══`; R CMD check reported `Status: OK` with zero errors, warnings, and notes. The focused profile regression command `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'testthat::test_local(filter="profile", reporter="summary", stop_on_failure=TRUE); cat("PROFILE_WARNING_CONTRACT_OK\n")' && git diff --check` also exited 0 after the contract correction; only the two expected invalid-center fixture warnings appeared. Logs are recorded in `.unlazy/GATES-followup.md` and the private evidence directory.

After the profile warning and doc edits, `pkgdown::check_pkgdown()` and the deployment-safe site build passed. `python3 tools/check-generated-site.py` reported 104 HTML pages, 107 images, and `PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`. Offline full-page capture reported `SITE_VISUAL_CAPTURE_OK pages=104 failures=0`; an independent manifest verifier found 104 screenshots with no missing files, hash mismatches, or failed rows. I visually inspected the refreshed profile-likelihood article; its revised wording and historical coverage table fit the page. A targeted rendered-site claim search found no former Bayesian phrasing or inaccurate boundary-MLE claim.

The local prose audit `python3 /Users/z3437171/shinichi-brain/tools/slop_check.py /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS/docs/dev-log/after-task/2026-12-02-inference-repairs.md` exited 0 with `FINDINGS: 0` (one low-frequency faux-reveal phrase was below the report threshold); `git diff --check` also passed.

At 08:24 UTC the existing private DRAC job `846332` remained RUNNING at 17:53:23 elapsed, with 646/1,100 fits complete through group 8 replicate 206/220. The latest fits converged with positive-definite Hessians; dependent jobs `846345`-`846348` remained pending. This is progress only, not coverage evidence. The run is pinned to its launch source and does not validate the later profile/confint edits. The worktree remains dirty and G4/G5/G6/G7 remain open; candidate freeze, full coverage review, private paper review, and release handoff remain outstanding.

The complete test suite was then rerun after the warning-contract edits with `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(reporter="summary", stop_on_failure=TRUE); cat("CURRENT_DIRTY_FULL_SUITE_OK\n")'`. It exited 0, reached `══ DONE ══`, and printed `CURRENT_DIRTY_FULL_SUITE_OK`; the only warnings were the two expected invalid-center fixtures. The source package check still needs to be rerun on the final exact candidate after all remaining package changes.

After the profile-warning code, design note, and regression assertions were updated, the complete source-package check was run with `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'chk <- devtools::check(document=FALSE); stopifnot(chk$error == 0L, chk$warning == 0L, chk$note == 0L); cat("CURRENT_DIRTY_SOURCE_CHECK_OK\n")'`. It exited 0; `R CMD check --as-cran --no-manual` reported `Status: OK` with zero errors, warnings, and notes, and testthat passed inside the check. This is still a dirty-snapshot check; the exact frozen candidate must pass the release gate separately.

A later read-only DRAC checkpoint audit at 08:42 UTC found required runtime provenance in the active coverage checkpoint: the clean launch candidate SHA, source fingerprint, loaded package path, DLL hash, TMB version, and runtime identity were recorded. The partial checkpoint had 3,270 interval rows for 654 datasets, zero invalid profile centers, zero method fallbacks, and one unavailable Wald interval. It remains evidence for the pinned launch candidate; later profile endpoint-bracketing edits still require comparison before any calibration claim. The full result and Fisher review remain pending.

To check whether the post-launch endpoint-bracketing edit changed a representative random-effects profile, I ran the same deterministic eight-group replicate (seed 718001) under clean launch SHA `30514849e29b005cbff0aa0ace93d384ce62daee` and current dirty SHA `e315c76ddee8be9190e30123efdc4bb9bcde366e`. The CTmax estimate matched exactly; profile limits differed by at most `1.59e-12`; both fits converged with `pdHess=TRUE` and returned `conf.status="ok"`, method `profile`. The reproducible script and comparison are in the private evidence directory. This one-case check supports numerical parity for that dataset only and does not replace the full coverage study.

At 08:52 UTC the DRAC checkpoint had advanced to 657/1,100 datasets and 3,285 interval rows. Reconciliation found zero failed fits, zero Hessian failures, one unavailable interval, zero fallback methods, and zero failed bootstrap refits. The 14- and 30-group strata had not started. Coverage results are unavailable until the full run finishes and passes review.

## Coverage provenance correction and site review, 2026-12-02 09:02 UTC

Fisher's review clarified what can transfer from the active study's clean launch source. The fit diagnostics and four non-profile results per dataset (CTmax Wald/bootstrap and sigma_CTmax Wald/bootstrap) may be used as launch-provenance, method-specific supporting evidence because those code paths are unchanged. They do not satisfy exact-candidate G7. The launch source had no `invalid_center` status, and the runner hard-codes `fallback=FALSE`; zero counts in either category therefore do not test the dirty profile changes. The one-seed parity check supports only one regular CTmax profile case. I corrected the gate ledger to remove the broader inference. G7 remains open pending validation of all requested datasets and five result rows each, provenance checks, and Fisher's final review.

At 09:02 UTC, DRAC job `846332` remained RUNNING at 18:30:50, with all 220 fits in the 8-group stratum complete. Together with the 3- and 5-group strata, this is 660/1,100 fits; all observed fits report convergence and a positive-definite Hessian. The dependent continuation jobs remain pending, and these progress counts are not coverage results.

The latest generated-site top-fold review covered all 104 pages across five offline contact sheets. No broken headers, clipping, overlap, or malformed layout was found; the 404 capture is the expected not-found template. The updated full-page profile-likelihood article was separately inspected. Its screenshot manifest still verifies 104 rows with no missing images, hash mismatches, or failed captures. This applies to the dirty snapshot, not a frozen candidate.

No manuscript, supplement, response-letter, or reviewer-comment file was opened. No site was uploaded, and no external communication, push, tag, or release occurred. Frozen-candidate checks, full coverage verification, remaining package work, the private paper review, and release handoff remain incomplete.

Rose's subsequent read-only re-review confirmed that the corrected profile-warning contract matches across implementation, tests, the design inventory, the after-task report, and rendered documentation. She found no remaining direct-boundary-detection claim in that scope. This is a dirty-snapshot consistency review, not frozen-candidate sign-off.

The site review was extended below the fold: I sampled the top, middle, and bottom of all 104 full-page screenshots and reviewed all 312 panels across 13 offline contact sheets. No clipping, overlap, broken figure, or malformed layout was visible; the 404 page capture is the expected not-found template. The screenshot manifest still has 104 verified rows with zero missing files, hash mismatches, or failures. This is visual-layout coverage of the current dirty snapshot, not a full scientific copyedit or frozen-candidate sign-off.

I also reran the two focused test files for fixed 2PL asymptotes and absolute-threshold inversion limits; both passed. The fixed `.61/.84` pair is accepted, and a case with only 3 usable inversions retains its draws but withholds percentile limits. A separate current-source diagnostic call returned `all_left_censored` for an all-censored Beta design. These rechecks confirm three previously reported defects are fixed in the dirty snapshot; they do not close frozen-candidate gates.
