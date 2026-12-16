# Case 2: cereal-aphid thermal tolerance

Start with the six-day-old cereal aphids to compare the heat tolerance
of three species at the same age. The optional all-age extension lets
both `CTmax` and `z` vary with age as well as species. Both fits follow
the heat branch of the [pinned bayesTLS supplement
source](https://github.com/daniel1noble/bayesTLS/blob/76510412e06c594c96894a1baba1f0e1a34a5aea/ms/supplement.qmd).

``` r

library(freqTLS)
#> freqTLS 1.4.0.1
#> Please cite: Noble DWA, Arnold PA, Nakagawa S & Pottier P (2026) A flexible
#>   modelling framework for estimating thermal tolerance and sensitivity.
#>   bioRxiv. doi:10.64898/2026.07.16.738378
#> Run  citation("freqTLS")  for all entries.
#> 
#> Tutorial & online vignette: https://itchyshin.github.io/freqTLS/
data(aphid_tdt)
```

## Main analysis: heat branch at age 6

``` r

aphid6 <- droplevels(subset(aphid_tdt, branch == "heat" & age == "6"))
aphid6$species <- factor(
  aphid6$species,
  levels = c("M_dirhodum", "R_padi", "S_avenae"),
  labels = c("Metopolophium dirhodum", "Rhopalosiphum padi",
             "Sitobion avenae")
)
aphid6_std <- standardize_data(
  aphid6, temp = "temp", duration = "duration_min",
  n_total = "n_total", n_surv = "n_surv", duration_unit = "minutes"
)
#> Removed 63 rows with zero exposure duration.
```

The beta-binomial model gives each species a direct `CTmax` and `z`,
lets steepness vary with centred assay temperature, and shares `low` and
`up`. `t_ref = 60` is one hour because the standardized duration unit is
minutes.

``` r

aphid6_fit <- fit_4pl(
  aphid6_std,
  ctmax = ~ 0 + species,
  z = ~ 0 + species,
  low = ~ 1,
  up = ~ 1,
  k = ~ temp_c,
  family = "beta_binomial",
  t_ref = 60,
  method = "wald",
  quiet = TRUE
)
diagnose_tdt_fit(aphid6_fit)
#> # A tibble: 1 × 9
#>   converged pd_hessian max_abs_gradient gradient_pass optimizer  logLik n_params
#>   <lgl>     <lgl>                 <dbl> <lgl>         <chr>       <dbl>    <int>
#> 1 TRUE      TRUE          0.00000000878 TRUE          nloptr_TN…  -760.       11
#> # ℹ 2 more variables: AIC <dbl>, all_pass <lgl>
```

``` r

aphid6_tls <- tls(aphid6_fit, by = "species", lethal = FALSE, method = "wald")
aphid6_table <- aphid6_tls$summary
names(aphid6_table)[names(aphid6_table) == "median"] <- "estimate"
aphid6_table
#> # A tibble: 6 × 5
#>   species                quantity estimate lower upper
#>   <fct>                  <chr>       <dbl> <dbl> <dbl>
#> 1 Metopolophium dirhodum z            4.75  4.51  5.00
#> 2 Metopolophium dirhodum CTmax       35.2  35.0  35.4 
#> 3 Rhopalosiphum padi     z            3.97  3.70  4.25
#> 4 Rhopalosiphum padi     CTmax       37.2  37.1  37.3 
#> 5 Sitobion avenae        z            3.61  3.46  3.77
#> 6 Sitobion avenae        CTmax       36.5  36.4  36.6
aphid6_ct <- subset(aphid6_table, quantity == "CTmax")
padi_ct <- aphid6_ct$estimate[aphid6_ct$species == "Rhopalosiphum padi"]
dirhodum_ct <- aphid6_ct$estimate[aphid6_ct$species == "Metopolophium dirhodum"]
```

In the six-day fit, the one-hour relative `CTmax` estimate for
*Rhopalosiphum padi* is 37.2 °C. It exceeds the estimate for
*Metopolophium dirhodum* by 2.0 °C. The table shows each species’
estimate and its Wald confidence interval.

This experimental freqTLS page reports `CTmax` and `z` only. The pinned
bayesTLS case additionally extracts `Tcrit`; users needing that Bayesian
derived quantity should use the supplement rather than interpret its
omission here as a zero biological effect.

``` r

plot_tdt_curve(aphid6_fit)
```

![Thermal death-time curves for three cereal aphid species in the heat
branch at age six.](case-study-li-aphids_files/figure-html/tdt-1.png)

The thermal death-time figure shows the fitted midpoint at each
temperature. Check convergence, Hessian status, gradient, and
data-adequacy warnings before ranking species.

## Optional extension across ages

The extension uses all heat-branch ages and puts `species * age` on both
headline coordinates. The resulting table gives point predictions of
`CTmax` and `z` for each species and age combination.

``` r

aphid_all <- droplevels(subset(aphid_tdt, branch == "heat"))
aphid_all$species <- factor(
  aphid_all$species,
  levels = c("M_dirhodum", "R_padi", "S_avenae"),
  labels = c("Metopolophium dirhodum", "Rhopalosiphum padi",
             "Sitobion avenae")
)
aphid_all_std <- standardize_data(
  aphid_all, temp = "temp", duration = "duration_min",
  n_total = "n_total", n_surv = "n_surv", duration_unit = "minutes"
)
#> Removed 189 rows with zero exposure duration.
aphid_all_fit <- fit_4pl(
  aphid_all_std,
  ctmax = ~ 1 + species * age,
  z = ~ 1 + species * age,
  low = ~ 1,
  up = ~ 1,
  k = ~ temp_c,
  family = "beta_binomial",
  t_ref = 60,
  method = "wald",
  quiet = TRUE
)
diagnose_tdt_fit(aphid_all_fit)
#> # A tibble: 1 × 9
#>   converged pd_hessian max_abs_gradient gradient_pass optimizer  logLik n_params
#>   <lgl>     <lgl>                 <dbl> <lgl>         <chr>       <dbl>    <int>
#> 1 TRUE      TRUE             0.00000731 TRUE          nloptr_TN… -2303.       23
#> # ℹ 2 more variables: AIC <dbl>, all_pass <lgl>
```

The interacted formula coefficients are not themselves species-by-age
values. The parameter prediction below evaluates the fitted direct
coordinates for all nine biological cells at the observed mean assay
temperature.

``` r

aphid_cells <- expand.grid(
  species = levels(aphid_all$species),
  age = levels(aphid_all$age),
  temp = mean(aphid_all_std$temp),
  KEEP.OUT.ATTRS = FALSE
)
aphid_cell_pars <- predict(aphid_all_fit, aphid_cells, type = "parameters")
cbind(aphid_cells[c("species", "age")],
      aphid_cell_pars[c("CTmax", "z")])
#>                  species age    CTmax        z
#> 1 Metopolophium dirhodum   2 35.10379 4.801607
#> 2     Rhopalosiphum padi   2 36.68836 3.384634
#> 3        Sitobion avenae   2 36.00785 4.169478
#> 4 Metopolophium dirhodum   6 35.22167 4.717234
#> 5     Rhopalosiphum padi   6 37.17018 3.842124
#> 6        Sitobion avenae   6 36.53607 3.564974
#> 7 Metopolophium dirhodum  12 35.99535 3.999057
#> 8     Rhopalosiphum padi  12 36.92917 3.890682
#> 9        Sitobion avenae  12 36.58300 3.275348
```

``` r

aphid_tdt_grid <- merge(
  expand.grid(
    temp = seq(min(aphid_all_std$temp), max(aphid_all_std$temp), length.out = 60),
    KEEP.OUT.ATTRS = FALSE
  ),
  aphid_cells[c("species", "age")]
)
aphid_tdt_pars <- predict(aphid_all_fit, aphid_tdt_grid, type = "parameters")
aphid_tdt_grid$duration_50 <- 10^(
  log10(60) - (aphid_tdt_grid$temp - aphid_tdt_pars$CTmax) / aphid_tdt_pars$z
)
ggplot2::ggplot(
  aphid_tdt_grid,
  ggplot2::aes(temp, duration_50, colour = species)
) +
  ggplot2::geom_line(linewidth = 0.8) +
  ggplot2::scale_y_log10() +
  ggplot2::facet_wrap(~ age) +
  ggplot2::labs(
    x = "Temperature (°C)",
    y = "Duration to 50% relative survival (minutes, log scale)",
    colour = "Species"
  ) +
  ggplot2::theme_minimal()
```

![Thermal death-time curves for each cereal aphid species, faceted by
age, from the all-age heat-branch
model.](case-study-li-aphids_files/figure-html/all-age-tdt-1.png)

## Projection boundary

The Wuhan field-temperature projection is not run here. Its
environmental trace remains outside the installed package until the full
redistribution chain is recorded in the licence ledger.
[`predict_heat_injury()`](https://itchyshin.github.io/freqTLS/reference/predict_heat_injury.md)
can evaluate a temperature trace, but any repair kernel supplied to
current freqTLS is illustrative and unfitted. The fitted Bayesian
projection remains available in bayesTLS.
