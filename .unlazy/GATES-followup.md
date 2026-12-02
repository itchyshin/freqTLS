# Daniel package follow-up acceptance gates

Baseline candidate: `549f026384cdab2039b76d6641da1f4e28e2c2df`.
Branch: `codex/freqtls-020-correctness`.
Follow-up scope is in `.unlazy/PLAN-followup.md`. Manuscript-related files stay
outside the repository and offline.

- [x] G0: Current candidate, worktree, and path lease are verified.
  CHECK: test "$(git branch --show-current)" = "codex/freqtls-020-correctness" && test "$(git rev-parse HEAD)" = "549f026384cdab2039b76d6641da1f4e28e2c2df" && LANE_ID=codex:freqtls-020-correctness /Users/z3437171/shinichi-brain/tools/lane_lease.sh --list freqTLS | grep -q "codex:freqtls-020-correctness" && printf 'G0_CANDIDATE_AND_LEASE_OK\\n'
  EXPECT: G0_CANDIDATE_AND_LEASE_OK
  EVIDENCE: previous lane claim superseded on 2026-12-01 after the source-path lease transfer; the current owner and expanded path list are recorded below.

- [x] G1: Left-censored Beta keeps the uncensored density exact, matches independent log-CDF values and AD derivatives across central/tail/underflow cases, regenerates censor flags in bootstrap refits, and has malformed-input tests; multiple random intercepts have focused deterministic recovery tests.
  CHECK: Rscript -e 'devtools::test()'
  EXPECT: [ FAIL 0 | WARN 0 | SKIP 0 | PASS 1624 ]
  EVIDENCE: exit=0; R 4.6.0; duration=214.2s; the full candidate suite included the censored-Beta likelihood and multiple-random-intercept recovery and failure-path tests.
  CURRENT SNAPSHOT FULL SUITE CHECK: `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test()'`
  CURRENT SNAPSHOT FULL SUITE EVIDENCE: exit=0; R 4.6.0, Darwin 25.6.0 arm64; 213.1 s; `[ FAIL 0 | WARN 0 | SKIP 0 | PASS 1636 ]`. This used the current dirty worktree and is diagnostic evidence only; G5 still requires a rerun on the frozen candidate.
  ADDITIONAL CHECK: `git diff --check && Rscript -e 'devtools::test(filter = "doc-consistency|plot-duration-units|methods|multiple-ctmax-random-intercepts", reporter = "summary")'`
  ADDITIONAL EVIDENCE: exit=0 on R 4.6.0 macOS arm64; documentation consistency, invalid-Hessian Wald limits, aliased/reordered CTmax grouping partitions, and minute-valued workflow plot labels passed. The original exact-candidate full suite still needs a rerun after integration.

- [x] G2: Group-varying absolute thresholds invert temperature-varying shapes correctly and count unusable bootstrap replicates.
  CHECK: Rscript -e 'devtools::test(filter = "followup-a-absolute-thresholds|extract-tdt|shape-continuous", stop_on_failure = TRUE); cat("FOLLOWUP_A_THRESHOLD_TESTS_OK\n")'
  EXPECT: FOLLOWUP_A_THRESHOLD_TESTS_OK
  EVIDENCE: The original combined run exited 0 on the recorded 37-file snapshot. The exact focused rerun `Rscript -e 'testthat::test_local(filter = "followup-a-absolute-thresholds", stop_on_failure = TRUE)'` exited 0 on R 4.6.0, Darwin 25.6.0 arm64 with `[ FAIL 0 | WARN 0 | SKIP 0 | PASS 33 ]`; it covers crossed `group:site` `CTmax` cells with a source-group shape predictor through `derive_ctmax()`, `derive_tcrit()`, and bootstrap extraction. The captured fit summary notes that `T_crit` assumes a lethal endpoint; for sublethal data its steeper `z` makes it implausibly low.

- [x] G3: Fixed-asymptote 2PL configurations fit and preserve default 4PL behavior.
  CHECK: Rscript -e 'devtools::test(filter = "followup-a-2pl|fit-4pl|shape-continuous", stop_on_failure = TRUE); cat("FOLLOWUP_A_2PL_TESTS_OK\\n")'
  EXPECT: FOLLOWUP_A_2PL_TESTS_OK
  EVIDENCE: exit=0; shell=/bin/sh; cwd=/Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS; path=3eac0f0649da/37 entries; output=logLik -233.2 | df 5 | AIC 476.4 | `T_crit` assumes a lethal endpoint; for sublethal data its steeper `z` makes it implausibly low.

- [x] G4: Compatibility APIs, recognized Bayesian-only arguments, `proportion_eps`, rounding, plotting, heat-injury arguments, and installed S3 dispatch match the documented decisions.
  CHECK: Rscript -e 'testthat::test_local(filter = "followup-b", stop_on_failure = TRUE); cat("FOLLOWUP_B_API_TESTS_OK\n")' && Rscript tools/smoke_installed_s3_load_order.R "$HOME/Dropbox/Github Local/bayesTLS"
  EXPECT: INSTALLED_S3_LOAD_ORDER_SMOKE_OK
  EVIDENCE: exit=0; R 4.6.0 macOS arm64; followup-b passed 136 assertions with no failures, warnings, or skips; installed S3 dispatch passed in both load orders against local bayesTLS 1.0.0.
  CURRENT DIRTY-SNAPSHOT INSTALLED SMOKE: `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript tools/smoke_installed_s3_load_order.R "/Users/z3437171/Dropbox/Github Local/bayesTLS"` exited 0 on local R 4.6.0 macOS arm64 at HEAD `549f026384cdab2039b76d6641da1f4e28e2c2df`; both fresh-session markers appeared (`INSTALLED_LOAD_ORDER_OK: bayesTLS-first`, `INSTALLED_LOAD_ORDER_OK: freqTLS-first`) and the final `INSTALLED_S3_LOAD_ORDER_SMOKE_OK` marker was present. It installed freqTLS 0.2.0 into a temporary library and compared against bayesTLS 1.0.0.
  FULL DIRTY-SNAPSHOT SUITE: `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(reporter = "summary")'` exited 0 with `══ DONE ══` on local macOS arm64 under R 4.6.0, based at HEAD `549f026384cdab2039b76d6641da1f4e28e2c2df`; elapsed about 2m45s. The suite covered all package test files, including follow-up A/B, duration-unit, Hessian, and grouped-random-intercept regressions. Tracked-diff SHA-256 and untracked-file SHA-256 matched before and after the run (`f5146b53cd22c30d36206a677678419f6a423a4fc87bffe4a3208ed12ed77672`; `1662366e891f7645af444b9444e5cd1ea19aed8ddbc081e5df421bfc53d618aa`; 29 untracked files), so the tested dirty snapshot remained unchanged. This does not close G4/G5: the exact frozen candidate still needs installed-package, source-build, and `R CMD check` evidence.
  ADDITIONAL CHECK: `Rscript -e 'devtools::test(filter = "heat-injury", reporter = "summary")'`
  ADDITIONAL EVIDENCE: exit=0 on R 4.6.0 macOS arm64; heat-injury API, unit-conversion, and prediction tests passed, including automatic minute/hour axis labels for the `fit_4pl()` workflow.
  HELP CHECK: `Rscript -e 'for (f in c("man/tls_bf.Rd", "man/plot_tdt_curve.Rd", "man/plot_survival_curves.Rd", "man/plot_survival_surface.Rd", "man/plot_heat_injury.Rd")) { invisible(tools::checkRd(f)); cat(basename(f), "RD_OK\\n") }'`
  HELP EVIDENCE: exit=0; all five changed Rd topics parsed and passed `tools::checkRd()`.
  ADDITIONAL CHECK: `Rscript -e 'topics <- sort(list.files("man", pattern = "[.]Rd$", full.names = TRUE)); errors <- lapply(topics, function(f) tryCatch({tools::checkRd(f); NULL}, error = function(e) paste(basename(f), conditionMessage(e)))); errors <- unlist(errors); if (length(errors)) {cat(paste(errors, collapse="\\n"), "\\n"); quit(status=1)}; cat(sprintf("ALL_RD_TOPICS_OK: %d\\n", length(topics)))'`
  ADDITIONAL EVIDENCE: exit=0 on R 4.6.0; all 58 reference topics passed `tools::checkRd()`.
  STATIC PKGDOWN CHECK: `Rscript -e 'pkgdown::check_pkgdown()'`
  STATIC PKGDOWN EVIDENCE: exit=0; `No problems found.` Pandoc emitted the existing deprecated `--katex` notices. This check does not replace the rebuilt-site and all-page accessibility audit below.

