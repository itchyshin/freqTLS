# freqTLS 0.2.0 correctness and Ecology Letters review gates

Source base: GitHub main 91bd21bf44b04b42a8cb8d9e9d3951216081f7b0.
Worktree: /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS.
Cursor PR #66 remains separate. Manuscript and supplement review is performed offline after package checks; no manuscript materials are to be uploaded.
Commands use zsh on the local Mac. Record exact status, timestamp, and decisive output.

- [x] G0: Candidate base and current scoped ownership are confirmed.
  CHECK: git rev-parse HEAD && git status --short --branch && LANE_ID=codex:freqtls-020-correctness /Users/z3437171/shinichi-brain/tools/lane_lease.sh --list freqTLS
  EXPECT: codex/freqtls-020-correctness
  CWD: /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS
  EVIDENCE: source base `91bd21bf44b04b42a8cb8d9e9d3951216081f7b0`; the prior verified frozen snapshot was `1d5b9f5570f8a251cca4a5c551756368be6b9436`. Current branch HEAD is `e315c76ddee8be9190e30123efdc4bb9bcde366e`, a descendant of that candidate, with implementation, documentation, tests, and gate-ledger edits uncommitted. The worktree is not clean; G4/G5 remain open until implementation is finished and a new exact candidate is frozen. The DRAC snapshot is an exact-SHA sparse checkout containing package code and the simulation runner only; review files were excluded.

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

- [ ] G3: The aphid comparison is reproduced against pinned comparator builds on the final candidate and checked against the revision's Section 17 tolerances.
  PRIOR CHECK: Rscript /tmp/freqtls-g3-2026-11-30.R > /tmp/freqtls-g3-2026-11-30.log 2>&1 && tail -n 1 /tmp/freqtls-g3-2026-11-30.log
  CHECK: FREQTLS_CANDIDATE_SHA="$(git rev-parse HEAD)" && Rscript /Users/z3437171/.codex/evidence/freqtls-final-audit-2026-12-02/reproduce-aphid-candidate.R "$FREQTLS_CANDIDATE_SHA" > /Users/z3437171/.codex/evidence/freqtls-final-audit-2026-12-02/aphid-candidate.log 2>&1 && tail -n 1 /Users/z3437171/.codex/evidence/freqtls-final-audit-2026-12-02/aphid-candidate.log
  EXPECT: APHID_COMPARATOR_CHECK_OK candidate_sha=<40-character clean candidate SHA>
  CWD: /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS
  PRIOR-SOURCE EVIDENCE: exit=0; shell=/bin/sh; cwd=/Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS; path=3eac0f0649da/37 entries; output=APHID_COMPARATOR_CHECK_OK. This comparison predates the final follow-up candidate and is not current-candidate evidence. Rerun the pinned comparison against the frozen candidate and reconcile the reported 0.043 °C and 4% interval-width differences with the private Section 17 source before passing G3.

- [ ] G4: Exact candidate source snapshot passes tests, R CMD check, pkgdown, and fresh-process load-order smoke checks.
  CHECK: env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(reporter="summary", stop_on_failure=TRUE); chk <- devtools::check(document=FALSE); stopifnot(chk$errors == 0L, chk$warnings == 0L, chk$notes == 0L); cat("FINAL_FROZEN_CANDIDATE_OK\n")'
  EXPECT: FINAL_FROZEN_CANDIDATE_OK
  CWD: /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS
  EVIDENCE (prior candidate, superseded for final release): Package source `265ada98d9b32fca9c810eccd25049bc50ca04a2` passed full `devtools::test`, `R CMD check --as-cran --no-manual` with zero errors, warnings, or notes, pkgdown, all-page site capture, and both load orders. Logs and screenshot manifests are retained locally under `/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-01/`. Subsequent independent review found additional grouped-contrast profile, profile-calibration, grouped-diagnostic, tutorial-unit, fallback, and capability-wording issues. Therefore this source is no longer the final candidate and G4 has been reopened. Rerun all checks and retain a new checksum-pinned source archive only after the fixes and reviews are integrated. The previous package archive under `1d5b9f` is historical evidence, not the latest candidate.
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
- The Gmail thread and Claude artifact were read. Daniel's latest manuscript, supplement, response letter, reviewer comments, attachments, and reproduction scripts have not been opened in this lane; scientific review remains deferred until package gates pass. None of those files is in this repository. Nothing was uploaded, pushed, tagged, submitted, or sent to a collaborator. PR #66 remains separate. Issue #67 has passing regressions and remains open pending separately authorized communication.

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

