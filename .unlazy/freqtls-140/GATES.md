# freqTLS 1.4.0 gates

Baseline merge 9905d316dcce5ccbd4907ed8f1396559598fa25e.
Tree cdfbf4e700b9483462672d00668c459747cc910a matches the December trial merge exactly.
Audit comparator d8f4b120f753f0f2e4badfb6a79f1f1ffda873d7.
Follow-up interface comparator c908218c7fb6e127234d5b3ecb9be19dfc9ce81c.
Preflight reported no foreign lane in the last 12 hours. Scoped lease granted.

- [x] G0: Baseline merge includes both upstream parents and matches the checked December source tree.
  CHECK: git merge-base --is-ancestor 96ceb9b HEAD && git merge-base --is-ancestor cee24d2 HEAD && git diff --quiet 0ce8677 9905d316 && echo BASELINE_TREE_OK
  EXPECT: BASELINE_TREE_OK
  EVIDENCE: exit=0; shell=/bin/sh; cwd=/Users/z3437171/.codex/worktrees/freqtls-140-review/freqTLS; path=8f430fcf85db/40 entries; output=BASELINE_TREE_OK
- [x] G1: Optimizer, censoring, fixed-design and reference-time regressions pass.
  CHECK: Rscript --vanilla -e 'testthat::test_local(filter="review-140-(fit|interface)|followup-a-absolute-thresholds", stop_on_failure=TRUE); cat("FIT_REVIEW_OK\n")'
  EXPECT: FIT_REVIEW_OK
  EVIDENCE: exit=0; shell=/bin/sh; cwd=/Users/z3437171/.codex/worktrees/freqtls-140-review/freqTLS; path=8f430fcf85db/40 entries; output=Run  citation("freqTLS")  for all entries. | Tutorial & online vignette: https://itchyshin.github.io/freqTLS/
- [x] G2: Grouping, prediction, bootstrap, simulator and RNG regressions pass.
  CHECK: Rscript --vanilla -e 'testthat::test_local(filter="review-140-(interface|prediction|bands|simulator|two-stage|aliases)", stop_on_failure=TRUE); cat("INTERFACE_REVIEW_OK\n")'
  EXPECT: INTERFACE_REVIEW_OK
  EVIDENCE: exit=0; shell=/bin/sh; cwd=/Users/z3437171/.codex/worktrees/freqtls-140-review/freqTLS; path=8f430fcf85db/40 entries; output=Run  citation("freqTLS")  for all entries. | Tutorial & online vignette: https://itchyshin.github.io/freqTLS/
- [ ] G3-SITE: All generated pages pass the project site checks.
  CHECK: Rscript --vanilla tools/build-site.R . && python3 tools/check-generated-site.py pkgdown-site
  EXPECT: PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK
- [ ] G3-RIGHTS: The exact source archive inventory matches the rights ledger, with the retired materials absent.
  CHECK: python3 .unlazy/freqtls-140/check-source-archive.py "$HOME/.codex/private/freqtls-140-review/candidate-140/freqTLS_1.4.0.tar.gz"
  EXPECT: FREQTLS_ARCHIVE_INVENTORY_OK
- [ ] G4-LOCAL: The frozen archive passes the full suite, CRAN-mode check, examples, vignettes and manuals.
- [ ] G4-PLATFORMS: Required Windows, Linux and macOS checks verify the frozen archive SHA-256.
- [ ] G5: Independent reviews and all item dispositions identify the exact checked artifact.

See DISPOSITIONS.md for the item-level record.
