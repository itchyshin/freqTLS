# Daniel package follow-up acceptance gates

Baseline candidate: `30514849e29b005cbff0aa0ace93d384ce62daee` (the branch point used for the earlier scoped fixes is `549f026384cdab2039b76d6641da1f4e28e2c2df`).
Branch: `codex/freqtls-020-correctness`.
Follow-up scope is in `.unlazy/PLAN-followup.md`. Manuscript-related files stay
outside the repository and offline.

- [x] G0: Current candidate ancestry, worktree, and scoped path lease are verified.
  CHECK: test "$(git branch --show-current)" = "codex/freqtls-020-correctness" && git merge-base --is-ancestor 30514849e29b005cbff0aa0ace93d384ce62daee HEAD && test "$(git merge-base HEAD 549f026384cdab2039b76d6641da1f4e28e2c2df)" = "549f026384cdab2039b76d6641da1f4e28e2c2df" && LANE_ID=codex:freqtls-020-correctness /Users/z3437171/shinichi-brain/tools/lane_lease.sh --list freqTLS | grep -q "codex:freqtls-020-correctness" && printf 'G0_CANDIDATE_AND_LEASE_OK\\n'
  EXPECT: G0_CANDIDATE_AND_LEASE_OK
  EVIDENCE: commit graph inspection verified that the clean main-based candidate `30514849e29b005cbff0aa0ace93d384ce62daee` is an ancestor of the implementation branch and that the earlier scoped-fix branch point is `549f026384cdab2039b76d6641da1f4e28e2c2df`. Current tip is `e315c76ddee8be9190e30123efdc4bb9bcde366e`. Re-running the CHECK printed `G0_CANDIDATE_AND_LEASE_OK` and exited 0 with the gate-only lease active. The worktree is dirty with follow-up changes. The earlier broad code/test/design lease expired; on 2026-12-02 the lane renewed a gate-only lease over `.unlazy/GATES-followup.md` for this ledger correction. A broad implementation lease must be claimed again before code or test edits. Cursor PR #66, the main worktree, and manuscript materials remain excluded.

- [x] G1: Left-censored Beta keeps the uncensored density exact, matches independent log-CDF values and AD derivatives across central/tail/underflow cases, regenerates censor flags in bootstrap refits, and has malformed-input tests; multiple random intercepts have focused deterministic recovery tests.
  CHECK: Rscript -e 'devtools::test()'
  EXPECT: [ FAIL 0 | WARN 0 | SKIP 0 | PASS 1624 ]
  EVIDENCE: exit=0; R 4.6.0; duration=214.2s; the full candidate suite included the censored-Beta likelihood and multiple-random-intercept recovery and failure-path tests.
  CURRENT SNAPSHOT FULL SUITE CHECK: `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test()'`
  CURRENT SNAPSHOT FULL SUITE EVIDENCE: exit=0; R 4.6.0, Darwin 25.6.0 arm64; 213.1 s; `[ FAIL 0 | WARN 0 | SKIP 0 | PASS 1636 ]`. This used the current dirty worktree and is diagnostic evidence only; G5 still requires a rerun on the frozen candidate.
  ADDITIONAL CHECK: `git diff --check && Rscript -e 'devtools::test(filter = "doc-consistency|plot-duration-units|methods|multiple-ctmax-random-intercepts", reporter = "summary")'`
  ADDITIONAL EVIDENCE: exit=0 on R 4.6.0 macOS arm64; documentation consistency, invalid-Hessian Wald limits, aliased/reordered CTmax grouping partitions, and minute-valued workflow plot labels passed. The original exact-candidate full suite still needs a rerun after integration.

- [x] G2: Group-specific absolute-threshold estimates invert temperature-varying shapes at one common scalar target survival probability, and unusable bootstrap replicates are counted.
  CHECK: Rscript -e 'devtools::test(filter = "followup-a-absolute-thresholds|extract-tdt|shape-continuous", stop_on_failure = TRUE); cat("FOLLOWUP_A_THRESHOLD_TESTS_OK\n")'
  EXPECT: FOLLOWUP_A_THRESHOLD_TESTS_OK
  EVIDENCE: The original combined run exited 0 on the recorded 37-file snapshot. The exact focused rerun `Rscript -e 'testthat::test_local(filter = "followup-a-absolute-thresholds", stop_on_failure = TRUE)'` exited 0 on R 4.6.0, Darwin 25.6.0 arm64 with `[ FAIL 0 | WARN 0 | SKIP 0 | PASS 33 ]`; it covers crossed `group:site` `CTmax` cells with a source-group shape predictor through `derive_ctmax()`, `derive_tcrit()`, and bootstrap extraction. The captured fit summary notes that `T_crit` assumes a lethal endpoint; for sublethal data its steeper `z` makes it implausibly low.

- [x] G3: Fixed-asymptote 2PL configurations fit and preserve default 4PL behavior.
  CHECK: Rscript -e 'devtools::test(filter = "followup-a-2pl|fit-4pl|shape-continuous", stop_on_failure = TRUE); cat("FOLLOWUP_A_2PL_TESTS_OK\\n")'
  EXPECT: FOLLOWUP_A_2PL_TESTS_OK
  EVIDENCE: exit=0; shell=/bin/sh; cwd=/Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS; path=3eac0f0649da/37 entries; output=logLik -233.2 | df 5 | AIC 476.4 | `T_crit` assumes a lethal endpoint; for sublethal data its steeper `z` makes it implausibly low.

- [x] G4: Compatibility APIs, recognized Bayesian-only arguments, `proportion_eps`, rounding, plotting, heat-injury arguments, and installed S3 dispatch match the documented decisions on the current dirty implementation snapshot.
  CHECK: Rscript -e 'testthat::test_local(filter = "followup-b", stop_on_failure = TRUE); cat("FOLLOWUP_B_API_TESTS_OK\n")' && Rscript tools/smoke_installed_s3_load_order.R "$HOME/Dropbox/Github Local/bayesTLS"
  EXPECT: INSTALLED_S3_LOAD_ORDER_SMOKE_OK
  EVIDENCE: exit=0; R 4.6.0 macOS arm64; followup-b passed 136 assertions with no failures, warnings, or skips; installed S3 dispatch passed in both load orders against local bayesTLS 1.0.0.
  CURRENT RECHECK: `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla -e 'testthat::test_local(filter = "followup-b", reporter = "summary", stop_on_failure = TRUE); cat("FOLLOWUP_B_API_TESTS_OK\\n")' && env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla tools/smoke_installed_s3_load_order.R '/Users/z3437171/Dropbox/Github Local/bayesTLS'` exited 0 at dirty HEAD `e315c76ddee8be9190e30123efdc4bb9bcde366e`. All seven Follow-up B test files completed with `══ DONE ══`; both clean-session load orders passed against bayesTLS 1.0.0. G4 covers this dirty implementation snapshot; G5 remains required on the frozen candidate.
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

- [ ] G5: The current implementation passes a full source-package check.
  CHECK: Rscript -e 'devtools::check()'
  EXPECT: Status: OK
  EVIDENCE: Frozen package source commit `1d5b9f5570f8a251cca4a5c551756368be6b9436` passed the full package tests and source check. The exact source archive `/Users/z3437171/.codex/evidence/freqtls-coverage-2026-12-01/final-1d5b9f/freqTLS_0.2.0.tar.gz` (SHA-256 `20e169eafd4ffd5eac841e79323acae1e1698214bea82ca6d4542ae729388bfb`) passed `R CMD check --as-cran --no-manual`: `Status: OK`, 0 errors, warnings, or notes. Testthat reported 1,583 passes and 15 skips within the archived check. Saved check log: `/Users/z3437171/.codex/evidence/freqtls-coverage-2026-12-01/final-1d5b9f/R-CMD-check.log`.
  HISTORICAL PRIOR-CANDIDATE EVIDENCE: exit=0; shell=/bin/zsh; cwd=/Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS; R=4.6.0 macOS arm64; elapsed=4m49.5s; output=0 errors, 0 warnings, 0 notes. Superseded by the exact `1d5b9f` source and archive checks recorded below.
  CURRENT DIRTY-SNAPSHOT EVIDENCE: `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::check(document = FALSE)'` exited 0 on R 4.6.0, macOS arm64, at HEAD `549f026384cdab2039b76d6641da1f4e28e2c2df`; elapsed 4m48.7s; result `0 errors | 0 warnings | 0 notes`. Package build, installation, examples, full test suite, and vignette rebuild passed. Tracked-diff and untracked-file hashes matched before and after (`f5146b53cd22c30d36206a677678419f6a423a4fc87bffe4a3208ed12ed77672`; `6f013f1eaafb950f3e6e78e7e839f0a1cc729de0a487636b2b005f6ae1db09fb`; 29 untracked files). This remains dirty-snapshot evidence; rerun the standard exact-candidate check after the remaining inference changes and freeze.

- [ ] G6: The deployment-safe pkgdown build passes a complete HTML, local-link, fragment, image-alt, title, internal-page, and discovery-index check on the current candidate.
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
  HISTORICAL BLOCKER (superseded by the G7 provenance correction below): an earlier runner omitted the loaded package path, compiled DLL hash, and checkpoint runtime identity. The current runner records these fields; the older active DRAC campaign remains tied to its original source SHA and cannot qualify the current candidate.
  CURRENT AUDIT (2026-12-02): The runner records `loaded_package_path`, `loaded_dll_sha256`, `tmb_version`, and `runtime_identity_sha256` in output and checkpoints, and the checker cross-checks them. The active continuation is pinned to source SHA `30514849e29b005cbff0aa0ace93d384ce62daee`; its fit progress is not candidate-qualified interval-coverage evidence.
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

### Initial independent inference review findings (historical; superseded below)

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

### Later implementation snapshot, 2026-12-02

The contrast-profile refit, within-group threshold diagnostics, irregular
profile statuses/plot captions, absolute-extraction `z` labeling, and random-
effect guidance were updated after the earlier full-check snapshot. Focused
checks passed for `group`, `grouped-diagnostics`, `profile`, `extract-tdt`,
`censored-beta`, `random-effects`, and `multiple-ctmax-random-intercepts`.
Exact commands and results are recorded in `.unlazy/GATES.md` under
“Current inference repairs”. These later source changes reopen G5/G6; run
complete tests, package check, and site verification only after implementation
and documentation integration are finished.

The approved DRAC campaign remains owned by its existing lane and was not
restarted. At 2026-12-02 02:00 UTC, parent job `846332` was RUNNING at 11:35:30;
the eight dependent continuations remained PENDING. The private output had
reached group count 8, replicate 58/220, with the latest two fits both
`fitted=TRUE` and `pdHess=TRUE`. This is an intermediate count, not coverage
evidence or G7 completion.

### Latest follow-up validation, 2026-12-02 03:17 UTC

