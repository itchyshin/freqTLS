# Predict a survival surface over a temperature-by-duration grid

`predict_survival_surface()` evaluates the fitted survival probability
on a factorial grid of temperatures by durations, returning a long data
frame suitable for a heatmap or contour plot (see
[`plot_survival_surface()`](https://itchyshin.github.io/freqTLS/reference/plot_survival_surface.md)).
For random-effects fits this helper returns population-level predictions
(random intercepts set to zero); use
`predict(..., re.form = "conditional")` for known-group conditional
predictions. General continuous fixed designs require
[`predict()`](https://rdrr.io/r/stats/predict.html) with their covariate
columns supplied in `newdata`.

## Usage

``` r
predict_survival_surface(
  object,
  temps = NULL,
  times = NULL,
  group = NULL,
  durations = NULL,
  by = NULL
)
```

## Arguments

- object:

  A `profile_tls` fit from
  [`fit_tls()`](https://itchyshin.github.io/freqTLS/reference/fit_tls.md)
  or a `freq_tls` fit from
  [`fit_4pl()`](https://itchyshin.github.io/freqTLS/reference/fit_4pl.md).

- temps:

  Numeric vector of temperatures. Defaults to a length-60 sequence
  spanning the fit's observed temperature range.

- times:

  Numeric vector of durations (strictly positive). Defaults to a
  length-60 log-spaced sequence spanning the fit's observed duration
  range.

- group:

  Optional single group level (grouped fits only). When `NULL` (default)
  the surface is built for every group level and the result carries a
  `group` column.

- durations:

  Alias for `times`. Supply either `durations` or `times`.

- by:

  Optional name of the fitted grouping column for a single-factor
  grouped fit. The surface returns one row per grid point and group
  level. Use `group` to select one level. For a general design, supply
  the predictor columns in
  [`predict()`](https://rdrr.io/r/stats/predict.html)'s `newdata`.

## Value

A long `data.frame` with columns `temp`, `duration`, `survival` (and
`group` when the fit is grouped).

## Examples

``` r
d <- simulate_tls(family = "binomial", times = c(30, 60, 120, 240, 480),
                  CTmax = 36, z = 4, tref = 60, seed = 1)
fit <- fit_tls(d, y = survived, n = total, time = duration, temp = temp,
               family = "binomial", tref = 60)
head(predict_survival_surface(fit, temps = c(34, 36, 38), times = c(60, 120, 240)))
#>   temp duration   survival
#> 1   34       60 0.89445180
#> 2   36       60 0.47691987
#> 3   38       60 0.09003950
#> 4   34      120 0.69738630
#> 5   36      120 0.18571146
#> 6   38      120 0.03695279
```
