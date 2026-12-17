# 1.4.1 priors
- [ ] G0: Pin verified base and inspect prior-free fixtures
  CHECK: git merge-base --is-ancestor 9c7f0c6 HEAD && echo PRIOR_BASE_OK
  EXPECT: PRIOR_BASE_OK
- [ ] G1-G2: Numerical, interface and inference contract
  CHECK: Rscript --vanilla -e 'testthat::test_local(filter="fixed-effect-priors", stop_on_failure=TRUE); cat("PRIORS_CONTRACT_OK\n")'
  EXPECT: PRIORS_CONTRACT_OK
- [ ] G3: Full site
  CHECK: Rscript --vanilla tools/build-site.R . && python3 tools/check-generated-site.py pkgdown-site
  EXPECT: PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK
- [ ] G4: Frozen archive
  CHECK: cd "$HOME/.codex/private/freqtls-141-priors/final" && shasum -a 256 -c artifact.sha256 && env -u DISPLAY R_RD4PDF=hyper R CMD check --as-cran --run-donttest freqTLS_1.4.1.tar.gz
  EXPECT: Status: OK
- [ ] G5: Hosted Windows, Intel macOS, Linux Clang and sanitizer results
  MANUAL: Open the four terminal job logs. Verify the final archive checksum, source, platform, R check status and each note.
