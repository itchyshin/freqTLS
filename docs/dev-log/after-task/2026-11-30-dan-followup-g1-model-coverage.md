# After Task: Daniel follow-up G1 model coverage

## Goal

Implement and check explicit left-censored Beta observations and multiple
additive independent `CTmax` random intercepts as follow-up work outside the
frozen 0.2.0 candidate. Keep the Snow-gum comparator and all manuscript files
unchanged.

## Implemented

`fit_tls()` now accepts an explicit Beta censor flag and assay limit. Flagged rows
contribute the log Beta CDF at the supplied limit; exact rows retain their Beta
density. Bootstrap replicates redraw latent proportions and generate new censor
flags. `CTmax` formulas now accept multiple additive independent grouping terms,
each with its own variance. BLUP, confidence interval, and bootstrap paths retain
the separate grouping terms. Other coordinates still accept one grouping factor.

## Mathematical Contract

The mean curve remains the direct-`CTmax`/`z`, single-stage 4PL with the existing
disjoint-bounds asymptotes. For a censored Beta row, the likelihood contribution
is `-log F_Beta(L_i; a_i, b_i)`; an uncensored row contributes
`-log f_Beta(y_i; a_i, b_i)`. For crossed random intercepts,
`CTmax_i = X_CT[i,] beta_CT + sum_j b_{j,g_j(i)}`, with independent
`b_{j,g} ~ N(0, sigma_CTmax,j^2)`. No correlation is estimated.

## Files Changed

Implementation and tests: `R/fit_tls.R`, `R/fit_4pl.R`, `R/standardize_data.R`,
`R/formula.R`, `R/utils.R`, `R/bootstrap.R`, `R/confint.R`, `R/extract.R`,
`R/methods.R`, `R/profile.R`, `R/diagnostics.R`, `src/profile_tls.cpp`,
`src/profile_tls_numeric.h`, `tests/testthat/test-followup-a-censored-beta.R`,
`tests/testthat/test-multiple-ctmax-random-intercepts.R`, and
`tests/testthat/test-random-effects.R`.

Documentation and records: `AGENTS.md`, `SPEC.md`, `README.Rmd`, `ROADMAP.md`,
`NEWS.md`, `docs/design/00-vision.md`, `01-model-and-parameterisation.md`,
`02-family-registry.md`, `03-likelihoods.md`, `08-random-effects.md`,
`46-capability-matrix.md`, `docs/dev-log/decisions.md`,
`docs/dev-log/known-limitations.md`, `docs/dev-log/check-log.md`,
`docs/dev-log/after-task/2026-11-30-dan-followup-g1-model-coverage.md`,
`vignettes/random-effects.Rmd`, `man/fit_tls.Rd`, `man/standardize_data.Rd`,
and `man/tls_bf.Rd`. The follow-up gate and plan are in `.unlazy/`.

The existing `.unlazy/GATES.md` has another lane's edits; it was not changed.

## Checks Run

- `Rscript -e 'devtools::test(filter = "followup-a|multiple-ctmax-random-intercepts|random-effects"); cat("FOLLOWUP_A_MODEL_TESTS_OK\\n")'`
  -> 228 passed, 0 failures, warnings, or skips; printed
  `FOLLOWUP_A_MODEL_TESTS_OK`.
- `Rscript -e 'devtools::test(filter = "revision-likelihood")'` -> 11 passed,
  0 failures, warnings, or skips, including the current #67 regression.
- `Rscript -e 'devtools::document()'` -> exit 0; regenerated `man/tls_bf.Rd`.
- `Rscript -e 'pkgdown::check_pkgdown(); pkgdown::build_site()'` -> exit 0;
  pkgdown reported `No problems found` and finished the site build. Quarto emitted
  existing `--katex` and `--mathjax` deprecation warnings.
- `git diff --check` -> clean.
- `python3 /Users/z3437171/shinichi-brain/tools/slop_check.py /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS/README.Rmd /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS/NEWS.md /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS/docs/dev-log/known-limitations.md /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS/docs/design/00-vision.md /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS/docs/design/01-model-and-parameterisation.md /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS/docs/design/02-family-registry.md /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS/docs/design/03-likelihoods.md /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS/docs/design/08-random-effects.md /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS/docs/design/46-capability-matrix.md /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS/vignettes/random-effects.Rmd`
  -> `FINDINGS: 0`.
- `rg -n 'crossed/nested grouping|second / crossed grouping|at most one intercept term is supported|single random intercepts on \`CTmax\`|one grouping factor per sub-parameter' pkgdown-site`
  -> no stale match in the rendered site.

## Tests Of The Tests

The Beta tests compare compiled likelihood values, gradients, and Hessians with
independent R calculations. They include an underflow tail, high-concentration
symmetric and asymmetric CDF cases, exact-versus-censored path parity, bootstrap
recensoring, malformed inputs, formula and column interfaces, and deterministic
recovery of `CTmax`, `z`, and `phi`. The crossed-effect test generates independent
plant and day deviations, checks separate variance recovery, and exercises BLUP,
confidence interval, and bootstrap paths. Existing random-effects tests retain
the no-effect, single-effect, `log_z`, and shape-effect regressions.

## Consistency Audit

The README, roadmap, NEWS, known-limitations register, capability matrix, SPEC,
AGENTS instructions, family registry, likelihood notes, parameterisation notes,
random-effects design, and random-effects vignette now describe the same scope.
NEWS and the capability inventory identify these as follow-up additions outside
the frozen `549f026384cdab2039b76d6641da1f4e28e2c2df` baseline. The pinned
Snow-gum comparator remains an ordinary Beta model with plant-only grouping; no
detection limit or separate measurement-day variance is attributed to it.
Rendered-site searches found no stale single-grouping claim. `_pkgdown.yml` did
not need navigation changes.

## GitHub Issue Maintenance

Read-only review found issue #67 still open. The `revision-likelihood` regression
passes locally. No comment, mention, assignment, closure, or other GitHub
communication was made under the standing no-contact instruction.

## What Did Not Go Smoothly

The first combined run found that `tls_contrast_refit()` mapped a one-element
factor onto the new empty CTmax SD vector. Changing the no-random-effect map to
an empty factor fixed the failure; the censored-Beta suite then passed. Review
also caught the bootstrap scale label for crossed CTmax SDs; the label now uses
the log scale and has a regression test. The site build still emits Quarto
math-renderer deprecation warnings.

## Team Learning

When a TMB random-effect parameter changes from a scalar to a vector, audit every
alternate `MakeADFun()` construction, especially contrast refits, even if that
refit has no active random effects. For bootstrap outputs, test the reported
transformation scale as well as the percentile values.

## Known Limitations

Both capabilities remain follow-up work and are not part of the frozen 0.2.0
candidate. Multiple intercepts are implemented on `CTmax` only and assume
independent variances. The synthetic variance test does not establish that
Snow-gum's two-level day effect is identifiable. The complete package test suite,
source check, comparator analysis, final frozen-candidate reviews, and release
handoff remain outstanding. Issue #67 remains open because no outside message or
closure was authorized.

## Next Actions

Proceed to group-varying absolute-threshold inversion and bootstrap failure
counts. Keep the manuscript and supplement offline. Repeat all focused tests
after subsequent engine changes, then run the complete local package checks at
the frozen candidate.
