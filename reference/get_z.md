# Extract the thermal-sensitivity (z) estimate(s)

Extract the thermal-sensitivity (z) estimate(s)

## Usage

``` r
get_z(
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
`z` row(s) from
[`tidy_parameters()`](https://itchyshin.github.io/freqTLS/reference/tidy_parameters.md).

## Examples

``` r
d <- simulate_tls(family = "binomial", times = c(30, 60, 120, 240, 480),
                  CTmax = 36, z = 4, tref = 60, seed = 1)
fit <- fit_tls(d, y = survived, n = total, time = duration, temp = temp,
               family = "binomial", tref = 60)
get_z(fit)
#> # A tibble: 1 × 8
#>   parameter group estimate std.error conf.low conf.high interval_type scale  
#>   <chr>     <chr>    <dbl>     <dbl>    <dbl>     <dbl> <chr>         <chr>  
#> 1 z         all       4.00     0.191     3.64      4.40 wald          natural
```
