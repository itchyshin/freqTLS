# Experimental extension: deterministic heat-injury prediction

For diploid zebrafish larvae under normoxia, how would a fitted
static-assay survival curve translate into predicted survival during a
hypothetical three-hour staged heat exposure? This page uses the
package’s CC BY 4.0 oxygen-gradient zebrafish assay data and a clearly
hypothetical exposure scenario. It is a freqTLS-only experimental
extension: it does not estimate injury kinetics or a repair process.

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`freqTLS`](https://github.com/itchyshin/freqTLS)`)`\
`#> freqTLS 1.4.0`\
`#> Please cite: Noble DWA, Arnold PA, Nakagawa S & Pottier P (2026) A flexible`\
`#>   modelling framework for estimating thermal tolerance and sensitivity.`\
`#>   bioRxiv. doi:10.64898/2026.07.16.738378`\
`#> Run  citation("freqTLS")  for all entries.`\
`#> `\
`#> Tutorial & online vignette: https://itchyshin.github.io/freqTLS/`\
[`data`](https://rdrr.io/r/utils/data.html)`(``"zebrafish_o2"``)`\
`zebrafish_normoxia`` ``<-`` `[`subset`](https://rdrr.io/r/base/subset.html)`(`\
`  ``zebrafish_o2``,`\
`  ``ploidy`` ``==`` ``"diploid"`` ``&`` ``oxygen`` ``==`` ``"normoxia"`\
`)`\
`# The assay duration, reference time, and scenario trace below are all minutes.`\
`` # `tref = 60` therefore defines CTmax at one hour. ``\
`fit`` ``<-`` `[`fit_tls`](https://itchyshin.github.io/freqTLS/reference/fit_tls.md)`(`\
`  ``zebrafish_normoxia``,`\
`  y ``=`` ``n_surv``, n ``=`` ``n_total``, time ``=`` ``duration_min``, temp ``=`` ``temp``,`\
`  family ``=`` ``"beta_binomial"``, tref ``=`` ``60``, quiet ``=`` ``TRUE`\
`)`\
[`diagnose_tdt_fit`](https://itchyshin.github.io/freqTLS/reference/diagnose_tdt_fit.md)`(``fit``)`\
`#> ``# A tibble: 1 × 9`\
`#>   converged pd_hessian max_abs_gradient gradient_pass optimizer logLik n_params`\
`#>   ``<lgl>``     ``<lgl>``                 ``<dbl>`` ``<lgl>``         ``<chr>``      ``<dbl>``    ``<int>`\
`#> ``1`` TRUE      TRUE              0.000``062``7 TRUE          nlminb     -``197.``        6`\
`#> ``# ℹ 2 more variables: AIC <dbl>, all_pass <lgl>`

\
`trace`` ``<-`` `[`data.frame`](https://rdrr.io/r/base/data.frame.html)`(`\
`  time ``=`` `[`seq`](https://rdrr.io/r/base/seq.html)`(``0``, ``180``, by ``=`` ``5``)`\
`)`\
`trace``$``temp`` ``<-`` `[`ifelse`](https://rdrr.io/r/base/ifelse.html)`(``trace``$``time`` ``<=`` ``60``, ``38``,`\
`                     `[`ifelse`](https://rdrr.io/r/base/ifelse.html)`(``trace``$``time`` ``<=`` ``120``, ``39``, ``40``)``)`

The staged 38–40 °C trace represents a hypothetical heatwave. The static
assays used those temperatures and lasted 20.9 to 240 minutes. Each
assay held the temperature constant. The trace time, fitted duration,
and reference time are all minutes because heat-injury damage is
accumulated per minute.

\
`injury`` ``<-`` `[`predict_heat_injury`](https://itchyshin.github.io/freqTLS/reference/predict_heat_injury.md)`(``fit``, ``trace``)`\
`` #> Assuming trace time is in minutes. Set `trace_unit` explicitly if your trace ``\
`#> uses another unit.`\
[`head`](https://rdrr.io/r/utils/head.html)`(``injury``)`\
`#>   time_min time temp       dose    injury  survival`\
`#> 1        0    0   38 0.00000000  0.000000 0.9990000`\
`#> 2        5    5   38 0.06250152  6.250152 0.9990000`\
`#> 3       10   10   38 0.12500304 12.500304 0.9990000`\
`#> 4       15   15   38 0.18750457 18.750457 0.9990000`\
`#> 5       20   20   38 0.25000609 25.000609 0.9989999`\
`#> 6       25   25   38 0.31250761 31.250761 0.9989988`

At 25 minutes and 38 °C, the model has accumulated about 0.31 dose
units. One dose unit corresponds to the fitted relative midpoint between
`low` and `up`. The reported `injury` is 100 times the accumulated dose,
an index that can exceed 100. The `survival` column gives the fitted
probability of surviving to that time, about 99.9% in this row.

\
[`plot_heat_injury`](https://itchyshin.github.io/freqTLS/reference/plot_heat_injury.md)`(``fit``, ``trace``, nboot ``=`` ``50``, seed ``=`` ``42``, xlab ``=`` ``"Time (minutes)"``)`` ``+`\
`  ``ggplot2``::`[`labs`](https://ggplot2.tidyverse.org/reference/labs.html)`(``caption ``=`` ``NULL``)`\
`` #> Assuming trace time is in minutes. Set `trace_unit` explicitly if your trace ``\
`#> uses another unit.`

![Predicted survival starts near 100 percent, falls steeply during the
39 degrees Celsius stage and levels off near 37 percent. A shaded 95
percent pointwise parametric-bootstrap confidence band surrounds the
trajectory.](heat-injury_files/figure-html/plot-1.png)

The line shows predicted survival for the staged heat exposure. The
shading gives a 95% pointwise parametric-bootstrap confidence band. This
example requests 50 refits.

The band shows how uncertainty in the fitted curve affects predicted
survival at each time with the temperature trace held fixed. Use more
than the 50 demonstration refits if you plan to report the band.

To inspect a separate absolute-threshold scenario, use
`target_surv = 0.5` only when 0.5 is strictly between the fitted
asymptotes. That sensitivity analysis is not CTmax.

The trajectory is a deterministic transformation of the fitted 4PL and
the user-supplied trace.
[`heat_injury_envelope()`](https://itchyshin.github.io/freqTLS/reference/heat_injury_envelope.md)
adds parametric-bootstrap confidence bands from refitted curves.
Variable-temperature dose additivity is an extrapolation from the static
assays, and a repair rate supplied by the user remains an illustrative
scenario: freqTLS has not fitted injury or repair parameters from
damage/recovery data. BayesTLS propagates uncertainty from its fitted
curve through the same type of user-supplied repair scenario and reports
posterior intervals.
