# Rendered pkgdown visual audit, 2026-11-30

## Scope

I inspected each of the 21 scientific plot images in the current
pkgdown-site build individually. The existing G6 run checked all 104 HTML
pages and 107 images for local links, fragments, titles, internal pages, and
alternative text. That site-wide check does not assess the accuracy of prose or
the appearance of the figures.

Ada inspected these pages. Florence, Fisher, Pat, Rose, and Grace have not
signed off. The full site was rebuilt on 2026-12-01 after the duration-label
edits, and the generated-site checker passed across all pages and images.
Changed README and reference figures were visually rechecked after that build;
the other scientific figures retain the earlier visual review. Repeat the
review on the frozen candidate.

## Figure register

| Rendered figure | Data grain and interval | Visual verdict | Action |
|---|---|---|---|
| articles/freqTLS_files/figure-html/confidence-eye-1.png | One fitted example; profile intervals | Both eyes show outlined lenses, centre marks, and hollow estimates. Caption names the interval source and parameter meanings. | Pass |
| articles/freqTLS_files/figure-html/survival-curves-1.png | Observed proportions and fitted curves by temperature; no interval | Curves and observations are distinguishable. Minute units and one-hour CTmax reference are stated. | Pass |
| articles/profile-likelihood_files/figure-html/profile-plot-1.png | CTmax profile deviance and profile-t cutoff | Estimate, cutoff, endpoints, identity scale, and confidence interval are legible. | Pass |
| articles/profile-likelihood_files/figure-html/non-closing-eye-1.png | Weakly identified fit; no finite interval | Hollow point only, with explicit open-profile title. No interval lens is drawn. | Pass |
| articles/random-effects_files/figure-html/eye-1.png | Population CTmax for random-intercept fit; Wald interval | Caption identifies Wald. Title distinguishes the profile option. | Pass; coverage preference remains under G7 review |
| articles/case-study-snowgum_files/figure-html/eye-1.png | CTmax and z for Light and Dark recovery; Wald intervals | Groups, parameters, and interval method are legible. | Pass |
| articles/case-study-zebrafish_files/figure-html/eye-1.png | CTmax and z for normoxia and hyperoxia; Wald intervals | Groups and method are legible; the narrow hyperoxia z interval remains visible. | Pass |
| articles/heat-injury_files/figure-html/plot-1.png | Survival trajectory and pointwise parametric-bootstrap band, B = 50 | After rebuilding the article, the x-axis reads “Time (minutes)”. The modest bootstrap count is disclosed. | Pass |
| articles/case-study-li-aphids_files/figure-html/tdt-1.png | Age-six fitted relative-midpoint TDT curves | After passing the freqTLS workflow object, the axis and caption read in minutes. Species and log scale are clear. | Pass |
| articles/case-study-li-aphids_files/figure-html/all-age-tdt-1.png | Fitted relative 50% survival durations by species and age | Facets, species, temperature, and minute units are legible. | Pass |
| articles/case-study-suzukii_files/figure-html/fitted-curves-1.png | Observed mortality proportions and fitted curves by sex and temperature | Data and curves are visually distinct. The axis and caption identify minutes and `tref = 240 minutes`. | Pass |
| articles/case-study-suzukii-coma_files/figure-html/fitted-curves-1.png | Observed awake proportions and fitted curves by sex and temperature | After passing the freqTLS workflow object, the axis and caption read in minutes. Data and curves are visually distinct. | Pass |
| reference/figures/README-readme-eye-1.png | README CTmax and z profile intervals | Eye geometry is correct; the CTmax interval is visible around its estimate, and the caption identifies the profile-likelihood transformation scale. | Pass |
| reference/figures/README-readme-survival-1.png | README fitted survival by temperature; no interval | Observations and curves are clear. The x-axis and caption identify minutes and `tref = 60 minutes`. | Pass |
| reference/figures/README-grouped-shape-curves-1.png | Fitted survival by group and temperature; no interval | Group facets and curves are legible. The prose identifies the simulated input scale and explains that direct `fit_tls()` retains input units. | Pass |
| reference/plot.profile_tls_profile-1.png | CTmax profile deviance and profile-t cutoff | Estimate, endpoints, cutoff, and identity scale are legible. | Pass |
| reference/plot_confidence_eye-1.png | Profile intervals for CTmax and z | Both eyes use hollow points and outlined lenses. Caption names profile likelihood and parameter scales. | Pass |
| reference/plot_heat_injury-1.png | Survival trajectory and pointwise parametric-bootstrap band, B = 50 | Focused re-render now labels time in minutes; the band and bootstrap count remain legible. | Pass on focused render; repeat on frozen site |
| reference/plot_survival_curves-1.png | Fitted survival by temperature; no interval | Focused re-render uses minute-valued duration and a 60-minute reference. Curves, observations, legend, and caption are legible. | Pass on focused render; repeat on frozen site |
| reference/plot_survival_surface-1.png | Fitted temperature by duration surface; no interval | Focused re-render labels the log-duration axis in minutes and the caption states `tref = 60 minutes`. Surface and contours are legible. | Pass on focused render; repeat on frozen site |
| reference/plot_tdt_curve-1.png | Fitted relative-midpoint TDT curve | Focused re-render labels the duration axis in minutes and the caption states `tref = 60 minutes`. The relative midpoint and log scale are clear. | Pass on focused render; repeat on frozen site |

## Page and source findings

The ROADMAP.html reflects the current source's distinction between
the released 0.1.0 boundary and unreleased follow-up work; its historical
unsupported-capability wording is not itself a contradiction.

