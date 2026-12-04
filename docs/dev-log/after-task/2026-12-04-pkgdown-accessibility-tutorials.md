# pkgdown accessibility and tutorials

Improve the reading path from installation through model checks and interpretation.
The pkgdown work covers the homepage, articles, reference pages, redirects, and
the 404 page.

The homepage now leads with a fit and diagnostic workflow. The tutorials
explain the duration and survival threshold for each case comparison. The
profile tutorial distinguishes an open endpoint from a closed interval, and
the survival and heat-injury figures have text that identifies the quantities
plotted. The random-effects tutorial marks the bootstrap as an optional refit.

The site uses higher-contrast links and visible keyboard focus. Long equations
scroll within the page at narrow widths. Search accepts a typed slash, the 404
skip link leads to its own main content, and redirect pages give readers a
named link to the destination. The profile reference lists eligible targets
as terms and descriptions. The site version label reflects the published
release.

## Scope and consistency

Changes cover the README source and rendering, the 13 vignette sources, the
profile help source and generated Rd, and the pkgdown build assets and checks.
The parsed expression trees of the old and new `R/profile.R` are identical.
The 4PL, direct CTmax and z coordinates, and profiling algorithm retain their
existing definitions.

```sh
git diff --check
git diff -U0 -- vignettes README.Rmd R/profile.R | rg '^\+[^+].*(posterior|credible)'
node --check pkgdown/extra.js
```

The changed Bayesian interval terms refer to bayesTLS output. The case
overview and mortality tutorial identify the four-hour point estimate as a
temperature at 50% survival. The overview links to five case examples.

## Checks

The local check machine ran arm64 macOS with R 4.6.0. Build and check ran
in scratch directories from a tracked snapshot and the new pkgdown script.

```sh
Rscript -e 'pkgdown::check_pkgdown()'
OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 Rscript tools/build-site.R
python3 tools/check-generated-site.py pkgdown-site
R CMD build package
R CMD check --as-cran --run-donttest freqTLS_0.2.0.tar.gz
```

The generated-site checker rejected the deployed baseline for missing redirect
metadata and links, the 404 skip target, the article index headings, and the
bare slash shortcut. The final build passed across 105 HTML pages and 108 image instances in
3 minutes 46 seconds, including the generated-site check. The independent review also resolved all 24
redirect targets and checked 399 search entries and 78 sitemap URLs.

A browser at 320 CSS pixels showed page widths of 320 for the homepage and
all 13 tutorials. The seven overflowing equations across the homepage and
model article retained MathML and accepted keyboard focus. The first
keyboard stop on the homepage and 404 was the skip link. Search accepted a
slash, returned reference results, and opened a keyboard-selected result.

The package build took 2 minutes 1 second. The check took 6 minutes
8 seconds and completed with zero errors, one incoming feasibility warning,
and zero notes. The warning reported that 0.2.0 already exists on CRAN and
that the bioRxiv server returned HTTP 503. Examples, vignette rebuilds,
both manuals, and the installed tests passed. The installed suite recorded
2,086 passing assertions and 27 skips.

The final release-mode label and case table were verified by the site build
and source documentation tests. The latter first caught the old label
expectation, then passed all 88 assertions after updating it.

```sh
R_LIBS="$check_library" Rscript -e 'library(freqTLS); testthat::test_local(".", filter = "doc-consistency|canonical-case-specifications|experimental-warning", load_package = "installed", stop_on_failure = TRUE)'
```

Four revised figure tutorials rendered separately before the integrated build.
The optional 1,000-refit bootstrap returned finite limits. The profile figure
keeps its hollow estimate and omits the lens when both endpoints stay open.
Light link contrast was 7.14:1 at rest and 10.56:1 on hover. The dark theme
ratios were 10.47:1 and 13.67:1.

## Tracker and follow-through

The GitHub issue search found no matching open accessibility issue. The
coverage PR owns the shared check log, so this report records the commands.
The first reflow check exposed overflow from the visually clipped KaTeX
MathML layer. Positioning the KaTeX box fixed the overflow and preserved math
in the accessibility tree. The website deploys from main after its checks.
