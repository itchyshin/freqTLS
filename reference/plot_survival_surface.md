# Plot the fitted survival surface over temperature and duration

`plot_survival_surface()` draws the fitted survival probability as a
filled heatmap over a temperature-by-duration grid, with contour lines,
using
[`predict_survival_surface()`](https://itchyshin.github.io/freqTLS/reference/predict_survival_surface.md).
Duration is on a log10 axis. For a grouped fit the surface is faceted by
group.

## Usage

``` r
plot_survival_surface(
  object,
  temps = NULL,
  times = NULL,
  contour = TRUE,
  ...,
  durations = NULL,
  fit
)
```

## Arguments

- object:

  A `profile_tls` fit from
  [`fit_tls()`](https://itchyshin.github.io/freqTLS/reference/fit_tls.md)
  or workflow object from
  [`fit_4pl()`](https://itchyshin.github.io/freqTLS/reference/fit_4pl.md).
  Workflow objects retain the standardized duration unit.

- temps, times:

  Numeric grids passed to
  [`predict_survival_surface()`](https://itchyshin.github.io/freqTLS/reference/predict_survival_surface.md).
  Defaults span the observed ranges.

- contour:

  Logical; overlay contour lines (default `TRUE`).

- ...:

  Reserved; must be empty.

- durations:

  Durations in minutes. Supply either `durations` or `times`.

- fit:

  Deprecated name for `object`.

## Value

A `ggplot` object.

## Examples

``` r
d <- simulate_tls(family = "binomial", times = c(30, 60, 120, 240, 480),
                  CTmax = 36, z = 4, tref = 60, seed = 1)
dat <- standardize_data(d, temp = "temp", duration = "duration",
  n_total = "total", n_surv = "survived", duration_unit = "minutes")
fit <- fit_4pl(dat, family = "binomial", t_ref = 60,
  method = "wald", quiet = TRUE)
plot_survival_surface(fit)

```