The plot and page audit found no posterior-style Confidence Eye, no filled
estimate point, and no lens for the open profile. The plotting help examples
now use the minute-standardized workflow object, and heat-injury plots label
the known standardized time scale.

Focused renders passed:

- Rscript -e 'pkgdown::build_article("case-study-li-aphids"); pkgdown::build_article("case-study-suzukii-coma")' exited 0. Both resulting plots were inspected again.
- Rscript -e 'pkgdown::build_article("heat-injury")' exited 0. The resulting figure was inspected again and labels the x-axis in minutes.
- Rscript -e 'devtools::test(filter = "doc-consistency|heat-injury", reporter = "summary")' exited 0 after the heat-injury example and axis-label changes.
- Rscript -e 'pkgdown::build_reference(topics = c("plot_tdt_curve", "plot_survival_curves", "plot_survival_surface", "plot_heat_injury"), preview = FALSE)' exited 0 on 2026-12-01; all four resulting images were inspected. Their axes and `tref` captions identify minutes. It uses the current dirty tree. Rerun on the frozen site.
- `python3 tools/check-generated-site.py` exited 1 after the focused build because the four generated reference pages had empty image alt attributes. The full `tools/build-site.R` wrapper injects the approved alt text; the focused renderer does not. Run the wrapper before the final site check.
- python3 tools/check-generated-site.py exited 0 with HTML_PAGES=104, IMAGES_CHECKED=107, and PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK.
- python3 /Users/z3437171/shinichi-brain/tools/slop_check.py /Users/z3437171/.codex/worktrees/freqtls-020-correctness/freqTLS/docs/dev-log/figure-audits/2026-11-30-pkgdown-visual-audit.md reported 0 findings.

The README examples were corrected in the owned worktree: simulated durations
now span 30–480 minutes with `tref = 60`, and the quickstart labels those values
as minutes. The README was regenerated from `README.Rmd`. The suzukii mortality
article now passes the unit-aware fit object to its plot, which labels exposure
duration in minutes and states `tref = 240 minutes`.

Final dirty-snapshot rebuild: `env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1
Rscript tools/build-site.R .` exited 0 on 2026-12-01. The subsequent
`python3 tools/check-generated-site.py` exited 0 with
`HTML_PAGES=104`, `IMAGES_CHECKED=107`, and
`PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`. The README eye, README survival plot,
and suzukii mortality plot were reviewed after this build; their estimates,
duration units, and captions agree with the simulated minute-scale examples.
This is dirty-worktree evidence; repeat the visual review on the frozen
candidate site. The README index claims are now generated from the current
README source rather than stale `README.md` content.

Post-build visual recheck on the current generated files confirmed that the
Confidence Eye shows hollow estimate points and labels the profile-likelihood
interval transformation; the README survival panel labels the exposure axis in
minutes and identifies its 60-minute `tref`; the suzukii mortality panels label
minutes and identify `tref = 240 minutes`. No label or caption contradicts the
current fit call. These three checks do not replace the planned full figure
review on the frozen candidate.

After adding a paragraph explaining the minute scale for the direct `fit_tls()`
grouped-shape example, I rendered `README.Rmd` to `README.md` and reran the full
site wrapper on the dirty candidate. The grouped-shape figure still correctly
labels its axis and caption as input units; the adjacent README paragraph now
identifies those supplied units and `tref = 60` as minutes. I visually checked
that generated image after the rebuild. The complete site audit again found
104 HTML pages and 107 images with local links and accessibility checks passing.

## Fresh all-page and figure recheck, 2026-12-01

I rebuilt the complete site from an empty destination with
`env OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript tools/build-site.R .`;
it exited 0 and rendered the 0.2.0 dirty worktree. Before the build,
`Rscript -e 'pkgdown::check_pkgdown()'` exited 0 with `No problems found.`
The existing `--katex` and `--mathjax` deprecation notices remain. After the
build, `python3 tools/check-generated-site.py` exited 0 with
`HTML_PAGES=104`, `IMAGES_CHECKED=107`, and
`PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`.

I inspected each of the 21 scientific PNG outputs from this clean build
individually. The Confidence Eyes retain outlined compatibility lenses,
hollow point estimates, and captions naming profile or Wald intervals. The
non-closing profile shows only a hollow point. Survival, TDT, surface, and
heat-injury figures use minute labels where the standardized workflow fixes
the time scale. I found no new visual issue.

The brown-shrimp vignette is a legacy tombstone that contains no data analysis. Pkgdown
requires the vignette to remain in its article index configuration, while its
missing `navbar` field keeps it out of the top navigation. The build wrapper
removes the legacy section from the article index and filters legacy fixture
terms from `search.json`, `sitemap.xml`, and `llms.txt`. The compatibility
data help pages and direct tombstone URL remain for old links; they are absent
from the curated data index and generated discovery surfaces. These findings
were verified in the rebuilt files. Removing the article configuration entry
fails `pkgdown::check_pkgdown()` because the vignette is then unindexed, so the
existing hidden-by-policy configuration is retained.

The all-page stale-wording scan found four matches. Three need source review
after the active `codex:freqtls-full-dan` lease is released: the
`predict_survival_curves()` help still says requested durations use the data's
duration unit; the `freqTLS` article retains the single-`CTmax`-intercept
limit and a claim that Wald intervals understate uncertainty; and the function
map still calls the user-supplied trace and repair-scenario workflow unported.
The `random-effects` article's phrase "fit a single random intercept" is a
description of one example and is accurate. The `derive_tcrit()` posterior
mention refers to the Bayesian `bayesTLS` path, not to a freqTLS interval.
G6 remains open until the three source corrections are reconciled and the site
is rebuilt on the frozen candidate.