The invalid-center profile regression exposed a second defect: the general
non-closing-profile fallback tried bootstrap after the profile center failed,
and the Confidence Eye relabeled the diagnostic as an open interval. The new
red assertions reproduced both failures; after the fixes,
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(filter="profile", reporter="summary", stop_on_failure=TRUE)'`
passed. The full test suite also passed on this dirty snapshot; the only warning
is deliberately produced by the non-zero-center test fixture. `devtools::check()`
ended `Status: OK` with zero errors, warnings, or notes. Documentation
regeneration, pkgdown checks, the 104-page site build, link/accessibility
validation, and all 104 screenshot hash checks passed. All four contact sheets
and the changed Confidence Eye, profile, and extract-TDT pages were inspected;
the styled 404 image was inspected as well. The Python capture rerun is
currently unavailable because this shell's Python does not have `playwright`;
existing current-build screenshots and hashes remain available locally.

G4 remains open because no final candidate SHA is frozen. G7 remains open:
the live parent job `846332` was verified RUNNING at 12:45:36 elapsed, with
dependent jobs `846345`–`846348` PENDING. Output had reached group count 8,
replicate 85/220, and the latest fit reported `fitted=TRUE` and `pdHess=TRUE`.
Do not count this progress as interval coverage evidence. G8 remains deferred
until package implementation is complete; no manuscript or supplement files
were opened.

The fresh-process installed S3 load-order smoke was rerun on the same dirty
snapshot:
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript tools/smoke_installed_s3_load_order.R '/Users/z3437171/Dropbox/Github Local/bayesTLS'`.
It exited 0, installed freqTLS 0.2.0 into a temporary library, and printed
`INSTALLED_LOAD_ORDER_OK: bayesTLS-first`,
`INSTALLED_LOAD_ORDER_OK: freqTLS-first`, and
`INSTALLED_S3_LOAD_ORDER_SMOKE_OK`. This still does not close G4 until the
final implementation is frozen and all candidate checks are rerun together.

### Grouped censoring diagnostic, 2026-12-02

A test-first regression exposed that an all-left-censored fitted group received
no diagnostic when other groups had exact responses. The red run of
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'testthat::test_local(filter = "grouped-diagnostics", reporter = "summary", stop_on_failure = TRUE)'`
failed because `all_left_censored_group` was absent. `check_tls_data()` now
reports the affected group names; the recovery guide and known-limitations
entry describe the warning. The regression was tightened to assert the warning
text and avoid unrelated duration warnings. The green command
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::document(); testthat::test_local(filter = "grouped-diagnostics|followup-a-censored-beta", reporter = "summary", stop_on_failure = TRUE)'`
exited 0 and ended `══ DONE ══`. The full suite, source check, pkgdown rebuild,
and changed-page visual review must now be rerun on the updated snapshot.

## Final dirty-snapshot validation, 2026-12-02 04:36 UTC

Host and source: local Apple Silicon Mac, macOS Tahoe 26.7.3; branch
`codex/freqtls-020-correctness`; HEAD
`e315c76ddee8be9190e30123efdc4bb9bcde366e`. The worktree is dirty, so this is
not exact-candidate closure.

The exact combined command was
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(reporter="summary", stop_on_failure=TRUE); chk <- devtools::check(document=FALSE); stopifnot(chk$error == 0L, chk$warning == 0L, chk$note == 0L); cat("CURRENT_DIRTY_SNAPSHOT_CHECK_OK\\n")'`.
It exited 0. The full test suite ended `══ DONE ══` with one intentional
invalid-profile-center warning. `R CMD check --as-cran --no-manual` completed
with `Status: OK`, zero errors, warnings, or notes, and the wrapper printed
`CURRENT_DIRTY_SNAPSHOT_CHECK_OK`. The complete output is in
`/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/current-full-test-check.log`.

`pkgdown::check_pkgdown()` reported `No problems found`. The site build and
`tools/check-generated-site.py` passed with 104 HTML pages, 107 images, and
`PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`. An isolated temporary Playwright install
was used for the fresh all-page capture; it reported
`SITE_VISUAL_CAPTURE_OK pages=104 failures=0`. Manifest verification found 104
rows and zero hash mismatches. The changed `check_tls` reference page was
visually inspected after the example was corrected to use a matching 60-minute
simulation and fit reference. The installed S3 load-order smoke passed in both
orders and printed `INSTALLED_S3_LOAD_ORDER_SMOKE_OK`.

G4/G5/G6 stay open until the full follow-up changes are integrated and
rechecked against a frozen exact candidate. G7 coverage remains in progress,
not passed. At 04:36 UTC, DRAC job `846332` was RUNNING at 14:06:04 elapsed and
logged group 8 replicate 117/220; that is 557/1,100 datasets, with latest
fits converged and positive-definite. The dependent jobs were PENDING. No
coverage summary or Fisher sign-off exists yet. G8 paper review is deferred;
manuscript files have not been opened. G9 packet is incomplete.
### Dirty-snapshot recheck after mortality vignette correction, 2026-12-02

The full tests and source check were repeated after the current case-study pages
stopped claiming that a parametric bootstrap failed without a recorded run.
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(reporter="summary", stop_on_failure=TRUE); chk <- devtools::check(document=FALSE); stopifnot(chk$error == 0L, chk$warning == 0L, chk$note == 0L); cat("CURRENT_DIRTY_SNAPSHOT_CHECK_OK\n")'` exited 0; testthat reached `══ DONE ══`, and `R CMD check --as-cran --no-manual` ended `Status: OK` with zero errors, warnings, or notes. Log: `/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/current-full-test-check-after-mortality-docs.log`.

The deployment-safe full site build, `pkgdown::check_pkgdown()`, generated-page/accessibility audit, and
104-page visual capture passed. The installed-package S3 load-order smoke also
passed in both orders. The candidate remains dirty and G4/G5 are open. The
latest live DRAC observation was job `846332` RUNNING at 15:05:45 elapsed;
140/220 eight-group datasets had completed, corresponding to 580/1,100 across
the first three strata. Four dependent jobs remained pending. G7 has no final
coverage result or Fisher sign-off. G8 stays deferred until package work is
complete. Private manuscript materials have not been opened or uploaded.

### Final visual and documentation sweep, 2026-12-02 06:25 UTC

The `predict()` reference's display-math rendering was corrected to readable R
notation. The getting-started article now names the supported random-effect
coordinates and explicitly says `up` does not support random intercepts. The
known-limitations Snow-gum summary now matches the component ledger: its
separate CC BY-NC package-use authorization permits the recorded package
distribution with notice, but does not authorize commercial redistribution or
adaptations.

After these edits, `devtools::document()` and `pkgdown::check_pkgdown()` passed;
the latter printed `No problems found.` The deployment-safe site build and
generated-site audit passed with 104 pages, 107 images, and
`PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`. An offline Playwright/Chrome full-page
capture reported `SITE_VISUAL_CAPTURE_OK pages=104 failures=0`, and independent
SHA verification found 104 manifest rows with zero mismatches. The revised
getting-started article and `predict()` reference were inspected. The full
test/source check also passed after the equation correction; logs are recorded
in `.unlazy/GATES.md` and the phase report.

At 06:25 UTC, DRAC job `846332` was RUNNING at 15:54:28 elapsed with group 8
replicate 159/220 (599/1,100 cumulative). Jobs `846345`-`846348` remained
pending. These are fit progress counters only. G7 remains open until the
coverage output is complete, validated, and independently reviewed. The source
tree is still dirty, so G4/G5 remain open. Private manuscript review is still
deferred.

## Historical profile-coverage interpretation correction, 2026-12-02

Read `data-raw/coverage-study.R` and `inst/extdata/coverage_results.rds` before
editing the profile-likelihood vignette. The legacy generator requested
`method = "profile"` with default fallback enabled, and did not retain each
returned method or status. The cached summary has `raw = NULL`, no package source
SHA, and reports 200 converged datasets per family. It therefore cannot support
a pure-profile or current-candidate calibration statement.

The vignette now labels the June 2026 values as historical routed-interval
coverage, gives the observed estimates without calling them pure profile
coverage, and requires a source-pinned run with returned methods and statuses
for future method-specific claims. The maintainer runner now records interval
method/status, availability, source commit/dirty state, and R/TMB versions in
future outputs, while preserving the aggregate summary for compatibility. No
coverage simulation was launched and the installed cache was not changed.

- **Render command:** `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::load_all(".", quiet=TRUE); rmarkdown::render("vignettes/profile-likelihood.Rmd", output_file="/tmp/freqtls-profile-likelihood-check.html", quiet=TRUE); cat("PROFILE_VIGNETTE_RENDER_OK\\n")'`
- **Render result:** exit=0; R 4.6.0 macOS arm64; only the pre-existing deprecated `--mathjax` option warning appeared. Rendered HTML contains the historical-coverage caption and source-pinned-run guidance; stale “every profile closed” and “profile intervals are well calibrated” claims are absent.
- **Script check command:** `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'exprs <- parse("data-raw/coverage-study.R"); env <- new.env(parent = globalenv()); wanted <- c("covers", "width", "ci_field", "by_method"); for (e in exprs) if (is.call(e) && identical(e[[1]], as.name("<-")) && as.character(e[[2]]) %in% wanted) eval(e, env); stopifnot(identical(env$covers(data.frame(conf.low = 35, conf.high = 37), 36), TRUE), is.na(env$covers(NULL, 36)), identical(env$ci_field(data.frame(method = "wald", conf.status = "ok"), "method", "unavailable"), "wald")); x <- data.frame(ctmax_method = c("profile", "wald"), ctmax_status = c("ok", "ok"), ctmax_cov = c(TRUE, FALSE), ctmax_low = c(35, 35), ctmax_high = c(37, 37), ctmax_width = c(2, 2)); z <- env$by_method(x, "binomial", "ctmax"); stopifnot(nrow(z) == 2L, setequal(z$method, c("profile", "wald")), all(z$n_available == 1L)); cat("COVERAGE_SCRIPT_HELPERS_OK\\n")' && env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'invisible(parse("data-raw/coverage-study.R")); cat("COVERAGE_SCRIPT_PARSE_OK\\n")' && git diff --check`
- **Script check result:** exit=0; both markers printed; helper fixtures separated profile and Wald coverage and excluded unavailable intervals; `git diff --check` was clean. This is script-logic evidence only, not a rerun of the 400-fit study or a candidate calibration result.

G4/G5 remain open. The source tree is still dirty and the cache remains historical; no candidate was frozen, no paper file was opened, and no external release or communication occurred.

### Dirty-snapshot source check after coverage documentation and dependency fixes, 2026-12-02

The first full check after correcting the historical coverage interpretation found one undeclared test dependency (`withr`) and one missing namespace import (`stats::contrasts<-`). `withr::local_options()` is used by the global-contrast regression. Added `withr` to `Suggests`, declared `contrasts<-` through roxygen, regenerated `NAMESPACE` and Rd files, and reran the focused group tests (41 passed, no failures or warnings).

The updated full command was `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(reporter="summary", stop_on_failure=TRUE); chk <- devtools::check(document=FALSE); stopifnot(chk$error == 0L, chk$warning == 0L, chk$note == 0L); cat("CURRENT_DIRTY_SNAPSHOT_CHECK_OK\\n")'`. It exited 0; the full test suite passed, `R CMD check --as-cran --no-manual` reported `Status: OK`, and the wrapper printed `CURRENT_DIRTY_SNAPSHOT_CHECK_OK`. The final log is `/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/current-full-check-after-r-cmd-fixes.log`. This is a passing dirty-snapshot check, not G5 exact-frozen-candidate evidence.

