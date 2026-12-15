# Fit a four-parameter log-normal thermal-survival curve

Fits the same response likelihoods, direct `CTmax`/`z` coordinates, and
shape designs as
[`fit_tls()`](https://itchyshin.github.io/freqTLS/reference/fit_tls.md),
with the log-normal mean curve
`low + (up - low) * pnorm(-k * (log10(duration) - mid))`. Here `mid`
remains the halfway point between `low` and `up`. The interpretation of
`k` is curve-specific; its normalized midpoint slope magnitude is
`k / sqrt(2 * pi)`.

## Usage

``` r
fit_lognormal(x, ..., curve = NULL)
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
  The curve is fixed to `"lognormal"`.

- curve:

  Do not supply. This fitter fixes the curve to `"lognormal"`.

## Value

A `freq_tls` workflow for standardized data, or a `profile_tls` fit for
the
[`fit_tls()`](https://itchyshin.github.io/freqTLS/reference/fit_tls.md)
interfaces.

## Examples

``` r
d <- simulate_tls(family = "binomial", curve = "lognormal",
                  CTmax = 36, z = 4, seed = 1)
fit <- fit_lognormal(
  d, y = survived, n = total, time = duration, temp = temp,
  family = "binomial", tref = 60
)
fit$curve
#> [1] "lognormal"
```
