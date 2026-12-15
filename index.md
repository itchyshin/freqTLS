# freqTLS

> Fast, prior-free frequentist confidence intervals: Wald,
> profile-likelihood, and bootstrap, for thermal-load-sensitivity
> (thermal death-time) models; the maximum-likelihood complement to
> `bayesTLS`.

> **⚠️ `freqTLS` is experimental and provided without assurance. Use at
> your own risk.** Results and APIs may be incorrect or change. You are
> responsible for checking your data, design, model specification,
> convergence, identifiability, diagnostics, and interpretation.
> Important analyses should be independently refitted and cross-checked
> with the Bayesian sister package
> [`bayesTLS`](https://daniel1noble.github.io/bayesTLS/) ([source
> repository](https://github.com/daniel1noble/bayesTLS)). Agreement is a
> cross-check, not proof of correctness: shared data or model errors can
> make both packages agree.

`freqTLS` fits a single-stage thermal-survival model by maximum
likelihood via [TMB](https://github.com/kaskr/adcomp). The default is
the descending 4PL,
`p = low + (up - low) / (1 + exp(k * (log10(duration) - mid)))`.
Optional log-normal and midpoint-centred Weibull type 1 and type 2
curves are selected with `fit_tls(curve = ...)`; all four curves use
`mid = log10(tref) - (temp - CTmax) / z`. Thus `CTmax` (the critical
thermal maximum at reference time `tref`) and `z` (thermal sensitivity,
in degrees Celsius per order-of-magnitude change in exposure duration)
retain the same midpoint meaning, while `k` has a curve-specific scale.
It then returns prior-free **frequentist confidence intervals**: Wald,
profile-likelihood (asymmetry-respecting), and bootstrap, for binomial
and beta-binomial survival counts, and for continuous **proportion**
responses in `(0, 1)` via the beta family.

For assays with a known lower detection limit, the beta family can also
use explicit left-censoring inputs. Mark censored rows and supply their
detection limit; freqTLS then uses the probability below that limit. It
never infers censoring from zeros. The pinned Snow-gum comparison in the
bayesTLS comparison article uses an ordinary beta likelihood after
clamping boundary values.

Its signature display is the **Confidence Eye**: a pale horizontal lens
spanning the selected confidence interval, with a hollow point estimate.
The profile- likelihood interval is the default where it is supported;
Wald and bootstrap intervals can also be shown. These are
likelihood-based *confidence* intervals, not posterior distributions, so
the visual deliberately avoids posterior-density iconography.

![Hero figure: independently scaled horizontal Confidence Eyes for CTmax
on the temperature scale and z in degrees per order-of-magnitude change
in duration. Each parameter is a pale outlined lens spanning its 95%
profile-likelihood confidence interval, with a dark centre mark and
hollow maximum-likelihood estimate. The lens shape reads as an interval,
not a probability density.](reference/figures/README-readme-eye-1.png)

## What freqTLS does

- Fits a descending 4PL by default, with optional log-normal and two
  midpoint-centred Weibull mean curves, by **maximum likelihood**
  directly in `CTmax` and `z`. The log-logistic 4PL is the curve-matched
  bayesTLS configuration; the alternatives share its midpoint
  coordinates but have curve-specific `k` scales. All curves support
  **binomial** and **beta-binomial** survival counts and continuous
  **beta** proportions in `(0, 1)` (no trials column needed). The Beta
  family also accepts explicit left-censor flags and assay limits; it
  does not infer censoring from zeros.

- Inverts the likelihood-ratio test to give **profile-likelihood
  confidence intervals** that respect asymmetry and carry no prior.

- Surfaces **identifiability** honestly: when a profile does not close,
  it is flagged, never fabricated. Fixed-effects fits can fall back to a
  prior-free **parametric bootstrap**; random-effects fits use Wald
  intervals when a profile does not close. Unavailable intervals remain
  explicit. Set `fallback = FALSE` to keep the open profile, which the
  Confidence Eye marks with a hollow point and no lens.

- Ships a tidy column interface
  ([`fit_tls()`](https://itchyshin.github.io/freqTLS/reference/fit_tls.md))
  and a `brms`/`drmTMB`-style **formula interface**
  ([`tls_bf()`](https://itchyshin.github.io/freqTLS/reference/tls_bf.md))
  with fixed-effect predictors on any sub-parameter (`CTmax`, `log_z`,
  `low`, `up`, `log_k`), plus prediction, lethal-time derivation, and
  plotting (survival curves, the survival surface, and the Confidence
  Eye).

- Fits **random intercepts** on `CTmax`, `log_z`, `low`, and `log_k`
  (`<param> ~ <fixed> + (1 | group)`), with profile intervals for the
  fixed effects. `CTmax` accepts multiple additive independent grouping
  terms, such as `(1 | plant) + (1 | meas_day)`; the other coordinates
  accept one grouping term each. On `CTmax` and `log_z`, use
  `gr(species, cov = A)` and `data2 = list(A = A)` to model relatedness
  among species. Each term has its own variance multiplier. Covariance
  between different model coordinates and random slopes remain outside
  the model. See
  [`vignette("random-effects")`](https://itchyshin.github.io/freqTLS/articles/random-effects.md)
  for a worked example.

- Derives critical temperatures with
  [`derive_ctmax()`](https://itchyshin.github.io/freqTLS/reference/derive_ctmax.md)
  (absolute threshold) and
  [`derive_tcrit()`](https://itchyshin.github.io/freqTLS/reference/derive_tcrit.md)
  (rate-multiplier), and predicts **heat injury** under a temperature
  trace
  ([`predict_heat_injury()`](https://itchyshin.github.io/freqTLS/reference/predict_heat_injury.md))
  with a prior-free bootstrap confidence band
  ([`heat_injury_envelope()`](https://itchyshin.github.io/freqTLS/reference/heat_injury_envelope.md),
  [`plot_heat_injury()`](https://itchyshin.github.io/freqTLS/reference/plot_heat_injury.md)).
  Point predictions and bootstrap envelopes hold shapes at the centering
  temperature by default. Use `shape = "varying"` to evaluate shapes
  along the trace. Trace time units can be supplied explicitly, and
  common `bayesTLS` heat-injury argument names are accepted as aliases.
  [`plot_tdt_curve()`](https://itchyshin.github.io/freqTLS/reference/plot_tdt_curve.md)
  supports relative and absolute target labels plus linear, log, and
  paired panels; its log default preserves the existing freqTLS output,
  while bayesTLS defaults to both. See
  [`vignette("frequentist-and-bayesian")`](https://itchyshin.github.io/freqTLS/articles/frequentist-and-bayesian.md)
  for how the likelihood and Bayesian paths compare.

- Pass `compat = "bayesTLS_1.3.0"` to
  [`standardize_data()`](https://itchyshin.github.io/freqTLS/reference/standardize_data.md)
  to assume hours when you omit the input unit. Pass it separately to
  [`fit_4pl()`](https://itchyshin.github.io/freqTLS/reference/fit_4pl.md)
  to use centered temperature in unspecified shape formulas. For grouped
  or moderated models, specify the shape formulas explicitly in both
  packages.

## Why not the two-stage workflow

The classical workflow fits a curve per temperature, then regresses the
derived endpoints in a second stage. That discards the joint
uncertainty: the second-stage standard errors treat noisy first-stage
estimates as fixed, and the design’s identifiability is invisible.
`freqTLS` fits **one** model to all the counts at once and inverts the
likelihood for `CTmax` and `z` directly, so the interval reflects the
whole design and flags weakly identified parameters.

## How it differs from bayesTLS

`freqTLS` follows the empirical workflow in the [`bayesTLS`
supplement](https://daniel1noble.github.io/bayesTLS/) while using a
different inference engine. A numerical comparison is meaningful only
after the data, response family, formulas, asymptote bounds, threshold,
reference time, estimand, and grouping structure have been matched.
Under a matched log-logistic 4PL specification, the packages can
represent the same fitted curve; their APIs and uncertainty objects are
**not** drop-in replacements.

|  | `bayesTLS` | `freqTLS` |
|----|----|----|
| Inference | Bayesian posterior (MCMC / Stan) | Maximum likelihood + profile likelihood |
| Intervals | Credible intervals (prior-informed) | Confidence intervals (prior-free) |
| Needs Stan / MCMC | Yes | No |
| Speed | Sampling (seconds to minutes) | Likelihood optimisation |
| Weak identification | Priors can still yield a finite posterior interval | Open profiles are flagged; bootstrap or Wald fallback depends on the fitted model |
| Extras | Posterior propagation, heat-injury prediction with user-supplied repair parameters, priors | Explicit non-closing/identifiability flags, Confidence Eyes, profile/Wald/bootstrap intervals |

Use `freqTLS` when you want fast, prior-free, asymmetry-respecting
intervals and an explicit identifiability check. A non-closing
fixed-effects profile can fall back to a parametric bootstrap;
random-effects profiles fall back to Wald. If the selected method cannot
produce an interval, the result stays unavailable and the warning
explains why. Use `bayesTLS` when you want a full Bayesian workflow,
prior information, or the propagation of uncertainty through heat-injury
scenarios. Repair parameters are inputs in both packages.

## Installation

These examples use freqTLS 1.4.0, including covariance-backed random
effects and the updated simulation interface. If you have the 1.4.0
source archive, install it using an R package build toolchain, then
confirm the version.

\
[`install.packages`](https://rdrr.io/r/utils/install.packages.html)`(``"freqTLS_1.4.0.tar.gz"``, repos ``=`` ``NULL``, type ``=`` ``"source"``)`\
[`packageVersion`](https://rdrr.io/r/utils/packageDescription.html)`(``"freqTLS"``)`

For the currently published CRAN build, run
`install.packages("freqTLS")`.

To install from a local source checkout, run `R CMD INSTALL .` from its
root.

## Quick start

This example estimates the one-hour `CTmax` and the thermal sensitivity
`z` from simulated survival counts. Standardize the observations, fit
the model, check the fit, then read the estimates and intervals. For
matched formulas and absolute survival targets, see
[`vignette("comparing-to-bayesTLS")`](https://itchyshin.github.io/freqTLS/articles/comparing-to-bayesTLS.md).

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`freqTLS`](https://github.com/itchyshin/freqTLS)`)`\
\
`# 1. Standardize raw survival counts (the shared bayesTLS entry point)`\
`dat`` ``<-`` `[`simulate_tls`](https://itchyshin.github.io/freqTLS/reference/simulate_tls.md)`(`\
`  family ``=`` ``"beta_binomial"``, times ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``30``, ``60``, ``120``, ``240``, ``480``)``,`\
`  CTmax ``=`` ``36``, z ``=`` ``4``, phi ``=`` ``50``, tref ``=`` ``60``, seed ``=`` ``1`\
`)`\
`std`` ``<-`` `[`standardize_data`](https://itchyshin.github.io/freqTLS/reference/standardize_data.md)`(``dat``, temp ``=`` ``"temp"``, duration ``=`` ``"duration"``,`\
`                        n_total ``=`` ``"total"``, n_surv ``=`` ``"survived"``,`\
`                        duration_unit ``=`` ``"minutes"``)`\
\
`# 2. Fit the 4PL by maximum likelihood, directly in CTmax and z.`\
`` # `standardize_data()` converts durations to minutes. The omitted t_ref is 60 ``\
`` # minutes (one hour); `t_ref = 1` means one minute. ``\
`fit`` ``<-`` `[`fit_4pl`](https://itchyshin.github.io/freqTLS/reference/fit_4pl.md)`(``std``)`\
`diagnostics`` ``<-`` `[`check_tls`](https://itchyshin.github.io/freqTLS/reference/check_tls.md)`(``fit``)`\
\
`# 3. Headline thermal-death-time quantities with profile-likelihood intervals`\
`knitr``::`[`kable`](https://rdrr.io/pkg/knitr/man/kable.html)`(`[`tls`](https://itchyshin.github.io/freqTLS/reference/tls.md)`(``fit``)``$``summary``, digits ``=`` ``2``)`

| quantity | median | lower | upper |
|:---------|-------:|------:|------:|
| z        |    3.9 |  3.43 |  4.38 |
| CTmax    |   36.0 | 35.75 | 36.27 |

Inspect `diagnostics` before interpreting the table. In this simulation,
the fit estimates about 36 °C for the one-hour midpoint. A tenfold
increase in exposure duration lowers the fitted midpoint temperature by
about 3.9 °C.

[`fit_4pl()`](https://itchyshin.github.io/freqTLS/reference/fit_4pl.md)
prints its effective `low`, `up`, and `k` formulas. The defaults are
constant (`~ 1`) in the ungrouped default benchmark configuration. The
`by` shortcut fits temperature-varying shapes by group. Explicit
midpoint formulas retain constant shapes unless you also supply shape
formulas or select the compatibility preset. For an explicit matched
comparison, pass the same shape formulas to each package; for example,
keep `low = ~ 1`, `up = ~ 1`, and `k = ~ 1` in freqTLS when the
comparator uses constant asymptotes and steepness. See the comparison
vignette for complete specifications.

For follow-up 2PL comparisons, `fixed_low` and `fixed_up` hold constant
asymptotes at exact values; supplying both fixes the curve at two
parameters. `bounds` changes the feasible interval for asymptotes that
remain estimated; the bayesTLS-compatible `lower` and `upper` arguments
set its endpoints individually. Supply either `bounds` or those endpoint
aliases in one call. These opt-in settings do not change the default 4PL
fit.

For example, simulate a curve with known asymptotes and fix them during
fitting:

\
`two_pl_raw`` ``<-`` `[`simulate_tls`](https://itchyshin.github.io/freqTLS/reference/simulate_tls.md)`(`\
`  family ``=`` ``"binomial"``, low ``=`` ``0.1``, up ``=`` ``0.9``,`\
`  times ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``30``, ``60``, ``120``, ``240``, ``480``)``, CTmax ``=`` ``36``, z ``=`` ``4``,`\
`  tref ``=`` ``60``, seed ``=`` ``3`\
`)`\
`two_pl_data`` ``<-`` `[`standardize_data`](https://itchyshin.github.io/freqTLS/reference/standardize_data.md)`(`\
`  ``two_pl_raw``, temp ``=`` ``"temp"``, duration ``=`` ``"duration"``,`\
`  n_total ``=`` ``"total"``, n_surv ``=`` ``"survived"``, duration_unit ``=`` ``"minutes"`\
`)`\
`two_pl_fit`` ``<-`` `[`fit_4pl`](https://itchyshin.github.io/freqTLS/reference/fit_4pl.md)`(`\
`  ``two_pl_data``, family ``=`` ``"binomial"``, fixed_low ``=`` ``0.1``, fixed_up ``=`` ``0.9``,`\
`  t_ref ``=`` ``60``, quiet ``=`` ``TRUE`\
`)`\
[`tidy_parameters`](https://itchyshin.github.io/freqTLS/reference/tidy_parameters.md)`(``two_pl_fit``)``[`\
`  `[`tidy_parameters`](https://itchyshin.github.io/freqTLS/reference/tidy_parameters.md)`(``two_pl_fit``)``$``parameter`` `[`%in%`](https://rdrr.io/r/base/match.html)` `[`c`](https://rdrr.io/r/base/c.html)`(``"CTmax"``, ``"z"``)``,`\
`  `[`c`](https://rdrr.io/r/base/c.html)`(``"parameter"``, ``"estimate"``, ``"std.error"``)`\
`]`

The two fixed asymptotes reduce the number of estimated mean-curve
parameters; this example demonstrates the interface, not recovery
guarantees for every design.

For per-group `CTmax` and `z`, standardize a dataset that contains the
grouping column and supply explicit cell means for both parameters. This
example uses constant shapes:

\
`grouped_dat`` ``<-`` `[`simulate_tls`](https://itchyshin.github.io/freqTLS/reference/simulate_tls.md)`(`\
`  family ``=`` ``"binomial"``, times ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``30``, ``60``, ``120``, ``240``, ``480``)``,`\
`  group ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``"cool"``, ``"warm"``)``, reps ``=`` ``4``, n ``=`` ``40``,`\
`  CTmax ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``35``, ``38``)``, z ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``4``, ``4``)``, tref ``=`` ``60``, seed ``=`` ``2`\
`)`\
`grouped_std`` ``<-`` `[`standardize_data`](https://itchyshin.github.io/freqTLS/reference/standardize_data.md)`(`\
`  ``grouped_dat``, temp ``=`` ``"temp"``, duration ``=`` ``"duration"``,`\
`  n_total ``=`` ``"total"``, n_surv ``=`` ``"survived"``, duration_unit ``=`` ``"minutes"`\
`)`\
`grouped_fit`` ``<-`` `[`fit_4pl`](https://itchyshin.github.io/freqTLS/reference/fit_4pl.md)`(`\
`  ``grouped_std``, ctmax ``=`` ``~`` ``0`` ``+`` ``group``, z ``=`` ``~`` ``0`` ``+`` ``group``, t_ref ``=`` ``60`\
`)`\
`# Inspect the recovered group-specific CTmax and z estimates.`\
[`tidy_parameters`](https://itchyshin.github.io/freqTLS/reference/tidy_parameters.md)`(``grouped_fit``)``[`\
`  `[`grepl`](https://rdrr.io/r/base/grep.html)`(``"^(CTmax|z):"``, `[`tidy_parameters`](https://itchyshin.github.io/freqTLS/reference/tidy_parameters.md)`(``grouped_fit``)``$``parameter``)``,`\
`  `[`c`](https://rdrr.io/r/base/c.html)`(``"parameter"``, ``"estimate"``)`\
`]`

Match the model in bayesTLS by specifying its shape formulas explicitly:

\
`bayesTLS``::``fit_4pl``(`\
`  ``grouped_std``, ctmax ``=`` ``~`` ``0`` ``+`` ``group``, z ``=`` ``~`` ``0`` ``+`` ``group``,`\
`  low ``=`` ``~`` ``1``, up ``=`` ``~`` ``1``, k ``=`` ``~`` ``1``, t_ref ``=`` ``60`\
`)`

Use [`tls()`](https://itchyshin.github.io/freqTLS/reference/tls.md) for
headline estimates,
[`get_tls_est()`](https://itchyshin.github.io/freqTLS/reference/get_tls_est.md)
for tables and draws,
[`predict_survival_curves()`](https://itchyshin.github.io/freqTLS/reference/predict_survival_curves.md)
for survival bands, and
[`diagnose_tdt_fit()`](https://itchyshin.github.io/freqTLS/reference/diagnose_tdt_fit.md)
for fit diagnostics. The freqTLS-specific
[`extract_tdt()`](https://itchyshin.github.io/freqTLS/reference/extract_tdt.md)
and its accessors remain available for older workflows. When both
packages are attached, qualify shared function names with `freqTLS::` or
`bayesTLS::`.
[`tls()`](https://itchyshin.github.io/freqTLS/reference/tls.md) accepts
the legacy `mode` / `p` threshold aliases and gives explicit errors for
recognized Bayesian-only settings that cannot affect a fitted ML model.
Its `params` argument accepts quantity vectors; selecting `tcrit`
requires the explicit lethal-endpoint setting.

\
`# 4. Plot observed and fitted survival by temperature.`\
[`plot_survival_curves`](https://itchyshin.github.io/freqTLS/reference/plot_survival_curves.md)`(``fit``)`` ``+`\
`  ``ggplot2``::`[`facet_wrap`](https://ggplot2.tidyverse.org/reference/facet_wrap.html)`(`\
`    ``ggplot2``::`[`vars`](https://ggplot2.tidyverse.org/reference/vars.html)`(``temp_f``)``,`\
`    ncol ``=`` ``3``,`\
`    labeller ``=`` ``ggplot2``::`[`as_labeller`](https://ggplot2.tidyverse.org/reference/as_labeller.html)`(``function``(``x``)`` `[`paste0`](https://rdrr.io/r/base/paste.html)`(``x``, ``" °C"``)``)`\
`  ``)`` ``+`\
`  ``ggplot2``::`[`scale_colour_manual`](https://ggplot2.tidyverse.org/reference/scale_manual.html)`(`\
`    values ``=`` `[`rep`](https://rdrr.io/r/base/rep.html)`(``"#005E61"``, `[`length`](https://rdrr.io/r/base/length.html)`(`[`unique`](https://rdrr.io/r/base/unique.html)`(``dat``$``temp``)``)``)``, guide ``=`` ``"none"`\
`  ``)`` ``+`\
`  ``ggplot2``::`[`labs`](https://ggplot2.tidyverse.org/reference/labs.html)`(``caption ``=`` ``NULL``)`

![Temperature-labelled panels show observed survival proportions as
points and fitted survival as dark lines. Survival falls with exposure
duration, with earlier declines at warmer
temperatures.](reference/figures/README-readme-survival-1.png)

Observed survival proportions and fitted curves at each labelled
temperature. The duration axis is logarithmic and the reference duration
is one hour.

## Formula interface

If you prefer a grammar, build the model with
[`tls_bf()`](https://itchyshin.github.io/freqTLS/reference/tls_bf.md)
and pass it as the first argument with the data in `data =`. The
left-hand side names the survival counts (`successes | trials(total)`);
the right-hand side tags the two axes with the
[`time()`](https://rdrr.io/r/stats/time.html) and `temp()` markers. The
formula path feeds the **same** likelihood engine, so the fits are
numerically identical:

\
`# Column form and formula form fit the same model:`\
`fit_f`` ``<-`` `[`fit_tls`](https://itchyshin.github.io/freqTLS/reference/fit_tls.md)`(`\
`  `[`tls_bf`](https://itchyshin.github.io/freqTLS/reference/tls_bf.md)`(``survived`` ``|`` ``trials``(``total``)`` ``~`` `[`time`](https://rdrr.io/r/stats/time.html)`(``duration``)`` ``+`` ``temp``(``temp``)``)``,`\
`  data   ``=`` ``dat``,`\
`  family ``=`` ``"beta_binomial"``,`\
`  tref   ``=`` ``60`\
`)`\
[`all.equal`](https://rdrr.io/r/base/all.equal.html)`(`[`coef`](https://rdrr.io/r/stats/coef.html)`(``fit_f``)``, `[`coef`](https://rdrr.io/r/stats/coef.html)`(``fit``)``)`\
`#> [1] TRUE`

Add a sub-parameter formula for predictors on `CTmax` and `log_z` (for
example `CTmax ~ population, log_z ~ population` for a grouped fit). The
two headline coordinates may use different fixed predictors and random
intercept groupings. For example, `CTmax ~ 0 + population` and
`log_z ~ 1` fit group-specific critical temperatures and one shared
thermal sensitivity.

## Random effects on CTmax and z

When thermal tolerance varies across colonies, clutches, or populations,
add a **random intercept on `CTmax`** with `CTmax ~ 1 + (1 | group)`.
freqTLS fits it by maximum likelihood through TMB’s Laplace
approximation (matching the `bayesTLS` random-effects-on-the-midpoint
configuration), reports the between-group standard deviation as
`sigma_CTmax`, and returns the group BLUPs via
[`ranef()`](https://itchyshin.github.io/freqTLS/reference/ranef.md). The
no-random-effects path stays byte-identical to the fixed-effects model.

\
`# 15 colonies whose CTmax varies with SD = 1.5 C.`\
`dre`` ``<-`` `[`simulate_tls`](https://itchyshin.github.io/freqTLS/reference/simulate_tls.md)`(``family ``=`` ``"binomial"``, CTmax ``=`` ``36``, z ``=`` ``4``,`\
`                    times ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``30``, ``60``, ``120``, ``240``, ``480``)``, tref ``=`` ``60``,`\
`                    re_sd ``=`` ``1.5``, n_re_groups ``=`` ``15``, re_group_name ``=`` ``"colony"``, seed ``=`` ``1``)`\
`fit_re`` ``<-`` `[`fit_tls`](https://itchyshin.github.io/freqTLS/reference/fit_tls.md)`(`\
`  `[`tls_bf`](https://itchyshin.github.io/freqTLS/reference/tls_bf.md)`(``survived`` ``|`` ``trials``(``total``)`` ``~`` `[`time`](https://rdrr.io/r/stats/time.html)`(``duration``)`` ``+`` ``temp``(``temp``)``,`\
`         ``CTmax`` ``~`` ``1`` ``+`` ``(``1`` ``|`` ``colony``)``)``,`\
`  data ``=`` ``dre``, family ``=`` ``"binomial"``, tref ``=`` ``60`\
`)`\
`# Between-colony SD of CTmax (with a Wald interval):`\
`tp`` ``<-`` `[`tidy_parameters`](https://itchyshin.github.io/freqTLS/reference/tidy_parameters.md)`(``fit_re``)`\
`tp``[``tp``$``parameter`` ``==`` ``"sigma_CTmax"``, `[`c`](https://rdrr.io/r/base/c.html)`(``"parameter"``, ``"estimate"``, ``"conf.low"``, ``"conf.high"``)``]`\
`#> # A tibble: 1 × 4`\
`#>   parameter   estimate conf.low conf.high`\
`#>   <chr>          <dbl>    <dbl>     <dbl>`\
`#> 1 sigma_CTmax     1.48     1.03      2.12`\
\
`# Colony BLUPs (deviations from the population CTmax):`\
[`head`](https://rdrr.io/r/utils/head.html)`(`[`ranef`](https://itchyshin.github.io/freqTLS/reference/ranef.md)`(``fit_re``)``, ``3``)`\
`#> # A tibble: 3 × 4`\
`#>   group   term  estimate std.error`\
`#>   <chr>   <chr>    <dbl>     <dbl>`\
`#> 1 colony1 CTmax   -1.03      0.390`\
`#> 2 colony2 CTmax    0.151     0.390`\
`#> 3 colony3 CTmax   -1.35      0.390`\
\
`# Choose the prediction target explicitly for a random-intercept fit.`\
`colony_1`` ``<-`` `[`as.character`](https://rdrr.io/r/base/character.html)`(`[`ranef`](https://itchyshin.github.io/freqTLS/reference/ranef.md)`(``fit_re``)``$``group``[``1``]``)`\
`new_re`` ``<-`` `[`data.frame`](https://rdrr.io/r/base/data.frame.html)`(``temp ``=`` ``36``, duration ``=`` ``2``, colony ``=`` ``colony_1``)`\
[`data.frame`](https://rdrr.io/r/base/data.frame.html)`(`\
`  target ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``"population"``, ``"colony"``)``,`\
`  survival ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(`\
`    `[`predict`](https://rdrr.io/r/stats/predict.html)`(``fit_re``, ``new_re``, re.form ``=`` ``"population"``)``,`\
`    `[`predict`](https://rdrr.io/r/stats/predict.html)`(``fit_re``, ``new_re``, re.form ``=`` ``"conditional"``)`\
`  ``)`\
`)`\
`#>       target  survival`\
`#> 1 population 0.9800717`\
`#> 2     colony 0.9787471`

The 2-minute prediction above is an extrapolation: this simulation used
durations from 30 to 480 minutes.

Population predictions set every random intercept to zero. Conditional
predictions add the fitted BLUP and therefore require each relevant
grouping column in `newdata`; unseen groups stop with guidance to use
the population prediction. Calling
[`predict()`](https://rdrr.io/r/stats/predict.html) without `re.form` on
a random-effects fit warns and returns the population prediction.

A random intercept on **thermal sensitivity** works the same way, with
`log_z ~ 1 + (1 | group)`. Because `z` is modelled on the log scale, the
deviation is Gaussian on `log(z)` and `sigma_logz` is a standard
deviation on `log(z)`; read `exp(sigma_logz)` as the approximate
multiplicative spread of `z` across groups, not a z-scale SD. The two
intercepts can be combined; with the **same** grouping factor freqTLS
fits two *independent* variances (no correlation term) and warns, since
group-level `CTmax` and `z` deviations are usually correlated, reach for
`bayesTLS` when you need a correlated random effect. Like `sigma_CTmax`,
`sigma_logz` is a maximum-likelihood variance component, biased low with
few groups.

## Population differences in curve shape

Two populations can differ not only in *where* the thermal-death curve
sits (`CTmax`, `z`) but in its *shape*: how steeply survival collapses
with exposure (`k`), or the background and maximum survival (`low`,
`up`). The formula interface lets `low`, `up`, and `log_k` vary by a
grouping factor, relaxing the shared-shape restriction. Here a
heat-tolerant and a heat-sensitive population differ in both `CTmax` and
the curve steepness `k`:

\
`# The tolerant population has a higher CTmax and a steeper survival collapse.`\
`dpop`` ``<-`` `[`simulate_tls`](https://itchyshin.github.io/freqTLS/reference/simulate_tls.md)`(``family ``=`` ``"binomial"``, group ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``"tolerant"``, ``"sensitive"``)``,`\
`                     times ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``30``, ``60``, ``120``, ``240``, ``480``)``,`\
`                     CTmax ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``38``, ``35``)``, z ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``3.5``, ``3.5``)``,`\
`                     low ``=`` ``0.02``, up ``=`` ``0.98``, k ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``8``, ``3``)``,`\
`                     tref ``=`` ``60``, seed ``=`` ``11``)`\
`fit_pop`` ``<-`` `[`fit_tls`](https://itchyshin.github.io/freqTLS/reference/fit_tls.md)`(`\
`  `[`tls_bf`](https://itchyshin.github.io/freqTLS/reference/tls_bf.md)`(``survived`` ``|`` ``trials``(``total``)`` ``~`` `[`time`](https://rdrr.io/r/stats/time.html)`(``duration``)`` ``+`` ``temp``(``temp``)``,`\
`         ``CTmax`` ``~`` ``group``, ``log_z`` ``~`` ``group``,`\
`         ``low`` ``~`` ``group``, ``up`` ``~`` ``group``, ``log_k`` ``~`` ``group``)``,`\
`  data ``=`` ``dpop``, family ``=`` ``"binomial"``, tref ``=`` ``60`\
`)`\
`# Per-group steepness k with profile-likelihood confidence intervals:`\
[`confint`](https://rdrr.io/r/stats/confint.html)`(``fit_pop``, parm ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``"k:tolerant"``, ``"k:sensitive"``)``, method ``=`` ``"profile"``)`\
`#> # A tibble: 2 × 8`\
`#>   parameter   conf.low conf.high estimate level method  scale conf.status`\
`#>   <chr>          <dbl>     <dbl>    <dbl> <dbl> <chr>   <chr> <chr>      `\
`#> 1 k:tolerant      7.43     10.6      8.86  0.95 profile log   ok         `\
`#> 2 k:sensitive     2.40      3.48     2.90  0.95 profile log   ok`

This simulated data set uses group-specific generating values of `k = 8`
and `k = 3`. The fitted curves show the estimated shape pattern:
survival collapses abruptly in the tolerant population and gradually in
the sensitive one. Separate group confidence intervals do not test the
between-group contrast:

\
[`plot_survival_curves`](https://itchyshin.github.io/freqTLS/reference/plot_survival_curves.md)`(``fit_pop``)`

![Fitted 4PL survival curves faceted by population. In the tolerant
panel survival drops steeply with exposure duration; in the sensitive
panel it declines more gradually, showing a per-group difference in
curve steepness (k), with observed proportions
overlaid.](reference/figures/README-grouped-shape-curves-1.png)

This direct
[`fit_tls()`](https://itchyshin.github.io/freqTLS/reference/fit_tls.md)
example keeps the duration scale supplied in the data; here the
simulated durations and `tref = 60` are in minutes. The plot labels that
scale as input units because a direct engine fit does not store unit
metadata.

## The model

For exposure duration `d` (with `logd = log10(d)`) and assay temperature
`T`, survival follows the descending four-parameter logistic.

p = \mathrm{low} + \frac{\mathrm{up} - \mathrm{low}}{1 +
\exp(k(\log\_{10} d - \mathrm{mid}))}.

The assay temperature sets the midpoint on the log-duration scale.

\mathrm{mid} = \log\_{10}(t\_\mathrm{ref}) - \frac{T -
\mathrm{CTmax}}{z}.

`CTmax` is the critical thermal maximum at the reference time `tref`,
and `z` is the thermal sensitivity (degrees Celsius per
order-of-magnitude change in exposure duration). In the default
constant-shape configuration, the temperature effect runs through the
midpoint only (shared `low`, `up`, `k`). Explicit formula terms can
instead model `low`, `up`, or `log_k`. For an absolute threshold with
temperature-varying shapes,
[`tls()`](https://itchyshin.github.io/freqTLS/reference/tls.md) derives
a mean local thermal sensitivity from the lethal-time curve. The fitted
`z` remains the relative midpoint coordinate.

See
[`vignette("freqTLS")`](https://itchyshin.github.io/freqTLS/articles/freqTLS.md)
for the full walkthrough,
[`vignette("model-math")`](https://itchyshin.github.io/freqTLS/articles/model-math.md)
for the exact bridge to `bayesTLS`, and
[`vignette("profile-likelihood")`](https://itchyshin.github.io/freqTLS/articles/profile-likelihood.md)
for what the profile is doing and the honest non-closing fallback.

## Credit and origins

The thermal-load-sensitivity modelling framework implemented here was
introduced by **Daniel W. A. Noble, Pieter A. Arnold, Shinichi Nakagawa,
and Patrice Pottier** in the
[`bayesTLS`](https://github.com/daniel1noble/bayesTLS) package. The
model and the mapping from the 4PL midpoint slope to `z` and `CTmax` are
theirs. `freqTLS` is a likelihood implementation of that framework. Cite
Noble et al. (2026, *bioRxiv*,
[doi:10.64898/2026.07.16.738378](https://doi.org/10.64898/2026.07.16.738378))
when you use `freqTLS`. Run `citation("freqTLS")` for all entries.
`freqTLS` contributes a TMB implementation for maximum-likelihood
fitting, the direct `CTmax`/`z` reparameterisation that makes both
quantities directly profile-able, and profile-likelihood confidence
intervals, a likelihood complement to the Bayesian path (no priors, no
MCMC, no Stan).

## Data credits

The active teaching cases use `zebrafish_o2` (oxygen-gradient
zebrafish), `aphid_tdt` (cereal aphids), `snowgum_psii` (Snow-gum PSII),
and `dsuzukii` (mortality and awake/coma endpoints). Their original
sources and component licences are recorded in `inst/CITATION`,
`inst/COPYRIGHTS`, and the repository licence ledger. The installed
Snow-gum dataset comes from the MIT-licensed data component of bayesTLS
1.3.0. Retain its notice in `inst/COPYRIGHTS` when reusing it.

The brown-shrimp and life-stage zebrafish datasets shipped in older
versions are excluded from the 1.4.0 source archive. Cite each original
data source when using the teaching datasets above.