### Full suite and site recheck after targeted CRAN-check fixes, 2026-12-02 07:43 UTC

The check warning and note were resolved: `DESCRIPTION` now declares the test-only `withr` dependency, and the package namespace imports `stats::contrasts<-`. `devtools::document()` regenerated the namespace and help files; the focused group regression passed 41 assertions. The subsequent full dirty-snapshot command exited 0, all test files reached `══ DONE ══`, and `R CMD check --as-cran --no-manual` reported `Status: OK` with no errors, warnings, or notes. The direct test run printed two expected invalid-profile-center warnings from `test-profile.R`; those tests verify that no interval is reported when the profile refit does not reproduce the fitted likelihood. Log: `/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/current-full-check-after-r-cmd-fixes.log`.

Visual review during the first updated capture caught a clipped five-column profile-calibration table. The vignette now selects five compact summary columns and labels the cached status field as a non-ok fraction for the June cache, because its old calculation counts every status other than `ok`, including fallback intervals. The updated maintainer script separately counts only explicit open-endpoint statuses and records that definition in summary schema 2. The rendered table fits the article column. After correction, `pkgdown::check_pkgdown()` reported `No problems found`; the safe site build and `python3 tools/check-generated-site.py` passed with 104 HTML pages, 107 images, and `PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`. Offline Chrome capture returned `SITE_VISUAL_CAPTURE_OK pages=104 failures=0 min_height=1092 max_height=16425`; the refreshed 104-row manifest had zero SHA mismatches. The full profile-likelihood article screenshot was inspected after the correction at `/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/fullpage/articles_profile-likelihood.png`.

The exact outputs are dirty-snapshot evidence only: the worktree remains uncommitted, so G4/G5/G6 are not closed. No coverage campaign was rerun, no manuscript or supplement file was opened, and no public upload, push, tag, CRAN submission, GitHub message, or collaborator contact occurred.

### G7 live DRAC recheck, 2026-12-02 07:44 UTC

Using the existing DRAC ControlMaster, `ssh -o BatchMode=yes drac 'squeue -j 846332,846345,846346,846347,846348 -o "%i %T %M %R"; tail -n 5 /scratch/s/snakagaw/freqtls-coverage-3051484/full-846332.out'` exited 0. Job `846332` was RUNNING at 17:13:33; the stdout tail reached group 8, replicate 190/220, with `fitted=TRUE` and `pdHess=TRUE`. The five group counts are ordered 3, 5, 8, 14, 30, so this is 630/1,100 completed datasets; jobs `846345`-`846348` were PENDING on dependency. No final result exists.

The study remains pinned to launch package SHA `30514849e29b005cbff0aa0ace93d384ce62daee`. Current dirty `R/confint.R` and `R/profile.R` changes postdate that launch. Therefore this study can support its launch source only; after it completes, compare its covered behavior with the final source and rerun any affected cells before treating it as final-candidate evidence. Do not restart or duplicate the running chain. G7 remains open.

### Installed-package S3 load-order smoke after namespace change, 2026-12-02 07:45 UTC

`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript tools/smoke_installed_s3_load_order.R '/Users/z3437171/Dropbox/Github Local/bayesTLS'` exited 0. The script installed the current dirty source in a temporary library and passed both `bayesTLS`-first and `freqTLS`-first orders, ending with `INSTALLED_S3_LOAD_ORDER_SMOKE_OK` against bayesTLS 1.0.0. This validates the registered method dispatch on the current tree; it does not close exact-candidate G4.

### Latest site artifact and active coverage recheck, 2026-12-02 08:01 UTC

The post-status-label site artifact was checked against its own screenshot naming convention. The exact verifier recomputed SHA-256 for each PNG named from the manifest's `source` page and checked every row status; it found 104 rows, no missing PNGs, no hash mismatches, and no failed captures, then printed `FINAL_SITE_SCREENSHOTS_HASH_OK`. This confirms artifact integrity for the latest dirty-site capture; the preceding `pkgdown::check_pkgdown()`, deployment-safe build, and generated-site link/accessibility checks are recorded above. The checksum verification was run in a shell with Python 3.13. Site and package checks remain dirty-snapshot evidence, so G4/G5/G6 stay open for the eventual frozen candidate.

At 08:01 UTC, the existing DRAC job `846332` was RUNNING at 17:30:42 elapsed. Its latest three records reached group 8, replicate 197/220, all with `fitted=TRUE` and `pdHess=TRUE`; the two earlier strata (3 and 5 groups) plus these 197 datasets give 637/1,100 completed fits. Dependent jobs `846345`-`846348` remain PENDING. The campaign is still pinned to launch SHA `30514849e29b005cbff0aa0ace93d384ce62daee`; it does not validate later dirty profile/confint edits. Do not restart or duplicate it. G7 remains open.

### Profile warning and rendered-site recheck, 2026-12-02

Pat's read-only user audit identified an adversarial comparison in the profile
tutorial. The wording now says that freqTLS reports when the likelihood does
not identify a parameter and that Bayesian estimates and intervals are
conditional on the specified prior and model. Fisher and Rose independently
confirmed that profile-warning item 10 had been described too narrowly: the
code does not detect a boundary MLE; it warns when a profile refit achieves a
better likelihood than the reported estimate, marks `optimizer_mismatch`, and
notes that a boundary/non-interior solution is one possible explanation. The
R comment, design inventory, and test assertions now describe that exact
behavior. Fisher confirmed the corrected contract. Profile-t calibration
evidence remains a separate open decision pending G7; no interval route or
default was changed.

- **Full dirty-snapshot command after the Bayesian wording edit:** `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(reporter="summary", stop_on_failure=TRUE); chk <- devtools::check(document=FALSE); stopifnot(chk$error == 0L, chk$warning == 0L, chk$note == 0L); cat("CURRENT_DIRTY_SNAPSHOT_CHECK_OK\n")'`
- **Full check result:** exit=0; complete test suite reached `══ DONE ══`; `R CMD check --as-cran --no-manual` reported `Status: OK`; zero errors, warnings, or notes; final marker `CURRENT_DIRTY_SNAPSHOT_CHECK_OK`. Log: `/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/full-test-check-after-neutral-bayes-wording.log`. The subsequent profile comment, design wording, and two test assertions received a focused profile-test rerun, so this full check is not final-candidate evidence.
- **Focused profile regression command:** `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'testthat::test_local(filter="profile", reporter="summary", stop_on_failure=TRUE); cat("PROFILE_WARNING_CONTRACT_OK\n")' && git diff --check`
- **Focused result:** exit=0; `══ DONE ══` and `PROFILE_WARNING_CONTRACT_OK`; the two warnings were expected invalid-center fixtures confirming no interval is reported when the profile refit does not reproduce the fitted likelihood.
- **Rendered-site command:** `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'pkgdown::check_pkgdown()' && env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript tools/build-site.R . && python3 tools/check-generated-site.py`. Exit=0; pkgdown reported no problems; generated-site check reported 104 HTML pages, 107 images, and `PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`. The builder emitted only the existing Pandoc `--katex`/`--mathjax` deprecation notices. The generated-site result log is `/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/generated-site-check-after-profile-contract.log`; the separate `pkgdown::check_pkgdown()` log is `/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/pkgdown-check-after-profile-contract.log` and ends with `No problems found.`
- **Full-page visual command:** `cd /tmp && python3 /Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/capture-site-pages.py`. Exit=0; `SITE_VISUAL_CAPTURE_OK pages=104 failures=0 min_height=1092 max_height=16425`.
- **Screenshot integrity command:** `python3 /Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/verify-screenshot-manifest.py /Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/fullpage/manifest.tsv`. Output: `rows=104 missing=0 mismatch=0 failed=0` and `SITE_SCREENSHOT_MANIFEST_OK`. I inspected the updated `articles_profile-likelihood.png`; the neutral comparison, historical coverage explanation, and table fit the page. A targeted rendered-site search found none of the former Bayesian wording, the inaccurate boundary-MLE claim, or stale duration/function-map phrases.

The full suite/source check above and the focused regression/site checks apply to the current dirty tree, not a frozen source archive. G4/G5/G6 remain open until the complete exact-candidate gates are rerun. No paper materials were opened or uploaded and no external communication occurred.

At 08:24 UTC, the existing DRAC job `846332` remained RUNNING at 17:53:23 elapsed and had reached group 8, replicate 206/220 (646/1,100 fits cumulatively); all three latest fits converged with positive-definite Hessians. Jobs `846345`-`846348` remained pending on dependency. G7 remains open and the campaign must not be restarted or duplicated.

### Ownership lease renewal, 2026-12-02 08:25 UTC

`env CODEX_ACTION=continue /Users/z3437171/shinichi-brain/tools/lane_preflight.sh .` confirmed branch `codex/freqtls-020-correctness`, Cursor PR #66 as a separate lane, and two other live worktrees. The expired local lease was renewed with `LANE_ID=codex:freqtls-020-correctness /Users/z3437171/shinichi-brain/tools/lane_lease.sh --claim freqTLS --paths 'R/,src/,tests/,man/,vignettes/,DESCRIPTION,NAMESPACE,NEWS.md,ROADMAP.md,SPEC.md,README.Rmd,_pkgdown.yml,data-raw/coverage-study.R,docs/design/,docs/dev-log/known-limitations.md,.unlazy/' --ttl 8 --note 'Continue Daniel Ecology Letters freqTLS 0.2.0 implementation and local verification; PR #66, check-log overlap, and manuscript materials excluded'`. A follow-up `lane_lease.sh --list freqTLS` exited 0 and showed `codex:freqtls-020-correctness` as live with exactly those paths. No other lane was edited.

### Full current-snapshot suite after warning correction, 2026-12-02 08:33 UTC

`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(reporter="summary", stop_on_failure=TRUE); cat("CURRENT_DIRTY_FULL_SUITE_OK\n")'` exited 0 on local R 4.6.0/macOS arm64. Testthat reached `══ DONE ══` and printed `CURRENT_DIRTY_FULL_SUITE_OK`. The only warnings were the two intentional invalid-profile-center fixtures, which assert that a profile refit that fails to reproduce the fitted likelihood yields no confidence interval. Log: `/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/full-test-after-profile-contract.log`. This full suite postdates the warning comment, design description, and regression assertion edits; G5 still requires a source check on the final exact candidate.

### Full dirty-snapshot source check after profile-warning correction, 2026-12-02 08:42 UTC

**CHECK:** `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'chk <- devtools::check(document=FALSE); stopifnot(chk$error == 0L, chk$warning == 0L, chk$note == 0L); cat("CURRENT_DIRTY_SOURCE_CHECK_OK\n")'`

**EXPECT:** `CURRENT_DIRTY_SOURCE_CHECK_OK` and `Status: OK` with zero errors, warnings, and notes.

