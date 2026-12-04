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
plus grouping columns. Draw output contains grouping columns, .draw,
value, quantity, and `.valid` for absolute-threshold refits.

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
#>    .draw value quantity
#>    <int> <dbl> <chr>   
#>  1     1  35.9 CTmax   
#>  2     2  35.9 CTmax   
#>  3     3  35.9 CTmax   
#>  4     4  36.1 CTmax   
#>  5     5  36.0 CTmax   
#>  6     6  35.9 CTmax   
#>  7     7  36.0 CTmax   
#>  8     8  35.7 CTmax   
#>  9     9  36.1 CTmax   
#> 10    10  35.9 CTmax   
#> 11    11  35.9 CTmax   
#> 12    12  35.9 CTmax   
#> 13    13  35.9 CTmax   
#> 14    14  35.7 CTmax   
#> 15    15  35.8 CTmax   
#> 16    16  36.1 CTmax   
#> 17    17  36.1 CTmax   
#> 18    18  35.9 CTmax   
#> 19    19  36.1 CTmax   
#> 20    20  35.7 CTmax   
```
