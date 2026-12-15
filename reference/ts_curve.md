# Median LT-vs-temperature line from a two-stage fit

Median LT-vs-temperature line from a two-stage fit

## Usage

``` r
ts_curve(stage2, temp_grid, time_multiplier = NULL)
```

## Arguments

- stage2:

  Output of
  [`ts_stage2()`](https://itchyshin.github.io/freqTLS/reference/ts_stage2.md).

- temp_grid:

  Temperatures (°C) to evaluate.

- time_multiplier:

  Optional explicit check against the setting recorded by
  [`ts_stage2()`](https://itchyshin.github.io/freqTLS/reference/ts_stage2.md).
  By default the Stage-2 setting is inherited.

## Value

A tibble with `temp` and `duration_median` (minutes).

## Examples

``` r
d <- simulate_tls(
  family = "binomial", temps = seq(30, 42, by = 2),
  times = c(0.6, 1.8, 6, 18, 60, 180, 600, 1800, 6000),
  reps = 4, n = 50, CTmax = 36, z = 4, tref = 60, seed = 42
)
s2 <- ts_stage2(ts_stage1(d, "temp", "duration", "survived", "total"),
                t_ref = 60)
ts_curve(s2, temp_grid = seq(30, 42, 1))
#> # A tibble: 13 × 2
#>     temp duration_median
#>    <dbl>           <dbl>
#>  1    30         1783.  
#>  2    31         1017.  
#>  3    32          579.  
#>  4    33          330.  
#>  5    34          188.  
#>  6    35          107.  
#>  7    36           61.2 
#>  8    37           34.9 
#>  9    38           19.9 
#> 10    39           11.3 
#> 11    40            6.46
#> 12    41            3.68
#> 13    42            2.10
```