- [x] G5: The current implementation passes a full source-package check.
  CHECK: Rscript -e 'devtools::check()'
  EXPECT: Status: OK
  EVIDENCE: Frozen package source commit `1d5b9f5570f8a251cca4a5c551756368be6b9436` passed the full package tests and source check. The exact source archive `/Users/z3437171/.codex/evidence/freqtls-coverage-2026-12-01/final-1d5b9f/freqTLS_0.2.0.tar.gz` (SHA-256 `20e169eafd4ffd5eac841e79323acae1e1698214bea82ca6d4542ae729388bfb`) passed `R CMD check --as-cran --no-manual`: `Status: OK`, 0 errors, warnings, or notes. Testthat reported 1,583 passes and 15 skips within the archived check. Saved check log: `/Users/z3437171/.codex/evidence/freqtls-coverage-2026-12-01/final-1d5b9f/R-CMD-check.log`.
  HISTORICAL PRIOR-CANDIDATE EVIDENCE: exit=0; shell=/bin/zsh; cwd=/Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS; R=4.6.0 macOS arm64; elapsed=4m49.5s; output=0 errors, 0 warnings, 0 notes. Superseded by the exact `1d5b9f` source and archive checks recorded below.
  CURRENT DIRTY-SNAPSHOT EVIDENCE: `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::check(document = FALSE)'` exited 0 on R 4.6.0, macOS arm64, at HEAD `549f026384cdab2039b76d6641da1f4e28e2c2df`; elapsed 4m48.7s; result `0 errors | 0 warnings | 0 notes`. Package build, installation, examples, full test suite, and vignette rebuild passed. Tracked-diff and untracked-file hashes matched before and after (`f5146b53cd22c30d36206a677678419f6a423a4fc87bffe4a3208ed12ed77672`; `6f013f1eaafb950f3e6e78e7e839f0a1cc729de0a487636b2b005f6ae1db09fb`; 29 untracked files). This remains dirty-snapshot evidence; rerun the standard exact-candidate check after the remaining inference changes and freeze.

- [x] G6: The deployment-safe pkgdown build passes a complete HTML, local-link, fragment, image-alt, title, internal-page, and discovery-index check.
  CHECK: Rscript -e 'pkgdown::check_pkgdown()' && Rscript tools/build-site.R && python3 tools/check-generated-site.py
  EXPECT: PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK
  EVIDENCE: For package source commit `3a8088f986f34afab6af66518d0d120935dd9d3c`, `pkgdown::check_pkgdown()` reported no problems; the regenerated site contains 104 HTML pages and 107 images and passed `PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`; 104/104 pages captured with zero visual failures; the bounded stale-wording search returned no matches. The only later source change through `1d5b9f5570f8a251cca4a5c551756368be6b9436` corrects a test fixture; package and documentation sources are unchanged, so the site evidence remains valid for that candidate. Exact build logs are in the private final-3a8088f evidence directory.
  PRIOR CANDIDATE EVIDENCE: exit=0; shell=/bin/zsh; cwd=/Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS; output=HTML_PAGES=104 | IMAGES_CHECKED=107 | PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK; internal AGENTS, CLAUDE, and SPEC pages removed; missing example-figure alt text filled in 6 reference pages; pkgdown reported no problems. Plotting help examples and reference text changed afterward.
  CURRENT DIRTY-SNAPSHOT EVIDENCE: `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript tools/build-site.R .` exited 0 on 2026-12-01 after the plot and heat-injury example corrections. `Rscript -e 'pkgdown::check_pkgdown()'` exited 0 with `No problems found.`; `python3 tools/check-generated-site.py` exited 0 with `HTML_PAGES=104`, `IMAGES_CHECKED=107`, `PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`. The five updated reference images were inspected after this full build; minute labels, `tref = 60`, and Confidence Eye labels are consistent. Re-run on frozen candidate; G6 remains open.
  SITE-WIDE STALE-WORDING SEARCH: `rg -n -i -e 'one random intercept' -e 'custom.{0,40}bounds.{0,30}not supported' -e 'bounds.{0,30}not supported' -e 'planned.{0,40}(trace|heat injury|repair)' -e 'in the data.{0,40}duration unit' -e 'Edgeworth' -e 'prefer.{0,40}bootstrap.{0,40}groups' -e 'bootstrap.{0,40}better.{0,40}groups' pkgdown-site` found one remaining minute-unit guidance hit in `reference/predict_survival_curves.html` and its text source: “in the data's duration unit”. This page is owned by the active `codex:freqtls-full-dan` lease. Update the source documentation to state minutes for standardized fits and give a one-/four-hour example (`60`, `240`) after handoff; do not patch generated HTML directly.
  LATEST README FOLLOW-UP EVIDENCE: On local macOS arm64 at HEAD `549f026384cdab2039b76d6641da1f4e28e2c2df`, `Rscript -e 'rmarkdown::render("README.Rmd", output_file = "README.md", quiet = TRUE)' && env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript tools/build-site.R . && python3 tools/check-generated-site.py && Rscript -e 'pkgdown::check_pkgdown()' && git diff --check` exited 0. Result: `HTML_PAGES=104`, `IMAGES_CHECKED=107`, `PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`, and `No problems found.`; the README grouped-shape figure was visually inspected after the rebuild, and its adjacent prose now states that its direct `fit_tls()` data scale and `tref=60` are minutes. The run took about 6.5 minutes. This is dirty-worktree evidence; freeze and repeat the full candidate gates before closing G6.
  FOCUSED HELP EXAMPLE EVIDENCE: the exact invocation was `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript - <<'RS'` followed by `devtools::load_all(quiet = TRUE)`, a loop over `plot_confidence_eye`, `plot_survival_curves`, `plot_tdt_curve`, `plot_survival_surface`, `predict_heat_injury`, `heat_injury_envelope`, and `plot_heat_injury` calling `pkgload::run_example(file.path("man", paste0(topic, ".Rd")), quiet = TRUE)`, then `cat("SELECTED_EXAMPLES_OK\n")` and `RS`. It exited 0 with `SELECTED_EXAMPLES_OK`. `tools::checkRd()` also passed those seven Rd files (`SELECTED_RD_TOPICS_OK`). The source and Rd examples now use simulated durations of 30–480 minutes, `tref = 60`, and minute units consistently. This does not close G6 or replace the full candidate check. The shared `check-log.md` entry is pending resolution of its active PR #66 overlap; no PR #66 file was edited.