### Current inference repairs, 2026-12-02

Independent inference review findings now have focused regression coverage.

- Contrast-profile refits preserve the original response diagnostics, nuisance
  shape designs, starts, bounds, and map; random-effect contrast profiles fail
  with guidance before constructing an incompatible TMB objective. The former
  path segfaulted on covariate shape designs. After the fix,
  `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(filter="group", reporter="summary", stop_on_failure=TRUE)'`
  exited 0.
- Group threshold diagnostics are evaluated within each fitted group, including
  all-survival cells that previously suppressed the warning. The red test first
  failed on the old pooled check; after the fix,
  `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(filter="grouped-diagnostics", reporter="summary", stop_on_failure=TRUE)'`
  exited 0.
- Profile objects distinguish a non-zero center deviance, optimizer mismatch,
  grid refit failures, and non-monotone curves from `conf.status="ok"`; profile
  plot captions carry the irregular status. The test deliberately creates a
  non-zero center and emits the expected warning. The exact command
  `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(filter="profile", reporter="summary", stop_on_failure=TRUE)'`
  exited 0.
- `extract_tdt()` now labels that `z` remains the relative-midpoint thermal
  sensitivity coordinate when `target_surv` sets an absolute `CTmax`/`T_crit`.
  `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(filter="extract-tdt", reporter="summary", stop_on_failure=TRUE)'`
  exited 0.
- Random-effect and crossed-`CTmax` regressions,
  `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(filter="random-effects|multiple-ctmax-random-intercepts", reporter="summary", stop_on_failure=TRUE)'`,
  exited 0 after the formula error guidance was clarified.

An additional grouped-censoring check found that a group with no exact
responses could escape the global all-censored warning when another group had
exact observations. The new regression failed before the fix with
`all_left_censored_group` absent. After the fix,
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::document(); testthat::test_local(filter = "grouped-diagnostics|followup-a-censored-beta", reporter = "summary", stop_on_failure = TRUE)'`
exited 0 with `══ DONE ══`; documentation regeneration wrote `man/check_tls.Rd`.
The regression was then tightened to require the warning text and to avoid
unrelated duration warnings. Final focused evidence is
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::document(); testthat::test_local(filter = "grouped-diagnostics|followup-a-censored-beta", reporter = "summary", stop_on_failure = TRUE)'`
with exit 0 and `══ DONE ══`. A new full test, package check, pkgdown build, and
changed-page visual review are required after this source and help update.

These are focused dirty-snapshot checks. Run the complete suite and source
archive checks on the final frozen candidate. G4 remains open.

### Latest inference and visual audit, 2026-12-02

The full package suite passed after the invalid-center and Confidence Eye
fallback fixes: `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e
'devtools::test(reporter="summary", stop_on_failure=TRUE)'` exited 0 and
reported `══ DONE ══`. The single warning is intentionally produced by the
non-zero profile-center regression; that fixture verifies that no confidence
interval is reported for an invalid center. `devtools::check()` then exited 0
with `Status: OK`, zero errors, warnings, and notes. `devtools::document()` and
`pkgdown::check_pkgdown()` exited 0; pkgdown reported `No problems found.`

