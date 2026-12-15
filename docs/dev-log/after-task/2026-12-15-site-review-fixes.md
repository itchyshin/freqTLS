# freqTLS 1.4.0 website review fixes

## Changes

The profile tutorial uses a wide display scale and explains why the
open profile returns no confidence limits. Its Wald description now
matches the fitted-parameter-count degrees of freedom in the code.
The fallback messages identify the Wald interval without calling it a
profile interval.

The two-stage examples now simulate and fit in minutes. The clock
reference explains the Excel-day rule and gives the character input
for a sub-minute duration. The case studies now identify the awake and
coma endpoint, put the mortality caption outside the figure, and
distinguish the mixed-fit Wald eye from a profile requested through
confint. The comparison article states the number of refits in the
displayed example and distinguishes that result from the point estimate
in the standalone article.

The fitting and prediction references, homepage, Getting Started and
roadmap now reflect the applicable defaults, inputs and interpretation.
No model, likelihood, interval computation or input conversion changed.

## Verification and release boundary

`Rscript --vanilla -e 'devtools::document(); devtools::build_readme()'`
exited 0. The four two-stage help examples executed through `tools::Rd2ex()`
and `sys.source()`. The same check confirmed that the character value
0.5 is read as half a minute and the numeric value 0.5 as half a day.
`Rscript --vanilla -e 'testthat::test_local(filter="two-stage|profile|heat-injury|review-140-interface|predict-survival", stop_on_failure=TRUE)'`
reported 494 passes and no failures, warnings or skips.

The prior website review is in
`docs/dev-log/figure-audits/2026-12-14-open-profile.md`. The issue tracker
was inspected for overlapping tutorial, documentation, profile and
website issues. No issue was opened or updated.

Dan's verified archive remains in its private release packet. Its checksum
was rechecked. This website checkout contains edits to shipped help,
vignettes and R messages, so the Windows result remains evidence for the
December 14 package archive. The public site and the 1.4.1 checkout were
left intact.

The full site rebuilt with `Rscript --vanilla tools/build-site.R .`.
`python3 tools/check-generated-site.py pkgdown-site` exited 0 and reported
102 HTML pages and 105 images. The saved render comparison found 24 main
text changes and matched the full page inventory. All changed text was
reviewed, and the four revised figures were inspected in their rendered
form. The release packet's site-review folder holds the build, test and
audit logs and the render comparison.
