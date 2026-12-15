# Profile-likelihood intervals

`freqTLS` reports **profile-likelihood confidence intervals** as its
default. This vignette explains what the profile is, why its intervals
can be asymmetric, how it differs from the Wald interval, and —
importantly — how `freqTLS` behaves honestly when a profile does not
close. These are likelihood intervals, not posteriors; the language
throughout is “confidence”, never “posterior” or “credible”. See
[`vignette("model-math")`](https://itchyshin.github.io/freqTLS/articles/model-math.md)
for the 4PL parameterisation that the profile follows. Before
interpreting an interval, run `check_tls(fit)`; its help page maps each
data-adequacy warning to a concrete design or analysis response.

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`freqTLS`](https://github.com/itchyshin/freqTLS)`)`\
`#> freqTLS 1.4.0`\
`#> Please cite: Noble DWA, Arnold PA, Nakagawa S & Pottier P (2026) A flexible`\
`#>   modelling framework for estimating thermal tolerance and sensitivity.`\
`#>   bioRxiv. doi:10.64898/2026.07.16.738378`\
`#> Run  citation("freqTLS")  for all entries.`\
`#> `\
`#> Tutorial & online vignette: https://itchyshin.github.io/freqTLS/`

## What the profile does

For a scalar target \psi (say `CTmax`):

1.  Fit the maximum-likelihood estimate, obtaining (\hat\theta,
    \hat\ell).
2.  Fix the internal coordinate that maps to \psi at a candidate value
    and re-optimise all the other coordinates, giving the profile
    log-likelihood \ell_p(\psi).
3.  Form the deviance D(\psi) = 2\\(\hat\ell - \ell_p(\psi)).
4.  The confidence interval is the set \\\psi : D(\psi) \le
    t^2\_{1-\alpha/2,\\\nu}\\, found by root-finding on each side of the
    MLE.

At the MLE the deviance is (numerically) zero. The cutoff is the
**squared Student-t quantile** t^2\_{1-\alpha/2,\\\nu} on \nu = n - p
residual degrees of freedom (data rows minus free fixed-effect
coordinates), not the \chi^2_1 quantile: this is the Bates–Watts
profile-t calibration, which is less optimistic at small n and converges
to \chi^2_1 as \nu \to \infty (see
[`vignette("frequentist-and-bayesian")`](https://itchyshin.github.io/freqTLS/articles/frequentist-and-bayesian.md)).
[`profile()`](https://rdrr.io/r/stats/profile.html) returns the deviance
curve plus the interval. In
[`confint()`](https://rdrr.io/r/stats/confint.html), read `method` for
the interval calculation and `conf.status` for the result of its
diagnostics.

| What you see | How to read it |
|:---|:---|
| `method = "profile"` and `conf.status = "ok"` | Both sides of the profile reached the cutoff. Read the two limits as the profile confidence interval. |
| `method = "bootstrap"` or `method = "wald"` | Report the method shown. If you requested a profile, use `fallback = FALSE` to inspect it separately. |
| `wald_fallback`, `fixed`, or `bootstrap_unstable` | The interval used Wald, the coordinate was held fixed, or too few bootstrap refits were usable, respectively. |
| `open_lower`, `open_upper`, or `open_both` | Each open side has an `NA` limit. Check the design and inspect the profile curve before interpreting the estimate. |
| `invalid_center`, `optimizer_mismatch`, `optimization_failed`, or `non_monotone` | Inspect the fit with [`check_tls()`](https://itchyshin.github.io/freqTLS/reference/check_tls.md) and review the deviance curve before using any limits. An `invalid_center` supplies no interval. |

\
[`set.seed`](https://rdrr.io/r/base/Random.html)`(``1``)`\
`dat`` ``<-`` `[`simulate_tls`](https://itchyshin.github.io/freqTLS/reference/simulate_tls.md)`(`\
`  family ``=`` ``"beta_binomial"``, CTmax ``=`` ``36``, z ``=`` ``4``, phi ``=`` ``50``,`\
`  times ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``30``, ``60``, ``120``, ``240``, ``480``)``, tref ``=`` ``60``, seed ``=`` ``1`\
`)`\
`fit`` ``<-`` `[`fit_tls`](https://itchyshin.github.io/freqTLS/reference/fit_tls.md)`(``dat``, y ``=`` ``survived``, n ``=`` ``total``, time ``=`` ``duration``, temp ``=`` ``temp``,`\
`               family ``=`` ``"beta_binomial"``, tref ``=`` ``60``)`\
\
`pc`` ``<-`` `[`profile`](https://rdrr.io/r/stats/profile.html)`(``fit``, ``"CTmax"``)`\
[`c`](https://rdrr.io/r/base/c.html)`(``estimate ``=`` ``pc``$``estimate``, conf.low ``=`` ``pc``$``conf.low``, conf.high ``=`` ``pc``$``conf.high``,`\
`  cutoff ``=`` ``pc``$``cutoff``, min_deviance ``=`` `[`min`](https://rdrr.io/r/base/Extremes.html)`(``pc``$``deviance``)``)`\
`#>     estimate     conf.low    conf.high       cutoff min_deviance `\
`#>    36.004832    35.747797    36.268991     3.937117     0.000000`\
`pc``$``conf.status`\
`#> [1] "ok"`

The deviance minimum sits essentially at zero, at the estimate. Plotting
the profile shows the deviance curve, the profile-t cutoff line, and the
interval where the curve dips below it:

\
[`plot`](https://rdrr.io/r/graphics/plot.default.html)`(``pc``)`` ``+`\
`  ``ggplot2``::`[`labs`](https://ggplot2.tidyverse.org/reference/labs.html)`(``x ``=`` ``"CTmax (°C)"``, y ``=`` ``"Profile deviance"``, caption ``=`` ``NULL``)`` ``+`\
`  ``ggplot2``::`[`theme`](https://ggplot2.tidyverse.org/reference/theme.html)`(``plot.margin ``=`` ``ggplot2``::`[`margin`](https://ggplot2.tidyverse.org/reference/element.html)`(``8``, ``24``, ``8``, ``8``)``)`

![The U-shaped deviance curve has its minimum at the CTmax estimate.
Dashed lines mark the interval's two limits, where the curve crosses the
dotted horizontal
cutoff.](profile-likelihood_files/figure-html/profile-plot-1.png)

The dashed vertical lines mark the 95% profile-likelihood confidence
limits for CTmax in degrees Celsius, where deviance crosses the
profile-t cutoff.

## Asymmetry and equivariance

A profile interval need not be symmetric about the estimate, and
`freqTLS` preserves the asymmetry rather than forcing a symmetric \pm
band. For a parameter on a log scale, such as `z`, the profile is taken
on the internal `log_z` coordinate and the endpoints are exponentiated.
This makes the interval **equivariant**: the `z` interval is exactly
\exp() of the internal `log_z` interval.

\
`ci_z``     ``<-`` `[`confint`](https://rdrr.io/r/stats/confint.html)`(``fit``, ``"z"``,     method ``=`` ``"profile"``)`\
`ci_log_z`` ``<-`` `[`confint`](https://rdrr.io/r/stats/confint.html)`(``fit``, ``"log_z"``, method ``=`` ``"profile"``)`\
\
`# z endpoints equal exp() of the log_z endpoints`\
[`rbind`](https://rdrr.io/r/base/cbind.html)`(`\
`  z          ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``ci_z``$``conf.low``, ``ci_z``$``conf.high``)``,`\
`  exp_log_z  ``=`` `[`exp`](https://rdrr.io/r/base/Log.html)`(`[`c`](https://rdrr.io/r/base/c.html)`(``ci_log_z``$``conf.low``, ``ci_log_z``$``conf.high``)``)`\
`)`\
`#>               [,1]     [,2]`\
`#> z         3.428293 4.381551`\
`#> exp_log_z 3.428293 4.381551`\
\
`# the interval is asymmetric about the estimate (in general)`\
[`with`](https://rdrr.io/r/base/with.html)`(``ci_z``, `[`c`](https://rdrr.io/r/base/c.html)`(``lower_gap ``=`` ``estimate`` ``-`` ``conf.low``, upper_gap ``=`` ``conf.high`` ``-`` ``estimate``)``)`\
`#> lower_gap upper_gap `\
`#> 0.4730210 0.4802363`

## Profile versus Wald

The Wald interval uses a Student’s t critical value on the link scale
and then back-transforms the limits. The reference degrees of freedom
are the number of observations minus the number of estimated parameters,
with a minimum of one. The Wald interval uses local curvature and is
symmetric on the link scale. The profile interval inverts the
likelihood-ratio test. The two can differ when the likelihood is skewed
or the estimate approaches a boundary.

\
[`rbind`](https://rdrr.io/r/base/cbind.html)`(`\
`  profile ``=`` `[`unlist`](https://rdrr.io/r/base/unlist.html)`(`[`confint`](https://rdrr.io/r/stats/confint.html)`(``fit``, ``"CTmax"``, method ``=`` ``"profile"``)``[`[`c`](https://rdrr.io/r/base/c.html)`(``"conf.low"``, ``"conf.high"``)``]``)``,`\
`  wald    ``=`` `[`unlist`](https://rdrr.io/r/base/unlist.html)`(`[`confint`](https://rdrr.io/r/stats/confint.html)`(``fit``, ``"CTmax"``, method ``=`` ``"wald"``)``[`[`c`](https://rdrr.io/r/base/c.html)`(``"conf.low"``, ``"conf.high"``)``]``)`\
`)`\
`#>         conf.low conf.high`\
`#> profile  35.7478  36.26899`\
`#> wald     35.7483  36.26136`

[`tidy_parameters()`](https://itchyshin.github.io/freqTLS/reference/tidy_parameters.md)
switches between the two for the whole parameter table:

\
[`tidy_parameters`](https://itchyshin.github.io/freqTLS/reference/tidy_parameters.md)`(``fit``, method ``=`` ``"profile"``)``[``, `[`c`](https://rdrr.io/r/base/c.html)`(``"parameter"``, ``"estimate"``, ``"conf.low"``, ``"conf.high"``, ``"interval_type"``)``]`\
`#> ``"up"`` uses a delta-method Wald interval.`\
`#> ``ℹ`` The profile path is not yet wired for the disjoint-bounds ``"up"`` coordinate`\
`` #>   `beta_up`; use the reported Wald interval or request a bootstrap interval. ``\
`#> ``# A tibble: 6 × 5`\
`#>   parameter estimate conf.low conf.high interval_type`\
`#>   ``<chr>``        ``<dbl>``    ``<dbl>``     ``<dbl>`` ``<chr>``        `\
`#> ``1`` low         0.032``8``   0.017``4``    0.052``8`` profile      `\
`#> ``2`` up          0.976    0.957     0.995  wald         `\
`#> ``3`` k           5.41     4.21      7.05   profile      `\
`#> ``4`` CTmax      36.0     35.7      36.3    profile      `\
`#> ``5`` z           3.90     3.43      4.38   profile      `\
`#> ``6`` phi        26.7     13.0      71.0    profile`

### The upper asymptote `up`

Under the disjoint-bounds parameterisation `up` has its own coordinate
`beta_up`, but `freqTLS` does not yet profile it (the profile path is
wired for `low` but not `up`). `freqTLS` reports `up` with the
delta-method Wald interval and labels it honestly —
`confint(fit, "up", method = "profile")` returns `method = "wald"` and
`conf.status = "wald_fallback"`, and emits an informational message
about the fallback. If you need a prior-free, asymmetry-respecting
interval for `up`, request the bootstrap:
`confint(fit, "up", method = "bootstrap")`.

## Recovery when a profile does not close

`freqTLS` reports when the likelihood does not identify a parameter.
Bayesian estimates and intervals are conditional on the specified prior
and model. With the default `fallback = TRUE`, a non-closing
fixed-effects profile or a non-positive-definite Hessian routes the
affected interval to a parametric bootstrap. A weakly identified
beta-binomial dispersion can route `CTmax` and `z` to Wald intervals.
For random-effects fits, non-closing profiles use Wald intervals;
`method = "bootstrap"` explicitly redraws random effects and refits.
General continuous shape coefficients use Wald intervals because they
are not profile coordinates. Check both the returned `method` and
`conf.status` to see which route supplied each interval. An
`invalid_center` status means the profile refit failed to reproduce the
fitted likelihood, so fallback does not supply an interval. Set
`fallback = FALSE` when you specifically need to inspect the unmodified
profile geometry. In that strict mode `freqTLS`:

- emits a warning that the parameter is **weakly identified** (“consider
  `bayesTLS` or a bootstrap”),
- returns `NA` on the open side (never a fabricated bound), and
- sets a `conf.status` marker (`open_lower`, `open_upper`, or
  `open_both`).

The deliberately sparse design below uses few temperatures and has
little mortality contrast, leaving `CTmax` weakly identified. The
example below shows how to read the open profile and how to request a
bootstrap fallback for this fixed-effects fit.

\
[`set.seed`](https://rdrr.io/r/base/Random.html)`(``7``)`\
`sparse`` ``<-`` `[`simulate_tls`](https://itchyshin.github.io/freqTLS/reference/simulate_tls.md)`(`\
`  temps  ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``35``, ``36``)``,     ``# only two temperatures`\
`  times  ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``30``, ``60``)``,     ``# only two durations`\
`  reps   ``=`` ``2``, n ``=`` ``8``,`\
`  CTmax  ``=`` ``36``, z ``=`` ``4``,`\
`  family ``=`` ``"binomial"``, tref ``=`` ``60``, seed ``=`` ``7`\
`)`\
`sparse_fit`` ``<-`` `[`suppressWarnings`](https://rdrr.io/r/base/warning.html)`(`\
`  `[`fit_tls`](https://itchyshin.github.io/freqTLS/reference/fit_tls.md)`(``sparse``, y ``=`` ``survived``, n ``=`` ``total``, time ``=`` ``duration``, temp ``=`` ``temp``,`\
`          family ``=`` ``"binomial"``, tref ``=`` ``60``)`\
`)`

Now disable fallback to inspect the strict profile. The open side
remains `NA`, with an `open_*` status, rather than becoming a confident
but unsupported bound.

\
`ci_strict`` ``<-`` `[`tryCatch`](https://rdrr.io/r/base/conditions.html)`(`\
`  `[`withCallingHandlers`](https://rdrr.io/r/base/conditions.html)`(`\
`    `[`confint`](https://rdrr.io/r/stats/confint.html)`(``sparse_fit``, ``"CTmax"``, method ``=`` ``"profile"``, fallback ``=`` ``FALSE``)``,`\
`    warning ``=`` ``function``(``w``)`` ``{`\
`      `[`message`](https://rdrr.io/r/base/message.html)`(``"caught warning: "``, `[`conditionMessage`](https://rdrr.io/r/base/conditions.html)`(``w``)``)`\
`      `[`invokeRestart`](https://rdrr.io/r/base/conditions.html)`(``"muffleWarning"``)`\
`    ``}`\
`  ``)``,`\
`  error ``=`` ``function``(``e``)`` ``e`\
`)`\
`#> caught warning: NaNs produced`\
`#> caught warning: Inner re-optimisation did not converge at 1 grid point while profiling ``"CTmax"``.`\
`#> ``ℹ`` Those points are reported as ``"NA"``; the interval is taken from the points that`\
`#>   did converge.`\
`#> caught warning: NA/NaN replaced by maximum positive value`\
`#> caught warning: NA/NaN replaced by maximum positive value`\
`#> caught warning: NA/NaN replaced by maximum positive value`\
`#> caught warning: NA/NaN replaced by maximum positive value`\
`#> caught warning: NA/NaN replaced by maximum positive value`\
`#> caught warning: NA/NaN replaced by maximum positive value`\
`#> caught warning: NA/NaN replaced by maximum positive value`\
`#> caught warning: NA/NaN replaced by maximum positive value`\
`#> caught warning: The profile likelihood for ``"CTmax"`` did not close on the lower and upper sides:`\
`#> ``"CTmax"`` is weakly identified.`\
`#> ``ℹ`` Returning ``"NA"`` on the open side rather than a fabricated bound.`\
`#> ``ℹ`` Consider ``bayesTLS`` or a bootstrap for this parameter.`\
`ci_strict``[``, `[`c`](https://rdrr.io/r/base/c.html)`(``"parameter"``, ``"conf.low"``, ``"conf.high"``, ``"estimate"``, ``"method"``,`\
`              ``"conf.status"``)``]`\
`#> ``# A tibble: 1 × 6`\
`#>   parameter conf.low conf.high estimate method  conf.status`\
`#>   ``<chr>``        ``<dbl>``     ``<dbl>``    ``<dbl>`` ``<chr>``   ``<chr>``      `\
`#> ``1`` CTmax           ``NA``        ``NA``     36.0 profile open_both`

The Confidence Eye follows the same contract. With its default
`fallback = TRUE`, a successful bootstrap recovery draws a bootstrap
lens. For the strict diagnostic below, `fallback = FALSE` preserves the
open profile and draws a **hollow point with no lens**.

\
[`suppressWarnings`](https://rdrr.io/r/base/warning.html)`(`[`plot_confidence_eye`](https://itchyshin.github.io/freqTLS/reference/plot_confidence_eye.md)`(``sparse_fit``, parm ``=`` ``"CTmax"``, method ``=`` ``"profile"``,`\
`                                     fallback ``=`` ``FALSE``)``)`` ``+`\
`  ``ggplot2``::`[`coord_cartesian`](https://ggplot2.tidyverse.org/reference/coord_cartesian.html)`(``xlim ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``34``, ``38``)``, expand ``=`` ``FALSE``)`` ``+`\
`  ``ggplot2``::`[`labs`](https://ggplot2.tidyverse.org/reference/labs.html)`(`\
`    subtitle ``=`` ``"Both profile confidence limits are unavailable"``,`\
`    x ``=`` ``"CTmax (°C)"``,`\
`    caption ``=`` ``NULL`\
`  ``)`

![A hollow circle marks the CTmax estimate near 36 degrees Celsius on a
display scale from 34 to 38 degrees. Both confidence limits are
unavailable.](profile-likelihood_files/figure-html/non-closing-eye-1.png)

The hollow circle marks the fitted CTmax. The horizontal axis is a
display scale. Neither endpoint of the profile confidence interval could
be estimated.

### Optional interactive bootstrap

Run this slower example in your R session to request 1,000 bootstrap
refits if the profile remains open. Read the warnings and the returned
`method` and `conf.status` before using the interval.

\
`ci_default`` ``<-`` `[`confint`](https://rdrr.io/r/stats/confint.html)`(`\
`  ``sparse_fit``, ``"CTmax"``, method ``=`` ``"profile"``,`\
`  fallback ``=`` ``TRUE``, nboot ``=`` ``1000``, boot_seed ``=`` ``7`\
`)`\
`ci_default``[``, `[`c`](https://rdrr.io/r/base/c.html)`(``"parameter"``, ``"conf.low"``, ``"conf.high"``, ``"estimate"``, ``"method"``,`\
`               ``"conf.status"``)``]`

## Calibration: how well do the intervals cover?

A confidence interval is only as good as its coverage. The
repository-only coverage study simulated 200 datasets at a known
`CTmax`/`z` under each family and requested 95% intervals with
`method = "profile"`. Its June 2026 summary is shipped with the package:

\
`cov_path`` ``<-`` `[`system.file`](https://rdrr.io/r/base/system.file.html)`(``"extdata"``, ``"coverage_results.rds"``, package ``=`` ``"freqTLS"``)`\
`if`` ``(`[`nzchar`](https://rdrr.io/r/base/nchar.html)`(``cov_path``)``)`` ``{`\
`  ``cov`` ``<-`` `[`readRDS`](https://rdrr.io/r/base/readRDS.html)`(``cov_path``)`\
`  ``coverage_table`` ``<-`` ``cov``$``coverage``[``, `[`c`](https://rdrr.io/r/base/c.html)`(`\
`    ``"family"``, ``"n_converged"``, ``"CTmax_coverage"``, ``"z_coverage"``, ``"open_profiles"`\
`  ``)``]`\
`  ``status_label`` ``<-`` ``if`` ``(`[`identical`](https://rdrr.io/r/base/identical.html)`(``cov``$``meta``$``summary_schema``, ``2L``)``)`` ``{`\
`    ``"Open-profile fraction"`\
`  ``}`` ``else`` ``{`\
`    ``"Non-ok status fraction"`\
`  ``}`\
`  ``knitr``::`[`kable`](https://rdrr.io/pkg/knitr/man/kable.html)`(`\
`    ``coverage_table``, digits ``=`` ``3``,`\
`    col.names ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``"Family"``, ``"Converged"``, ``"CTmax coverage"``, ``"z coverage"``,`\
`                  ``status_label``)``,`\
`    caption ``=`` `[`sprintf`](https://rdrr.io/r/base/sprintf.html)`(``"Historical routed-interval coverage (nsim = %d; nominal 0.95)."``,`\
`                      ``cov``$``meta``$``nsim``)`\
`  ``)`\
`}`

| Family        | Converged | CTmax coverage | z coverage | Non-ok status fraction |
|:--------------|----------:|---------------:|-----------:|-----------------------:|
| binomial      |       200 |          0.945 |      0.970 |                  0.000 |
| beta_binomial |       200 |          0.840 |      0.865 |                  0.065 |

Historical routed-interval coverage (nsim = 200; nominal 0.95). {.table
style="width:99%;"}

The cached summary reports `CTmax` and `z` coverage of 0.945 and 0.970
for the binomial family, and 0.840 and 0.865 for the beta-binomial
family. These are historical estimates for the requested profile route
with its default fallback enabled. The cache does not store the realized
interval method for each dataset, and its metadata does not pin a
package-source SHA, so these values cannot be interpreted as pure
profile-interval coverage or as calibration evidence for the current
candidate. The result is a useful warning that interval behavior can
vary by family and design, not a method-specific calibration claim.
Reproduce and review any current coverage claim against a source-pinned
run that records the returned method and status for each interval. In
the June cache, `open_profiles` was computed as any
`conf.status != "ok"`, so the displayed 0.065 is a non-ok status
fraction that can include fallback intervals, not necessarily a fraction
of profiles with open endpoints. The updated generator counts only the
explicit `open_lower`, `open_upper`, and `open_both` statuses and marks
that definition with summary schema 2. Repository maintainers can
reproduce the study from a source checkout with the repository-only
`data-raw/coverage-study.R` script; that script is not installed with
the package.

## Ship stance

The profile gives fast, prior-free, asymmetry-respecting confidence
intervals **when the MLE is interior and the data identify the target**.
For boundary asymptotes, very sparse designs, overdispersion
concentrated at zero, or weak variance components, use the interval
route appropriate to the fitted model. Fixed-effect coordinates in a
random-intercept fit can be profiled under the Laplace approximation;
variance components use log-scale Wald intervals unless you request the
random-effects-aware parametric bootstrap. `freqTLS` warns you when the
requested route is weak or unavailable. It never claims the profile is
universally superior to the Bayesian path. See
[`vignette("comparing-to-bayesTLS")`](https://itchyshin.github.io/freqTLS/articles/comparing-to-bayesTLS.md)
for the side-by-side comparison.