- [ ] G7: The full few-group Wald/profile/bootstrap comparison is complete, tied to the exact loaded candidate runtime, and statistically reviewed. Require all five group counts (3, 5, 8, 14, 30), all 220 unique replicate datasets per count, and exactly five requested rows per dataset: CTmax Wald/profile/bootstrap and sigma_CTmax Wald/bootstrap (5,500 rows total). Check the seed schedule, minute units and one-hour reference, nboot=199, npoints=20, method returned versus requested, interval-availability/status agreement, and bootstrap success/failure reconciliation. Summaries must retain the requested denominator, coverage denominator, failed fits, unavailable intervals, and fallback counts; no coverage claim may hide failed methods.
  CHECK: Rscript tools/check-interval-coverage-results.R "$FREQTLS_INTERVAL_COVERAGE_OUT" "$FREQTLS_CANDIDATE_SHA" "$PWD"
  EXPECT: RE_INTERVAL_COVERAGE_FULL_CANDIDATE_OK with no missing or duplicate design/method rows, no unreported fallback, and reviewed coverage plus failure summaries.
  VERIFIER EVIDENCE: `Rscript -e 'invisible(parse("tools/check-interval-coverage-results.R")); cat("COVERAGE_VERIFIER_PARSE_OK\n")'` exited 0. The negative pilot check `Rscript tools/check-interval-coverage-results.R /tmp/freqtls-re-interval-pilot-147e15e8b640f.rds 549f026384cdab2039b76d6641da1f4e28e2c2df "$PWD"` exited 1 as expected because pilot metadata lacks candidate/runtime provenance; the pilot cannot pass G7.
  BLOCKER: The current runner does not record the loaded package path or compiled DLL identity, and its resume metadata does not bind checkpoints to the loaded runtime. Hashing source files while library(freqTLS) can load a different installed DLL is not candidate provenance. Update the runner and its resume checks before launching a candidate-qualified full run. The legacy Nibi job predates the current Wald routing and unit/count fields; audit its saved method behavior against the current source before using it, and never substitute its partial progress for G7.
  CURRENT AUDIT: The verifier now explicitly requires `loaded_package_path`, `loaded_dll_sha256`, `tmb_version`, and `runtime_identity_sha256` in final metadata and matches the checkpoint runtime identity. The runner's current output metadata and checkpoints omit all four; it calls `pkgload::load_all()` but does not record the loaded namespace path or DLL. Therefore no output from this runner version can pass G7 even if the row count is complete. The Nibi job 29159722 remains RUNNING at 03:05:31 elapsed on 2026-12-01 UTC; it is legacy-only evidence and is not being stopped or counted toward G7.
  LIVE STATUS RECHECK: `python3 /Users/z3437171/shinichi-brain/tools/sim_meter.py status --json` reported job `freqTLS-interval-coverage` on Nibi reachable/live at 304.9 of 900 estimated minutes, with no completed Slurm job recorded by the meter (`done=0/1`). The meter has no per-replicate output path for this scalar legacy job, so this is not a measure of replicate progress. Do not stop it or launch a duplicate; keep it as legacy-only evidence and inspect its eventual artifact/method behavior before any use.
  LATEST LIVE POLL: At 2026-12-01 07:44 UTC, the existing Nibi ControlMaster connection confirmed Slurm job `29159722` RUNNING at 05:44:52 elapsed of 15:00:00 requested (`squeue` and `sacct`); stdout reached `groups=14 replicate=132/220`, with `pdHess=TRUE`, at 344.7 minutes. This is a verified wait on the existing job, not candidate-qualified G7 evidence: the old runner lacks current runtime provenance and method/status checks. Leave it running and do not launch a duplicate.
  LATER LIVE POLL: At 2026-12-01 08:06 UTC, the same ControlMaster confirmed job `29159722` still RUNNING at 06:07:10 of 15:00:00. Stdout advanced through `groups=14 replicate=156/220`, with `fitted=TRUE` and `pdHess=TRUE` at 366.7 minutes. It remains legacy-only and is not candidate-qualified G7 evidence.
  CURRENT LIVE POLL: At 2026-12-01 08:09 UTC, Slurm still reported job `29159722` RUNNING at 06:09:25 of 15:00:00. Stdout advanced through `groups=14 replicate=158/220`, with `fitted=TRUE` and `pdHess=TRUE` at 368.5 minutes. It remains legacy-only and is not candidate-qualified G7 evidence.
  PARTIAL EVIDENCE: The local pilot completed in 9.38 minutes; all 10 fits had positive-definite Hessians and all 49 bootstrap refits succeeded per fit. The checkpoint smoke stopped and resumed successfully with matching runner/source fingerprints, producing 10 interval rows with all 20 bootstrap refits successful; negative checks rejected package-tree output and a stale runner fingerprint. These are timing/plumbing checks only. Legacy Nibi job 29159722 completed all 220 five-group replicates and had reached 6/220 in the eight-group cell after 119.7 minutes; every observed fit converged with a positive-definite Hessian. It is still non-checkpointed and has no final artifact until all cells finish. The full suite passed 1,624 assertions with no failures, warnings, or skips. G7 remains open, and no interval default may change before this gate and Fisher review pass.

- [ ] G8: After package implementation and candidate verification, privately review Daniel's latest response letter and tracked manuscript, then the supplement sections requested for the revision. Start with §§5 and 5.1 (midpoint identities, both Weibull inflection offsets, four hazards, time-rescaling/proportional-hazards claims, and changing-temperature integration); check §11 against the paired ELPD differences and standard errors; reproduce the matched aphid §17 comparison; independently derive §18 absolute-threshold corrections; and reproduce the §11.5 fixed-asymptote 2PL comparator. Keep source pins and notes local, outside public repositories, until separately authorized.
  EVIDENCE: deferred until package implementation is complete, following Shinichi's instruction. No manuscript, supplement, response-letter, or reviewer-comment file has been opened for this phase. These materials must remain offline and outside public repositories; no web upload, GitHub communication, or handoff to Daniel is authorized.

- [ ] G9: Freeze one exact candidate only after every package gate and independent code/math/user review refers to its SHA. Record candidate SHA, source tarball checksum, complete local check logs, site audit scope, after-task report, and the private supplement/source pin in a local handoff packet. Record tag, CRAN, GitHub, and coauthor-delivery states separately; none is implied by this local packet.
  EVIDENCE: pending exact-candidate rechecks, remaining inference fixes, the private paper review, and candidate freeze. Public tagging, CRAN submission, GitHub communication, and sending materials to Daniel require their separate approvals.

## Independent review findings (2026-12-01)

The current dirty snapshot has conditional Fisher, Pat, and Rose reviews. These
are actionable findings, not sign-offs on a frozen candidate. Their source
files overlap the active `codex:freqtls-full-dan` lease; do not edit those paths
until that lane releases them.

