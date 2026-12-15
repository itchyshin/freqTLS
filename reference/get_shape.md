# Extract the shape parameters (low, up, k, and phi)

Extract the shape parameters (low, up, k, and phi)

## Usage

``` r
get_shape(
  object,
  conf.int = TRUE,
  conf.level = 0.95,
  method = c("wald", "profile"),
  probs = NULL,
  ...,
  fit
)
```

## Arguments

- object:

  A `profile_tls` fit from
  [`fit_tls()`](https://itchyshin.github.io/freqTLS/reference/fit_tls.md).

- conf.int:

  Logical; include confidence-interval columns (default `TRUE`).

- conf.level:

  Confidence level for the interval (default `0.95`).

- method:

  Either `"wald"` (default) or `"profile"`.

- probs:

  Optional symmetric probabilities for the lower limit, midpoint
  probability (0.5), and upper limit. For example, `c(0.1, 0.5, 0.9)`
  selects an 80% confidence interval. Supply either `probs` or
  `conf.level`.

- ...:

  Reserved for future arguments.

- fit:

  Deprecated name for `object`.

## Value

A [tibble](https://tibble.tidyverse.org/reference/tibble.html) of the
shape rows (`low`, `up`, `k`, and `phi` for the beta-binomial family),
including any covariate coefficients, from
[`tidy_parameters()`](https://itchyshin.github.io/freqTLS/reference/tidy_parameters.md).

## Details

With `method = "profile"`, a shape parameter receives a profile interval
only where
[`tidy_parameters()`](https://itchyshin.github.io/freqTLS/reference/tidy_parameters.md)
supports that coordinate; `up` and unsupported shape coordinates retain
their documented Wald route. For continuous covariate designs, `low`,
`up`, and `k` coefficients and Wald limits are returned on their link
scale. Constant and cell-mean shapes remain on the response scale.

## Examples

``` r
d <- simulate_tls(family = "binomial", times = c(30, 60, 120, 240, 480),
                  CTmax = 36, z = 4, tref = 60, seed = 1)
fit <- fit_tls(d, y = survived, n = total, time = duration, temp = temp,
               family = "binomial", tref = 60)
get_shape(fit)
#> # A tibble: 3 × 8
#>   parameter group estimate std.error conf.low conf.high interval_type scale  
#>   <chr>     <chr>    <dbl>     <dbl>    <dbl>     <dbl> <chr>         <chr>  
#> 1 low       NA      0.0199   0.00552   0.0115    0.0345 wald          natural
#> 2 up        NA      0.977    0.00797   0.962     0.993  wald          natural
#> 3 k         NA      4.89     0.413     4.14      5.78   wald          natural
```
