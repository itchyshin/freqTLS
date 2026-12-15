# Extract TLS summaries or bootstrap replicates

Return the summary or long-format parametric-bootstrap replicates from a
[`tls()`](https://itchyshin.github.io/freqTLS/reference/tls.md) result.
Draw-level values are available when
[`tls()`](https://itchyshin.github.io/freqTLS/reference/tls.md) used
`method = "bootstrap"`, requested an absolute threshold, or selected
`T_crit`. Setting `lethal = TRUE` without selecting `T_crit` does not by
itself return draws. An automatic bootstrap fallback from a relative
profile request returns interval limits, method, and status, not
draw-level values. Draws are frequentist bootstrap refits, not posterior
draws.

## Usage

``` r
get_tls_est(x, what = c("summary", "draws"), params = NULL)
```

## Arguments

- x:

  A `freq_tls_summary` result returned by
  [`freqTLS::tls()`](https://itchyshin.github.io/freqTLS/reference/tls.md).

- what:

  "summary" (default) or "draws".

- params:

  Optional case-insensitive quantity names such as "z", "CTmax", or
  "Tcrit". Every requested name must be present in the result.

## Value

A tibble. Summary output contains quantity, median, lower, and upper,
plus grouping columns. The `median` column holds the fitted point
estimate. Draw output contains grouping columns, .draw, value, quantity,
and `.valid` for absolute-threshold refits.

## Examples

``` r
d <- simulate_tls(family = "binomial", times = c(30, 60, 120, 240, 480),
                  CTmax = 36, z = 4, tref = 60, seed = 1)
std <- standardize_data(d, temp = "temp", duration = "duration",
  n_total = "total", n_surv = "survived", duration_unit = "minutes")
fit <- fit_4pl(std, family = "binomial", method = "bootstrap", quiet = TRUE)
estimates <- tls(fit, nboot = 20, seed = 1)
get_tls_est(estimates, what = "draws", params = "CTmax")
#> # A tibble: 20 × 3
#>    quantity .draw value
#>    <chr>    <int> <dbl>
#>  1 CTmax        1  36.0
#>  2 CTmax        2  35.8
#>  3 CTmax        3  36.0
#>  4 CTmax        4  36.0
#>  5 CTmax        5  35.9
#>  6 CTmax        6  36.0
#>  7 CTmax        7  35.9
#>  8 CTmax        8  35.7
#>  9 CTmax        9  35.8
#> 10 CTmax       10  35.9
#> 11 CTmax       11  35.9
#> 12 CTmax       12  36.0
#> 13 CTmax       13  35.9
#> 14 CTmax       14  35.9
#> 15 CTmax       15  36.0
#> 16 CTmax       16  35.9
#> 17 CTmax       17  36.2
#> 18 CTmax       18  35.9
#> 19 CTmax       19  35.8
#> 20 CTmax       20  35.8
```
