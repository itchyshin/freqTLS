# freqTLS 0.2.0 correctness and Ecology Letters review gates

Source base: GitHub main 91bd21bf44b04b42a8cb8d9e9d3951216081f7b0.
Worktree: /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS.
Cursor PR #66 remains separate. Manuscript and supplement review is deferred until package checks pass; no manuscript materials are to be uploaded.
Commands use zsh on the local Mac. Record exact status, timestamp, and decisive output.

- [x] G0: Candidate base and current scoped ownership are confirmed.
  CHECK: git rev-parse HEAD && git status --short --branch && LANE_ID=codex:freqtls-020-correctness /Users/z3437171/shinichi-brain/tools/lane_lease.sh --list freqTLS
  EXPECT: codex/freqtls-020-correctness
  CWD: /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS
  EVIDENCE: rechecked 2026-12-01; exit=0; `HEAD=549f026384cdab2039b76d6641da1f4e28e2c2df`, branch `codex/freqtls-020-correctness`; worktree is dirty with candidate implementation and regression changes. The current lane lease names its implementation, test, generated-help, and ledger paths; the separate `codex:freqtls-full-dan` lease remains visible for inference, runner, and vignette files. No manuscript or supplement files are in either lease.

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

- [ ] G4: Exact candidate source snapshot passes tests, R CMD check, pkgdown, and fresh-process load-order smoke checks.
  CHECK: Rscript /tmp/freqTLS-020-final-549f026.BdGI7u/src/tools/smoke_s3_load_order.R /tmp/freqTLS-020-final-549f026.BdGI7u/src "/Users/z3437171/Dropbox/Github Local/bayesTLS"
  EXPECT: S3_LOAD_ORDER_SMOKE_OK
  CWD: /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS
  EVIDENCE: Prior exact candidate `549f026384cdab2039b76d6641da1f4e28e2c2df` passed the recorded full suite, `R CMD check`, pkgdown, and S3 load-order smoke. New source and test changes have since been made in the working tree, so those results do not validate the current candidate; rerun all checks after integration and freeze.
  CURRENT DIRTY-SNAPSHOT EVIDENCE: After the compatibility fixes, `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'testthat::test_local(reporter = "summary", stop_on_failure = TRUE)'` exited 0 with `══ DONE ══`; tracked and untracked content hashes were unchanged before/after. `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::check(document = FALSE)'` exited 0 in 4m49.6s with `Status: OK`, 0 errors/warnings/notes. Installed S3 load-order smoke exited 0 against bayesTLS 1.0.0 in both load orders. These checks predate a subsequent documentation-only wording update to `standardize_data()`; all 58 Rd topics passed afterward. Site rebuilding/audit and exact frozen-candidate reruns remain open.

- [ ] G5: Offline paper notes and local release packet identify the frozen candidate and reviewed document versions.
  CHECK: python3 /Users/z3437171/.codex/private/freqtls-review-20261130/verify-local-packet.py
  EXPECT: PRIVATE_HANDOFF_PACKET_OK
  CWD: /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS
  EVIDENCE: A prior packet check was recorded for the earlier candidate. Package work remains open and the candidate has changed in the working tree; keep the paper packet private and rebuild it only after package completion and exact-candidate verification.

## Current dirty-snapshot evidence (2026-12-01)

These results supersede older dirty-snapshot status notes above. They do not
close G4 because the working tree has not been frozen at a clean candidate SHA.

- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(reporter = "summary", stop_on_failure = TRUE)'` passed all package test files after the final model-code fixes.
- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::check(document = FALSE)'` exited 0 with `Status: OK`, 0 errors, 0 warnings, and 0 notes on R 4.6.0 macOS arm64. This check includes the current vignette and documentation source.
- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'pkgdown::check_pkgdown()'` exited 0 with `No problems found.`
- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript tools/build-site.R .` exited 0. `python3 tools/check-generated-site.py` exited 0 with `HTML_PAGES=104`, `IMAGES_CHECKED=107`, and `PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`. Static scope scan returned `VERSION_AND_SCOPE_CONTRADICTIONS_NONE`.
- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript tools/smoke_installed_s3_load_order.R '/Users/z3437171/Dropbox/Github Local/bayesTLS'` exited 0 with `INSTALLED_LOAD_ORDER_OK` for both load orders and `INSTALLED_S3_LOAD_ORDER_SMOKE_OK` (bayesTLS 1.0.0).
- Totoro pilot result `/Users/z3437171/.codex/evidence/freqtls-coverage-2026-12-01/totoro-pilot-clean.rds` passed structural checks: 10/10 fits converged with positive-definite Hessians, 490/490 bootstrap refits converged, 50/50 intervals available, elapsed 7.54 minutes, and remote source tree clean.
- Nibi job 29159722 remains running and untouched. Its source fingerprint (`85dd0441a3631ff97c935078523e54d96676432c7cf5a86024f9fff1f87c9a02`) and runner SHA (`c875473b56303b70d9a4be2b9d63bc9043df88c35f9c3cc7326ae980cedf6eec`) differ from the current candidate source (`7268ab6186d36ab9c2449ea45cd212acaf32374c1adf9ea687ee86d03fa0ea00`) and runner (`da798b9a5a38d3c07561208ee2d629dbd79a29fe67f4b982f783f97268c77b22`). Treat it as legacy evidence; G7 remains open.
- Daniel's manuscript, supplement, response letter, and reviewer materials remain unopened and offline. Nothing was uploaded, pushed, tagged, submitted, or sent to a collaborator. PR #66 remains separate. Issue #67 has passing regressions and remains open pending separately authorized communication.

Next: freeze a clean local candidate, rerun G4 on that exact SHA, then run the candidate-qualified full coverage study with private output. Keep G5 open until the package gates pass and the offline paper review is completed.
