# Derive the lethal / survival-threshold duration at a temperature

`derive_lt()` solves the fitted four-parameter curve for the duration at
which survival crosses a target probability `p` at each requested
temperature (an "LT" / lethal- time-style quantity, e.g. `p = 0.5` gives
the absolute 50% survival time). By default it solves for the curve's
relative midpoint, `(low + up) / 2`. At that crossing,
`log10(duration) = mid`.

## Usage

``` r
derive_lt(object, p = NULL, temp, group = NULL, target_surv = NULL, by = NULL)
```

## Arguments

- object:

  A `profile_tls` fit from
  [`fit_tls()`](https://itchyshin.github.io/freqTLS/reference/fit_tls.md)
  or a
  [`freq_tls`](https://itchyshin.github.io/freqTLS/reference/fit_4pl.md)
  workflow fit.

- p:

  Absolute target survival probability, a vector of probabilities, or
  `NULL` for the fitted relative midpoint (default).

- temp:

  Numeric temperature(s) at which to solve. If `p` is a vector, it must
  have the same length as `temp`.

- group:

  Optional single group level (grouped fits only). Required when the fit
  is grouped.

- target_surv:

  Alias for `p`. Also accepts `"relative"` and `"absolute"` (absolute 50
  percent survival).

- by:

  Predictor-column names belong in grouped summaries such as
  [`tls()`](https://itchyshin.github.io/freqTLS/reference/tls.md). Use
  `group` to select a fitted level for this inverse.

## Value

A numeric vector of durations (same length as `temp`) in the fitted
duration unit;
[`standardize_data()`](https://itchyshin.github.io/freqTLS/reference/standardize_data.md)
fits use minutes.

## Details

The selected curve maps the normalized fraction `(p - low) / (up - low)`
back to `eta = k * (log10(duration) - mid)`. The log-logistic,
log-normal, and both Weibull curves use their own inverse map; all
return `log10(duration)` relative to the common midpoint. The target
must lie strictly between `low` and `up` for a finite crossing;
otherwise the survival curve never reaches `p` and `derive_lt()` aborts
with an explanatory message (confidence-language, never silent). A
vector of `p` values may be supplied, one for each temperature.
Temperature- varying shape formulas and a
[`freq_tls`](https://itchyshin.github.io/freqTLS/reference/fit_4pl.md)
workflow fit are supported. For a random-effects fit this is a
population-level derived quantity; it does not add a group BLUP (best
linear unbiased predictor; see
[`ranef()`](https://itchyshin.github.io/freqTLS/reference/ranef.md)).

## Examples

``` r
d <- simulate_tls(family = "binomial", times = c(30, 60, 120, 240, 480),
                  CTmax = 36, z = 4, tref = 60, seed = 1)
fit <- fit_tls(d, y = survived, n = total, time = duration, temp = temp,
               family = "binomial", tref = 60)
# Absolute 50% survival duration at 36 C:
derive_lt(fit, p = 0.5, temp = 36)
#> [1] 57.33587
```