- Censored Beta fitting rejects flagged placeholders above their censor limit,
  and bootstrap draws are re-censored at the declared limits. A remaining
  inconsistency is that exact rows below a supplied limit are still accepted;
  diagnostics inspect exact values but do not use censored limits to identify
  possible threshold crossings, and all-censored data can emit no response-
  adequacy code. Reconcile the observation rule across fitting, bootstrap, and
  diagnostics; add mixed and all-censored regressions. Files: `R/fit_tls.R`,
  `R/bootstrap.R`, `R/diagnostics.R`,
  `tests/testthat/test-followup-a-censored-beta.R`.
- **Hessian extraction safeguard verified on the dirty snapshot:** the shared
  Wald extractor withholds limits when `pdHess` is false, even if optimizer
  code is zero. The regression covers `tidy_parameters()`, `get_ctmax()`,
  `get_z()`, `get_shape()`, and `tdt_parameter_table()`; the focused methods
  and alias-partition tests passed, as did the full package test suite.
  Recheck on the frozen candidate before sign-off.
- Bent-curve absolute-threshold extraction currently permits percentile limits
  with only two usable draws (`sum(ct_valid) >= 2`). It must count usable and
  failed inversions and withhold nominal limits when too few requested draws
  invert successfully. File: `R/extract_tdt.R`.
- Shape-slope profile routing is implemented for fixed-effect fits, but the
  random-effects branch dispatches before that routing. Reproduce the reported
  `log_k ~ temp_c` plus random-intercept request and the fixed `low:B` label
  case; route unsupported shape coefficients to link-scale Wald and verify
  target-specific labels. Files: `R/confint.R`, `R/profile.R`.
- **Equivalent random-intercept partitions verified on the dirty snapshot:**
  `tls_same_partition()` rejects differently named columns that encode the
  same groups. The dedicated regression passed 18 assertions, and it passed
  again in the complete local suite. Recheck on the frozen candidate.
- Fixed asymptote validation still applies free-band checks unconditionally.
  Verify that two ordered fixed values such as `low = 0.61`, `up = 0.84` are
  accepted when they satisfy the selected bounds, while a free asymptote remains
  in its disjoint band. File: `R/fit_tls.R`.
- User guidance still needs a focused review for minute-valued prediction
  durations, fit-type-specific profile fallback, and few-group interval claims
  pending G7. Relevant leased files include `R/predict_survival_curves.R`,
  `R/confint.R`, `R/diagnostics.R`, and `vignettes/random-effects.Rmd`.
  `tidy_parameters()`, `get_ctmax()`, `get_z()`, `get_shape()`, and
  `tdt_parameter_table()` on a fit whose optimizer code is successful but whose
  Hessian is flagged non-positive-definite. The focused methods regression and
  alias-partition regression passed together with
  `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(filter = "methods|multiple-ctmax-random-intercepts", reporter = "summary")'`
  (exit 0, local macOS arm64, dirty snapshot based at
  `549f026384cdab2039b76d6641da1f4e28e2c2df`). A focused standalone run of
  `multiple-ctmax-random-intercepts` also passed (exit 0). Frozen-candidate
  verification remains open.
- Bent-curve absolute-threshold extraction can report nominal percentile limits
  from only two usable draws when most requested inversions fail. Preserve
  usable/failed counts and withhold unstable limits. File: `R/extract_tdt.R`.
- Profile summaries misroute some shape coefficients as groups, and `low`
  fixed-effect profiles can use `CTmax` group labels. Route general shape
  slopes to link-scale Wald and resolve target-specific labels. Files:
  `R/confint.R`, `R/profile.R`.
- Formula validation accepts equivalent random-effect partitions under
  different column names, and fixed ordered asymptotes can be rejected by a
  bound check on free `up`. Files: `R/formula.R`, `R/fit_tls.R`.
- User guidance should state prediction durations in minutes, qualify profile
  fallback by fit type, and avoid claiming that bootstrap is established as
  better for few groups before G7. Files include `R/predict_survival_curves.R`,
  `R/confint.R`, `R/diagnostics.R`, and `vignettes/random-effects.Rmd`.

Fisher also verified profile equivariance in fixed-effect and six-group
fixtures, zero deviance at the MLE, and the pinned aphid comparison (maximum
`CTmax` difference 0.04259915 °C; maximum interval-width difference 3.242459%).
These results do not replace G7 or the latest private supplement comparison.
Pat's workflow review is provisional on the dirty tree. G4, G5, G6, G7, G8,
and G9 remain open.

## All-page documentation sweep (2026-12-01)

The generated-site search
`rg -n -i -e 'planned' -e 'not implemented' -e 'not supported' -e 'only one random intercept' -e 'one random intercept per' -e 'Edgeworth' -e 'prefer.*bootstrap' -e 'bootstrap.*preferred' -e 'bootstrap.*under.?cover' -e 'Wald.*under.?state' -e 'under.?state.*Wald' -e 'data.s duration unit' pkgdown-site --glob '*.html' --glob '*.md' --glob '*.xml'`
found these remaining review targets on the built 104-page site:

- `reference/predict_survival_curves.html` and `.md` say requested durations use
  the data's duration unit. Standardized inputs use minutes. Source is
  `R/predict_survival_curves.R`, leased to `codex:freqtls-full-dan`.
- `articles/freqTLS.html` and `.md` say only single random intercepts are
  supported on `CTmax`; source `vignettes/freqTLS.Rmd` is leased to
  `codex:freqtls-full-dan`. The current API permits multiple additive
  independent `CTmax` grouping terms.
- `articles/freqTLS.html` and `.md` state Wald intervals understate uncertainty
  and recommend bootstrap for few groups; `articles/random-effects.html` and
  `.md` also recommend bootstrap for few groups. G7 has not compared the
  methods, so this wording must be qualified until the current-candidate study
  and inference review are complete. Both vignette sources are leased to
  `codex:freqtls-full-dan`.
- The function-map text in `articles/freqTLS.html` calls a workflow piece “not
  yet ported” while its diagram now describes user-supplied temperature traces
  and repair scenarios. Review the source wording and generated figure together
  after handoff; do not patch generated output.

These are source-level corrections, not a failure of HTML link or accessibility
validation. No generated page was edited. Rebuild the site and repeat the
all-page semantic search after the leased sources are reconciled. The bounded
search is not a claim that every possible stale scientific statement has been
found; the final candidate still requires page-by-page content and visual
review under G6.

The focused bayesTLS-compatibility regression suite was rerun after this audit:
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(filter = "followup-b", reporter = "summary")'`
exited 0 on R 4.6.0/macOS arm64 with `══ DONE ══`. It exercised the changed
`fit_4pl()`, `tls()`, `get_tls_est()`, heat-injury, plot, proportion-rounding,
and statistical-regression tests. This is current dirty-snapshot evidence, not
the frozen-candidate G4/G5 rerun.

## Compatibility audit fixes (2026-12-01)

The bounded Boole review produced four reproducible defects in unleased API
paths. Tests were added first and failed on the old behavior. Independent
verification found one related standardized-column collision, also fixed. The
implementation now:

- records explicit `has_left_censoring` metadata in `standardize_data()` and
  has `fit_4pl()` pass censor columns only when that metadata says censoring was
  requested; incidental raw columns with those names remain ordinary columns;
