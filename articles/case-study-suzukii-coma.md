# Case 4.2: Drosophila suzukii awake/coma response

This example models the number of flies with no recorded coma within
their exposure window. For the censored time-to-coma and hurdle
productivity analyses, use Case 4.2 in the [pinned bayesTLS supplement
source](https://github.com/daniel1noble/bayesTLS/blob/76510412e06c594c96894a1baba1f0e1a34a5aea/ms/supplement.qmd).

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`freqTLS`](https://github.com/itchyshin/freqTLS)`)`\
`#> freqTLS 1.4.0`\
`#> Please cite: Noble DWA, Arnold PA, Nakagawa S & Pottier P (2026) A flexible`\
`#>   modelling framework for estimating thermal tolerance and sensitivity.`\
`#>   bioRxiv. doi:10.64898/2026.07.16.738378`\
`#> Run  citation("freqTLS")  for all entries.`\
`#> `\
`#> Tutorial & online vignette: https://itchyshin.github.io/freqTLS/`\
[`data`](https://rdrr.io/r/utils/data.html)`(``dsuzukii``)`

## Exact awake-count aggregation

Within each combination of temperature, exposure level, and sex,
`n_awake` counts an individual as a success if no coma was recorded
within the exposure window (`t_coma` is missing). We use the first
recorded `time` as the cell duration. Duration-zero controls are
excluded because the 4PL uses `log10(duration)` and cannot represent
zero duration; they are not evidence against `up`. Short positive
exposures or mild treatments are the appropriate data for informing that
upper asymptote.

\
`cell`` ``<-`` `[`interaction`](https://rdrr.io/r/base/interaction.html)`(``dsuzukii``$``temp``, ``dsuzukii``$``lvl``, ``dsuzukii``$``sex``, drop ``=`` ``TRUE``)`\
`coma`` ``<-`` `[`do.call`](https://rdrr.io/r/base/do.call.html)`(``rbind``, `[`lapply`](https://rdrr.io/r/base/lapply.html)`(`[`split`](https://rdrr.io/r/base/split.html)`(``dsuzukii``, ``cell``)``, ``function``(``d``)`` ``{`\
`  `[`data.frame`](https://rdrr.io/r/base/data.frame.html)`(`\
`    temp ``=`` ``d``$``temp``[``1``]``, lvl ``=`` ``d``$``lvl``[``1``]``, sex ``=`` ``d``$``sex``[``1``]``,`\
`    duration ``=`` ``d``$``time``[``1``]``, n_total ``=`` `[`nrow`](https://rdrr.io/r/base/nrow.html)`(``d``)``,`\
`    n_awake ``=`` `[`sum`](https://rdrr.io/r/base/sum.html)`(`[`is.na`](https://rdrr.io/r/base/NA.html)`(``d``$``t_coma``)``)`\
`  ``)`\
`}``)``)`\
`coma`` ``<-`` `[`droplevels`](https://rdrr.io/r/base/droplevels.html)`(`[`subset`](https://rdrr.io/r/base/subset.html)`(``coma``, ``duration`` ``>`` ``0``)``)`\
`coma_std`` ``<-`` `[`standardize_data`](https://itchyshin.github.io/freqTLS/reference/standardize_data.md)`(`\
`  ``coma``, temp ``=`` ``"temp"``, duration ``=`` ``"duration"``,`\
`  n_total ``=`` ``"n_total"``, n_surv ``=`` ``"n_awake"``, duration_unit ``=`` ``"minutes"`\
`)`

## Locked model

The awake/coma response is beta-binomial. The direct headline formulas
retain an intercept (`~ sex`), while `low`, `up`, and `k` each vary with
centred assay temperature. The reference is 60 minutes and the estimand
is the relative midpoint.

\
`coma_fit`` ``<-`` `[`fit_4pl`](https://itchyshin.github.io/freqTLS/reference/fit_4pl.md)`(`\
`  ``coma_std``,`\
`  ctmax ``=`` ``~`` ``sex``,`\
`  z ``=`` ``~`` ``sex``,`\
`  low ``=`` ``~`` ``temp_c``,`\
`  up ``=`` ``~`` ``temp_c``,`\
`  k ``=`` ``~`` ``temp_c``,`\
`  family ``=`` ``"beta_binomial"``,`\
`  t_ref ``=`` ``60``,`\
`  method ``=`` ``"wald"``,`\
`  quiet ``=`` ``TRUE`\
`)`\
[`diagnose_tdt_fit`](https://itchyshin.github.io/freqTLS/reference/diagnose_tdt_fit.md)`(``coma_fit``)`\
`#> ``# A tibble: 1 × 9`\
`#>   converged pd_hessian max_abs_gradient gradient_pass optimizer logLik n_params`\
`#>   ``<lgl>``     ``<lgl>``                 ``<dbl>`` ``<lgl>``         ``<chr>``      ``<dbl>``    ``<int>`\
`#> ``1`` TRUE      TRUE              0.000``012``4 TRUE          nlminb     -``130.``       11`\
`#> ``# ℹ 2 more variables: AIC <dbl>, all_pass <lgl>`\
[`check_tls`](https://itchyshin.github.io/freqTLS/reference/check_tls.md)`(``coma_fit``)`

The lower-asymptote coefficients are weakly identified even though the
optimizer, Hessian, and raw-gradient checks pass. The actual estimates
and standard errors make that limitation visible.

\
`coma_shape`` ``<-`` `[`subset`](https://rdrr.io/r/base/subset.html)`(`\
`  ``coma_fit``$``fit``$``estimates``,`\
`  `[`grepl`](https://rdrr.io/r/base/grep.html)`(``"^(low|up|k):"``, ``parameter``)``,`\
`  select ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``parameter``, ``estimate``, ``std.error``)`\
`)`\
`coma_shape`\
`#>         parameter    estimate    std.error`\
`#> 1 low:(Intercept) -44.2484189 1.762860e+04`\
`#> 2      low:temp_c -20.2569179 8.369133e+03`\
`#> 3  up:(Intercept)   2.6835505 8.010875e-01`\
`#> 4       up:temp_c   0.4135033 4.957870e-01`\
`#> 5   k:(Intercept)   2.7540874 1.471270e-01`\
`#> 6        k:temp_c  -0.2713143 9.005695e-02`

\
`coma_table`` ``<-`` `[`tls`](https://itchyshin.github.io/freqTLS/reference/tls.md)`(``coma_fit``, by ``=`` ``"sex"``, lethal ``=`` ``FALSE``, method ``=`` ``"wald"``)``$``summary`\
[`names`](https://rdrr.io/r/base/names.html)`(``coma_table``)``[`[`names`](https://rdrr.io/r/base/names.html)`(``coma_table``)`` ``==`` ``"median"``]`` ``<-`` ``"estimate"`\
`coma_table`\
`#> ``# A tibble: 4 × 5`\
`#>   sex   quantity estimate lower upper`\
`#>   ``<fct>`` ``<chr>``       ``<dbl>`` ``<dbl>`` ``<dbl>`\
`#> ``1`` F     z            2.43  2.29  2.59`\
`#> ``2`` F     CTmax       36.5  36.4  36.6 `\
`#> ``3`` M     z            2.39  2.26  2.53`\
`#> ``4`` M     CTmax       36.3  36.2  36.4`\
`coma_female`` ``<-`` `[`subset`](https://rdrr.io/r/base/subset.html)`(``coma_table``, ``quantity`` ``==`` ``"CTmax"`` ``&`\
`                      `[`tolower`](https://rdrr.io/r/base/chartr.html)`(`[`substr`](https://rdrr.io/r/base/substr.html)`(``sex``, ``1``, ``1``)``)`` ``==`` ``"f"``)``$``estimate`

For females, the fitted one-hour relative `CTmax` is 36.5 °C. At that
temperature, the fitted proportion with no recorded coma after one hour
is halfway between the model’s lower and upper limits. The shape table’s
large standard errors flag limited information about how the curve shape
changes with temperature. We report `CTmax` and `z` for this endpoint.

\
[`plot_survival_curves`](https://itchyshin.github.io/freqTLS/reference/plot_survival_curves.md)`(``coma_fit``)`` ``+`\
`  ``ggplot2``::`[`labs`](https://ggplot2.tidyverse.org/reference/labs.html)`(`\
`    title ``=`` ``"Fitted probability of no recorded coma"``,`\
`    y ``=`` ``"Probability of no recorded coma"``,`\
`    caption ``=`` ``NULL`\
`  ``)`

![Observed awake proportions and fitted Drosophila suzukii awake-coma
curves, separated by sex and assay
temperature.](case-study-suzukii-coma_files/figure-html/fitted-curves-1.png)

Observed and fitted proportions with no recorded coma by exposure
duration, sex and assay temperature.

## Unsupported arms

The individual `t_coma` values form a censored time-to-event outcome,
and `prod` requires a hurdle model for zero reproduction plus positive
clutch size. freqTLS does not fit either outcome. Use the corresponding
bayesTLS Case 4.2 sections for those analyses rather than treating the
count model above as a replacement.
