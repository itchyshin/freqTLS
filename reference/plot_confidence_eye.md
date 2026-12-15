# Confidence-Eye (or line) display of headline confidence intervals

`plot_confidence_eye()` draws the freqTLS Confidence Eye for one or more
parameters (`CTmax`, `z`, or any other
[`confint.profile_tls()`](https://itchyshin.github.io/freqTLS/reference/confint.profile_tls.md)
target, including grouped names). It is a horizontal forest display:
each parameter (and group level) is a row, the parameter value runs
along the x-axis, and the confidence interval is a short, wide pale lens
with a hollow point estimate. The shallow horizontal lens reads as a
confidence *interval*. The layout follows the gllvmTMB / drmTMB
Confidence-Eye contract.

## Usage

``` r
plot_confidence_eye(
  object,
  parm = c("CTmax", "z"),
  method = c("profile", "wald", "bootstrap"),
  level = 0.95,
  style = c("eye", "line"),
  raw_data = FALSE,
  annotate = FALSE,
  legend = FALSE,
  fallback = TRUE,
  nboot = 1000L,
  boot_seed = NULL,
  cores = 1L,
  ...,
  fit
)
```

## Arguments

- object:

  A `profile_tls` fit from
  [`fit_tls()`](https://itchyshin.github.io/freqTLS/reference/fit_tls.md).

- parm:

  Character vector of target parameter names. Defaults to
  `c("CTmax", "z")`. Grouped names (e.g. `"CTmax:larva"`) are accepted.

- method:

  One of `"profile"` (default), `"wald"`, or `"bootstrap"`; forwarded to
  [`confint.profile_tls()`](https://itchyshin.github.io/freqTLS/reference/confint.profile_tls.md).

- level:

  Confidence level (default `0.95`).

- style:

  One of `"eye"` (default; pale horizontal lens + hollow point) or
  `"line"` (a confidence-interval bar with caps + hollow point, no
  lens).

- raw_data:

  Logical; overlay observed assay temperatures as a rug on
  temperature-scale rows (default `FALSE`).

- annotate:

  Logical; add the plot title (default `FALSE`). Status subtitles for
  open profiles and random-effects Wald routing are always retained.

- legend:

  Logical; show the interval-status legend (default `FALSE`).

- fallback, nboot, boot_seed, cores:

  Forwarded to
  [`confint.profile_tls()`](https://itchyshin.github.io/freqTLS/reference/confint.profile_tls.md):
  control the fit-specific fallback for non-closing profiles (bootstrap
  for fixed-effects fits, Wald for random-effects fits), make bootstrap
  runs reproducible, and parallelise their refits. Defaults `TRUE`,
  `1000`, `NULL`, and `1`.

- ...:

  Reserved; must be empty.

- fit:

  Deprecated name for `object`.

## Value

A `ggplot` object.

## Details

### Honest fallback for open profiles

When a profile does not close (`conf.status` is `"open_lower"`,
`"open_upper"`, `"open_both"`, or a bound is `NA`), no lens is drawn for
that row: a hollow point marks the estimate and the subtitle flags the
open interval. The eye is never fabricated from an open profile. A
`"wald_fallback"` interval (e.g. `up`) still gets a lens, with the
source noted in the caption. Rows from non-monotone, failed, or
optimizer-mismatched profiles are shown in orange with a status note;
inspect `conf.status` and the profile curve before interpreting them.

### Raw data

With `raw_data = TRUE`, the observed assay temperatures are drawn as a
rug beneath a temperature-scale row (`CTmax`). This optional diagnostic
shows the data support and flags extrapolation when `CTmax` sits outside
the assayed range; it is off by default because assay temperatures do
not support `z`.

Parameters on different scales (temperature for `CTmax`, a positive
multiplier for `z`) are stacked in separate panels with a free x-axis.

## Examples

``` r
d <- simulate_tls(family = "binomial", times = c(30, 60, 120, 240, 480),
                  CTmax = 36, z = 4, tref = 60, seed = 1)
fit <- fit_tls(d, y = survived, n = total, time = duration, temp = temp,
               family = "binomial", tref = 60)
plot_confidence_eye(fit, parm = c("CTmax", "z"))

```