**EVIDENCE:** exit=0 on R 4.6.0/macOS arm64; package installation, code checks, examples, installed test suite, and rebuilt vignettes passed. The output ended with `Status: OK` and `CURRENT_DIRTY_SOURCE_CHECK_OK`. Log: `/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/source-check-after-profile-contract.log`. This includes the profile-warning comment, design correction, test assertions, and neutral profile-vignette wording, but remains dirty-snapshot evidence; G5 still requires the exact frozen-candidate archive/check.

### G7 checkpoint provenance and partial-status audit, 2026-12-02 08:42 UTC

This supersedes the earlier G7 audit note that said the current campaign runner omitted loaded-package provenance. The live checkpoint itself records the required runtime fields: `candidate_base_sha=30514849e29b005cbff0aa0ace93d384ce62daee`, `candidate_worktree_dirty=FALSE`, package source SHA-256 `5a58bbccd46b7af84cd6575382cc885cc2abd96e65f7472f757777ea9d7ff8db`, loaded package path `/scratch/s/snakagaw/freqtls-coverage-3051484/source`, loaded DLL SHA-256 `a19a2963feeb4ec31305f120590b47f27a77c715886f5c07600b8635bfd12c27`, TMB `1.9.18`, runtime identity SHA-256 `f75c8bee82bc06a58d077b218435234c35e2fd2f3267e65ede1336935ccd7aee`, runner SHA-256 `da798b9a5a38d3c07561208ee2d629dbd79a29fe67f4b982f783f97268c77b22`, helper SHA-256 `e18262e9e500a56a61768bdf4e90b3d92e637b1760964a3a450b5dad6f938a7a`, `nsim=220`, `nboot=199`, and `npoints=20`.

The exact remote audit loaded `StdEnv/2023 gcc/12.3 r-bundle-bioconductor/3.21` and read `/scratch/s/snakagaw/freqtls-coverage-3051484/full-results.rds.checkpoint.rds` with R. At the captured checkpoint, 3,270 interval rows represented 654 datasets: 3, 5, and 8 groups had 220, 220, and 214 datasets respectively. The returned-method/status table contained 654 profile `ok` rows, 1,308 bootstrap rows, 1,307 Wald `ok` rows, and one Wald `unavailable` row. It contained zero `invalid_center` results and zero requested/returned method mismatches. Raw stdout tail reported group 8 replicate 214/220 with `fitted=TRUE` and `pdHess=TRUE` for each latest fit. Full output: `/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/drac-checkpoint-audit-2026-12-02-0842.log`.

This confirms that the run is provenance-pinned to its clean launch candidate, not that it matches the later dirty candidate. The zero `invalid_center` count is not informative because the launch code had no such status. The zero fallback count is structurally expected because the runner requests `fallback=FALSE`; neither count establishes that the later `confint()` invalid-center routing leaves all campaign rows unchanged. Fit diagnostics and the four non-profile rows per dataset (CTmax Wald/bootstrap and sigma_CTmax Wald/bootstrap) may be retained as launch-provenance, method-specific supporting evidence because their fit, Wald, bootstrap, TMB, and runner paths are unchanged. They do not satisfy exact-candidate G7. Profile CTmax rows still require current-path reconciliation across the requested datasets, or a documented per-method provenance verifier. Do not restart or duplicate the active chain. G7 remains open pending validation of all 1,100 datasets × 5 rows, result-verifier success, and Fisher's statistical review.

### G7 launch/current profile-endpoint parity, 2026-12-02

To assess the known endpoint-bracketing change while the full baseline study runs, I applied the same saved script, `/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/profile-parity-one-dataset.R`, in the clean launch worktree at `30514849e29b005cbff0aa0ace93d384ce62daee` and the current dirty worktree at `e315c76ddee8be9190e30123efdc4bb9bcde366e`. The deterministic 8-group data use the study's `n_groups=8`, `replicate=1` seed `718001`, and profile `CTmax` with `fallback=FALSE`, `npoints=20`.

**CHECK:** in the launch worktree, run `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript /Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/profile-parity-one-dataset.R /tmp/freqtls-profile-parity-launch.rds`; in the current worktree, use the same command with `/tmp/freqtls-profile-parity-current.rds`. Then run `Rscript /Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/compare-profile-parity.R`.

**EXPECT:** matching seed, CTmax estimate, profile status, method, convergence code, and `pdHess`; endpoint differences below `1e-10`.

**EVIDENCE:** exit=0; launch and current estimates were both `36.14487944046397`; `conf.status=ok`, method `profile`, fit code 0, and `pdHess=TRUE` in both. The maximum endpoint difference was `1.59e-12`. A preliminary exact floating-point comparison was too strict and failed on that 1e-12 difference; the documented `1e-10` numerical check passed. Logs and RDS outputs are local in the evidence directory and `/tmp`. This is a single deterministic parity check for one regular profile case only; it does not establish current-source profile coverage, invalid-center behavior, campaign failure/status rates, or a replacement for G7's 5,500-row run and review.

### G7 live checkpoint failure-count reconciliation, 2026-12-02 08:52 UTC

A read-only checkpoint summary found 657 completed datasets (3,285 interval rows): zero fit failures, zero non-positive-definite Hessians, one unavailable interval, zero method fallbacks, and zero failed bootstrap refits. The rows by group count were 3 groups=220 datasets, 5 groups=220, and 8 groups=217; no rows exist yet for 14 or 30 groups. Log: `/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/drac-partial-failure-counts-2026-12-02.log`. This is partial progress only, not a coverage result or G7 pass.

### Current pkgdown top-fold review, 2026-12-02 09:00 UTC

The latest generated site snapshot was reviewed visually from all five current contact sheets (`contact-current-00.jpg` through `contact-current-04.jpg`), covering the top fold of all 104 HTML pages. The 404 page is the expected not-found template. No broken headers, clipping, overlap, or visibly malformed page layout was found. The updated full-page profile-likelihood page was also inspected separately; its table and revised warning explanation are legible. This is visual evidence for the dirty generated snapshot only; it does not close frozen-candidate G6. Screenshot manifest validation remains 104 rows, zero missing files, zero hash mismatches, zero failures.

### G7 live DRAC recheck, 2026-12-02 09:02 UTC

Using the existing Tamia ControlMaster, the read-only command `ssh -S /Users/z3437171/.ssh/cm-snakagaw@tamia.alliancecan.ca:22 -o BatchMode=yes tamia 'squeue -j 846332,846345,846346,846347,846348 -o "%i %T %M %R"; tail -n 8 /scratch/s/snakagaw/freqtls-coverage-3051484/full-846332.out'` exited 0. Job `846332` is RUNNING at 18:30:50; `846345`–`846348` remain pending on dependency. The output shows all 220 fits in the 8-group stratum completed with `fitted=TRUE` and `pdHess=TRUE`, bringing fit progress to 660/1,100 datasets across the 3-, 5-, and 8-group strata. This tail is not the final checkpoint-row verifier. No 14- or 30-group output is present yet. Preserve launch provenance; G7 remains open, and the active chain must not be restarted or duplicated.

### Independent Rose re-review, 2026-12-02 09:05 UTC

Rose re-reviewed the corrected profile-warning contract read-only. She confirmed that the implementation, regression assertions, design inventory, after-task note, and rendered profile article agree: the code reports a better likelihood at a refit and uses `optimizer_mismatch`; boundary/non-interior optimum and optimizer mismatch are possible explanations, not a direct boundary-MLE detector. The rendered article contains only qualified boundary caveats. No stale direct-detection statement remains in this scope. Rose's review applies to the dirty snapshot and is not frozen-candidate sign-off.

### Full-page band review of all rendered pages, 2026-12-02

To check content below the fold across the entire site, I generated 13 offline contact sheets from the 104-page full-page capture manifest. The 312 panels sample the top, middle, and bottom of every rendered page (short pages contribute their distinct available bands). I reviewed all sheets. No clipping, overlapping content, broken figures, or malformed layout was visible; the 404 page is the expected not-found capture. This supplements the top-fold pass and per-page screenshot/hash checks. It is a visual-layout review, not a line-by-line scientific-content audit, and applies to the dirty snapshot only.

**CHECK:** `/usr/bin/python3 /Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/make-full-page-band-sheets.py`

**EXPECT:** `FULL_PAGE_BAND_SHEETS_OK pages=104 panels=312 sheets=13`

**EVIDENCE:** exit=0; all 13 offline sheets were reviewed. Generator and sheets are private under `/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/` (`make-full-page-band-sheets.py`, `page-bands-00.jpg`–`page-bands-12.jpg`).

### G7 live DRAC progress, 2026-12-02 09:47 UTC

A follow-up read-only poll of the existing chain showed job `846332` RUNNING at 19:14 elapsed and `846345`–`846348` PENDING on dependency. Its latest output reached the 14-group stratum, replicate 10/220, after completing the 3-, 5-, and 8-group strata. This is 670/1,100 fits with observed `fitted=TRUE` and `pdHess=TRUE`; it is not a verified interval-row total or coverage result. The study remains pinned to its clean launch SHA, and G7 remains open.

### Recheck of prior inference findings on the current dirty source, 2026-12-02 10:09 UTC

**CHECK:** `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'testthat::test_local(filter = "followup-a-2pl|followup-a-absolute-thresholds", reporter = "summary", stop_on_failure = TRUE); cat("OPEN_INVERSION_AND_FIXED_ASYMPTOTE_REGRESSIONS_OK\\n")'`

**EXPECT:** `OPEN_INVERSION_AND_FIXED_ASYMPTOTE_REGRESSIONS_OK`

**EVIDENCE:** exit=0 on local macOS arm64, R 4.6.0; both files reached `══ DONE ══` and the success marker printed. The test suite exercises the valid fixed `.61/.84` pair and requires percentile limits to be withheld when only 3 of the requested absolute-threshold inversions are usable; it also checks inversion counts and retained draws.

**CHECK:** `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'pkgload::load_all(".", quiet = TRUE); d <- expand.grid(temp = seq(30, 42, by = 2), time = c(30, 60, 120, 240, 480)); codes <- withCallingHandlers(freqTLS:::check_tls_data(y = rep(0, nrow(d)), n = rep(1, nrow(d)), time = d$time, temp = d$temp, left_censored = rep(TRUE, nrow(d)), censor_limit = rep(0.02, nrow(d)), family_code = 2L), warning = function(w) invokeRestart("muffleWarning")); stopifnot("all_left_censored" %in% codes); cat("ALL_CENSORED_DIAGNOSTIC_CODES:", paste(codes, collapse = ","), "\\nALL_CENSORED_DIAGNOSTIC_OK\\n")'`

**EXPECT:** output includes `all_left_censored` and `ALL_CENSORED_DIAGNOSTIC_OK`.

**EVIDENCE:** exit=0 on local macOS arm64, R 4.6.0; codes were `all_left_censored,up_not_approached`; marker printed. These rechecks confirm the prior all-censored, fixed-asymptote, and minimum-inversion findings are fixed on the current dirty snapshot. They do not close G4 or replace exact-candidate checks and review.

### G7 live DRAC progress, 2026-12-02 10:34 UTC

