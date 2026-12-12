# Gates for the freqTLS 1.3.0 review candidate

Base: 493ea300d448e79b8f86360b8534b49b86d51d73
Comparator: bayesTLS 1.3.0, SHA-256 e300803f57b5bf2300020fe25f04a7e797db4ff804e3130dd0844275d6c64f3a
Finish with a private handoff to Dan after reviews. No CRAN submission.

- [x] G0: The base, comparator, ownership, and installed 0.2.0 control are recorded.
  EVIDENCE: Base SHA confirmed clean in the managed worktree before edits; live scoped lease codex:freqtls-130-candidate granted. PR #66 overlaps only its own check-log and edge-test paths. On arm64 macOS with R 4.6.0, installed CRAN freqTLS 0.2.0 returned finite logLik for the independent CTmax intercept (six simulated colonies, seed 1), and the otherwise identical gr(colony, cov = A) formula raised the expected named R error. Verified bayesTLS 1.3.0 tarball SHA-256 above against the CRAN download and saved comparator.

- [ ] G1: Covariance input and objective oracles pass.
  CHECK: Rscript --vanilla -e 'testthat::test_local(filter = "covariance-contract|covariance-numerics", stop_on_failure = TRUE); cat("COVARIANCE_CONTRACT_OK\n")'
  EXPECT: COVARIANCE_CONTRACT_OK
  EVIDENCE: pending

- [ ] G2: Prediction and bootstrap oracles pass.
  CHECK: Rscript --vanilla -e 'testthat::test_local(filter = "covariance-prediction|covariance-bootstrap", stop_on_failure = TRUE); cat("COVARIANCE_PREDICTION_BOOTSTRAP_OK\n")'
  EXPECT: COVARIANCE_PREDICTION_BOOTSTRAP_OK
  EVIDENCE: pending

- [ ] G3: Both 200-replicate recovery scenarios and the matched bayesTLS comparison meet the approved thresholds on the candidate.
  EVIDENCE: pending

- [ ] G4: The frozen tarball passes full package, platform and pkgdown checks and independent math, inference, usability and release reviews.
  EVIDENCE: pending

- [ ] G5: Dan receives the exact candidate with SHA, checksum and review summary in the existing private thread.
  EVIDENCE: pending
