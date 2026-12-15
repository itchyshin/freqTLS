# Case 3: Snow-gum PSII under Dark and Light recovery

This example revisits the Snow-gum PSII data used in the [pinned
bayesTLS supplement
source](https://github.com/daniel1noble/bayesTLS/blob/76510412e06c594c96894a1baba1f0e1a34a5aea/ms/supplement.qmd)
with freqTLS. The experimental Beta family models the proportion of
photosystem-II function retained after heat exposure.

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`freqTLS`](https://github.com/itchyshin/freqTLS)`)`\
`#> freqTLS 1.4.0`\
`#> Please cite: Noble DWA, Arnold PA, Nakagawa S & Pottier P (2026) A flexible`\
`#>   modelling framework for estimating thermal tolerance and sensitivity.`\
`#>   bioRxiv. doi:10.64898/2026.07.16.738378`\
`#> Run  citation("freqTLS")  for all entries.`\
`#> `\
`#> Tutorial & online vignette: https://itchyshin.github.io/freqTLS/`\
[`data`](https://rdrr.io/r/utils/data.html)`(``snowgum_psii``)`

## Data and boundary handling

Fv/Fm estimates the maximum efficiency of photosystem II. Here
`fvfm_prop` is the ratio of the post-exposure measurement to its
pre-exposure value. The 394-row object is byte-identical to the pinned
bayesTLS object. This example treats retained proportions below 0.1 as
left-censored, using 0.1 as an illustrative cutoff on the ratio scale. A
detection limit given for raw final Fv/Fm would need conversion for each
row using its initial Fv/Fm. The Beta likelihood uses the probability
below the chosen limit for censored rows. The comparison vignette
reproduces the older July analysis with its boundary adjustment.

\
`leaf_std`` ``<-`` `[`standardize_data`](https://itchyshin.github.io/freqTLS/reference/standardize_data.md)`(`\
`  ``snowgum_psii``,`\
`  temp ``=`` ``"Temp"``, duration ``=`` ``"Time"``, proportion ``=`` ``"fvfm_prop"``,`\
`  duration_unit ``=`` ``"minutes"``, detection_limit ``=`` ``0.1`\
`)`\
`#> Warning: standardize_data() clamped 1 of 394 finite proportion values into`\
`#> [0.001, 0.999] for the Beta likelihood. Check whether boundary values and this`\
`#> epsilon are scientifically appropriate.`\
[`table`](https://rdrr.io/r/base/table.html)`(``leaf_std``$``recovery``, ``leaf_std``$``left_censored``)`\
`#>        `\
`#>         FALSE TRUE`\
`#>   Dark    163   33`\
`#>   Light   142   56`

## Model

Recovery condition has direct effects on `CTmax` and `z`; plant supplies
one independent random intercept on `CTmax`; `low`, `up`, and `k` are
shared. The reference time is 60 minutes and the threshold is the
relative midpoint.

This fit uses shared shape parameters across recovery conditions. The
pinned bayesTLS supplement also illustrates models with
recovery-by-temperature shape terms.

\
`leaf_fit`` ``<-`` `[`fit_4pl`](https://itchyshin.github.io/freqTLS/reference/fit_4pl.md)`(`\
`  ``leaf_std``,`\
`  ctmax ``=`` ``~`` ``0`` ``+`` ``recovery`` ``+`` ``(``1`` ``|`` ``plant``)``,`\
`  z ``=`` ``~`` ``0`` ``+`` ``recovery``,`\
`  low ``=`` ``~`` ``1``,`\
`  up ``=`` ``~`` ``1``,`\
`  k ``=`` ``~`` ``1``,`\
`  family ``=`` ``"beta"``,`\
`  t_ref ``=`` ``60``,`\
`  method ``=`` ``"wald"``,`\
`  quiet ``=`` ``TRUE`\
`)`\
[`diagnose_tdt_fit`](https://itchyshin.github.io/freqTLS/reference/diagnose_tdt_fit.md)`(``leaf_fit``)`\
`#> ``# A tibble: 1 × 9`\
`#>   converged pd_hessian max_abs_gradient gradient_pass optimizer logLik n_params`\
`#>   ``<lgl>``     ``<lgl>``                 ``<dbl>`` ``<lgl>``         ``<chr>``      ``<dbl>``    ``<int>`\
`#> ``1`` TRUE      TRUE               0.000``531`` TRUE          nlminb      314.        9`\
`#> ``# ℹ 2 more variables: AIC <dbl>, all_pass <lgl>`

\
`leaf_tls`` ``<-`` `[`tls`](https://itchyshin.github.io/freqTLS/reference/tls.md)`(``leaf_fit``, by ``=`` ``"recovery"``, lethal ``=`` ``FALSE``, method ``=`` ``"wald"``)`\
`leaf_table`` ``<-`` ``leaf_tls``$``summary`\
[`names`](https://rdrr.io/r/base/names.html)`(``leaf_table``)``[`[`names`](https://rdrr.io/r/base/names.html)`(``leaf_table``)`` ``==`` ``"median"``]`` ``<-`` ``"estimate"`\
`leaf_table`\
`#> ``# A tibble: 4 × 5`\
`#>   recovery quantity estimate lower upper`\
`#>   ``<fct>``    ``<chr>``       ``<dbl>`` ``<dbl>`` ``<dbl>`\
`#> ``1`` Dark     z            4.12  3.69  4.60`\
`#> ``2`` Dark     CTmax       45.8  45.4  46.2 `\
`#> ``3`` Light    z            3.38  2.96  3.86`\
`#> ``4`` Light    CTmax       44.6  44.2  45.0`

The CTmax rows above locate the one-hour midpoint of retained PSII
function for each recovery condition. This teaching model includes a
plant intercept. The later supplement also considers run and array
effects for the split-plot design.

\
[`plot_confidence_eye`](https://itchyshin.github.io/freqTLS/reference/plot_confidence_eye.md)`(``leaf_fit``, parm ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``"CTmax"``, ``"z"``)``, method ``=`` ``"wald"``)`

![Independently scaled Wald Confidence Eyes for Snow-gum CTmax and z
after Dark and Light recovery, shown as outlined lenses with hollow
estimates.](case-study-snowgum_files/figure-html/eye-1.png)

Use `confint(leaf_fit, method = "profile")` to request profile limits
for supported fixed-effect targets.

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