The existing DRAC chain is still RUNNING, with dependent jobs `846345`–`846348` pending. Output has reached the 14-group stratum, replicate 20/220: 680/1,100 fits across completed 3-, 5-, and 8-group strata plus 20 of 220 at 14 groups. The most recent fit reports `fitted=TRUE` and `pdHess=TRUE`. This is a fit-progress count, not verified interval coverage; no 30-group result exists yet. G7 remains open.

### G7 progress at overnight checkpoint, 2026-12-02 11:40 UTC

At the latest read-only DRAC poll, parent job `846332` was RUNNING at 21:07:56; dependent jobs `846345`–`846348` remain PENDING on dependency. The 14-group stratum reached replicate 33/220, bringing fit progress to 693/1,100 across the first four strata. The last reported fit had `fitted=TRUE` and `pdHess=TRUE`. The 30-group stratum has not started; this is not a verified interval-row total or coverage result. The clean launch SHA and candidate-provenance limitations remain as documented above. Do not restart or duplicate the campaign. G7 remains open.

### G7 last live poll before overnight checkpoint, 2026-12-02 11:43 UTC

Parent job `846332` is RUNNING at 21:12:30. Its latest log reached the 14-group stratum, replicate 34/220, bringing fit progress to 694/1,100. The most recent fit converged with `pdHess=TRUE`; dependent continuation jobs remain pending. No result verifier has run, the 30-group stratum has not started, and G7 remains open.

### Focused follow-up regression refresh and G7 live poll, 2026-12-02 12:09 UTC

**CHECK:** `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'testthat::test_local(filter = "followup-a|followup-b|censored-beta|multiple-ctmax", reporter = "summary", stop_on_failure = TRUE); cat("DAN_FOLLOWUP_REGRESSIONS_OK\n")' && git diff --check`

**EXPECT:** Exit 0, `══ DONE ══`, `DAN_FOLLOWUP_REGRESSIONS_OK`, and no whitespace errors.

**EVIDENCE:** Exit 0 on the active dirty worktree at `e315c76ddee8be9190e30123efdc4bb9bcde366e`; testthat completed the fixed-asymptote 2PL, group-varying absolute inversion, left-censored Beta, likelihood-stability, bayesTLS compatibility, and multiple independent CTmax random-intercept test files. The success marker printed, and `git diff --check` passed. This is focused regression evidence, not the exact frozen-candidate G4/G5 result.

**G7 live CHECK:** Read-only `squeue`/`scontrol` and stdout poll of the already-running DRAC chain. At 12:09 UTC, parent `846332` remained RUNNING at 21:35 elapsed; continuation jobs `846345`–`846348` remained pending on dependency. The last stdout line reached 14 groups, replicate 39/220, bringing fit progress to 699/1,100; the latest reported fit had `fitted=TRUE` and `pdHess=TRUE`. The durable checkpoint file had not advanced past its 07:03 UTC timestamp, so this is log progress only and not a verified interval-row count. The 30-group stratum and final result verifier remain outstanding. Preserve the clean launch-candidate provenance and do not restart or duplicate the job.

**G7 checkpoint CHECK:**

```sh
ssh -o BatchMode=yes -o ControlPath=/Users/z3437171/.ssh/cm-snakagaw@tamia.alliancecan.ca:22 tamia 'module load StdEnv/2023 gcc/12.3 r-bundle-bioconductor/3.21 >/dev/null 2>&1 && Rscript -e '\''x <- readRDS("/scratch/s/snakagaw/freqtls-coverage-3051484/full-results.rds.checkpoint.rds"); d <- x$replicate_results; key <- paste(d$n_groups, d$replicate, sep = ":"); cat("DATASETS:", length(unique(key)), "ROWS:", nrow(d), "\\n"); cat("ROWS_PER_DATASET_ALL_FIVE:", all(table(key) == 5L), "\\n"); print(table(d$n_groups)); cat("REQUESTED_METHODS:\\n"); print(table(d$target, d$method_requested)); cat("RETURNED_STATUS:\\n"); print(table(d$method_returned, d$conf_status, useNA = "ifany")); cat("FIT_STATUS:\\n"); print(table(d$fit_converged, d$pd_hess, useNA = "ifany")); cat("FAILED_BOOTSTRAPS:", sum(d$n_boot_failed, na.rm = TRUE), "\\n"); cat("RUNTIME:", x$meta$runtime_identity_sha256, "TMB:", x$meta$tmb_version, "UPDATED:", format(x$meta$updated), "\\n")'\'''
```

Summarize `replicate_results` by dataset, target, requested method, returned method/status, convergence/Hessian state, and failed bootstrap count.

**EXPECT:** each completed dataset has exactly five rows; metadata retains the pinned candidate/runtime; summaries distinguish unavailable intervals and failed bootstrap refits.

**EVIDENCE:** Exit 0 using `StdEnv/2023 gcc/12.3 r-bundle-bioconductor/3.21` against `/scratch/s/snakagaw/freqtls-coverage-3051484/full-results.rds.checkpoint.rds`. Checkpoint metadata updated at `2026-12-02 07:12:55` and retains base SHA `30514849e29b005cbff0aa0ace93d384ce62daee`, runtime identity `f75c8bee82bc06a58d077b218435234c35e2fd2f3267e65ede1336935ccd7aee`, TMB `1.9.18`, 220 replicates per group cell, 199 bootstrap refits, and 20 profile points. It contains 701 distinct datasets and 3,505 rows; every observed dataset has all five rows. For each target/method pair, requested counts equal 701. The returned-status table contains 701 profile `ok`, 1,401 Wald `ok`, 1 Wald `unavailable`, and 1,402 bootstrap rows. All 3,505 fits converged with `pdHess=TRUE`; failed bootstrap refits total zero. Group 30 is absent, so this remains partial progress, not a coverage estimate or G7 pass. The parent job remains RUNNING and the dependent continuation jobs remain pending; no restart or duplicate was made.

**G7 later checkpoint advancement:** Repeated the exact read-only structural/status summary command above against the same checkpoint after it advanced. It now contains 702 datasets and 3,510 rows, all five rows per dataset, with 220 datasets each for groups 3, 5, and 8 and 42 datasets for group 14. The status counts are 702 profile `ok`, 1,403 Wald `ok`, 1 Wald `unavailable`, and 1,404 bootstrap rows. All 3,510 fits converged with positive-definite Hessians, and failed bootstrap refits remain zero. Metadata was updated at `2026-12-02 07:17:40`; group 30 is still absent. This is checkpoint progress only, not a coverage result or G7 pass.

**Current-source edge-case parity CHECK:** `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'pkgload::load_all(".", quiet = TRUE); ng <- 3L; replicate_i <- 193L; seed <- 710000L + ng * 1000L + replicate_i; d_hours <- simulate_tls(temps = seq(30, 42, by = 2), times = c(0.5, 1, 2, 4, 8), reps = 3, n = 20, low = 0.02, up = 0.98, k = 5, CTmax = 36, z = 4, family = "binomial", re_sd = 1.5, n_re_groups = ng, re_group_name = "colony", tref = 1, seed = seed); d <- standardize_data(d_hours, temp = "temp", duration = "duration", n_total = "total", n_surv = "survived", duration_unit = "hours"); fit <- suppressWarnings(fit_tls(tls_bf(survived | trials(total) ~ time(duration) + temp(temp), CTmax ~ 1 + (1 | colony)), data = d, family = "binomial", tref = 60, quiet = TRUE)); ci <- suppressWarnings(suppressMessages(confint(fit, parm = "sigma_CTmax", level = 0.95, method = "wald", fallback = FALSE))); stopifnot(fit$convergence$code == 0L, isTRUE(fit$convergence$pdHess), ci$conf.status == "unavailable", is.finite(ci$estimate), !is.finite(ci$conf.high)); cat(sprintf("CURRENT_PROFILE_SOURCE_UNAVAILABLE_WALD_REPRODUCED seed=%d estimate=%.17g low=%.17g high=%s status=%s pdHess=%s\\n", seed, ci$estimate, ci$conf.low, format(ci$conf.high), ci$conf.status, fit$convergence$pdHess))'`

**EXPECT:** the deterministic seed reproduces a converged `pdHess=TRUE` fit with a `sigma_CTmax` Wald interval marked unavailable because its upper limit is non-finite.

**EVIDENCE:** Exit 0 on the current dirty source. Baseline metadata reports estimate `1.9388156679805036e-05`, limits `[0, Inf]`, status `unavailable`; current source reports `1.9388156535517358e-05`, the same limits and status, and `pdHess=TRUE` (absolute estimate difference `1.44e-13`). This checks only this one unavailable variance interval and does not substitute for current-source profile reconciliation across all datasets.

### Installed-package S3 load-order refresh, 2026-12-02

**CHECK:** `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript tools/smoke_installed_s3_load_order.R '/Users/z3437171/Dropbox/Github Local/bayesTLS'`

**EXPECT:** Both fresh-session order markers and `INSTALLED_S3_LOAD_ORDER_SMOKE_OK`.

**EVIDENCE:** Exit 0 on R 4.6.0/macOS arm64, installing the current dirty source into a temporary library and testing against local bayesTLS 1.0.0. `INSTALLED_LOAD_ORDER_OK: bayesTLS-first`, `INSTALLED_LOAD_ORDER_OK: freqTLS-first`, and the final success marker were present. This confirms installed method dispatch for both load orders on this snapshot; the frozen candidate and independent review are still required to close G4.

### Full dirty-snapshot suite and package-check refresh, 2026-12-02 13:27 UTC

**CHECK:** From `/Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS`, run `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(reporter="summary", stop_on_failure=TRUE); cat("CURRENT_DIRTY_FULL_SUITE_OK\\n")'`.

**EXPECT:** Exit 0, `══ DONE ══`, and `CURRENT_DIRTY_FULL_SUITE_OK`.

**EVIDENCE:** Exit 0 on R 4.6.0/macOS arm64 at HEAD `e315c76ddee8be9190e30123efdc4bb9bcde366e`. The complete suite covered the original package tests and the current Follow-up A/B regression files; it reached `══ DONE ══` and printed the success marker. Two deliberate invalid-profile-center warning fixtures were reported as expected. This verifies the dirty snapshot only.

**CHECK:** `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'chk <- devtools::check(document=FALSE); stopifnot(chk$error == 0L, chk$warning == 0L, chk$note == 0L); cat("CURRENT_DIRTY_SOURCE_CHECK_OK\\n")'`.

**EXPECT:** Exit 0, `Status: OK`, zero errors, warnings, and notes, and `CURRENT_DIRTY_SOURCE_CHECK_OK`.

**EVIDENCE:** Exit 0 on R 4.6.0/macOS arm64 at the same dirty HEAD. `R CMD check --as-cran --no-manual` completed package build, installation, examples, tests, and vignette rebuild, reporting `Status: OK` with zero errors, warnings, and notes; the wrapper printed `CURRENT_DIRTY_SOURCE_CHECK_OK`.

**CHECK:** `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'pkgdown::check_pkgdown()'`.

**EXPECT:** Exit 0 and `✔ No problems found.`

**EVIDENCE:** Exit 0 on the same dirty snapshot; pkgdown reported `No problems found.` It printed existing deprecated `--katex` configuration warnings. This is the pkgdown configuration check, not a new rendered-site capture.

