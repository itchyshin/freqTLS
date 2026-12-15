# Case 4: Drosophila suzukii mortality

This article follows the mortality arm of Case 4 in the [pinned bayesTLS
supplement
source](https://github.com/daniel1noble/bayesTLS/blob/76510412e06c594c96894a1baba1f0e1a34a5aea/ms/supplement.qmd),
using the same individual records, cell aggregation, beta-binomial
response, four-hour reference time, and temperature at 50% absolute
survival.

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

## Exact mortality aggregation

\
`mort`` ``<-`` ``stats``::`[`aggregate`](https://rdrr.io/r/stats/aggregate.html)`(`\
`  `[`cbind`](https://rdrr.io/r/base/cbind.html)`(``n_dead ``=`` `[`as.integer`](https://rdrr.io/r/base/integer.html)`(``dsuzukii``$``dead``)``,`\
`        n_total ``=`` `[`rep.int`](https://rdrr.io/r/base/rep.html)`(``1L``, `[`nrow`](https://rdrr.io/r/base/nrow.html)`(``dsuzukii``)``)``)`` ``~`` ``temp`` ``+`` ``time`` ``+`` ``sex``,`\
`  data ``=`` ``dsuzukii``,`\
`  FUN ``=`` ``sum`\
`)`\
`mort``$``n_surv`` ``<-`` ``mort``$``n_total`` ``-`` ``mort``$``n_dead`\
`mort_std`` ``<-`` `[`standardize_data`](https://itchyshin.github.io/freqTLS/reference/standardize_data.md)`(`\
`  ``mort``, temp ``=`` ``"temp"``, duration ``=`` ``"time"``,`\
`  n_total ``=`` ``"n_total"``, n_surv ``=`` ``"n_surv"``, duration_unit ``=`` ``"minutes"`\
`)`

## Separate-sex fits

Separate fits reproduce the study-facing comparison before the joint
model. They use the same formula components as the joint fit with one
sex at a time.

\
`sex_fits`` ``<-`` `[`lapply`](https://rdrr.io/r/base/lapply.html)`(`[`split`](https://rdrr.io/r/base/split.html)`(``mort``, ``mort``$``sex``)``, ``function``(``d``)`` ``{`\
`  ``d_std`` ``<-`` `[`standardize_data`](https://itchyshin.github.io/freqTLS/reference/standardize_data.md)`(`\
`    ``d``, temp ``=`` ``"temp"``, duration ``=`` ``"time"``,`\
`    n_total ``=`` ``"n_total"``, n_surv ``=`` ``"n_surv"``, duration_unit ``=`` ``"minutes"`\
`  ``)`\
`  `[`fit_4pl`](https://itchyshin.github.io/freqTLS/reference/fit_4pl.md)`(`\
`    ``d_std``, ctmax ``=`` ``~`` ``1``, z ``=`` ``~`` ``1``,`\
`    low ``=`` ``~`` ``temp_c``, up ``=`` ``~`` ``temp_c``, k ``=`` ``~`` ``temp_c``,`\
`    family ``=`` ``"beta_binomial"``, t_ref ``=`` ``240``,`\
`    method ``=`` ``"wald"``, quiet ``=`` ``TRUE`\
`  ``)`\
`}``)`\
[`lapply`](https://rdrr.io/r/base/lapply.html)`(``sex_fits``, ``diagnose_tdt_fit``)`\
`#> $F`\
`#> ``# A tibble: 1 × 9`\
`#>   converged pd_hessian max_abs_gradient gradient_pass optimizer logLik n_params`\
`#>   ``<lgl>``     ``<lgl>``                 ``<dbl>`` ``<lgl>``         ``<chr>``      ``<dbl>``    ``<int>`\
`#> ``1`` TRUE      TRUE            0.000``000``144 TRUE          nlminb     -``72.7``        9`\
`#> ``# ℹ 2 more variables: AIC <dbl>, all_pass <lgl>`\
`#> `\
`#> $M`\
`#> ``# A tibble: 1 × 9`\
`#>   converged pd_hessian max_abs_gradient gradient_pass optimizer logLik n_params`\
`#>   ``<lgl>``     ``<lgl>``                 ``<dbl>`` ``<lgl>``         ``<chr>``      ``<dbl>``    ``<int>`\
`#> ``1`` TRUE      TRUE              0.000``070``7 TRUE          nlminb     -``89.5``        9`\
`#> ``# ℹ 2 more variables: AIC <dbl>, all_pass <lgl>`\
`separate_table`` ``<-`` `[`do.call`](https://rdrr.io/r/base/do.call.html)`(``rbind``, `[`lapply`](https://rdrr.io/r/base/lapply.html)`(`[`names`](https://rdrr.io/r/base/names.html)`(``sex_fits``)``, ``function``(``sex_level``)`` ``{`\
`  ``ans`` ``<-`` `[`tls`](https://itchyshin.github.io/freqTLS/reference/tls.md)`(``sex_fits``[[``sex_level``]``]``, lethal ``=`` ``FALSE``, method ``=`` ``"wald"``)``$``summary`\
`  ``ans``$``sex`` ``<-`` ``sex_level`\
`  `[`names`](https://rdrr.io/r/base/names.html)`(``ans``)``[`[`names`](https://rdrr.io/r/base/names.html)`(``ans``)`` ``==`` ``"median"``]`` ``<-`` ``"estimate"`\
`  ``ans``[`[`c`](https://rdrr.io/r/base/c.html)`(``"sex"``, ``"quantity"``, ``"estimate"``, ``"lower"``, ``"upper"``)``]`\
`}``)``)`\
`separate_table`\
`#> ``# A tibble: 4 × 5`\
`#>   sex   quantity estimate lower upper`\
`#>   ``<chr>`` ``<chr>``       ``<dbl>`` ``<dbl>`` ``<dbl>`\
`#> ``1`` F     z            3.04  2.87  3.23`\
`#> ``2`` F     CTmax       35.2  35.1  35.3 `\
`#> ``3`` M     z            2.95  2.76  3.16`\
`#> ``4`` M     CTmax       35.2  35.1  35.3`

## Joint direct model

The direct joint model assigns separate `CTmax` and `z` coordinates to
each sex and places centred temperature on `low`, `up`, and `k`. The
shape coefficients are experimental in freqTLS. The very large standard
errors that can arise for the shape slopes are an identifiability result
and must remain visible.

\
`mort_fit`` ``<-`` `[`fit_4pl`](https://itchyshin.github.io/freqTLS/reference/fit_4pl.md)`(`\
`  ``mort_std``,`\
`  ctmax ``=`` ``~`` ``0`` ``+`` ``sex``,`\
`  z ``=`` ``~`` ``0`` ``+`` ``sex``,`\
`  low ``=`` ``~`` ``temp_c``,`\
`  up ``=`` ``~`` ``temp_c``,`\
`  k ``=`` ``~`` ``temp_c``,`\
`  family ``=`` ``"beta_binomial"``,`\
`  t_ref ``=`` ``240``,`\
`  method ``=`` ``"wald"``,`\
`  quiet ``=`` ``TRUE`\
`)`\
[`diagnose_tdt_fit`](https://itchyshin.github.io/freqTLS/reference/diagnose_tdt_fit.md)`(``mort_fit``)`\
`#> ``# A tibble: 1 × 9`\
`#>   converged pd_hessian max_abs_gradient gradient_pass optimizer logLik n_params`\
`#>   ``<lgl>``     ``<lgl>``                 ``<dbl>`` ``<lgl>``         ``<chr>``      ``<dbl>``    ``<int>`\
`#> ``1`` TRUE      TRUE              0.000``068``5 TRUE          nlminb     -``167.``       11`\
`#> ``# ℹ 2 more variables: AIC <dbl>, all_pass <lgl>`\
[`check_tls`](https://itchyshin.github.io/freqTLS/reference/check_tls.md)`(``mort_fit``)`

The optimizer and Hessian pass, but the lower-asymptote coefficients
remain weakly identified. Their actual estimates and standard errors are
shown rather than hidden behind the successful convergence summary.

\
`mort_shape`` ``<-`` `[`subset`](https://rdrr.io/r/base/subset.html)`(`\
`  ``mort_fit``$``fit``$``estimates``,`\
`  `[`grepl`](https://rdrr.io/r/base/grep.html)`(``"^(low|up|k):"``, ``parameter``)``,`\
`  select ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``parameter``, ``estimate``, ``std.error``)`\
`)`\
`mort_shape`\
`#>         parameter     estimate    std.error`\
`#> 1 low:(Intercept) -29.26065241 2.057145e+03`\
`#> 2      low:temp_c  13.92854528 1.086359e+03`\
`#> 3  up:(Intercept)   0.70428050 1.832665e-01`\
`#> 4       up:temp_c  -0.18786584 1.203898e-01`\
`#> 5   k:(Intercept)   2.98857053 1.578812e-01`\
`#> 6        k:temp_c   0.06581904 9.973299e-02`

\
`mort_relative`` ``<-`` `[`tls`](https://itchyshin.github.io/freqTLS/reference/tls.md)`(``mort_fit``, by ``=`` ``"sex"``, lethal ``=`` ``FALSE``, method ``=`` ``"wald"``)``$``summary`\
[`names`](https://rdrr.io/r/base/names.html)`(``mort_relative``)``[`[`names`](https://rdrr.io/r/base/names.html)`(``mort_relative``)`` ``==`` ``"median"``]`` ``<-`` ``"estimate"`\
`mort_relative`\
`#> ``# A tibble: 4 × 5`\
`#>   sex   quantity estimate lower upper`\
`#>   ``<fct>`` ``<chr>``       ``<dbl>`` ``<dbl>`` ``<dbl>`\
`#> ``1`` F     z            3.05  2.88  3.22`\
`#> ``2`` F     CTmax       35.2  35.1  35.3 `\
`#> ``3`` M     z            3.19  2.99  3.42`\
`#> ``4`` M     CTmax       35.2  35.1  35.3`

The study fixes survival at an absolute 50% and asks what temperature
reaches that threshold after 240 minutes. LT50 is the duration to reach
the survival threshold at a fixed temperature. The fitted `CTmax` is
defined at the relative midpoint, and shape changes with assay
temperature, so we find the temperature where fitted survival reaches
0.5 at 240 minutes for each sex.

\
`mort_absolute`` ``<-`` `[`data.frame`](https://rdrr.io/r/base/data.frame.html)`(`\
`  sex ``=`` ``mort_fit``$``fit``$``group_levels``,`\
`  temp_C_50pct_240min ``=`` `[`vapply`](https://rdrr.io/r/base/lapply.html)`(``mort_fit``$``fit``$``group_levels``, ``function``(``sex_level``)`` ``{`\
`    ``objective`` ``<-`` ``function``(``temp``)`` ``{`\
`      `[`predict`](https://rdrr.io/r/stats/predict.html)`(`\
`        ``mort_fit``,`\
`        `[`data.frame`](https://rdrr.io/r/base/data.frame.html)`(``temp ``=`` ``temp``, duration ``=`` ``240``, group ``=`` ``sex_level``)``,`\
`        type ``=`` ``"survival"`\
`      ``)`` ``-`` ``0.5`\
`    ``}`\
`    `[`uniroot`](https://rdrr.io/r/stats/uniroot.html)`(``objective``, `[`range`](https://rdrr.io/r/base/range.html)`(``mort``$``temp``)``, tol ``=`` ``1e-10``)``$``root`\
`  ``}``, `[`numeric`](https://rdrr.io/r/base/numeric.html)`(``1``)``)``,`\
`  interval_method ``=`` ``"not computed in this vignette"`\
`)`\
`mort_absolute`\
`#>   sex temp_C_50pct_240min               interval_method`\
`#> F   F            35.15584 not computed in this vignette`\
`#> M   M            35.17396 not computed in this vignette`\
`mort_by_sex`` ``<-`` `[`setNames`](https://rdrr.io/r/stats/setNames.html)`(``mort_absolute``$``temp_C_50pct_240min``,`\
`                       `[`tolower`](https://rdrr.io/r/base/chartr.html)`(`[`substr`](https://rdrr.io/r/base/substr.html)`(``mort_absolute``$``sex``, ``1``, ``1``)``)``)`

The fitted temperatures at 50% survival after four hours are 35.156 °C
for females and 35.174 °C for males. The table gives maximum-likelihood
point estimates. The [bayesTLS
comparison](https://itchyshin.github.io/freqTLS/articles/comparing-to-bayesTLS.html#drosophila-mortality-match-the-reported-estimand)
shows how to obtain a bootstrap confidence interval for the same
quantity.

\
[`plot_survival_curves`](https://itchyshin.github.io/freqTLS/reference/plot_survival_curves.md)`(``mort_fit``)`` ``+`` ``ggplot2``::`[`labs`](https://ggplot2.tidyverse.org/reference/labs.html)`(``caption ``=`` ``NULL``)`

![Observed survival proportions and fitted Drosophila suzukii mortality
curves, separated by sex and assay
temperature.](case-study-suzukii_files/figure-html/fitted-curves-1.png)

Observed and fitted survival by exposure duration, sex and assay
temperature.

The pinned bayesTLS comparison uses its recorded specification; current
bayesTLS also supports direct `CTmax`/`z` parameterisation. freqTLS
keeps direct `CTmax`/ `z` parameters so likelihood profiles can target
them directly. It does not report `Tcrit` as a Case 4 result.