- snapshots source data before writing standardized columns, so swapped
  temperature/duration names and swapped count source names retain their
  original values;
- requires `get_tls_est()` inputs to carry the freqTLS-specific
  `freq_tls_summary` class, preventing a bayesTLS `tls` object's posterior
  draws from being mislabeled as bootstrap refits;
- rejects every unmatched quantity name in `get_tls_est(params=...)`, including
  a mixed valid/invalid request;
- rejects random-effect grouping names that collide with generated columns
  such as `temp`, `duration`, `temp_c`, or `n_total`, rather than overwriting or
  factor-converting required model inputs.

RED evidence: the exact command `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(filter = "standardize_data|followup-b-fit4pl-compat|followup-b-get-tls-est", reporter = "summary")'` showed six expected failures on the pre-fix behavior:
two for incidental censoring metadata/activation, two for overwritten source
columns, one for accepting a generic `tls` object, and one for silently
discarding an invalid quantity. GREEN evidence: the exact command `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'testthat::test_local(filter = "standardize_data|followup-b-fit4pl-compat|followup-b-get-tls-est", reporter = "summary", stop_on_failure = TRUE)'` exited 0 with `══ DONE ══`.
Boole's independent focused rerun of the corrected paths reported 96 passed,
0 failures, 0 warnings, and 0 skips, with no remaining issue in that bounded
API review.
`tools::checkRd()` passed for `get_tls_est`, `standardize_data`, and `fit_4pl`;
the changed help topic was regenerated with `roxygen2::roxygenise(".",
roclets = "rd")`. The full compatibility regression rerun
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'testthat::test_local(filter = "followup-b", reporter = "summary", stop_on_failure = TRUE)'`
also exited 0 with `══ DONE ══`. All affected code, tests, and help files are
held in the current lane's lease.
The follow-on reserved-name regression first failed because
`random_effects = "temp"` was accepted and converted the standardized assay
temperature to a factor. After the guard was added,
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'testthat::test_local(filter = "standardize_data", reporter = "summary", stop_on_failure = TRUE)'`
exited 0 with `══ DONE ══`. This focused rerun also covers the swapped-source
regression. Full-suite and frozen-candidate checks remain open.
All 58 reference topics passed `tools::checkRd()` after regeneration. The
rebuilt-site audit still awaits source reconciliation with the live inference
lane, then needs to rerun against its final rendered output.

## Current local package verification (2026-12-01)

After the compatibility fixes, the full suite passed with
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'testthat::test_local(reporter = "summary", stop_on_failure = TRUE)'`
(exit 0, `══ DONE ══`, R 4.6.0/macOS arm64). Tracked-diff and all untracked-file
content hashes matched before and after the run:
`310bdee97fda5597eb67149cf116a06ea14355c0c47f26f09bbecd1b88f0e251` and
`c12428b4345148e2bf3da18cb197c46b18b476e20dc57e2570bcee26d2933648` (29
untracked files). The tested dirty snapshot did not change during the suite.

The source package check then passed with
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::check(document = FALSE)'`
(exit 0, R 4.6.0/macOS arm64, 4m49.6s, `Status: OK`, 0 errors, 0 warnings,
0 notes). It rebuilt and installed the package, ran ordinary and `--run-donttest`
examples, the installed test suite, and rebuilt all vignettes. The same tracked
and untracked hashes matched before and after. This validates the current dirty
snapshot only; exact frozen-candidate checks remain open.

