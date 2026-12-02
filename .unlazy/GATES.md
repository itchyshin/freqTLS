# freqTLS 0.2.0 correctness and Ecology Letters review gates

Source base: GitHub main 91bd21bf44b04b42a8cb8d9e9d3951216081f7b0.
Worktree: /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS.
Cursor PR #66 remains separate. Manuscript and supplement review is performed offline after package checks; no manuscript materials are to be uploaded.
Commands use zsh on the local Mac. Record exact status, timestamp, and decisive output.

- [x] G0: Candidate base and current scoped ownership are confirmed.
  CHECK: git rev-parse HEAD && git status --short --branch && LANE_ID=codex:freqtls-020-correctness /Users/z3437171/shinichi-brain/tools/lane_lease.sh --list freqTLS
  EXPECT: codex/freqtls-020-correctness
  CWD: /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS
  EVIDENCE: frozen package source candidate SHA `1d5b9f5570f8a251cca4a5c551756368be6b9436`, based on main at `91bd21bf44b04b42a8cb8d9e9d3951216081f7b0`; this candidate includes the corrected deterministic profile-warning regression fixture. The worktree was clean at this source SHA before the current evidence update. The evidence-update worktree is currently limited to both gate ledgers and the after-task report; the profile test is already committed in the candidate. Source-version inventory and paper-review evidence remain outside this repository. The DRAC snapshot is an exact-SHA sparse checkout containing package code and the simulation runner only; review files were excluded.

- [x] G1: Reported behavioral defects have focused passing regression tests.
  CHECK: Rscript -e 'testthat::test_local(filter = "shape-continuous|extract-tdt|tls|fit-4pl|revision-likelihood|predict|methods", stop_on_failure = TRUE); cat("REVISION_INVARIANTS_OK\\n")'
  EXPECT: REVISION_INVARIANTS_OK
  CWD: /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS
  EVIDENCE: exit=0; R 4.6.0 aarch64-apple-darwin23; 339 passed, 0 failed, 0 warnings, 0 skips; output=REVISION_INVARIANTS_OK. Includes independent grouped-shape predictors, canonical group aliases for shared factors, equivalent single-factor cell-mean formulas, absolute-extraction rejection, represented group-cell checks, response/link scale labels, and prior issue #67, likelihood, and interval tests.
  ADDITIONAL CHECK: `git diff --check && Rscript -e 'devtools::test(filter = "doc-consistency|heat-injury|plot-duration-units|methods|multiple-ctmax-random-intercepts", reporter = "summary")'`
  ADDITIONAL EXPECT: `══ DONE ══`; invalid-Hessian Wald limits are all `NA`; differently named/reordered columns encoding the same CTmax grouping partition are rejected; all workflow plot labels and reference times say minutes after hour-to-minute standardization.
  ADDITIONAL EVIDENCE: exit=0; R 4.6.0 macOS arm64; documentation consistency and all selected test files passed. The two inference tests first failed on the pre-fix behavior, then passed after the guards were added. Plot duration and heat-injury minute/hour labels passed.

- [x] G2: Likelihood, unit, one-hour threshold, and rowwise prediction invariants pass.
  CHECK: Rscript -e 'testthat::test_local(filter = "revision|predict|shape-continuous|extract-tdt|heat-injury|standardize_data|profile|calibration", stop_on_failure = TRUE); cat("INVARIANTS_OK\\n")'
  EXPECT: INVARIANTS_OK
  CWD: /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS
  EVIDENCE: exit=0; R 4.6.0 aarch64-apple-darwin23; 306 passed, 0 failed, 0 warnings, 0 skips; output=INVARIANTS_OK. Includes the compiled beta-binomial objective against independent R `lbeta()`, minute/hour fit equivalence, the 60-minute target identity with fitted `tref=240`, rowwise and transformed-term prediction equivalence, and profile `z == exp(log_z)` tests.
  ADDITIONAL CHECK: `Rscript -e 'devtools::test(filter = "heat-injury", reporter = "summary")'`
  ADDITIONAL EXPECT: `══ DONE ══`; standardized hour inputs and trace predictions match the minute fit, and plot labels report minutes or hours according to `time_div`.
  ADDITIONAL EVIDENCE: exit=0; R 4.6.0 macOS arm64; all heat-injury tests passed, including new automatic minute/hour x-axis label checks.
  HELP CHECK: `Rscript -e 'for (f in c("man/tls_bf.Rd", "man/plot_tdt_curve.Rd", "man/plot_survival_curves.Rd", "man/plot_survival_surface.Rd", "man/plot_heat_injury.Rd")) { invisible(tools::checkRd(f)); cat(basename(f), "RD_OK\\n") }'`
  HELP EVIDENCE: exit=0; all five changed Rd topics parsed and passed `tools::checkRd()`.