The deployment-safe site build and generated-site check passed with 104 HTML
pages, 107 images, and `PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`. All 104 offline
full-page screenshots have matching manifest hashes. The four contact sheets
were visually inspected; the changed `plot_confidence_eye`, profile plot, and
`extract_tdt` reference pages were inspected individually. The 404 page was
also inspected from the local-assets screenshot at
`/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/404-local-assets.png`;
its navbar is styled and the experimental notice is visible. The capture script
could not be rerun in this shell because its Python environment lacks the
`playwright` module; the screenshot and prior capture result are retained. This
visual evidence applies to the generated dirty snapshot, not a frozen source.

At 2026-12-02 03:17 UTC, the private DRAC parent job `846332` was still RUNNING
at 12:45:36 elapsed; dependent jobs `846345`–`846348` were PENDING. Its latest
logged fit was `groups=8 replicate=85/220 fitted=TRUE pdHess=TRUE`. This is a
verified live-progress observation only; G7 remains open pending the completed
5,500-row result checks and Fisher's review.

The fresh-process smoke was rerun after the profile fallback changes:
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript tools/smoke_installed_s3_load_order.R '/Users/z3437171/Dropbox/Github Local/bayesTLS'` exited 0 and printed both load-order markers plus `INSTALLED_S3_LOAD_ORDER_SMOKE_OK`.

### Full dirty-snapshot rerun, 2026-12-02 03:42 UTC

The exact command
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(reporter="summary", stop_on_failure=TRUE); chk <- devtools::check(document=FALSE); stopifnot(chk$errors == 0L, chk$warnings == 0L, chk$notes == 0L); cat("CURRENT_DIRTY_SNAPSHOT_CHECK_OK\\n")'`
exited 0. The full test suite reached `══ DONE ══`; its one warning is the
intentional non-zero profile-center fixture. The subsequent `R CMD check
--as-cran --no-manual` completed with `Status: OK`, zero errors, warnings, and
notes, and the command printed `CURRENT_DIRTY_SNAPSHOT_CHECK_OK`. Full output:
`/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/current-full-test-check.log`.

The 104-page screenshot manifest was rechecked independently: 104 rows and
zero hash mismatches. The final candidate gates remain open because the source
tree is dirty and the remaining package, G7, and private-review work is not
complete.

### Final dirty-snapshot verification, 2026-12-02 04:36 UTC

Host and source: local Apple Silicon Mac, macOS Tahoe 26.7.3; branch
`codex/freqtls-020-correctness`; HEAD
`e315c76ddee8be9190e30123efdc4bb9bcde366e`. The source tree remains dirty.
These results apply to that working snapshot, not a frozen candidate.

`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(reporter="summary", stop_on_failure=TRUE); chk <- devtools::check(document=FALSE); stopifnot(chk$error == 0L, chk$warning == 0L, chk$note == 0L); cat("CURRENT_DIRTY_SNAPSHOT_CHECK_OK\\n")'`
exited 0. The full test suite ended `══ DONE ══`; its one warning is emitted by
the deliberate invalid-profile-center regression. The source-package
`R CMD check --as-cran --no-manual`, including examples, donttest examples,
testthat, and vignette rebuild, ended `Status: OK` with zero errors, warnings,
and notes. The wrapper printed `CURRENT_DIRTY_SNAPSHOT_CHECK_OK`. Full log:
`/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/current-full-test-check.log`.

`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'pkgdown::check_pkgdown()' && env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript tools/build-site.R . && python3 tools/check-generated-site.py && PYTHONPATH=/tmp/freqtls-playwright-audit python3 /Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/capture-site-pages.py`
exited 0. `pkgdown::check_pkgdown()` reported `No problems found`; the built
site had 104 HTML pages and 107 images, and `tools/check-generated-site.py`
printed `PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`. The capture reported
`SITE_VISUAL_CAPTURE_OK pages=104 failures=0`. The independent manifest audit
found 104 rows and zero SHA-256 mismatches. The changed
`reference/check_tls.html` screenshot was inspected: matching `tref = 60` now
leaves the example at `character(0)`, and the group-specific recovery guidance
renders correctly.

