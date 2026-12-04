# Case 3: Snow-gum PSII under Dark and Light recovery

We fit the Snow-gum PSII example from the [`bayesTLS`
supplement](https://daniel1noble.github.io/bayesTLS/) with freqTLS. The
experimental Beta family models the proportion of photosystem-II
function retained after heat exposure.

``` r

library(freqTLS)
#> freqTLS 0.2.0
#> Please cite: Noble DWA, Arnold PA, Nakagawa S & Pottier P (2026) A flexible
#>   modelling framework for estimating thermal tolerance and sensitivity.
#>   bioRxiv. doi:10.64898/2026.07.16.738378
#> Run  citation("freqTLS")  for all entries.
#> 
#> Tutorial & online vignette: https://itchyshin.github.io/freqTLS/
data(snowgum_psii)
```

## Data and boundary handling

Fv/Fm estimates the maximum efficiency of photosystem II. Here
`fvfm_prop` is the ratio of the post-exposure measurement to its
pre-exposure value. The 394-row object is byte-identical to the pinned
bayesTLS object. A Beta density accepts values strictly between zero and
one, so
[`standardize_data()`](https://itchyshin.github.io/freqTLS/reference/standardize_data.md)
clamps observed zeros to a small positive value and reports the
adjustment in a warning.

``` r

leaf_std <- standardize_data(
  snowgum_psii,
  temp = "Temp", duration = "Time", proportion = "fvfm_prop",
  duration_unit = "minutes"
)
#> Warning: standardize_data() clamped 90 of 394 finite proportion values into
#> [0.001, 0.999] for the Beta likelihood. Check whether boundary values and this
#> epsilon are scientifically appropriate.
table(snowgum_psii$recovery)
#> 
#>  Dark Light 
#>   196   198
```

## Locked model

Recovery condition has direct effects on `CTmax` and `z`; plant supplies
one independent random intercept on `CTmax`; `low`, `up`, and `k` are
shared. The reference time is 60 minutes and the threshold is the
relative midpoint.

This fit uses shared shape parameters across recovery conditions. The
pinned bayesTLS supplement also illustrates models with
recovery-by-temperature shape terms.

``` r

leaf_fit <- fit_4pl(
  leaf_std,
  ctmax = ~ 0 + recovery + (1 | plant),
  z = ~ 0 + recovery,
  low = ~ 1,
  up = ~ 1,
  k = ~ 1,
  family = "beta",
  t_ref = 60,
  method = "wald",
  quiet = TRUE
)
diagnose_tdt_fit(leaf_fit)
#> # A tibble: 1 × 9
#>   converged pd_hessian max_abs_gradient gradient_pass optimizer logLik n_params
#>   <lgl>     <lgl>                 <dbl> <lgl>         <chr>      <dbl>    <int>
#> 1 TRUE      TRUE               0.000290 TRUE          nlminb      657.        9
#> # ℹ 2 more variables: AIC <dbl>, all_pass <lgl>
```

``` r

leaf_tls <- tls(leaf_fit, by = "recovery", lethal = FALSE, method = "wald")
leaf_table <- leaf_tls$summary
names(leaf_table)[names(leaf_table) == "median"] <- "estimate"
leaf_table
#> # A tibble: 4 × 5
#>   recovery quantity estimate lower upper
#>   <fct>    <chr>       <dbl> <dbl> <dbl>
#> 1 Dark     CTmax       45.7  45.2  46.3 
#> 2 Light    CTmax       44.1  43.6  44.6 
#> 3 Dark     z            4.71  4.29  5.16
#> 4 Light    z            3.64  3.20  4.14
```

The population-level fit places the one-hour relative `CTmax` at 45.7 °C
after dark recovery and 44.1 °C after light recovery. These temperatures
locate the midpoint of the fitted retained-efficiency response for each
recovery condition.

``` r

plot_confidence_eye(leaf_fit, parm = c("CTmax", "z"), method = "wald")
```

![Independently scaled Wald Confidence Eyes for Snow-gum CTmax and z
after Dark and Light recovery, shown as outlined lenses with hollow
estimates.](case-study-snowgum_files/figure-html/eye-1.png)

This sublethal endpoint reports only `CTmax` and `z`; `Tcrit` is not a
valid headline quantity here. Inspect convergence, Hessian/gradient
diagnostics, the Beta boundary warning, and the limited-random-intercept
assumptions before interpretation.

## Licence boundary

The packaged data come from the MIT-licensed Snow-gum component of
bayesTLS 1.3.0. The authors archived the data and code for the study at
<doi:10.5281/zenodo.21403347>. Cite Arnold et al. (2026,
<doi:10.64898/2026.04.09.717599>) and retain the notice in
`inst/COPYRIGHTS` when reusing the data.