**G7 live CHECK:** Read-only query of the already-running DRAC chain through the existing Tamia ControlMaster at 2026-12-02 13:31:41 UTC. Parent `846332` remained RUNNING at 23:00:53 elapsed; dependent jobs `846345`-`846348` remained PENDING. Stdout reached the 14-group stratum, replicate 57/220, giving 717/1,100 fit progress after the completed 3-, 5-, and 8-group strata. The latest two fits reported `fitted=TRUE` and `pdHess=TRUE`. This is progress only; the 30-group stratum, complete result-row verification, interval-coverage analysis, and Fisher's final review remain open. The worktree is dirty, so G4/G5 remain open as well.

### Canonical reference-time default correction, 2026-12-02

The SPEC's conceptual `fit_tls()` signature still listed `tref=1`, although the implemented public default is `tref=NULL`, resolved to 60 minutes. I updated the signature to match `R/fit_tls.R` and clarified that bare column/formula inputs must already use minutes. `simulate_tls()` retains its separate `tref=1` default, and the end-to-end example explicitly sets that matching reference.

**CHECK:** `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'testthat::test_local(filter="reference-time|followup-a-bootstrap-inversion", reporter="summary", stop_on_failure=TRUE); stopifnot(is.null(formals(freqTLS::fit_tls)$tref)); cat("REFERENCE_TIME_AND_BOOTSTRAP_INVERSION_OK\\n")'`

**EXPECT:** Exit 0, `══ DONE ══`, and `REFERENCE_TIME_AND_BOOTSTRAP_INVERSION_OK`.

**EVIDENCE:** The R command exited 0 and printed the success marker. It passed the one-hour/default reference-time regressions and the draw-specific crossed `CTmax`/`z` plus shape-coefficient bootstrap-inversion regressions. An initially overbroad static search also matched the valid explicit `tref=1` end-to-end example and made its wrapper exit 1; the focused signature check below distinguishes the function default from that example.