The installed S3 smoke was rerun against the current source with
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript tools/smoke_installed_s3_load_order.R "/Users/z3437171/Dropbox/Github Local/bayesTLS"`.
It exited 0 after installing freqTLS 0.2.0 into a temporary library and loading
the two installed packages in both orders; both
`INSTALLED_LOAD_ORDER_OK: bayesTLS-first` and
`INSTALLED_LOAD_ORDER_OK: freqTLS-first` appeared, followed by
`INSTALLED_S3_LOAD_ORDER_SMOKE_OK`. This smoke covers namespace/method
coexistence, not the final frozen release candidate.

After that check, the `standardize_data()` help was clarified to say that its
`random_effects` argument records/casts grouping columns but does not add model
effects; users must specify supported terms in the `fit_4pl()` formulas. The
`tdt_meta` return documentation now also names `has_left_censoring`. The exact
command `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'roxygen2::roxygenise(".", roclets = "rd")' && env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'files <- sort(list.files("man", pattern = "[.]Rd$", full.names = TRUE)); bad <- character(); for (f in files) tryCatch(tools::checkRd(f), error = function(e) bad <<- c(bad, paste(basename(f), conditionMessage(e)))); if (length(bad)) { cat(paste(bad, collapse = "\n"), "\n"); quit(status = 1) }; cat(sprintf("ALL_RD_TOPICS_OK: %d\n", length(files)))'` exited 0 (`ALL_RD_TOPICS_OK: 58`). Thus the 4m49.6s package check predates this documentation-only edit; rerun it on the frozen candidate.

## G6 fresh clean-site evidence, 2026-12-01

`Rscript -e 'pkgdown::check_pkgdown()'` exited 0 with `No problems found.`
The clean build `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript
tools/build-site.R .` exited 0 after cleaning the destination, installing the
current dirty source, and rebuilding references, articles, news, redirects,
search, and sitemap. `python3 tools/check-generated-site.py` then exited 0 with
`HTML_PAGES=104`, `IMAGES_CHECKED=107`, and
`PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`. The generated article index, search,
sitemap, and LLM index contain no legacy fixture discovery terms. The 21
scientific PNG outputs were inspected individually after this build; their
Confidence Eye, non-closing profile, interval labels, duration scales, and
figure captions passed visual review.

An attempted removal of the `case-study-shrimp` article-index entry was
reverted after `pkgdown::check_pkgdown()` correctly reported that every
vignette must remain indexed. Root-cause review of the installed pkgdown code
and `tools/build-site.R` confirmed the intended design: the config group has
no `navbar` field, and the wrapper strips its legacy notice from the article
index and all generated discovery indexes. The public site retains only the
direct legacy tombstone and compatibility-data help pages for old links; the
data are absent from the curated reference index and search discovery.

The all-page stale-claim scan found three source corrections still needed in
files held by the active `codex:freqtls-full-dan` lease: minute-unit guidance
in `predict_survival_curves()`; outdated single-`CTmax`-intercept and Wald
undercoverage claims in the getting-started article; and stale "not yet
ported" function-map wording for user-supplied traces and repair scenarios.
The one-intercept wording in the random-effects vignette describes its single-
intercept example and is accurate. The `derive_tcrit()` use of "posterior"
describes the Bayesian `bayesTLS` rate path, not a freqTLS interval. G6 stays
open until the leased source wording is reconciled and the frozen candidate is
rebuilt and checked. Full visual and page evidence is recorded in
`docs/dev-log/figure-audits/2026-11-30-pkgdown-visual-audit.md`.

## G7 verifier integration finding, 2026-12-01

The unleased result checker parses successfully, but a source-level audit found
that it and the active simulation runner do not yet share a result contract.
`tools/check-interval-coverage-results.R` requires `loaded_package_path`,
`loaded_dll_sha256`, `tmb_version`, `runtime_identity_sha256`, and a checkpoint
whose metadata has the same runtime identity. `data-raw/re-interval-coverage-study.R`
currently records none of those fields in its final `meta`, nor in checkpoint
metadata. Its summary also reports requested denominators and failure rates,
but omits explicit counts for failed fits, unavailable intervals, and
fallbacks. The runner is under the separate `codex:freqtls-full-dan` lease;
do not modify it from this lane. G7 stays blocked until the owning lane adds
the provenance fields and count summaries (or the checker is deliberately
revised to a documented equivalent contract), then reruns its smoke/resume
and result-verification checks. No full campaign should be started from this
unmatched contract.

The verifier now requires summary columns `n_fit_failed`,
`n_pd_hess_failed`, `n_interval_unavailable`, and `n_fallback`, recomputed
from the 220 replicate rows in each design/method cell. It also rejects
reversed finite limits and invalid negative or over-request bootstrap counts.
The pure result-check helpers pass
`Rscript tools/test-interval-coverage-checks.R` with
`INTERVAL_COVERAGE_CHECKS_OK`; the verifier parses with
`Rscript -e 'invisible(parse("tools/check-interval-coverage-results.R")); cat("COVERAGE_VERIFIER_PARSE_OK\\n")'`.
The negative pilot command
`Rscript tools/check-interval-coverage-results.R /tmp/freqtls-re-interval-pilot-147e15e8b640f.rds 549f026384cdab2039b76d6641da1f4e28e2c2df "$PWD"`
exited 1 as expected, rejecting missing candidate/runtime provenance before
any pilot can be treated as G7 evidence.
The full result RDS has not yet been produced or verified. The runner must
emit these counts and the required provenance before G7 can pass.

### Legacy Nibi run status recheck, 2026-12-01 08:15 UTC

The existing SSH ControlMaster socket was present (pid 82768), so the current
job was polled without opening a new login: Slurm job `29159722` remains
`RUNNING`, elapsed 6:16:05 of 15:00:00. Its output reached group count 14,
replicate 166/220 at 375.7 minutes; all reported fits remain converged with
positive-definite Hessians. This remains legacy, non-candidate evidence and
does not pass G7 provenance verification. Do not launch a duplicate campaign.

At 2026-12-01 08:21 UTC, the same socket showed `RUNNING`, elapsed 6:22:10,
with group 14 at replicate 173/220 and all shown fits converged with positive-
definite Hessians. One mistyped host alias caused an unsuccessful fresh-auth
attempt with an MFA-required refusal; no session opened. Polling then continued
only through the existing ControlMaster socket.

At 2026-12-01 08:22 UTC, the same socket showed `RUNNING`, elapsed 6:26:43,
with group 14 at replicate 178/220; all shown fits remained converged with
positive-definite Hessians.

At 2026-12-01 08:23 UTC, job `29159722` was still `RUNNING`, elapsed 6:27:45,
and group 14 had reached replicate 179/220. The visible tail continued to show
converged fits with positive-definite Hessians. No source-lane paths had been
released at this recheck; `data-raw/re-interval-coverage-study.R` still lacks
the verifier's provenance fields and summary failure counts.

At 2026-12-01 08:27 UTC, the same job remained `RUNNING`, elapsed 6:28:47,
with group 14 at replicate 180/220. Its visible tail still reports converged
fits and positive-definite Hessians; the source ownership and runner-contract
status were unchanged.

At 2026-12-01 08:29 UTC, job `29159722` remained `RUNNING`, elapsed 6:30:53,
with group 14 at replicate 182/220. No final result RDS exists at the expected
path. The worktree still shows the active `codex:freqtls-full-dan` lease over
the relevant source and runner paths.

The ownership recheck
`python3 /Users/z3437171/shinichi-brain/tools/lane_liveness_check.py freqTLS`
returned exit 0: both `codex:freqtls-020-correctness` and
`codex:freqtls-full-dan` have live owner processes. The full-Dan source lease
is therefore active, not stale; do not reap or override it.

At 2026-12-01 08:32 UTC, job `29159722` was still `RUNNING`, elapsed 6:33:39,
group 14 replicate 186/220, with the visible fits converged and positive-
definite. No output result RDS exists yet. The live lease ownership over the
inference and simulation runner files remains unchanged.

At 2026-12-01 08:35 UTC, the same job remained `RUNNING`, elapsed 6:35:38,
and group 14 reached replicate 188/220. Visible fits still converge with
positive-definite Hessians. The owning source files have not changed since
their recorded modification times on 2026-11-30; their lease remains live, so
this lane continues to preserve the ownership boundary.

## Release-readiness configuration spot check, 2026-12-01

Static review of the current workflows confirms the intended R-CMD-check
matrix is Ubuntu release/devel, Windows release, and Intel macOS release; the
workflow comments and dependency steps do not install Stan. The pkgdown
`workflow_run` deploy is constrained to a successful trusted `main` push and
builds through `tools/build-site.R`, which removes internal pages. This is
configuration evidence only; it does not establish candidate CI results or
authorize a deploy. Local clean-site and page checks are recorded under G6;
frozen-candidate package and installed checks remain open under G4.

### Independent inference review findings awaiting integration

Fisher's bounded review does not sign off on the current dirty snapshot. The
following reported defects are in paths owned by the live
`codex:freqtls-full-dan` lease, so they require that lane's integration or a
subsequent lease handoff before edits here:

- **Confirmed open: all-censored data adequacy.** A complete 7-temperature ×
  5-duration design with every Beta observation marked left-censored returns
  `character(0)` from `check_tls_data()`. The command
  `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'd <- expand.grid(temp = seq(30, 42, by = 2), time = c(30, 60, 120, 240, 480)); codes <- freqTLS:::check_tls_data(y = rep(0, nrow(d)), n = rep(1, nrow(d)), time = d$time, temp = d$temp, left_censored = rep(TRUE, nrow(d))); cat("ALL_CENSORED_DIAGNOSTIC_CODES:", paste(codes, collapse = ","), "\\n")'`
  exited 0 and printed an empty code list. This needs an explicit warning.
- **Confirmed open: fixed ordered asymptotes.** `fit_4pl(fixed_low = 0.61,
  fixed_up = 0.84)` rejects a valid pair because it still applies the estimated
  `up` band check. Reproduction exited 1 with the message that `fixed_low`
  must stay below the estimated `up` band.
- **Confirmed open: too few usable absolute inversions.** The extraction code
  forms interval limits whenever at least two bootstrap draws have a valid
  crossing. Record valid-draw counts and suppress nominal limits when the
  usable fraction is too small; current focused tests do not cover that
  minimum-count decision.
- **Rechecked as fixed:** grouped random-intercept formula code now detects
  equivalent partitions even when labels differ, with a regression in
  `test-multiple-ctmax-random-intercepts.R`. General continuous shape
  coefficients route to Wald, and the focused continuous-shape tests pass.
- **Still requires targeted retest:** factor-specific `low` profile lookup and
  consistency of censored-Beta diagnostics with the detection-limit semantics.

The focused suite
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'testthat::test_local(filter = "followup-a-censored-beta|followup-a-absolute-thresholds|shape-continuous|multiple-ctmax-random-intercepts|followup-a-2pl", reporter = "summary", stop_on_failure = TRUE)'`
exited 0 (`══ DONE ══`). That validates the implemented routes but does not
cover the all-censored diagnostic, the fixed `.61/.84` endpoint pair, or a
minimum usable inversion fraction. The Hessian finding has since been rechecked against the current tree: a shared
`pdHess` guard in `tls_wald_natural()` withholds Wald limits, and the focused
regression command
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'testthat::test_local(filter = "methods", reporter = "summary", stop_on_failure = TRUE)'`
exited 0 (`══ DONE ══`). The other findings remain open. The review did verify
the profile `z`/`log_z` equivariance and aphid cache
comparison (maximum `CTmax` difference 0.04259915 °C; maximum interval-width
difference 3.242459%). These positives do not offset the open defects. Fisher
sign-off and G4 remain open until the findings are resolved and retested on a
frozen candidate.

## Current resumed integration evidence, 2026-12-01

The user authorized continuation of the full package implementation. The
`codex:freqtls-020-correctness` lane now owns the expanded source, test, and
documentation path set, including the former full-Dan paths. Branch and base
are still `codex/freqtls-020-correctness` at
`549f026384cdab2039b76d6641da1f4e28e2c2df`; the worktree is intentionally
dirty and no candidate is frozen. Manuscript, supplement, response-letter, and
reviewer-comment files remain unopened and offline. No messages, uploads,
pushes, or tags have occurred.

Three previously reported inference defects now have test-first fixes in this
tree: all-left-censored Beta assays emit an adequacy warning; ordered fixed
`low = 0.61`, `up = 0.84` values pass the fit guard when their bounds are valid;
and bent absolute-threshold summaries with fewer than 20 usable draws retain
point estimates and draw values but withhold percentile limits. Focused tests
for all-censored diagnostics and fixed asymptotes passed. The absolute-threshold
suite passed after `devtools::document()` with no failures, warnings, or skips.

The G7 runner and verifier now agree on runtime evidence and summary failure
counts. A smoke run stopped after its first replicate, resumed from the saved
checkpoint, and completed two fit datasets. Its result and checkpoint carry
matching runtime identity hashes, and the result summary includes fit failures,
Hessian failures, unavailable intervals, and fallback counts. The helper test
printed `INTERVAL_COVERAGE_CHECKS_OK`; both runner and verifier parsed. These
checks prove checkpoint plumbing only. The legacy Nibi campaign is not
candidate evidence, and no new long G7 campaign has been launched. G7 remains
open for a clean frozen 0.2.0 candidate and independent inference review.

The older review sections above preserve their original chronology. Where
they say that all-censored checks, the fixed endpoint pair, bent-inversion
limits, or G7 runner provenance remain open, this current section supersedes
those status statements for the dirty worktree. Frozen-candidate checks remain
open.

The full suite was rerun after aligning the quiet-mode regression with the
cautious small-group warning and regenerating Rd help:

- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(reporter = "summary", stop_on_failure = TRUE)'`
  -> exit 0 on R 4.6.0 macOS arm64; all test files completed with `══ DONE ══`
  and no test failures. This is dirty-worktree integration evidence, not G5.