- [x] G3: The aphid comparison is reproduced against pinned comparator builds.
  CHECK: Rscript /tmp/freqtls-g3-2026-11-30.R > /tmp/freqtls-g3-2026-11-30.log 2>&1 && tail -n 1 /tmp/freqtls-g3-2026-11-30.log
  EXPECT: APHID_COMPARATOR_CHECK_OK
  CWD: /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS
  EVIDENCE: exit=0; shell=/bin/sh; cwd=/Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS; path=3eac0f0649da/37 entries; output=APHID_COMPARATOR_CHECK_OK

- [x] G4: Exact candidate source snapshot passes tests, R CMD check, pkgdown, and fresh-process load-order smoke checks.
  CHECK: env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(reporter="summary", stop_on_failure=TRUE); chk <- devtools::check(document=FALSE); stopifnot(chk$errors == 0L, chk$warnings == 0L, chk$notes == 0L); cat("FINAL_FROZEN_CANDIDATE_OK\n")'
  EXPECT: FINAL_FROZEN_CANDIDATE_OK
  CWD: /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS
  EVIDENCE: Exact package source commit `265ada98d9b32fca9c810eccd25049bc50ca04a2`; worktree was clean at that SHA. On this exact commit, the full `devtools::test(reporter="summary", stop_on_failure=TRUE)` suite ended `══ DONE ══`, then `devtools::check(document=FALSE)` built and checked the source package with `R CMD check --as-cran --no-manual`, ending `Status: OK`, 0 errors, warnings, or notes. The full output is `/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-01/exact-265ada9-full-check.log`. The installed S3 load-order smoke was rerun from the exact commit and printed `INSTALLED_S3_LOAD_ORDER_SMOKE_OK` for both package load orders. On the same package source, `pkgdown::check_pkgdown()` reported `No problems found`; `tools/build-site.R .` plus the generated-site checker passed 104 pages and 107 images; full-page capture passed all 104 pages with checked screenshot hashes, and the corrected model-math page rendered 43 KaTeX nodes with zero errors. Earlier archive evidence for `1d5b9f` is historical and does not stand in for this commit's check. G4 covers local package validation only; G7 coverage, independent inference review, G8 paper review, and G9 handoff remain open.
  ARCHIVE CHECK: `R CMD check --as-cran --no-manual freqTLS_0.2.0.tar.gz` in the private candidate evidence directory.
  ARCHIVE EXPECT: `Status: OK`
  ARCHIVE EVIDENCE: exit=0; same full test suite and vignette rebuild passed, 0 errors, warnings, or notes.
  ADDITIONAL COMMAND: `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'pkgdown::check_pkgdown()' && Rscript tools/build-site.R . && python3 tools/check-generated-site.py && env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript tools/smoke_installed_s3_load_order.R '/Users/z3437171/Dropbox/Github Local/bayesTLS'`
  ADDITIONAL EXPECT: `INSTALLED_S3_LOAD_ORDER_SMOKE_OK`
    VISUAL COMMAND: `python3 /Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-01/capture-site-pages.py`
  VISUAL EXPECT: `SITE_VISUAL_CAPTURE_OK pages=104 failures=0 min_height=1092 max_height=16425`
  VISUAL EVIDENCE: Full-candidate recapture on 2026-12-01 reviewed all 104 generated HTML pages using local Playwright captures at 1440 px width with full-document screenshots; network requests were blocked. All pages captured successfully (document heights 1,092 to 16,425 px). Repeated after freezing package source `3a8088f986f34afab6af66518d0d120935dd9d3c`; the later `1d5b9f` change only corrected a test fixture and internal evidence, so rendered package content is unchanged: `SITE_VISUAL_CAPTURE_OK pages=104 failures=0 min_height=1092 max_height=16425`; the renewed screenshot manifest and 104 images are under `/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-01/fullpage/`.
  The 24 canonical alias pages were rendered from local redirect targets. No broken
  local content or clipping was observed. The home page repeats the experimental
  warning in a global banner and body callout. Legacy shrimp pages remain isolated
  from article navigation and search/discovery surfaces. Captures are private under
  `/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-01/fullpage/`.
  ADDITIONAL EVIDENCE: `pkgdown::check_pkgdown()` reported `No problems found.` on the candidate. The exact-source installed S3 smoke and pkgdown check were rerun after the test-only correction and passed; the full site build and 104-page visual capture remain applicable because package/documentation sources did not change after `3a8088f`. `tools/smoke_installed_s3_load_order.R` printed `INSTALLED_S3_LOAD_ORDER_SMOKE_OK` for both package load orders with bayesTLS 1.0.0. Rebuilt `tools/build-site.R .` and ran `tools/check-generated-site.py` after freezing the source: 104 pages, 107 images, and `PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`; exact private logs are `site-build.log` and `generated-site-check.log` in the archive evidence directory. The bounded site stale-wording search found no matches.
  VISUAL RECHECK: Reviewed all four full-page contact sheets, then inspected the main vignette, bayesTLS comparison, profile-likelihood article, and 404 page individually. The first offline 404 screenshot lacked styling because its absolute site-host asset URLs were blocked by the capture's network rule. Re-rendered the 404 with those URLs fulfilled from the local generated site; Playwright reported `404_LOCAL_ASSETS_OK`, computed navbar background `rgb(44, 62, 80)`, and 1,195 px document height. The generated 404 page displays its stylesheet when assets are resolved from the local build. The corrected image is `/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-01/fullpage/404-local-assets.png`; the all-page HTML/accessibility sweep still reports 104/104 pages.
  CURRENT-SOURCE RECHECK (2026-12-02 UTC / 2026-12-01 Edmonton): Corrected the model-math vignette's bridge inversion to use `fit$tref`; `stopifnot()` now compares recovered `CTmax` and `z` to their fitted values at tolerance `1e-10`. The old equation was independently shown to recover `CTmax=35.92586051` instead of fitted `28.81675603`; the corrected equation recovers `28.81675603`, and `z=3.99803137` agrees. `Rscript tools/build-site.R . && python3 tools/check-generated-site.py` exited 0 with 104 pages, 107 images, and `PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`. The full visual recapture command `cd /tmp && python3 /Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-01/capture-site-pages.py` printed `SITE_VISUAL_CAPTURE_OK pages=104 failures=0 min_height=1092 max_height=16425`; all 104 screenshot hashes were checked against the manifest. The rendered model-math recapture `cd /tmp && python3 /Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-01/capture-model-math.py` found 43 KaTeX nodes, zero KaTeX errors, no failed requests, height 5,130 px, and matching fitted/recovered values. All 104 hashes in `fullpage-katex/manifest-final.tsv` were verified; the model-math row now points to the refreshed screenshot hash. `pkgdown::check_pkgdown()` reported `No problems found`, and `git diff --check` passed. The previously frozen archive still records its own passing checks, but the source now has a vignette change; G4 stays open until all checks are rerun on one clean exact candidate.
  CURRENT-SOURCE FULL TEST AND CHECK (2026-12-02 UTC): `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(reporter="summary", stop_on_failure=TRUE); chk <- devtools::check(document=FALSE); stopifnot(chk$errors == 0L, chk$warnings == 0L, chk$notes == 0L); cat("CURRENT_SOURCE_FULL_CHECK_OK\\n")'` exited 0. Full tests reported 1,583 passes, 0 failures, 0 warnings, and 15 skips; `R CMD check --as-cran --no-manual` ended `Status: OK`, with full test and vignette rebuilds. Log: `/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-01/current-source-full-check.log`. `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript tools/smoke_installed_s3_load_order.R '/Users/z3437171/Dropbox/Github Local/bayesTLS'` exited 0 with `INSTALLED_S3_LOAD_ORDER_SMOKE_OK` for both load orders. These checks cover the current dirty snapshot; G4 remains unchecked until all remaining source work is frozen at one clean SHA and the exact-candidate checks are rerun.

