# Tidy the parameters of a fitted freqTLS model

`tidy_parameters()` returns a broom-style tibble with one row for each
fitted parameter or fixed-effect coefficient and optional Wald
confidence intervals. Constant and one-hot shape designs report
natural-scale shape estimates. General shape designs report their
regression coefficients on the fitted link scale because a slope has no
natural-scale back-transform. Wald intervals for natural-scale
parameters are computed on the internal (link) scale as
`estimate +/- t * std.error` and then back-transformed to the natural
scale, so they respect each parameter's bounds (for example `z > 0`,
`0 < low < up`) and are equivariant under the link. For `CTmax`
(identity link) this is the usual symmetric Wald interval.

## Usage

``` r
tidy_parameters(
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

  Logical; include `conf.low` / `conf.high` columns (default `TRUE`).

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

A [tibble](https://tibble.tidyverse.org/reference/tibble.html) with one
row per fitted parameter and columns `parameter`, `group`, `estimate`,
`std.error`, `conf.low`, `conf.high`, `interval_type`, and `scale`.
`scale` describes displayed values: `"natural"` for response-scale
parameters, or the fitted link (`"identity"`, `"log"`, or `"logit"`) for
general coefficients. General `low`, `up`, and `k` coefficients and
their Wald limits are both on the fitted link scale. Covariate-model `z`
rows are exponentiated multipliers and are reported on the natural
scale. `interval_type` is `"wald"`, `"profile"`, `"fixed"` for exact
fitted asymptotes, or `"none"` when confidence intervals were not
requested.

## Details

With `method = "profile"` the intervals are profile-likelihood
confidence intervals (see
[`confint.profile_tls()`](https://itchyshin.github.io/freqTLS/reference/confint.profile_tls.md));
with `method = "wald"` (default) they are back-transformed for
natural-scale parameters and remain on the fitted link scale for general
shape coefficients. The returned shape is identical; only
`interval_type` and the interval values differ. A profile that does not
close returns `NA` on the open side (never a fabricated bound).

## Examples

``` r
d <- simulate_tls(family = "binomial", times = c(30, 60, 120, 240, 480),
                  CTmax = 36, z = 4, tref = 60, seed = 1)
fit <- fit_tls(d, y = survived, n = total, time = duration, temp = temp,
               family = "binomial", tref = 60)
tidy_parameters(fit)
#> # A tibble: 5 × 8
#>   parameter group estimate std.error conf.low conf.high interval_type scale  
#>   <chr>     <chr>    <dbl>     <dbl>    <dbl>     <dbl> <chr>         <chr>  
#> 1 low       NA      0.0199   0.00552   0.0115    0.0345 wald          natural
#> 2 up        NA      0.977    0.00797   0.962     0.993  wald          natural
#> 3 k         NA      4.89     0.413     4.14      5.78   wald          natural
#> 4 CTmax     all    35.9      0.105    35.7      36.1    wald          natural
#> 5 z         all     4.00     0.191     3.64      4.40   wald          natural
tidy_parameters(fit, method = "profile")
#> "up" uses a delta-method Wald interval.
#> ℹ The profile path is not yet wired for the disjoint-bounds "up" coordinate
#>   `beta_up`; use the reported Wald interval or request a bootstrap interval.
#> # A tibble: 5 × 8
#>   parameter group estimate std.error conf.low conf.high interval_type scale  
#>   <chr>     <chr>    <dbl>     <dbl>    <dbl>     <dbl> <chr>         <chr>  
#> 1 low       NA      0.0199   0.00552   0.0105    0.0324 profile       natural
#> 2 up        NA      0.977    0.00797   0.962     0.993  wald          natural
#> 3 k         NA      4.89     0.413     4.13      5.78   profile       natural
#> 4 CTmax     all    35.9      0.105    35.7      36.1    profile       natural
#> 5 z         all     4.00     0.191     3.62      4.38   profile       natural
```