- `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::document()' && git diff --check`
  -> exit 0; generated `extract_tdt.Rd` and `predict_survival_curves.Rd` from
  source. The user-facing guidance now states minutes for standardized
  survival-surface durations, removes the unsupported recommendation that
  bootstrap is preferable with few groups, identifies multiple additive
  independent CTmax intercepts, and describes deterministic heat-injury
  prediction with user-supplied traces and repair scenarios.

Next: run source-package build and `R CMD check`, rebuild the full pkgdown site,
rerun the all-page semantic/accessibility audit, and then complete the remaining
API and inference review items before freezing a candidate.

## Current resumed integration evidence (2026-12-01, supersedes prior status)

The latest documentation corrections and review findings are now integrated in
the dirty worktree. `R CMD check` was rerun after those documentation changes:
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::check(document = FALSE)'`
exited 0 with `Status: OK`, 0 errors, 0 warnings, and 0 notes on R 4.6.0
macOS arm64. The complete test suite ran within that check. The same command
also passed after the earlier source changes.

`pkgdown::check_pkgdown()` exited 0 with `No problems found.` The final
deployment-safe build, `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript
tools/build-site.R .`, exited 0. `python3 tools/check-generated-site.py` exited
0 with 104 HTML pages, 107 images, and
`PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`. A site scope scan found no stale 0.1.0
candidate labels or contradictory 0.2.0 capability claims. The corrected
survival prediction example uses `times = c(30, 60, 120, 240, 480)` and
`tref = 60`.