The stale-term scan in the phase report returned
`STALE_TERM_SCAN_NO_MATCHES`; `git diff --check` exited 0. The installed-package
smoke command
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript tools/smoke_installed_s3_load_order.R '/Users/z3437171/Dropbox/Github Local/bayesTLS'`
exited 0 and printed both package load-order markers plus
`INSTALLED_S3_LOAD_ORDER_SMOKE_OK`.

G0 through G3 have focused dirty-snapshot evidence. G4 and G5 stay open until
implementation is integrated, a clean exact candidate is frozen, and all gates
are repeated on that candidate. G7 is not complete: at 2026-12-02 04:36 UTC,
DRAC parent `846332` was RUNNING at 14:06:04 elapsed; dependent jobs
`846345`-`846348` were PENDING. Output reached group 8 replicate 117/220, or
557/1,100 datasets; recent fits report `fitted=TRUE` and `pdHess=TRUE`. These
are progress counters only. G8 and G9 remain open. Manuscript and supplement
files remain unopened and private.

### Final visual correction and dirty-snapshot rerun, 2026-12-02 06:20 UTC

Visual inspection of `reference/predict.profile_tls.html` found its displayed
`\deqn{}` equations rendered as raw dollar-delimited text. The roxygen source
now gives the same midpoint and 4PL maps in R notation. `devtools::document()`
and the sanitized `tools/build-site.R .` completed, followed by
`python3 tools/check-generated-site.py` with 104 HTML pages, 107 images, and
`PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`. A fresh isolated offline Chrome capture
of the changed page was inspected. The rendered equations are readable inline
code. The 104-row local screenshot manifest was updated for that page and
verified with zero hash mismatches.

The exact final dirty-snapshot command
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(reporter="summary", stop_on_failure=TRUE); chk <- devtools::check(document=FALSE); stopifnot(chk$error == 0L, chk$warning == 0L, chk$note == 0L); cat("CURRENT_DIRTY_SNAPSHOT_CHECK_OK\\n")'`
exited 0. Full testthat reached `══ DONE ══`; the one invalid-profile-center
warning is expected from its regression fixture. Source-package
`R CMD check --as-cran --no-manual` ended `Status: OK` with zero errors,
warnings, and notes. `pkgdown::check_pkgdown()` ended `No problems found.`
Logs are under
`/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/`:
`current-full-test-check-after-predict-equation.log` and
`pkgdown-check-after-predict-equation.log`.

These checks still apply to a dirty worktree, not the frozen candidate. G4/G5,
the package follow-up work, G7 coverage review, paper review, and handoff remain
open.

At 2026-12-02 06:25 UTC, DRAC parent `846332` was still RUNNING at 15:54:28;
its output reached group 8 replicate 159/220 (599/1,100 cumulative). Jobs
`846345`-`846348` remained PENDING on dependencies. The latest fits reported
`fitted=TRUE` and `pdHess=TRUE`. These are fit progress counters only, not
interval-coverage results; G7 remains open.

### Current package and site recheck, 2026-12-02 17:52 UTC

