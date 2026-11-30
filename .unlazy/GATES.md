# freqTLS 0.2.0 correctness and Ecology Letters review gates

Source base: GitHub main 91bd21bf44b04b42a8cb8d9e9d3951216081f7b0.
Worktree: /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS.
Cursor PR #66 remains separate. Manuscript and supplement review is deferred until package checks pass; no manuscript materials are to be uploaded.
Commands use zsh on the local Mac. Record exact status, timestamp, and decisive output.

- [x] G0: Candidate base and current scoped ownership are confirmed.
  CHECK: git rev-parse HEAD && git status --short --branch && LANE_ID=codex:freqtls-020-correctness /Users/z3437171/shinichi-brain/tools/lane_lease.sh --list freqTLS
  EXPECT: codex/freqtls-020-correctness
  CWD: /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS
  EVIDENCE: exit=0; shell=/bin/sh; cwd=/Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS; path=3eac0f0649da/37 entries; output=LANE                   REPO             PATHS                        STATE | codex:freqtls-020-correctness freqTLS          R/,src/,tests/testthat/test-revision-*,tests/testthat/test-formula.R,tests/testthat/test-heat-injury.R,tests/testtha

- [x] G1: Reported behavioral defects have focused passing regression tests.
  CHECK: Rscript -e 'testthat::test_local(filter = "shape-continuous|extract-tdt|tls|fit-4pl|revision-likelihood|predict|methods", stop_on_failure = TRUE); cat("REVISION_INVARIANTS_OK\\n")'
  EXPECT: REVISION_INVARIANTS_OK
  CWD: /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS
  EVIDENCE: exit=0; R 4.6.0 aarch64-apple-darwin23; 339 passed, 0 failed, 0 warnings, 0 skips; output=REVISION_INVARIANTS_OK. Includes independent grouped-shape predictors, canonical group aliases for shared factors, equivalent single-factor cell-mean formulas, absolute-extraction rejection, represented group-cell checks, response/link scale labels, and prior issue #67, likelihood, and interval tests.

- [x] G2: Likelihood, unit, one-hour threshold, and rowwise prediction invariants pass.
  CHECK: Rscript -e 'testthat::test_local(filter = "revision|predict|shape-continuous|extract-tdt|heat-injury|standardize_data|profile|calibration", stop_on_failure = TRUE); cat("INVARIANTS_OK\\n")'
  EXPECT: INVARIANTS_OK
  CWD: /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS
  EVIDENCE: exit=0; R 4.6.0 aarch64-apple-darwin23; 306 passed, 0 failed, 0 warnings, 0 skips; output=INVARIANTS_OK. Includes the compiled beta-binomial objective against independent R `lbeta()`, minute/hour fit equivalence, the 60-minute target identity with fitted `tref=240`, rowwise and transformed-term prediction equivalence, and profile `z == exp(log_z)` tests.

- [ ] G3: Section 17 aphid comparison is reproduced against pinned comparator builds.
  EVIDENCE: pending. Deferred until the package candidate passes and the latest revision files are reviewed locally. The proposed tools/reproduce_revision_aphid.R script does not exist; no manuscript file has been opened or uploaded.

- [ ] G4: Exact candidate source snapshot passes tests, R CMD check, pkgdown, and fresh-process load-order smoke checks.
  CHECK: tmp=$(mktemp -d /tmp/freqTLS-020-g4.XXXXXX) && mkdir -p "$tmp/src" && rsync -a --exclude=.git --exclude=.unlazy --exclude=README.html ./ "$tmp/src/" && FREQTLS_CHECK_SOURCE="$tmp/src" Rscript -e 'src <- Sys.getenv("FREQTLS_CHECK_SOURCE"); testthat::test_local(path = src, stop_on_failure = TRUE); chk <- devtools::check(pkg = src, check_dir = file.path(tempdir(), "freqTLS-g4-check"), error_on = "never"); stopifnot(chk$errors == 0L, chk$warnings == 0L, chk$notes == 0L); pkgdown::check_pkgdown(pkg = src); s <- system2(file.path(R.home("bin"), "Rscript"), c(file.path(src, "tools/smoke_s3_load_order.R"), shQuote(src), shQuote("/Users/z3437171/Dropbox/Github Local/bayesTLS")), stdout = TRUE, stderr = TRUE); stopifnot(is.null(attr(s, "status")), any(grepl("S3_LOAD_ORDER_SMOKE_OK", s, fixed = TRUE))); cat("SOURCE_CANDIDATE_OK\\n")'
  EXPECT: SOURCE_CANDIDATE_OK
  CWD: /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS
  EVIDENCE: Candidate b2749ae was checked from a clean source snapshot excluding `.git`, `.unlazy`, and generated `README.html`; full testthat suite 1,226 passed; `R CMD check` Status: OK (0 errors/warnings/notes); pkgdown reported no problems; the explicit-root fresh-process source smoke printed `S3_LOAD_ORDER_SMOKE_OK`. Exact-candidate reviews then found same-moderator prediction and `z` display-scale issues, which are fixed in the current worktree. This evidence does not certify the final candidate; repeat G4 after the next commit. `R CMD build` must use the same explicit snapshot because `.Rbuildignore` is claimed by another lane and the internal gate ledger must not enter a package tarball.

- [ ] G5: Offline paper notes and local release packet identify the frozen candidate and reviewed document versions.
  EVIDENCE: pending. Deferred until G4 passes; do not upload the manuscript, supplement, response letter, or notes.