The installed fresh-process smoke
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript tools/smoke_installed_s3_load_order.R '/Users/z3437171/Dropbox/Github Local/bayesTLS'`
exited 0 against bayesTLS 1.0.0 with both load-order markers and
`INSTALLED_S3_LOAD_ORDER_SMOKE_OK`. Fisher verified the profile, censoring,
fixed-interval, and coverage-helper fixes on the dirty snapshot. Pat verified
the rendered fallback, homepage, and prediction pages. Rose reconciled the
remaining version labels and confirmed the check evidence. These reviews do
not substitute for exact-frozen-candidate sign-off.

The clean Totoro pilot at
`/Users/z3437171/.codex/evidence/freqtls-coverage-2026-12-01/totoro-pilot-clean.rds`
passed: 10/10 fits converged with positive-definite Hessians, all 490 bootstrap
refits converged, 50/50 intervals were available, and wall time was 7.54
minutes using one CPU core.

The older Nibi job 29159722 remains running and untouched. Its package source
fingerprint and runner SHA differ from this candidate, so it is legacy
evidence and does not close G7. A candidate-qualified full run remains pending.
The candidate worktree is dirty, so G4/G5/G6 exact-candidate gates remain open
until one clean local SHA is frozen and rechecked. G8 paper review and G9 handoff
remain open. Manuscript and supplement files remain unopened and offline.
`docs/dev-log/check-log.md` remains untouched because it overlaps Cursor's
separate draft PR #66.

## Frozen-source revalidation after profile-warning tests, 2026-12-01

This section supersedes prior dirty-snapshot and pending-check statements for
G5 and G6. The corrected frozen package source commit is
`1d5b9f5570f8a251cca4a5c551756368be6b9436`. Its only package-tree change from
`3a8088f986f34afab6af66518d0d120935dd9d3c` is the deterministic profile-warning
test fixture; the rendered package site is unchanged. Cursor PR #66 remains on
its own branch and was not edited.

- **G5 passed.** The complete test suite and source-package check passed on the
  frozen source. The source archive at
  `/Users/z3437171/.codex/evidence/freqtls-coverage-2026-12-01/final-1d5b9f/freqTLS_0.2.0.tar.gz`
  has SHA-256
  `20e169eafd4ffd5eac841e79323acae1e1698214bea82ca6d4542ae729388bfb`.
  `R CMD check --as-cran --no-manual` completed with `Status: OK`, zero errors,
  warnings, or notes; the full tests and vignette rebuild passed. The saved
  log is `R-CMD-check.log` beside the archive. The corrected exact-source full suite and `devtools::check(document=FALSE)` also passed; the archived test output reports 1,583 passes, 15 skips, and no failures or warnings.
- **G6 passed.** The deployment-safe build completed, `pkgdown::check_pkgdown()`
  reported `No problems found`, and the generated-site checker reported 104
  HTML pages, 107 images, and `PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`. Full-page
  capture reported 104 pages, 0 failures, document heights 1,092 to 16,425 px.
  The current bounded stale-wording search returned no matches. Build logs are
  in the same private evidence directory; screenshots and the manifest remain
  under `/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-01/fullpage/`.
- **G7 remains active.** DRAC job `846332` is running with dependency jobs
  `846345`–`846348` queued. At the 2026-12-01 19:41 UTC poll, the five-group stratum had
  completed 69/220 datasets; observed fits were converged with positive-
  definite Hessians. Results remain private under
  `/scratch/s/snakagaw/freqtls-coverage-3051484/`. This is not G7 completion or
  statistical sign-off.
- **G8 and G9 remain open.** Do not open the latest manuscript materials until
  G7 and the package work are complete. The private scientific review and local
  final packet are still required. No public release or outside communication
  occurred.

### Live G7 recheck, 2026-12-01 19:49 UTC

The exact DRAC status command recorded in `.unlazy/GATES.md` confirmed job
`846332` RUNNING at 5:18:26 elapsed, with continuations `846345`–`846348`
pending. The five-group stratum reached 73/220 datasets; both latest fits
reported `fitted=TRUE` and `pdHess=TRUE`. Output remains private on DRAC. G7
remains open.

### G7 runtime/candidate difference audit, 2026-12-01 19:53 UTC

The live campaign's checkpoint metadata was read from DRAC after loading the
site module. It records the clean exact base commit
`30514849e29b005cbff0aa0ace93d384ce62daee`, package-source fingerprint
`5a58bbccd46b7af84cd6575382cc885cc2abd96e65f7472f757777ea9d7ff8db`, loaded
path `/scratch/s/snakagaw/freqtls-coverage-3051484/source`, loaded DLL SHA-256
`a19a2963feeb4ec31305f120590b47f27a77c715886f5c07600b8635bfd12c27`, TMB
1.9.18, and runtime identity SHA-256
`f75c8bee82bc06a58d077b218435234c35e2fd2f3267e65ede1336935ccd7aee`.

The release-candidate source advanced from `3051484` to `1d5b9f` while the
campaign was running. `git diff --name-status
30514849e29b005cbff0aa0ace93d384ce62daee..1d5b9f5570f8a251cca4a5c551756368be6b9436`
shows the two behavior-bearing changes are in `R/fit_4pl.R` and `R/tls.R`;
they add `lower`/`upper` aliases to `fit_4pl()` and reject empty `params` in
`get_tls_est()`. The campaign runner calls `fit_tls()`, `confint()`, and
`tls_bootstrap_replicates()`; it does not call `fit_4pl()` or `get_tls_est()`.
The exact check
`git diff --quiet 30514849e29b005cbff0aa0ace93d384ce62daee..1d5b9f5570f8a251cca4a5c551756368be6b9436 -- R/profile.R R/confint.R R/bootstrap.R R/fit_tls.R src/profile_tls.cpp data-raw/re-interval-coverage-study.R tools/interval-coverage-checks.R`
returned exit 0, confirming those listed inference, TMB, runner, and result-check
files are byte-identical across the two commits. The source fingerprint still
differs because the full R source set includes the two unrelated API files;
therefore the full-result verifier must run against a clean `3051484` source
checkout, followed by this documented inference-path equivalence check against
release candidate `1d5b9f`. G7 remains open until the 5,500 rows pass all result
checks and Fisher reviews the coverage and failure summaries. Do not describe
the campaign as having run on commit `1d5b9f`.

The exact-result verifier checkout has been prepared at
`/Users/z3437171/.codex/worktrees/freqtls-g7-3051484/freqTLS`. The checkout is
clean at `30514849e29b005cbff0aa0ace93d384ce62daee`. The exact command
`source("tools/interval-coverage-checks.R"); p <- coverage_runtime_source_paths("."); m <- tools::md5sum(p); f <- tempfile(); writeLines(paste(unname(m), names(m)), f); x <- system2("shasum", c("-a", "256", f), stdout=TRUE)` returned the same source fingerprint as the DRAC checkpoint:
`5a58bbccd46b7af84cd6575382cc885cc2abd96e65f7472f757777ea9d7ff8db`.
This confirms that the verifier can be run against the exact study source when
the full result is written. The campaign remains active; this does not yet
verify interval rows or close G7.

### Live G7 recheck, 2026-12-01 19:58 UTC

The exact DRAC status command recorded above confirmed job `846332` RUNNING at
5:26:23 elapsed; continuation jobs `846345`–`846348` remain pending. The
five-group stratum reached 78/220 datasets (298/1,100 datasets overall). The
checkpoint contains 1,490 rows, exactly five methods/targets per completed
dataset; all 297 completed fits (220 in the three-group cell and 78 in the
five-group cell) converged with positive-definite Hessians, and the requested
and returned interval methods match for every saved row. The checkpoint is
intermediate and has not yet added final interval availability and coverage
fields. G7 remains open.

### Live G7 recheck, 2026-12-02 00:38 UTC

DRAC job `846332` remains RUNNING; dependent jobs `846334`–`846337` and
`846345`–`846348` remain pending. Snapshot
`/Users/z3437171/.codex/evidence/freqtls-coverage-2026-12-01/checkpoints/checkpoint-snapshot-20261202T003742Z.rds`
was copied from the live checkpoint and passed
`audit-progress-checkpoint-003742.R` in the clean exact-source verifier
worktree. It records 464/1,100 datasets and 2,320 rows across groups 3, 5, and
8. The candidate base, package-source fingerprint, and runtime identity match
the launch-time pins; all 464 fits converged with positive-definite Hessians,
all requested methods were returned without mismatch, and 2,319/2,320 interval
rows currently have finite limits. These are intermediate diagnostics only;
coverage denominators and interval calibration are not yet verified. G7 remains
open.

### Current-source model-math and all-page recheck, 2026-12-02 01:11 UTC

The current source has a local correction in `vignettes/model-math.Rmd`: bridge
inversion now uses `fit$tref` rather than duration one and asserts numerical
agreement with fitted `CTmax` and `z`. A deterministic check showed the former
equation returns `CTmax=35.92586051` while the fit is `28.81675603`; the corrected
equation returns `28.81675603`, with `z=3.99803137` on both paths. The full
pkgdown build and generated-site checks passed (104 pages, 107 images). All 104
offline page screenshots passed their SHA-256 manifest check, and the rendered
model-math page passed a KaTeX recapture with 43 nodes and zero errors. This
uncommitted vignette edit means the earlier exact-candidate G4 checks must be
rerun after remaining implementation work is frozen. G7 is still running;
G8/G9 remain deferred. No manuscript or supplement files were opened.

The same current-source snapshot then passed the full package suite and source
check. `devtools::test(reporter="summary", stop_on_failure=TRUE)` reported
1,583 passes, zero failures or warnings, and 15 skips. The subsequent
`devtools::check(document=FALSE)` ran `R CMD check --as-cran --no-manual`,
including a second full test run and vignette rebuild, and ended `Status: OK`
with zero errors, warnings, or notes. The fresh-process bayesTLS/freqTLS
load-order smoke passed in both orders. Full output is in the private local
check log recorded by `.unlazy/GATES.md`. These are current working-tree checks;
they do not close G4 until one clean final candidate SHA is frozen.