The full current dirty-snapshot command
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla -e 'devtools::test(reporter="summary", stop_on_failure=TRUE); chk <- devtools::check(document=FALSE); print(chk); stopifnot(chk$errors == 0L, chk$warnings == 0L, chk$notes == 0L); cat("CURRENT_DIRTY_SNAPSHOT_CHECK_OK\\n")'`
exited 0 on R 4.6.0, macOS 26.7.3, Apple Silicon. The first full run found a
bad new test expectation: an exact observation equal to its censor limit must
remain unchanged when censoring columns are present. The test now expects
`0.0005`; focused standardization tests and the full suite pass. The full suite
reports two intentional warnings from profile-center rejection fixtures. The
source-package check finished in 5m 36.2s with `Status: OK`, 0 errors, 0
warnings, and 0 notes. Full command output is
`/tmp/freqtls-current-dirty-check-2026-12-02-rerun.log`.

`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla -e 'pkgdown::check_pkgdown(); cat("CURRENT_PKGDOWN_CHECK_OK\\n")'`
exited 0 and printed `No problems found.` (pkgdown emitted its existing
deprecated `--katex` option warnings). The safe site build and generated-site
check exited 0 with 104 HTML pages, 107 images, and
`PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`. An offline Chrome capture rendered all
104 pages with zero capture failures; all pages were reviewed in four contact
sheets. The 404 page was recaptured with local site assets and visually checked.
Screenshot manifest and images are private at
`/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-fullpage/`.
The installed-package smoke exited 0 and printed
`INSTALLED_S3_LOAD_ORDER_SMOKE_OK` for both bayesTLS-first and freqTLS-first.

These are dirty-snapshot checks. G4/G5 remain open until a frozen candidate
receives the exact reruns and required reviews. No manuscript or supplement
file was opened or added to the repository. At 2026-12-02 17:52 UTC, DRAC job
`846334` remained RUNNING at 3:20:35 elapsed; its 14-group stratum reached
112/220 replicates. Latest logged fits converged with positive-definite
Hessians. This is progress only; G7 remains open and the job was not restarted.
### Dirty-snapshot recheck after mortality vignette correction, 2026-12-02

On local Apple Silicon macOS, branch `codex/freqtls-020-correctness`, HEAD
`e315c76ddee8be9190e30123efdc4bb9bcde366e`, the full test suite and source
package check were rerun after correcting the unsubstantiated mortality
bootstrap statement in the case-study, summary, and comparison vignettes.
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(reporter="summary", stop_on_failure=TRUE); chk <- devtools::check(document=FALSE); stopifnot(chk$error == 0L, chk$warning == 0L, chk$note == 0L); cat("CURRENT_DIRTY_SNAPSHOT_CHECK_OK\n")'` exited 0. Testthat reached `══ DONE ══`; the expected warning is the invalid-profile-center regression. `R CMD check --as-cran --no-manual` ended `Status: OK`, zero errors, warnings, and notes. Full output is `/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/current-full-test-check-after-mortality-docs.log`.

The deployment-safe command `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript tools/build-site.R . && python3 tools/check-generated-site.py && PYTHONPATH=/tmp/freqtls-playwright-audit /opt/homebrew/Cellar/python@3.14/3.14.8/Frameworks/Python.framework/Versions/3.14/bin/python3 /Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/capture-site-pages.py` exited 0. The checker reported 104 HTML pages, 107 images, and `PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`; all 104 full-page screenshots completed with zero failures and their manifest hashes matched. The revised mortality case-study page was visually inspected. `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'pkgdown::check_pkgdown()'` exited 0 with `No problems found` (pkgdown printed only deprecated math-renderer option warnings). An initial direct `pkgdown::build_site()` bypassed the repository sanitizer and was correctly rejected by `check-generated-site.py`; the safe builder then removed internal pages and passed. No site was uploaded.

The installed S3 smoke was repeated after the source install: `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript tools/smoke_installed_s3_load_order.R '/Users/z3437171/Dropbox/Github Local/bayesTLS'` exited 0 and printed both load-order markers and `INSTALLED_S3_LOAD_ORDER_SMOKE_OK`. `git diff --check` passed, and the rendered-site scan found no unsupported mortality bootstrap claim.

`G4` remains open: this is a dirty working snapshot, not the frozen candidate. `G7` remains open. At 2026-12-02 05:31 UTC, DRAC job `846332` was RUNNING at 15:05:45 elapsed, output had reached 140/220 in the eight-group stratum (580/1,100 total), and dependent jobs `846345`-`846348` were PENDING. These are fit counters only, not interval coverage. Manuscript review and release handoff remain deferred/private; no external communication or publication occurred.
### Optimizer-control and final local site audit, 2026-12-02

The fit-control compatibility slice now rejects malformed `trace`, malformed
`nlminb` controls, unknown names, and Bayesian HMC controls in both public fit
entry points. The coverage helper is packaged at `R/coverage_checks.R`, so the
source archive can load it; the runner binds its resume fingerprint to that
file. `fit_4pl()` documents `quiet`.