**STATIC CHECK:** `if rg -n '^`fit_tls\\([^`]*tref=1' SPEC.md; then echo 'STALE_FIT_TLS_DEFAULT_FOUND'; exit 1; fi; git diff --check; printf 'SPEC_REFERENCE_TIME_DEFAULT_OK\\n'`

**EXPECT:** Exit 0 and `SPEC_REFERENCE_TIME_DEFAULT_OK`.

**EVIDENCE:** Exit 0; the signature search found no stale `fit_tls(..., tref=1)` default, `git diff --check` passed, and the success marker printed. `SPEC.md` is internal specification text and is not included in the package help-site build.

### Beta censor-input and extreme-curvature regressions, 2026-12-02

**CHECK:** `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript -e 'devtools::test(filter="censoring-standardize|likelihood-stability", stop_on_failure=TRUE)' && git diff --check`

**EXPECT:** Exit 0, `[ FAIL 0 | WARN 0 | SKIP 0 | PASS 128 ]`, and no whitespace errors.

**EVIDENCE:** Exit 0 on the dirty `codex/freqtls-020-correctness` worktree, R 4.6 arm64. The tests confirm that exact Beta values below their declared limit are rejected before clamping; explicitly flagged placeholders stay unchanged even when `proportion_eps` exceeds their limit; exact values at the limit are accepted; saturated logits at ±710 have finite Hessians; and censor limits of `1e-10` with small Beta shapes and `1e-155` have finite values, scores, and Hessians matching R `pbeta()` and finite-difference references. This is focused G1/G2 evidence, not the frozen-candidate G4 gate.

**OPEN NUMERICAL FINDING:** An independent probe found the uncensored Beta density loses score accuracy at `phi = 1e17` (`dbeta()` value and TMB score disagree). A trial stable-value implementation restored the likelihood value but did not restore the AD score, so that trial was reverted. The exact-density high-`phi` case remains open for a separately verified fix; no accuracy claim is made for it.

### Exact Beta precision and draw-specific inversion repairs, 2026-12-02

The high-precision exact Beta finding above was resolved with a stable deviance
form for large shapes. Independent threshold review also found that bootstrap
inversions could use original-fit rather than draw-specific coefficients, that
an exact asymptote endpoint in an unrelated one-hot cell could discard a valid
draw, and that a named temperature column was omitted by a duplicate extraction
whitelist. The candidate now updates draw coefficients, handles one-hot
endpoints directly, and uses the already-validated temperature-variable set.

**CHECK:** `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla -e 'devtools::document(); cat("DOCUMENTATION_REGENERATED_OK\\n")'`

**EXPECT:** Exit 0 and `DOCUMENTATION_REGENERATED_OK`.

**EVIDENCE:** Exit 0 on R 4.6.0/macOS arm64. Roxygen regenerated the help files
for the corrected public extraction and prediction descriptions and printed
the success marker.

**CHECK:** `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla -e 'devtools::test(filter = "likelihood-stability|censored-beta|revision-likelihood|followup-a-bootstrap-inversion|followup-a-absolute-thresholds|extract-tdt|^predict$|^fit-beta$|^fit-beta-binomial$|beta-binomial-phi", reporter = "summary", stop_on_failure = TRUE); cat("CURRENT_NUMERICS_AND_INVERSION_REGRESSIONS_OK\\n")' && git diff --check`

**EXPECT:** Exit 0, `══ DONE ══`, the success marker, and a clean whitespace
check.

**EVIDENCE:** Exit 0 on the shared worktree at dirty HEAD
`e315c76ddee8be9190e30123efdc4bb9bcde366e`. The selected numerical, censoring,
likelihood, beta-family recovery, prediction, extraction, absolute-threshold,
and bootstrap-inversion test files all completed without failures; the success
marker printed and `git diff --check` passed. The draw-specific public test
checks all eight roots per quantity (four crossed cells by two engineered
draws); each `CTmax` root at 240 minutes and `T_crit` root at 80 minutes
reproduces target survival 0.43 from its matched draw, including a one-hot
asymptote at its exact lower endpoint.

At `p = y = 0.5`, `phi = 1e17`, the compiled exact Beta NLL is
`-19.3461819378047`, within `3.6e-15` of R `dbeta()`, and its `log_phi` score is
`-0.5`; a mixed exact/censored row gives score `-0.500000020679515` with a
finite Hessian. A 392-point probe through `phi = 1e17` found no nonfinite
Hessians. This does not claim representability for extreme off-center log
densities beyond double-precision range.

### Full dirty-snapshot and local-site verification after likelihood/inversion fixes, 2026-12-02

**CHECK:** `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla -e 'devtools::test(reporter="summary", stop_on_failure=TRUE); cat("CURRENT_DIRTY_FULL_SUITE_OK\\n")'`

**EXPECT:** Exit 0, `══ DONE ══`, and `CURRENT_DIRTY_FULL_SUITE_OK`.

**EVIDENCE:** Exit 0 on R 4.6.0/macOS arm64 at dirty HEAD
`e315c76ddee8be9190e30123efdc4bb9bcde366e`. The complete suite covered the
original tests and current Follow-up A/B regression files and reached `══ DONE
══`. Two deliberately invalid profile-center fixtures produced their expected
warnings; all assertions passed. This is not a frozen-candidate check.

**CHECK:** `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla -e 'chk <- devtools::check(document=FALSE); stopifnot(chk$error == 0L, chk$warning == 0L, chk$note == 0L); cat("CURRENT_DIRTY_SOURCE_CHECK_OK\\n")'`

**EXPECT:** Exit 0, `Status: OK`, zero errors/warnings/notes, and the success
marker.

**EVIDENCE:** Exit 0 on R 4.6.0/macOS arm64 using R 4.6.0 and Apple clang. The
source package built, installed, ran examples and tests, rebuilt every
package vignette, and ended `Status: OK` with zero errors, warnings, or notes.

**CHECK:** `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla -e 'pkgdown::check_pkgdown()' && env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript tools/build-site.R . && python3 tools/check-generated-site.py`

**EXPECT:** Exit 0, pkgdown reports no problems, generated-site validation
reports all HTML pages and images checked, and the accessibility/link marker is
printed.

**EVIDENCE:** Exit 0. `pkgdown::check_pkgdown()` reported no problems (with
the existing deprecated `--katex` option notices). The safe site builder
finished and removed the internal AGENTS/CLAUDE/SPEC pages. The generated-site
checker reported `HTML_PAGES=104`, `IMAGES_CHECKED=107`, and
`PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`.

**CHECK:** `PYTHONPATH=/tmp/freqtls-playwright-audit python3 /Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-inference-repair/capture-site-pages.py`

**EXPECT:** Exit 0, `SITE_VISUAL_CAPTURE_OK pages=104 failures=0`, and one
manifest row with screenshot hash per generated page.

**EVIDENCE:** Exit 0; all 104 generated HTML pages loaded locally and were
captured with no failures. Heights ranged from 1,092 to 16,425 pixels. The
index, getting-started, prediction, extraction, profile-likelihood, and
heat-injury pages were visually inspected; they rendered their current content
and figures without layout failures. External status badges are blocked by the
offline capture's network policy, so their fetched icons are not part of this
visual evidence.

**CHECK:** `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla tools/smoke_installed_s3_load_order.R '/Users/z3437171/Dropbox/Github Local/bayesTLS'`

**EXPECT:** Exit 0, both package load-order markers, and
`INSTALLED_S3_LOAD_ORDER_SMOKE_OK`.

**EVIDENCE:** Exit 0 after installing the current source in a temporary
library. The installed-package checks passed with `bayesTLS` 1.0.0 loaded
first and with `freqTLS` loaded first.

**G7 LIVE CHECK:** `ssh -o BatchMode=yes drac 'squeue -j 846334,846332,846345,846346,846347,846348 -o "%i %T %M %R"; tail -n 3 /scratch/s/snakagaw/freqtls-coverage-3051484/full-846334.out; stat -c "%y %s" /scratch/s/snakagaw/freqtls-coverage-3051484/full-results.rds.checkpoint.rds'`

**EXPECT:** Identify each live/terminal job and check that a running job is
advancing its log and durable checkpoint; never restart a healthy process.

**EVIDENCE:** At 2026-12-02 15:18 UTC, parent job `846332` was `TIMEOUT`; its
one-day time limit had been reached. Continuation `846334` remained `RUNNING`
and had reached group 14 replicate 80/220; the checkpoint advanced to
`2026-12-02 10:18:30 EST`. It contains 739 distinct datasets (3,695 rows),
with exactly five rows per dataset and group counts 220, 220, 220, and 79 for
3, 5, 8, and 14 random-effect levels, respectively. All 3,695 fits converged
with positive-definite Hessians and no failed bootstrap refits. Metadata pins
base SHA `30514849e29b005cbff0aa0ace93d384ce62daee`, clean source, runner SHA
`da798b9a5a38d3c07561208ee2d629dbd79a29fe67f4b982f783f97268c77b22`, and
runtime identity `f75c8bee82bc06a58d077b218435234c35e2fd2f3267e65ede1336935ccd7aee`.
That base predates the current candidate, so these remain old-base progress,
not candidate calibration evidence.

At the same time, duplicate continuation `846345` failed after 9:31 because it
could not rename the shared temporary checkpoint file. It and `846334` started
from the same 730-dataset checkpoint at the same time; dependent jobs
`846346`–`846348` refused automatic retry. No new job was started, and the
healthy `846334` process was left untouched. The experiment launcher/checkpoint
collision needs repair before the new, frozen-candidate study is submitted.

### Coverage checkpoint single-writer guard, 2026-12-02

The coverage runner now acquires an exclusive lock directory beside its
private output before reading or writing a resumable checkpoint. The lock
records PID, host, and UTC start time; an existing lock fails closed and
requires the operator to confirm that the owner is inactive before removing a
stale lock. Checkpoint writes use a unique temporary file in the checkpoint
directory before atomic replacement. Resume validation now compares the
coverage-helper source hash as well as runner and package fingerprints, and
lock acquisition occurs after those fingerprints are computed. The existing
remote old-base campaign was not restarted or modified.

An independent reproducibility review then identified alias-path, runtime,
and operating-system boundaries. Output paths are now canonicalized before
both the lock and checkpoint names are formed. Checkpoints bind R version,
platform, and `RNGkind()` in their metadata and runtime identity. The
resumable runner fails early on Windows because replacement relies on POSIX
atomic rename; it remains intended for macOS and Linux. The lock guidance
covers any aborted run, including validation errors, because these paths leave
the lock in place for explicit stale-owner inspection.

**CHECK:** `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla -e 'devtools::test(filter = "coverage-checkpoint-lock", reporter = "summary", stop_on_failure = TRUE)'`

**EXPECT:** Exit 0 and `══ DONE ══`.

**EVIDENCE:** Exit 0 on R 4.6.0/macOS arm64; both ownership/refusal/release
and unique-temp atomic replacement tests passed.

**CHECK:** `mkdir -p /tmp/freqtls-coverage-lock-20261202 && env FREQTLS_INTERVAL_COVERAGE_OUT=/tmp/freqtls-coverage-lock-20261202/output.rds OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla data-raw/re-interval-coverage-study.R smoke --stop-after-one`

**EXPECT:** Exit 0, `CHECKPOINT_SMOKE_STOPPED_AFTER_ONE_REPLICATE`, a durable
checkpoint, and no remaining `.lock` directory.

**EVIDENCE:** Exit 0; the first 3-group replicate fitted and had a positive
definite Hessian, the checkpoint marker printed, and the shell's subsequent
resume command verified that the lock directory was absent.

**CHECK:** `test ! -d /tmp/freqtls-coverage-lock-20261202/output.rds.lock && env FREQTLS_INTERVAL_COVERAGE_OUT=/tmp/freqtls-coverage-lock-20261202/output.rds OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla data-raw/re-interval-coverage-study.R smoke --resume`

**EXPECT:** Exit 0, a one-replicate resume message, complete two-replicate
smoke output, and no remaining `.lock` directory.

**EVIDENCE:** Exit 0; resumed after one completed dataset, fitted the second
replicate with a positive definite Hessian, wrote all ten requested intervals
as available without fallback, and released the lock after writing the result.
This is a smoke test of checkpoint ownership, not coverage calibration.

**CURRENT REVIEW RESPONSE CHECK:** `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla -e 'devtools::test(filter = "coverage-checkpoint-lock", reporter = "summary", stop_on_failure = TRUE); cat("COVERAGE_LOCK_RUNTIME_PATH_TESTS_OK\\n")' && Rscript --vanilla -e 'invisible(parse("data-raw/re-interval-coverage-study.R")); invisible(parse("tools/interval-coverage-checks.R")); cat("COVERAGE_RUNNER_PARSE_OK\\n")'`

**CURRENT REVIEW RESPONSE EXPECT:** Exit 0, 14 coverage-lock assertions,
`COVERAGE_LOCK_RUNTIME_PATH_TESTS_OK`, and `COVERAGE_RUNNER_PARSE_OK`.

**CURRENT REVIEW RESPONSE EVIDENCE:** Exit 0 on R 4.6.0/macOS arm64. The
suite passed the exclusive lock, stale-lock refusal, unique atomic temporary
write, `..` and symlink path canonicalization, and runtime-fingerprint
mismatch cases.

**CURRENT RUNTIME RESUME CHECK:** `mkdir -p /tmp/freqtls-coverage-lock-20261202-v4 && env FREQTLS_INTERVAL_COVERAGE_OUT=/tmp/freqtls-coverage-lock-20261202-v4/output.rds OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla data-raw/re-interval-coverage-study.R smoke --stop-after-one && test ! -d /tmp/freqtls-coverage-lock-20261202-v4/output.rds.lock && env FREQTLS_INTERVAL_COVERAGE_OUT=/tmp/freqtls-coverage-lock-20261202-v4/output.rds OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla data-raw/re-interval-coverage-study.R smoke --resume`

**CURRENT RUNTIME RESUME EVIDENCE:** Exit 0; the runner stopped after one
converged fit with positive-definite Hessian, resumed after one dataset, and
completed the two-dataset smoke with ten available interval rows and no
fallback. The saved output records R 4.6.0, the macOS arm64 platform, and the
three RNG kinds. This is checkpoint plumbing evidence only.

**FINAL INDEPENDENT REVIEW:** Grace's read-only re-review confirmed that R,
platform, RNG, POSIX replacement, stale-lock guidance, and output alias
findings were addressed. Grace identified a dangling final-component symlink
that could still reach a second lock key; the output canonicalizer now rejects
such paths before lock creation, and a regression covers the case. The final
review found no remaining actionable issue in this runner slice.

**FINAL REVIEW RESPONSE CHECK:** `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla -e 'devtools::test(filter = "coverage-checkpoint-lock", reporter = "summary", stop_on_failure = TRUE); cat("COVERAGE_LOCK_PATH_EDGE_TESTS_OK\\n")' && git diff --check`

**FINAL REVIEW RESPONSE EVIDENCE:** Exit 0; all 16 focused expectations
passed, including refusal of dangling output symlinks. `git diff --check`
passed. Grace independently ran the same focused test file and a direct
temporary symlink reproduction.

**FINAL RUNNER STOP/RESUME CHECK:** `mkdir -p /tmp/freqtls-coverage-lock-20261202-v5 && env FREQTLS_INTERVAL_COVERAGE_OUT=/tmp/freqtls-coverage-lock-20261202-v5/output.rds OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla data-raw/re-interval-coverage-study.R smoke --stop-after-one && test ! -d /tmp/freqtls-coverage-lock-20261202-v5/output.rds.lock && env FREQTLS_INTERVAL_COVERAGE_OUT=/tmp/freqtls-coverage-lock-20261202-v5/output.rds OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla data-raw/re-interval-coverage-study.R smoke --resume`

**FINAL RUNNER STOP/RESUME EVIDENCE:** Exit 0. The first process checkpointed
after one converged fit and removed its lock. The resume matched all stored
source and runtime fingerprints, fitted the second dataset, and wrote ten
available interval rows with no fallback. This validates the final runner
slice, not few-group interval coverage.

**CURRENT RECHECK:** `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla -e 'devtools::test(filter = "followup-a|followup-b|censored-beta|multiple-ctmax|coverage-checkpoint-lock", reporter = "summary", stop_on_failure = TRUE); cat("FOLLOWUP_AND_COVERAGE_LOCK_TESTS_OK\\n")' && mkdir -p /tmp/freqtls-coverage-lock-20261202-v2 && env FREQTLS_INTERVAL_COVERAGE_OUT=/tmp/freqtls-coverage-lock-20261202-v2/output.rds OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla data-raw/re-interval-coverage-study.R smoke --stop-after-one && test ! -d /tmp/freqtls-coverage-lock-20261202-v2/output.rds.lock && env FREQTLS_INTERVAL_COVERAGE_OUT=/tmp/freqtls-coverage-lock-20261202-v2/output.rds OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla data-raw/re-interval-coverage-study.R smoke --resume`

**CURRENT EVIDENCE:** Exit 0 on R 4.6.0/macOS arm64. All focused Follow-up A/B,
censoring, multiple-intercept, and coverage-lock test files reached `══ DONE
══` and printed `FOLLOWUP_AND_COVERAGE_LOCK_TESTS_OK`. The fresh private smoke
stopped after one fitted dataset, then resumed after exactly one and completed
both fits with positive-definite Hessians. Ten interval rows were available
without fallback. This validates changed runner fingerprints and restart
behavior; it is not coverage evidence.

**CHECK:** `mkdir /tmp/freqtls-coverage-lock-negative-20261202/output.rds.lock && if env FREQTLS_INTERVAL_COVERAGE_OUT=/tmp/freqtls-coverage-lock-negative-20261202/output.rds OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla data-raw/re-interval-coverage-study.R smoke > /tmp/freqtls-coverage-lock-negative-20261202/run.log 2>&1; then cat /tmp/freqtls-coverage-lock-negative-20261202/run.log; rmdir /tmp/freqtls-coverage-lock-negative-20261202/output.rds.lock; exit 1; else rc=$?; grep -F 'A coverage run lock already exists' /tmp/freqtls-coverage-lock-negative-20261202/run.log; rmdir /tmp/freqtls-coverage-lock-negative-20261202/output.rds.lock; test "$rc" -eq 1; fi`

**EXPECT:** Exit 0 from the shell wrapper after the runner rejects the
pre-existing lock with exit 1 and the exact fail-closed message.

**EVIDENCE:** The runner exited 1 before reading or changing the output and
printed `A coverage run lock already exists`; the wrapper confirmed that status
and removed only the test lock. An initial wrapper attempt used zsh's reserved
`status` variable and exited before cleanup; the test lock was then removed and
the corrected `rc` wrapper passed. No study output or active job was touched.

### G7 read-only checkpoint after control/site verification, 2026-12-02

Read-only DRAC query through the existing connection showed job `846334`
`RUNNING` at 2:28:00 elapsed. Its latest stdout reached the 14-group stratum,
replicate 101/220; cumulative progress is 761/1,100 dataset fits across the
completed 3-, 5-, 8-group strata and the current 14-group stratum. The latest
fit records report `fitted=TRUE` and `pdHess=TRUE`. The durable checkpoint
advanced to `2026-12-02 11:58:03 -0500`. This is fit progress, not verified
interval coverage. No job was restarted or duplicated. The campaign remains
pinned to older source SHA `30514849e29b005cbff0aa0ace93d384ce62daee` and does
not establish calibration for the current dirty candidate. G7 remains open.

### Full package check and site recapture, 2026-12-02

The current dirty snapshot passed `devtools::test()` and `devtools::check()`.
The exact command is
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla -e 'devtools::test(reporter="summary", stop_on_failure=TRUE); chk <- devtools::check(document=FALSE); print(chk); stopifnot(chk$errors == 0L, chk$warnings == 0L, chk$notes == 0L); cat("CURRENT_DIRTY_SNAPSHOT_CHECK_OK\\n")'`.
The complete test suite reached `══ DONE ══`; its two warnings are expected
profile-center rejection cases. The source check completed in 5m 36.2s with
`Status: OK` and zero errors, warnings, or notes. One initial run exposed an
incorrect test assertion about an exact observation equal to its censor limit;
the correct value remains `0.0005`. The focused tests and full rerun passed.
Full output is `/tmp/freqtls-current-dirty-check-2026-12-02-rerun.log`.

`pkgdown::check_pkgdown()` printed `No problems found.` The safe site build and
generated-site checker passed with 104 HTML pages, 107 images, and
`PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`. An offline Chrome capture rendered all
104 pages with zero failures; the four contact sheets were reviewed and the 404
was separately recaptured with local site assets. Private evidence is at
`/Users/z3437171/.codex/evidence/freqtls-site-audit-2026-12-02-fullpage/`.
The installed-package S3 smoke verified both package load orders and printed
`INSTALLED_S3_LOAD_ORDER_SMOKE_OK`.

**Live coverage status:** read-only Slurm accounting found `846332` TIMED OUT;
the existing continuation `846334` remains RUNNING. At 2026-12-02 17:52 UTC it
had run 3:20:35 and logged 112/220 replicates in the 14-group stratum. The
latest four fits reported `fitted=TRUE` and `pdHess=TRUE`. Dependent jobs
`846345`-`846348` had failed at the prior poll. This campaign remains pinned
to older source SHA `30514849e29b005cbff0aa0ace93d384ce62daee`; these counters
are not coverage results and cannot pass G7 for the current candidate. No job
was restarted or duplicated.

G4/G5 remain open because the source is still dirty and not frozen. The private
paper review remains deferred until package implementation is complete. No
manuscript, supplement, response-letter, or reviewer-comment material was
opened, uploaded, or added to this repository.

### G7 provenance wording correction, 2026-12-02

The historical G7 blocker above described an older runner and is superseded:
the current runner records the loaded package path, compiled DLL hash, TMB and
R versions, platform, RNG kinds, and checkpoint runtime identity, and the
result checker verifies those fields. The live DRAC continuation remains tied
to source SHA `30514849e29b005cbff0aa0ace93d384ce62daee`; its partial fit counts
are not interval-coverage evidence for the current candidate. Do not restart or
duplicate it. G7 remains open pending a verified full result for the frozen
candidate and Fisher's review.

The follow-up absolute-target extractor now retains converged refits whose
asymptotes cannot attain the requested target as `NA` draws, records them in
`meta$inversion_counts`, and withholds percentile limits below 20 usable draws.
The point estimate still errors if the target is unattainable in the fitted
curve. With zero converged bootstrap refits the function errors because no draw
table can be returned; the help now states this exception.

The public `fit_4pl()` print and `summary()` now identify fixed asymptotes and
left-censored Beta counts and detection-limit ranges. The runnable vignette
example sets `tref = 60`, uses the public workflow print, and was directly
checked for a positive-definite Hessian. These changes have focused regression
coverage; the full check on this latest dirty snapshot is still pending.

### Read-only G7 job closeout, 2026-12-02 19:35 UTC

The already-approved DRAC parent `846332` is terminal: `TIMEOUT` at 1 day,
7 seconds. Dependent jobs `846345`-`846348` are `FAILED`. Its stdout stopped at
the 14-group stratum, replicate 70/220 (fit-progress only); the latest recorded
fits converged with positive-definite Hessians. No final result verifier or
coverage analysis ran. This chain used the older source SHA documented above,
so it does not qualify the current candidate. No job was restarted or
duplicated. G7 remains open; after the exact candidate is frozen, rerun the
approved Totoro pre-run and then schedule a checkpointed candidate-qualified
study under the existing compute limits.

### Later read-only G7 poll, 2026-12-02 20:15 UTC

Using the existing Tamia ControlMaster socket, `squeue`/`sacct` showed job
`846334` still `RUNNING` at 5:35:34 elapsed. Its output reached group count 14,
replicate 140/220 (800/1,100 dataset fits cumulatively); the latest fit rows
reported `fitted=TRUE` and `pdHess=TRUE`. Parent `846332` remains `TIMEOUT` and
dependent jobs `846345`-`846348` remain `FAILED`. This is fit progress, not
interval coverage. The run is still pinned to older source SHA
`30514849e29b005cbff0aa0ace93d384ce62daee`; no restart or duplicate was
launched. G7 remains open for the frozen candidate.

### Absolute-target asymptote precision regression, 2026-12-02

The old normalized-proportion calculation rounded a valid absolute target to
exactly one: `low = 0.125 + 2^-54`, `target = 0.875`, and
`up = 0.875 + 2^-53` satisfy `low < target < up`, while
`qlogis((target - low) / (up - low))` is infinite. This made analytic absolute
`CTmax`, lethal-time and `T_crit` transforms non-finite, and marked otherwise
valid bootstrap threshold draws unusable.

The implementation now evaluates the equivalent logit as
`log(target - low) - log(up - target)` through `tls_logit_between()` in
`derive_lt()`, `derive_ctmax()`, `derive_tcrit()`, `extract_tdt()`, and
`predict_heat_injury()`. The focused regression verifies finite transforms and
bootstrap draws for the interior target above.

**RED:** Before the implementation change,
`devtools::test(filter="followup-a-absolute-thresholds", reporter="summary", stop_on_failure=FALSE)`
reported four failures: non-finite `derive_ctmax()`, extracted point estimate,
bootstrap values, and zero usable refits instead of three.

**GREEN:** After the implementation and documentation regeneration,
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla -e 'devtools::document()'`
completed successfully;
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla -e 'devtools::test(filter="heat-injury|extract-tdt|absolute-thresholds", reporter="summary", stop_on_failure=TRUE)'`
and the final focused absolute-threshold rerun both reached `══ DONE ══`.
`git diff --check` passed before the final focused rerun. These results qualify
only the focused tests. The source remains dirty; the full suite, source check,
installed smoke, rendered site, frozen-candidate review, and G7 coverage gate
must be rerun or remain open as recorded above.

### Full dirty-snapshot, site, smoke, and visual recheck, 2026-12-02 21:28 UTC

On branch `codex/freqtls-020-correctness`, dirty HEAD
`20a122560e5d534e9e0c5f21f4a9df01f256e0cc`, the current source snapshot passed
the complete test suite and source package check:

**CHECK:** `git diff --check && env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla -e 'devtools::test(reporter="summary", stop_on_failure=TRUE); chk <- devtools::check(document=FALSE); print(chk); stopifnot(chk$errors == 0L, chk$warnings == 0L, chk$notes == 0L); cat("CURRENT_DOC_UPDATED_FULL_CHECK_OK\n")'`

**EXPECT:** Exit 0; testthat reaches `══ DONE ══`; source package check ends
`Status: OK` with zero errors, warnings, and notes.

**EVIDENCE:** Exit 0 on R 4.6.0, macOS Tahoe 26.7.3, arm64. The complete
testthat suite reached `══ DONE ══`; source build, tests in `R CMD check`,
examples, and vignette rebuild passed. `R CMD check --as-cran --no-manual`
reported `Status: OK`, 0 errors, 0 warnings, 0 notes, duration 5m 53.7s.
The only emitted test messages were expected profile-fallback and
invalid-profile fixture diagnostics. Full output and environment are in
`/Users/z3437171/.codex/evidence/freqtls-final-audit-2026-12-02/current-doc-updated-full-check.log`.

**SITE CHECK:** `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla -e 'pkgdown::check_pkgdown()' && env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla tools/build-site.R . && python3 tools/check-generated-site.py`

**SITE EVIDENCE:** pkgdown reported `No problems found`; the deployment-safe
site build completed; generated-site validation reported 104 HTML pages,
107 images, and `PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`. The fresh-session
installed-package smoke
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla tools/smoke_installed_s3_load_order.R '/Users/z3437171/Dropbox/Github Local/bayesTLS'`
passed both bayesTLS-first and freqTLS-first with
`INSTALLED_S3_LOAD_ORDER_SMOKE_OK`.

**VISUAL CHECK:** `uv run --python 3.14 --with playwright -- python /Users/z3437171/.codex/evidence/freqtls-final-audit-2026-12-02/capture-site-pages.py`
rendered all 104 local pages with zero failures (document heights 1,092 to
16,425 px). Five contact sheets covering every page were inspected; the
homepage, roadmap, changelog, `derive_ctmax()` reference, and mathematical
vignette were also inspected individually. The offline capture blocks external
assets; a separate homepage capture allowed only the public badge-image hosts
and loaded all 10 images with zero broken images. The mathematical vignette
rendered 43 KaTeX nodes with zero rendering errors. Captures and logs remain
private under `/Users/z3437171/.codex/evidence/freqtls-final-audit-2026-12-02/`.

This remains dirty-snapshot evidence. G4/G5 remain open until one clean frozen
candidate receives the exact release-candidate checks and scoped reviews. G7
also remains open: the prior DRAC run used an older source SHA and did not
produce a checked coverage result. No manuscript or supplement files were
opened, uploaded, or added to the repository.

**Full suite/source-check rerun after the precision fix:**
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript --vanilla -e 'devtools::test(reporter="summary", stop_on_failure=TRUE); chk <- devtools::check(document=FALSE); print(chk); stopifnot(chk$errors == 0L, chk$warnings == 0L, chk$notes == 0L); cat("CURRENT_DIRTY_FULL_CHECK_OK\n")'`
exited 0 on R 4.6.0, macOS Tahoe 26.7.3, arm64. The full test suite reached
`══ DONE ══`; source build, testthat, vignette rebuild, and `R CMD check` ended
with `Status: OK`, 0 errors, 0 warnings, and 0 notes. Elapsed package check:
5m 52s. Full log:
`/Users/z3437171/.codex/evidence/freqtls-final-audit-2026-12-02/current-dirty-full-check-after-logit-fix.log`.
This still qualifies only the dirty snapshot. Installed-package smoke, complete
site recapture, exact-source reviews, candidate freeze, and coverage evidence
remain open.

### G7 live job recheck, 2026-12-02 22:33 UTC

**CHECK:** `ssh -S '/Users/z3437171/.ssh/cm-snakagaw@tamia.alliancecan.ca:22' -o BatchMode=yes tamia 'squeue -j 846334,846332,846345,846346,846347,846348 -o "%18i %.12T %.12M %.40R"; sacct -j 846334,846332,846345,846346,846347,846348 --format=JobID,State,Elapsed,ExitCode -n; tail -n 4 /scratch/s/snakagaw/freqtls-coverage-3051484/full-846334.out; stat -c "%y %s" /scratch/s/snakagaw/freqtls-coverage-3051484/full-results.rds.checkpoint.rds'`

**EXPECT:** Identify current and terminal jobs, verify log and checkpoint advance, and retain the existing run without restarting it.

**EVIDENCE:** Exit 0 through the existing Tamia ControlMaster. Continuation
`846334` is still `RUNNING` at 8:01:49; parent `846332` is `TIMEOUT`, and
continuations `846345`-`846348` are `FAILED`. The log advanced through 14 groups,
replicate 171/220; the checkpoint timestamp is 2026-12-02 17:30:12 -0500 and
size 107,543 bytes. This is fit progress only on launch SHA
`30514849e29b005cbff0aa0ace93d384ce62daee`, not a coverage result for the
current source. The job was left running and not duplicated; G7 remains open.
