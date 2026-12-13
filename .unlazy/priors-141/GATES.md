# 1.4.1 priors
- [ ] G0 pin verified base and inspect prior-free fixtures
  CHECK: git merge-base --is-ancestor 9c7f0c6 HEAD && echo PRIOR_BASE_OK
  EXPECT: PRIOR_BASE_OK
- [ ] G1/G2 numerical, interface and inference contract
  CHECK: Rscript --vanilla -e 'testthat::test_local(filter="fixed-effect-priors", stop_on_failure=TRUE); cat("PRIORS_CONTRACT_OK\n")'
  EXPECT: PRIORS_CONTRACT_OK
- [ ] G3 full site
  CHECK: Rscript --vanilla tools/build-site.R . && python3 tools/check-generated-site.py pkgdown-site
  EXPECT: PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK
- [ ] G4 frozen archive
  CHECK: R CMD check --as-cran --run-donttest freqTLS_1.4.1.tar.gz
  EXPECT: Status: OK
