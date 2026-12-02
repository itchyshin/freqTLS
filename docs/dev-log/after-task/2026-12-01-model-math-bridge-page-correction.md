# After Task: Model-Math Bridge Page Correction

## Goal

Correct the model-math vignette's numerical bridge check, then rebuild and inspect the local pkgdown site, including the full page set.

## Implemented

The bridge inversion now uses the fitted reference duration `fit$tref`. A `stopifnot()` assertion requires recovered `CTmax` and `z` to match the fitted values to `1e-10`.

## Mathematical Contract

For midpoint slope `beta1 = -1 / z` and intercept `beta0` at centring temperature `Tbar`, the fitted midpoint is `log10(tref) + (CTmax - Tbar) / z`. Therefore `CTmax = Tbar + (log10(tref) - beta0) / beta1`. The vignette had substituted `log10(1)` while fitting with `tref = 60`; the model implementation and parameterisation were not changed.

## Files Changed

- `vignettes/model-math.Rmd`
- `.unlazy/GATES.md`
- `.unlazy/GATES-followup.md`
- `docs/dev-log/after-task/2026-12-01-model-math-bridge-page-correction.md`

## Checks Run

- `Rscript -e 'devtools::load_all(".", quiet = TRUE); rmarkdown::render("vignettes/model-math.Rmd", output_file = "model-math.html", output_dir = tempfile("model-math-render-"), quiet = TRUE)'` rendered successfully; the assertion passed and the page displayed fitted and recovered `CTmax = 28.81676` and `z = 3.998031`.
- Deterministic old-versus-new bridge calculation printed `OLD_CTMAX=35.92586051 FIT_CTMAX=28.81675603 NEW_CTMAX=28.81675603 FIT_Z=3.99803137 RECOVERED_Z=3.99803137` and `MODEL_MATH_BRIDGE_REGRESSION_OK`.
- `Rscript tools/build-site.R . && python3 tools/check-generated-site.py` exited 0; 104 pages and 107 images passed with `PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`.
- `cd /tmp && python3 /Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-01/capture-site-pages.py` printed `SITE_VISUAL_CAPTURE_OK pages=104 failures=0 min_height=1092 max_height=16425`. All 104 screenshot hashes matched the manifest.
- `cd /tmp && python3 /Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-01/capture-model-math.py` captured the updated page with 43 KaTeX nodes, zero KaTeX errors, no failed requests, and matching fitted and recovered values. The screenshot and updated hash manifest remain in the private evidence directory.
- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'pkgdown::check_pkgdown()' && git diff --check` exited 0; pkgdown reported `No problems found`.
- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(reporter="summary", stop_on_failure=TRUE); chk <- devtools::check(document=FALSE); stopifnot(chk$errors == 0L, chk$warnings == 0L, chk$notes == 0L); cat("CURRENT_SOURCE_FULL_CHECK_OK\\n")'` exited 0. The full test suite reported 1,583 passes, 0 failures, 0 warnings, and 15 skips. `R CMD check --as-cran --no-manual` included a second test run and vignette rebuild and ended `Status: OK`, 0 errors, warnings, or notes. Full log: `/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-01/current-source-full-check.log`.
- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript tools/smoke_installed_s3_load_order.R '/Users/z3437171/Dropbox/Github Local/bayesTLS'` exited 0 with `INSTALLED_S3_LOAD_ORDER_SMOKE_OK` for both package load orders.
- After the evidence and report were committed as `265ada98d9b32fca9c810eccd25049bc50ca04a2`, the exact-commit rerun of the full suite and `devtools::check(document=FALSE)` also exited 0 with `EXACT_COMMIT_FULL_CHECK_OK` and `Status: OK`. The installed S3 load-order smoke was rerun from this exact commit and passed both orders.

## Tests Of The Tests

The prior equation was evaluated with the same deterministic fitted model and recovered `CTmax = 35.92586051`, failing agreement with fitted `CTmax = 28.81675603`. The corrected equation recovered `CTmax = 28.81675603`; `z` matched at `3.99803137`. The vignette's new assertions cover both quantities.

## Consistency Audit

The vignette equation, `predict(..., type = "midpoint")`, and its R bridge code now use the same `tref` term. The generated article matches the corrected source. `docs/dev-log/check-log.md` was not edited because it is modified in the separate integration worktree; exact local gate evidence is recorded in `.unlazy/GATES.md`.

## GitHub Issue Maintenance

No issue action was needed for this documentation calculation. Issue #67 was not changed or discussed in this task; no external communication occurred.

## What Did Not Go Smoothly

The first Playwright invocation inherited the package directory as its import path and could not load `playwright.sync_api`. Running the same capture from `/tmp` avoided that local module-name collision. The first screenshot also blocked the KaTeX CDN, so a targeted capture allowed only that CDN and local files; the resulting page rendered all equations without errors.

## Team Learning

Derive bridge examples from the fitted object's reference-time field and assert the recovered direct parameters. When a static page uses a math CDN, inspect both the offline fallback and a rendered-equation capture.

## Known Limitations

The vignette correction is committed in `265ada98d9b32fca9c810eccd25049bc50ca04a2`, which passed the exact-commit tests, source check, pkgdown, generated-site audit, and load-order smoke. G4 is closed for this source snapshot. Rerun it if later implementation changes alter the candidate. G7 coverage, the private scientific review, and G9 handoff remain open. No manuscript, supplement, response-letter, or reviewer-comment file was opened.

## Next Actions

Finish the remaining package and coverage work, then rerun G4 on one clean candidate SHA before starting the offline paper review.
