# Fit a four-parameter Weibull thermal-survival curve

Fits the same response likelihoods, direct `CTmax`/`z` coordinates, and
shape designs as
[`fit_tls()`](https://itchyshin.github.io/freqTLS/reference/fit_tls.md),
with a midpoint-centred Weibull mean curve. Type 1 is Gompertz-shaped on
log time; type 2 is inverse-Weibull (Frechet). Both use `mid` for the
halfway point between `low` and `up`. The normalized midpoint slope
magnitude is `k * log(2) / 2`, so the interpretation of `k` is
curve-specific.

## Usage

``` r
fit_weibull(x, ..., type = 1, curve = NULL)
```

## Arguments

- x:

  A standardized data frame from
  [`standardize_data()`](https://itchyshin.github.io/freqTLS/reference/standardize_data.md),
  raw data, or a
  [`tls_bf()`](https://itchyshin.github.io/freqTLS/reference/tls_bf.md)
  formula.

- ...:

  Named workflow arguments are forwarded to
  [`fit_4pl()`](https://itchyshin.github.io/freqTLS/reference/fit_4pl.md)
  for standardized data. Explicit column arguments, including positional
  ones, go to
  [`fit_tls()`](https://itchyshin.github.io/freqTLS/reference/fit_tls.md).
  Raw data and formulas also use
  [`fit_tls()`](https://itchyshin.github.io/freqTLS/reference/fit_tls.md).
  The curve is fixed by `type`.

- type:

  Integer `1` (default) for Weibull type 1 or `2` for Weibull type 2.

- curve:

  Do not supply. This fitter selects the curve from `type`.

## Value

A `freq_tls` workflow for standardized data, or a `profile_tls` fit for
the
[`fit_tls()`](https://itchyshin.github.io/freqTLS/reference/fit_tls.md)
interfaces.

## Examples

``` r
d <- simulate_tls(family = "binomial", curve = "weibull2",
                  CTmax = 36, z = 4, seed = 1)
fit <- fit_weibull(
  d, type = 2, y = survived, n = total, time = duration, temp = temp,
  family = "binomial", tref = 60
)
fit$curve
#> [1] "weibull2"
```
