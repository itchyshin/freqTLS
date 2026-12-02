# After Task: Reject unsupported optimizer controls and validate the rendered reference pages

## 1. Goal

Make the frequentist fit APIs fail clearly when callers pass Bayesian-only or unknown optimizer controls.

## 2. Implemented

Added shared validation for `fit_tls()` and `fit_4pl()`. It rejects HMC-only controls (`adapt_delta`, `max_treedepth`), unknown control names, malformed `trace`, and unrecognized `nlminb` settings instead of allowing them to be silently ignored. Documented accepted controls and added regressions for supported and rejected values. Moving the coverage helper into `R/coverage_checks.R` makes it available in source archives; the coverage runner now sources and fingerprints that packaged helper. Documented `quiet` on `fit_4pl()`.

The visual reference audit also found raw `\\deqn{}` markup on the `derive_lt()`, `derive_ctmax()`, and `derive_tcrit()` help pages. Their help equations now render as readable R notation. No model equation or implementation changed. No manuscript, supplement, response-letter, reviewer-comment, or related review files were opened or moved.

## 3a. Decisions and Rejected Alternatives

Kept the documented `nlminb` optimizer interface and added fail-fast validation. Did not emulate Bayesian controls in the frequentist optimizer. Assumption: callers use named optimizer settings; unnamed list entries are rejected by validation.

## 4. Files Touched

- `R/coverage_checks.R`
- `R/fit_engine.R`
- `R/predict.R`
- `data-raw/re-interval-coverage-study.R`
- `tools/interval-coverage-checks.R` (removed; helper moved into package source)
- `R/fit_4pl.R`
- `R/fit_tls.R`
- `tests/testthat/test-followup-b-fit4pl-compat.R`
- `man/fit_4pl.Rd`
- `man/fit_tls.Rd`
- `NEWS.md`
- `.unlazy/PLAN-followup.md`
- `.unlazy/GATES-followup.md`
- `.unlazy/GATES.md`
- `docs/dev-log/after-task/2026-12-02-fit-control-compatibility.md`

## 5. Checks Run

The targeted regression was first run before the guard and failed on four missing error expectations; a nested `adapt_delta` was also silently ignored with a warning. The focused `followup-b-fit4pl-compat` tests passed after correction. The complete testthat suite then passed on the dirty snapshot, and `devtools::check(document = FALSE)` completed with `Status: OK` (zero errors, warnings, notes) after the coverage-helper move and `quiet` documentation fix. `pkgdown::check_pkgdown()` reported no problems; the sanitized local site build and generated-site checker passed at 104 HTML pages and 107 images. A fresh offline browser capture covered all 104 pages with zero failures. Visual inspection confirmed the three corrected equations render as inline R notation. `fit_tls()` now documents validated optimizer controls. The remaining changed screenshot paths were reference redirects (`binomial_tls`, `get_tcrit_draws`, `nobs.profile_tls`) or the expected `fit_tls()` control text change; their rendered pages are coherent. Both changed Rd topics passed `tools::checkRd()` at the control-validation checkpoint; the three equation Rd topics passed after the rendering correction. `git diff --check` passed.

## 6. Tests Of The Tests

The focused test failed before the fix on the exact unsupported-control cases and passed after the shared guard. It covers `adapt_delta`, `max_treedepth`, unknown controls, invalid nested optimizer settings, a valid `iter.max`, malformed trace values, and direct `fit_tls()` use. The source archive check confirms the coverage helper is present in the built package. Browser evidence is local and offline at `/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-final-doc-render/fullpage/`.

## 7a. Issue Ledger

Resolved: recognized Bayesian-only optimizer controls were silently ignored by `fit_4pl()` and could pass through `fit_tls()`. No GitHub issue was created or updated; public communication is not authorized.

## 8. Consistency Audit

Checked both public entry points that accept optimizer controls, their roxygen and generated Rd pages, test coverage, and NEWS. Corrected the mortality comparator note in the private follow-up plan: the local pinned source is bayesTLS 1.0.0 at `422acecd61606b2d2314c2cecbe83ca61279a0f3`, not 1.3.0; it is 355 commits behind GitHub main, so it does not establish parity with later revisions.

## 9. What Did Not Go Smoothly

The closeout helper resolved a relative output path into the Shinichi brain instead of this worktree. I removed the generated placeholder immediately and wrote the report in the repository. No manuscript or review material was accessed or moved.

## 10. Known Residuals

The current candidate is still dirty and not frozen. Exact-candidate G4/G5 evidence, complete follow-up coverage evidence, and independent final reviews remain open. The pinned bayesTLS comparison is narrow and should not be described as current-main parity. Visual verification covers the local 0.2.0 site snapshot; it does not establish a deployed-site check.

## 11. Team Learning

Memory receipt: loaded the canonical operating contract, efficiency protocol, project instructions, SPEC, and after-task protocol; the route tool found no LOAD-FIRST manifest for this worktree. The work applied the fail-closed ownership and exact-source evidence rules.

Golden Set: not run; this optimizer-control guard is outside the Golden Set's targeted mistake classes.

## 12. Cross-Product Coverage

Covers: `fit_tls()` and the `fit_4pl()` compatibility facade, including accepted `nlminb` settings and rejection of Bayesian-only controls; package-source availability of the coverage helper; and rendered help for `derive_lt()`, `derive_ctmax()`, and `derive_tcrit()`.

Does NOT cover: Bayesian `bayesTLS` control semantics, every possible optimizer backend, or behavior in a frozen candidate; these results apply to a dirty source snapshot, not a frozen release candidate.
