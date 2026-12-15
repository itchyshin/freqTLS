# Predict the fitted survival surface with bootstrap confidence bands

The frequentist analogue of `bayesTLS::predict_survival_curves()`.
Evaluates the fitted thermal-survival probability over a
temperature-by-duration grid and adds parametric-bootstrap confidence
bands. For random-effects fits the curves are population-level: random
intercepts are integrated during bootstrap refits, but no fitted group
BLUP (best linear unbiased predictor; see
[`ranef()`](https://itchyshin.github.io/freqTLS/reference/ranef.md)) is
added to the reported curve.

## Usage

``` r
predict_survival_curves(
  object,
  temps = NULL,
  durations = NULL,
  nboot = 500L,
  level = 0.95,
  seed = NULL,
  by = NULL,
  cell = NULL,
  probs = NULL
)
```

## Arguments

- object:

  A `freq_tls` fit from
  [`fit_4pl()`](https://itchyshin.github.io/freqTLS/reference/fit_4pl.md)
  (or a `profile_tls` fit).

- temps:

  Temperatures to predict at (default: the observed assay temps).

- durations:

  Exposure durations in minutes (default: 100 points log-spaced over the
  observed range).
  [`fit_4pl()`](https://itchyshin.github.io/freqTLS/reference/fit_4pl.md)
  standardizes duration to minutes, including data supplied in hours.

- nboot:

  Number of bootstrap refits requested for the bands (default 500). Each
  refit evaluates the same fitted formulas at the prediction grid.

- level:

  Confidence level (default 0.95).

- seed:

  Optional RNG seed.

- by:

  Optional name for the grouping column.

- cell:

  Optional named list or one-row data frame of fitted predictor values
  beyond temperature and duration. For a single-factor grouped fit, omit
  the group to predict for every observed level.

- probs:

  Optional symmetric quantile probabilities. Supply either `probs` or
  `level`.

## Value

A `freq_surv_curves` object: `$summary` (a tibble of
`[<group>,] temp, duration, survival_lower, survival_median, survival_upper`)
and `$meta`, which records the requested, converged, failed, and usable
refit counts and the predictor values supplied in `cell`. The
`survival_median` column holds the pointwise median across usable
bootstrap predictions.

## See also

[`fit_4pl()`](https://itchyshin.github.io/freqTLS/reference/fit_4pl.md),
[`predict_survival_surface()`](https://itchyshin.github.io/freqTLS/reference/predict_survival_surface.md),
[`tls()`](https://itchyshin.github.io/freqTLS/reference/tls.md)

## Examples

``` r
# \donttest{
raw <- simulate_tls(family = "binomial", CTmax = 36, z = 4,
                    times = c(30, 60, 120, 240, 480), tref = 60, seed = 1)
dat <- standardize_data(
  raw, temp = "temp", duration = "duration",
  n_total = "total", n_surv = "survived", duration_unit = "minutes"
)
fit <- fit_4pl(dat, family = "binomial", t_ref = 60, quiet = TRUE)
curves <- predict_survival_curves(
  fit, temps = c(34, 36), durations = c(60, 240), nboot = 10, seed = 1
)
curves$summary
#> # A tibble: 4 × 5
#>    temp duration survival_lower survival_median survival_upper
#>   <dbl>    <dbl>          <dbl>           <dbl>          <dbl>
#> 1    34       60         0.871           0.897          0.916 
#> 2    36       60         0.421           0.483          0.508 
#> 3    34      240         0.344           0.364          0.398 
#> 4    36      240         0.0481          0.0618         0.0766
# }
```
