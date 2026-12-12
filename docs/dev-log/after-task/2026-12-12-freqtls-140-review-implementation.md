# freqTLS 1.4.0 review implementation

## Goal and implementation

Prepare a combined 1.4.0 source candidate with the changes from Dan's
December review. The clean merge of the 1.3.0 release into December main
has the same tree as the December platform-tested trial merge. The
retired brown-shrimp and life-stage zebrafish inputs were removed in
a separate commit. The version change, new fitting and reporting
behavior, simulation controls and reader migration notes are on the
candidate branch.

The source-level item record is in
`.unlazy/freqtls-140/DISPOSITIONS.md`. It distinguishes tested behavior
from the checks still needed on the exact source archive.

## Mathematical contract

For the relative threshold, moving the reference duration from
(t_0) to (t_1) gives (CTmax(t_1) = CTmax(t_0) -
z\log_{10}(t_1/t_0)). Wald intervals use the joint covariance of the
fitted coordinates. For a supported profile, the reparameterized fit
must recover the original likelihood. Bootstrap estimates use each
refit's own coordinates.

For an absolute target and temperature-varying shapes, the rate-floor
temperature starts at the falling one-hour crossing. The rate
adjustment uses the mean local sensitivity computed from central
differences of the fitted absolute lethal-time curve. The current
implementation searches within the observed assay range.

## Checks and independent review

- `Rscript --vanilla .unlazy/freqtls-140/check-fit-starts.R .` checked
  50 paired default and warm-start fits. All had finite likelihoods
  and positive-definite automatic Hessians. None of the warm starts
  improved the log-likelihood by more than 0.001. Dan's original
  fixture moved from -261.8023 to -123.8381.
- `Rscript --vanilla .unlazy/freqtls-140/check-comparator-designs.R . <library>`
  checked bayesTLS commit d8f4b12 and the follow-up commit c908218.
  The grouped midpoint and all three shape design spans matched in the
  tested two-group example. The check built the bayesTLS formula without
  fitting a posterior.
- Focused tests in `tests/testthat/test-review-140-*.R` covered censoring,
  separate fixed designs, argument migrations, covariance simulation,
  RNG restoration, and direct predictions from bootstrap refits.
- Rose reproduced conflicting group predictions and workflow-wrapper
  errors. Regression tests cover the corrected paths. Fisher checked
  re-referencing, absolute local slopes and bootstrap projections.
  Pat checked the examples for durations and response scales.
- `Rscript --vanilla tools/build-site.R .` and
  `python3 tools/check-generated-site.py pkgdown-site` passed in the
  integration checkout. The audit checked 103 pages and 106 images.
  It preceded the final help corrections, so the site gate needs a
  replay against the frozen source.
- `Rscript .unlazy/freqtls-130/check-recovery.R <results> cee24d283aeae3ec4e6fd6c913268698f5af089d`
  recounted the historical recovery evidence. The result belongs to
  the 1.3.0 source. It does not certify the 1.4.0 candidate.

## Remaining release evidence

Run the frozen archive's checks and record its source commit, checksum,
platform results and any check notes. Review the recorded differences in
unsupported random effects, threshold searches and prior-specific
inference before handoff. CRAN and external release actions are on hold.
No manuscript or revision file is part of this package work.
