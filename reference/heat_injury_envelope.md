# Parametric-bootstrap confidence envelope for a heat-injury trajectory

`heat_injury_envelope()` is the uncertainty counterpart of
[`predict_heat_injury()`](https://itchyshin.github.io/freqTLS/reference/predict_heat_injury.md):
it redraws the fitted curve parameters by parametric bootstrap (the same
machinery [`confint()`](https://rdrr.io/r/stats/confint.html) uses),
re-integrates the survival trajectory under the temperature `trace` for
each draw with the documented dose-accumulation map, and returns a
pointwise confidence band around the point-estimate survival curve. The
band is **prior-free** – it carries no prior and makes no probability
statement about the parameters; it is the likelihood-path analogue of
the `bayesTLS` posterior survival band, **not** a credible band.

## Usage

``` r
heat_injury_envelope(
  object,
  trace,
  group = NULL,
  target_surv = NULL,
  t_c = NULL,
  repair = NULL,
  irreversible = TRUE,
  nboot = 1000L,
  conf.level = 0.95,
  seed = NULL,
  T_c = NULL,
  trace_unit = NULL,
  irreversible_mortality = NULL,
  repair_pars = NULL,
  shape = c("constant", "varying"),
  cell = NULL,
  probs = NULL
)
```

## Arguments

- object:

  A `profile_tls` fit from
  [`fit_tls()`](https://itchyshin.github.io/freqTLS/reference/fit_tls.md),
  or a `freq_tls` workflow from
  [`fit_4pl()`](https://itchyshin.github.io/freqTLS/reference/fit_4pl.md).

- trace:

  A data frame with numeric columns `time` (strictly increasing, at
  least two rows) and `temp` (degrees C).

- group:

  One observed group level for a single-factor grouped fit. Supply the
  group here or as a predictor value in `cell`.

- target_surv:

  Optional absolute survival threshold defining one lethal dose: a
  single probability strictly between the fitted lower and upper
  asymptotes. `NULL` (default) uses the project-default relative
  threshold (the curve midpoint `(low + up) / 2`), matching
  [`derive_ctmax()`](https://itchyshin.github.io/freqTLS/reference/derive_ctmax.md)
  and
  [`derive_lt()`](https://itchyshin.github.io/freqTLS/reference/derive_lt.md).
  For a bootstrap envelope the target must also be attainable in every
  converged bootstrap refit; otherwise the function aborts rather than
  clipping an invalid refit's threshold.

- t_c:

  Optional damage-cutoff temperature (degrees C): at or below it the
  damage rate is zero. `NULL` (default) applies no cutoff.

- repair:

  Optional named list of Sharpe-Schoolfield repair parameters (see
  Details); `NULL` (default) or `FALSE` means no repair. `TRUE` requires
  `repair_pars`.

- irreversible:

  Logical; if `TRUE` (default) survival is monotone non-increasing
  (mortality does not reverse even if dose is repaired).

- nboot:

  Number of bootstrap replicates (default `1000`).

- conf.level:

  Width of the pointwise confidence band (default `0.95`).

- seed:

  Optional integer seed; when supplied the bootstrap is reproducible
  without disturbing the caller's random stream.

- T_c, trace_unit, irreversible_mortality, repair_pars:

  Compatibility aliases for `t_c`, trace time units, `irreversible`, and
  `repair`. `T_c` and `t_c` cannot both be supplied. `trace_unit`
  accepts the same unit labels as
  [`standardize_data()`](https://itchyshin.github.io/freqTLS/reference/standardize_data.md)
  and converts trace times to minutes when supplied. `NULL` (default)
  means the trace time is already in minutes. In
  `repair = TRUE, repair_pars = ...`, the Bayesian `r_ref` is converted
  from doses per hour to doses per minute. `irreversible_mortality` sets
  the same behavior as `irreversible`. `target_surv = "relative"`
  selects the default relative midpoint and `target_surv = "absolute"`
  selects 0.5. `repair_pars` accepts either freqTLS parameter names or
  the uppercase names used by bayesTLS.

- shape:

  Evaluate the shape at the fitted centering temperature (constant,
  default) or at each trace temperature (varying).

- cell:

  Optional named list or one-row data frame of fitted predictor values
  beyond the trace temperature and group.

- probs:

  Optional symmetric quantile probabilities. Supply either `probs` or
  `conf.level`.

## Value

A [tibble](https://tibble.tidyverse.org/reference/tibble.html) with
`time_min`, `time` (an alias for `time_min`), `temp`, `survival` (the
point-estimate trajectory from
[`predict_heat_injury()`](https://itchyshin.github.io/freqTLS/reference/predict_heat_injury.md)),
and `conf.low` / `conf.high` (the pointwise parametric-bootstrap
confidence band). The `bootstrap` attribute records the requested,
converged, failed, and usable refit counts.

## See also

[`predict_heat_injury()`](https://itchyshin.github.io/freqTLS/reference/predict_heat_injury.md)
for the point trajectory,
[`plot_heat_injury()`](https://itchyshin.github.io/freqTLS/reference/plot_heat_injury.md)
to draw the band.

## Examples

``` r
d <- simulate_tls(family = "binomial", times = c(30, 60, 120, 240, 480),
                  CTmax = 36, z = 4, tref = 60, seed = 1)
fit <- fit_tls(d, y = survived, n = total, time = duration, temp = temp,
               family = "binomial", tref = 60)
trace <- data.frame(time = seq(0, 120, by = 6),
                    temp = 34 + 6 * sin(seq(0, 2, by = 0.1)))
heat_injury_envelope(fit, trace, nboot = 50, seed = 1)
#> Assuming trace time is in minutes. Set `trace_unit` explicitly if your trace
#> uses another unit.
#> # A tibble: 21 × 6
#>    time_min  time  temp survival conf.low conf.high
#>       <dbl> <dbl> <dbl>    <dbl>    <dbl>     <dbl>
#>  1        0     0  34      0.977    0.962     0.995
#>  2        6     6  34.6    0.977    0.962     0.993
#>  3       12    12  35.2    0.973    0.959     0.986
#>  4       18    18  35.8    0.962    0.947     0.975
#>  5       24    24  36.3    0.935    0.910     0.952
#>  6       30    30  36.9    0.878    0.830     0.908
#>  7       36    36  37.4    0.776    0.717     0.827
#>  8       42    42  37.9    0.629    0.558     0.692
#>  9       48    48  38.3    0.462    0.397     0.520
#> 10       54    54  38.7    0.314    0.255     0.362
#> # ℹ 11 more rows
```
