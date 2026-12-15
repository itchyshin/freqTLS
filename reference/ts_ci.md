# Uncertainty for the classical two-stage TDT quantities

Two propagation methods on the Stage-2 fit:

- `"delta"` — delta-method standard errors for `z` and `CTmax`, with
  **both Normal and t quantiles** (the t-quantile is the small-sample
  correction for the few Stage-2 residual degrees of freedom). This is
  the method the bias simulation reports.

- `"mvn"` — slope-CI inversion for `z` (defined only when the slope CI
  is wholly negative) plus MVN simulation of the Stage-2 coefficients
  for `CTmax` and `T_crit`, and a `predict.lm` confidence band for the
  LT-vs-T line over `temp_grid`. This is the method the case studies
  report.

## Usage

``` r
ts_ci(
  stage2,
  method = c("delta", "mvn"),
  level = 0.95,
  t_ref = NULL,
  time_multiplier = NULL,
  TC_rate_range = NULL,
  temp_grid = NULL,
  n_sim = 1000,
  seed = 123
)
```

## Arguments

- stage2:

  Output of
  [`ts_stage2()`](https://itchyshin.github.io/freqTLS/reference/ts_stage2.md).

- method:

  `"delta"` or `"mvn"`.

- level:

  Confidence level. Default 0.95.

- t_ref, time_multiplier, TC_rate_range:

  Optional explicit checks against the settings recorded by
  [`ts_stage2()`](https://itchyshin.github.io/freqTLS/reference/ts_stage2.md).
  By default they are inherited. A value that disagrees with the Stage-2
  fit errors rather than silently changing the CTmax convention.

- temp_grid:

  Temperatures for the line band (`"mvn"` only).

- n_sim:

  MVN draws (`"mvn"` only). Default 1000.

- seed:

  Random seed for the MVN simulation. Default 123. A supplied seed is
  local to this call. Use `NULL` to draw from the caller's random
  stream.

## Value

For `"delta"`, a list with `z` and `CTmax`, each
`list(point, lower, upper, lower_t, upper_t, se)`, plus `t_ref` in
minutes and `df_resid`. For `"mvn"`, a list with `summary_ci` (z, CTmax
and T_crit bounds with `t_ref` in minutes) and `curve_ci`
(per-`temp_grid` line band).

## Examples

``` r
d <- simulate_tls(
  family = "binomial", temps = seq(30, 42, by = 2),
  times = c(0.6, 1.8, 6, 18, 60, 180, 600, 1800, 6000),
  reps = 4, n = 50, CTmax = 36, z = 4, tref = 60, seed = 42
)
s2 <- ts_stage2(ts_stage1(d, "temp", "duration", "survived", "total"),
                t_ref = 60)
ts_ci(s2, method = "delta")$z
#> $point
#> [1] 4.096319
#> 
#> $lower
#> [1] 3.996195
#> 
#> $upper
#> [1] 4.196443
#> 
#> $lower_t
#> [1] 3.965002
#> 
#> $upper_t
#> [1] 4.227636
#> 
#> $se
#> [1] 0.05108437
#> 
```