**CHECK:** `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla -e 'devtools::test(reporter = "summary", stop_on_failure = TRUE); chk <- devtools::check(document = FALSE); stopifnot(chk$error == 0L, chk$warning == 0L, chk$note == 0L)'`

**EXPECT:** Exit 0; full suite reaches `══ DONE ══`; source package check ends
`Status: OK` with zero errors, warnings, and notes.

**EVIDENCE:** Both stages passed on the dirty source snapshot, R 4.6.0/macOS
arm64. These results are not frozen-candidate evidence.

**CHECK:** `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla -e 'pkgdown::check_pkgdown()' && env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla tools/build-site.R . && python3 tools/check-generated-site.py`

**EXPECT:** Exit 0, no pkgdown problems, 104 HTML pages, 107 images, and
`PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`.

**EVIDENCE:** All conditions passed. An isolated offline browser capture then
rendered all 104 pages with zero failures. Screenshot review confirmed that
`derive_lt()`, `derive_ctmax()`, and `derive_tcrit()` display readable R
notation instead of raw roxygen equation markup. The `fit_tls()` control
description is visible. Redirect aliases `binomial_tls`, `get_tcrit_draws`,
and `nobs.profile_tls` resolve to their canonical reference pages. Capture
manifest and images remain private at
`/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-final-doc-render/fullpage/`.

G4/G5 remain open: source is dirty, no candidate SHA is frozen, full follow-up
coverage evidence remains incomplete, and final scoped reviews are pending.

### G7 read-only closeout, 2026-12-02 19:35 UTC

The existing DRAC parent `846332` reached `TIMEOUT` after 1 day, 7 seconds;
dependent jobs `846345`-`846348` are `FAILED`. Its last stdout was the
14-group stratum, replicate 70/220. This is fit progress only, on an older
source SHA; no full result verifier or coverage analysis ran. No restart or
duplicate was launched. G7 remains open for the frozen candidate.

### Current dirty-snapshot full check and rendered-page review, 2026-12-02 21:28 UTC

At dirty HEAD `20a122560e5d534e9e0c5f21f4a9df01f256e0cc`,
`git diff --check && env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla -e 'devtools::test(reporter="summary", stop_on_failure=TRUE); chk <- devtools::check(document=FALSE); print(chk); stopifnot(chk$errors == 0L, chk$warnings == 0L, chk$notes == 0L); cat("CURRENT_DOC_UPDATED_FULL_CHECK_OK\n")'`
exited 0. The full test suite reached `══ DONE ══`; `R CMD check --as-cran --no-manual`
reported `Status: OK`, zero errors, warnings, and notes. The
package check took 5m 53.7s on R 4.6.0 / macOS Tahoe 26.7.3 / arm64. Exact log:
`/Users/z3437171/.codex/evidence/freqtls-final-audit-2026-12-02/current-doc-updated-full-check.log`.

Pkgdown reported `No problems found`. The sanitized site build plus
`tools/check-generated-site.py` passed with 104 HTML pages, 107 images, and
`PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`. The installed S3 smoke passed fresh
sessions in both package load orders. All 104 generated pages were captured
with zero failures, and all five contact sheets were inspected. The homepage,
roadmap, changelog, `derive_ctmax()` reference, and model-math article received
individual visual inspection. Offline captures block remote assets; a
separate homepage capture loaded all 10 badge/logo images with zero failures,
and the rebuilt math article rendered 43 KaTeX nodes without errors. Private
logs, screenshots, and manifest are under
`/Users/z3437171/.codex/evidence/freqtls-final-audit-2026-12-02/`.

This is dirty-snapshot evidence only. G4/G5 and G7 remain open: a clean exact
candidate, candidate-qualified coverage result, and required independent
reviews are still outstanding. No manuscript or supplement files were opened
or uploaded.