- [ ] G5: Offline paper notes and local release packet identify the frozen candidate and reviewed document versions.
  CHECK: python3 /Users/z3437171/.codex/private/freqtls-review-20261130/verify-local-packet.py
  EXPECT: PRIVATE_HANDOFF_PACKET_OK
  CWD: /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS
  EVIDENCE: G4 identifies the frozen package source candidate `1d5b9f5570f8a251cca4a5c551756368be6b9436`. G7 interval coverage and the offline scientific review/handoff remain unfinished, so the final packet is not closed. The gate ledger contains no attachment contents or paper-review findings. Nothing was uploaded or sent.

## Historical dirty-snapshot evidence (superseded by the frozen-candidate checks below)

These results supersede older dirty-snapshot status notes above. They do not
close G4 because the working tree has not been frozen at a clean candidate SHA.

- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(reporter = "summary", stop_on_failure = TRUE)'` passed all package test files after the final model-code fixes.
- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::check(document = FALSE)'` exited 0 with `Status: OK`, 0 errors, 0 warnings, and 0 notes on R 4.6.0 macOS arm64. This check includes the current vignette and documentation source.
- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'pkgdown::check_pkgdown()'` exited 0 with `No problems found.`
- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript tools/build-site.R .` exited 0. `python3 tools/check-generated-site.py` exited 0 with `HTML_PAGES=104`, `IMAGES_CHECKED=107`, and `PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`. Static scope scan returned `VERSION_AND_SCOPE_CONTRADICTIONS_NONE`.
- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript tools/smoke_installed_s3_load_order.R '/Users/z3437171/Dropbox/Github Local/bayesTLS'` exited 0 with `INSTALLED_LOAD_ORDER_OK` for both load orders and `INSTALLED_S3_LOAD_ORDER_SMOKE_OK` (bayesTLS 1.0.0).
- Totoro pilot result `/Users/z3437171/.codex/evidence/freqtls-coverage-2026-12-01/totoro-pilot-clean.rds` passed structural checks: 10/10 fits converged with positive-definite Hessians, 490/490 bootstrap refits converged, 50/50 intervals available, elapsed 7.54 minutes, and remote source tree clean.
- Nibi job 29159722 remains running and untouched. Its source fingerprint (`85dd0441a3631ff97c935078523e54d96676432c7cf5a86024f9fff1f87c9a02`) and runner SHA (`c875473b56303b70d9a4be2b9d63bc9043df88c35f9c3cc7326ae980cedf6eec`) differ from the current candidate source (`7268ab6186d36ab9c2449ea45cd212acaf32374c1adf9ea687ee86d03fa0ea00`) and runner (`da798b9a5a38d3c07561208ee2d629dbd79a29fe67f4b982f783f97268c77b22`). Treat it as legacy evidence; G7 remains open.
- Paper-review materials were accessed offline and remain outside this repository. Nothing was uploaded, pushed, tagged, submitted, or sent to a collaborator. PR #66 remains separate. Issue #67 has passing regressions and remains open pending separately authorized communication.

Historical next step: freeze a clean local candidate, rerun G4 on that exact SHA, then run the candidate-qualified full coverage study with private output. This has since been completed; G5 remains open pending the full coverage study and offline paper review.

## Frozen candidate and active G7 evidence (2026-12-01)

The package candidate is frozen at `30514849e29b005cbff0aa0ace93d384ce62daee`.
The package-source SHA-256 is `5a58bbccd46b7af84cd6575382cc885cc2abd96e65f7472f757777ea9d7ff8db`; the coverage-runner SHA-256 is `da798b9a5a38d3c07561208ee2d629dbd79a29fe67f4b982f783f97268c77b22`.

- A local source tarball was built from this package source and checked directly.
  `R CMD check --as-cran --no-manual` ended `Status: OK`. The archive is
  `/Users/z3437171/.codex/evidence/freqtls-coverage-2026-12-01/freqTLS_0.2.0_3051484.tar.gz`
  (SHA-256 `8516293a1c0926826dfefbbb53b08bd8fea1fabc3184bd86403a58eb9ee3875d`);
  its saved check log is
  `/Users/z3437171/.codex/evidence/freqtls-coverage-2026-12-01/R-CMD-check-frozen-tarball.log`.
  The archive filename scan found no manuscript, supplement, response-letter,
  or reviewer-verdict material.
- Exact-candidate Totoro pre-run: 10 datasets, 49 bootstrap refits per fit,
  elapsed 9.01 minutes on one core. All 10 fits converged with positive-definite
  Hessians; all 50 requested intervals were available, with no fallbacks. The
  RDS is stored privately at
  `/Users/z3437171/.codex/evidence/freqtls-coverage-2026-12-01/totoro-pilot-frozen-3051484.rds`
  (SHA-256 `d2a076187fddd82a86494a22e49dafa064b465bacdc7226065b7448918f24480`).
- Exact-candidate DRAC Linux pilot: the same 10-dataset, 49-refit design
  completed in 12.01 minutes; all 10 fits converged with positive-definite
  Hessians, and all 50 intervals were available without fallback. Runtime was
  R 4.5.0 / TMB 1.9.18.
- Full G7 is active on DRAC/Tamia. Job `846332` is checkpointing after each
  completed dataset; dependent continuation jobs `846345` to `846348` are
  queued, each with a 24-hour limit. At the latest check, job `846332` had
  completed 190/220 replicates in the 3-group condition; all observed fits
  had `fitted=TRUE` and `pdHess=TRUE`.
  Output and checkpoint
  files are private under `/scratch/s/snakagaw/freqtls-coverage-3051484/`.
- An initial wrapper attempt exited before any replicate because its persistent
  output path was unset. The wrapper was corrected, that failed dependency chain
  was cancelled, and the corrected run produced checkpoints. No study rows came
  from the failed attempt.
- The older Nibi job `29159722` remains untouched and is legacy evidence because
  its package and runner fingerprints differ from this candidate. Do not use it
  to close G7.
- The DRAC sparse source snapshot omits `docs/`, `vignettes/`, `man/`, data,
  tests, and paper-review materials. No GitHub push, tag, CRAN submission,
  website publish, or collaborator message occurred.

G7 remains open until the full 5,500-row result is complete and passes
`tools/check-interval-coverage-results.R` against this clean exact-SHA snapshot.

### Live G7 recheck, 2026-12-01 19:41 UTC

`ssh -o BatchMode=yes tamia 'tail -2 /scratch/s/snakagaw/freqtls-coverage-3051484/full-846332.out; squeue -j 846332,846345,846346,846347,846348 -o "%.18i %.9T %.10M %.30R"'`
confirmed job `846332` RUNNING at 5:11:28 elapsed, with continuation jobs
`846345`–`846348` pending on dependencies. The five-group stratum reached
69/220 datasets; the last observed fits had `fitted=TRUE` and `pdHess=TRUE`.
Output remains private on DRAC. This status is progress only; G7 has not passed.

### Live G7 recheck, 2026-12-01 19:49 UTC

`ssh -o BatchMode=yes tamia 'tail -2 /scratch/s/snakagaw/freqtls-coverage-3051484/full-846332.out; squeue -j 846332,846345,846346,846347,846348 -o "%.18i %.9T %.10M %.30R"'` confirmed job `846332` RUNNING at 5:18:26 elapsed; continuations `846345`–`846348` remain pending on dependencies. The five-group stratum reached 73/220 datasets, and both latest fits reported `fitted=TRUE` and `pdHess=TRUE`. Output remains private on DRAC. G7 remains open.

### Full generated-site stale-claim recheck, 2026-12-01

`rg -n -i -e 'one random intercept' -e 'custom.{0,40}bounds.{0,30}not supported' -e 'bounds.{0,30}not supported' -e 'planned.{0,40}(trace|heat injury|repair)' -e 'in the data.{0,40}duration unit' -e 'Edgeworth' -e 'prefer.{0,40}bootstrap.{0,40}groups' -e 'bootstrap.{0,40}better.{0,40}groups' pkgdown-site --glob '*.html' --glob '*.md' --glob '*.xml'` returned exit 1 (no matches). The follow-up expression adding `single random intercept`, stale Wald-undercoverage wording, and `not yet ported` returned exit 0 and found the phrase “fit a single random intercept” in the rendered random-effects vignette's example; that wording accurately describes the example and does not claim a package limitation. The HTML and Markdown matches are the same passage. This static pass supplements the existing 104-page link/accessibility checks and full-page visual capture; it is not an exhaustive scientific review.

### Exact G7 verifier source prepared, 2026-12-01

A clean local worktree at `/Users/z3437171/.codex/worktrees/freqtls-g7-3051484/freqTLS`
was created at exact campaign commit
`30514849e29b005cbff0aa0ace93d384ce62daee`. The source fingerprint recomputed
from `coverage_runtime_source_paths(".")` is
`5a58bbccd46b7af84cd6575382cc885cc2abd96e65f7472f757777ea9d7ff8db`, matching
the DRAC checkpoint. The exact final-result verifier can therefore run against
the source revision that produced the campaign. This verifies provenance setup
only; the full study remains active and G7 is open.


### Live G7 recheck, 2026-12-01 19:58 UTC

`ssh -o BatchMode=yes tamia 'tail -2 /scratch/s/snakagaw/freqtls-coverage-3051484/full-846332.out; squeue -j 846332,846345,846346,846347,846348 -o "%.18i %.9T %.10M %.30R"'` confirmed job `846332` RUNNING at 5:27:10 elapsed. The five-group cell reached 79/220 datasets, for 299/1,100 overall. The checkpoint contains 1,495 rows; all 299 completed fits converged with positive-definite Hessians, and no requested/returned method mismatches were observed. G7 remains open.
