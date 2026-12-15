# The model and its parameterisation

With a one-hour reference duration, the relative `CTmax` is the
temperature where fitted survival falls halfway between its lower and
upper limits. `z` is the drop in temperature, in degrees Celsius, that
gives the same relative threshold when exposure lasts ten times as long.
For a first fit and an example of how to read these estimates, see
[Getting
Started](https://itchyshin.github.io/freqTLS/articles/freqTLS.md).

This vignette explains the mean curves, parameterisation, survival
thresholds, and algebraic bridge to
[`bayesTLS`](https://github.com/daniel1noble/bayesTLS). The
thermal-load-sensitivity framework was introduced by Daniel W. A. Noble,
Pieter A. Arnold, Shinichi Nakagawa, and Patrice Pottier in `bayesTLS`.
The package’s implementation contract is tested against these equations;
this vignette mirrors it and checks the bridge identities numerically
(no Stan required). If you already understand the matched-configuration
bridge to bayesTLS, you can skip straight to the worked examples in
[`vignette("freqTLS")`](https://itchyshin.github.io/freqTLS/articles/freqTLS.md)
and
[`vignette("comparing-to-bayesTLS")`](https://itchyshin.github.io/freqTLS/articles/comparing-to-bayesTLS.md).

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`freqTLS`](https://github.com/itchyshin/freqTLS)`)`\
`#> freqTLS 1.4.0`\
`#> Please cite: Noble DWA, Arnold PA, Nakagawa S & Pottier P (2026) A flexible`\
`#>   modelling framework for estimating thermal tolerance and sensitivity.`\
`#>   bioRxiv. doi:10.64898/2026.07.16.738378`\
`#> Run  citation("freqTLS")  for all entries.`\
`#> `\
`#> Tutorial & online vignette: https://itchyshin.github.io/freqTLS/`

## The default log-logistic thermal death-time curve

Let d be exposure duration and \log d = \log\_{10} d. By default,
survival follows the descending four-parameter log-logistic curve

p = \mathrm{low} + \frac{\mathrm{up} - \mathrm{low}}{1 +
\exp\\\big(k\\(\log\_{10} d - \mathrm{mid})\big)}, \qquad k = \exp(\ln
k).

- \mathrm{low} is the lower asymptote (survival at long exposures),
- \mathrm{up} is the upper asymptote (survival at short exposures),
- k \> 0 is the steepness; its internal coordinate is the natural
  logarithm \ln k, and
- \mathrm{mid} is the midpoint on the \log\_{10} d axis.

Survival is high at short durations and falls toward \mathrm{low} at
long durations.

## Optional mean curves

[`fit_tls()`](https://itchyshin.github.io/freqTLS/reference/fit_tls.md)
also fits a log-normal curve and two midpoint-centred Weibull curves.
They use the same midpoint and asymptotes, but their normalized shapes
and steepness scales differ. Let \eta = k(\log\_{10} d - \mathrm{mid})
and q = (p - \mathrm{low})/(\mathrm{up} - \mathrm{low}). The
curve-specific maps are:

| Curve | Normalized survival q(\eta) | Inverse \eta(q) |
|:---|:---|:---|
| Log-logistic (default) | \operatorname{logit}^{-1}(-\eta) | -\operatorname{logit}(q) |
| Log-normal | \Phi(-\eta) | -\Phi^{-1}(q) |
| Weibull type 1 | \exp\\-\log(2)\exp(\eta)\\ | \log\\-\log(q)/\log(2)\\ |
| Weibull type 2 | 1-\exp\\-\log(2)\exp(-\eta)\\ | -\log\\-\log(1-q)/\log(2)\\ |

Every curve reaches halfway between `low` and `up` at \eta = 0.
Therefore `CTmax` still identifies the temperature where the relative
midpoint occurs at `tref`, and `z` still controls how that midpoint
moves with temperature. `k` depends on the selected curve, so compare
its numerical value across families only after converting to a common
slope definition.

Use
[`fit_lognormal()`](https://itchyshin.github.io/freqTLS/reference/fit_lognormal.md),
`fit_weibull(type = 1)`, or `fit_weibull(type = 2)` to select an
alternative. These wrappers set `curve` to `"lognormal"`, `"weibull1"`,
and `"weibull2"`, respectively;
[`fit_tls()`](https://itchyshin.github.io/freqTLS/reference/fit_tls.md)
accepts those same values when all other fitting arguments are held
constant. Only the log-logistic default is matched to the bayesTLS
benchmark. For example, simulate from and fit the log-normal model with:

\
`d_ln`` ``<-`` `[`simulate_tls`](https://itchyshin.github.io/freqTLS/reference/simulate_tls.md)`(`\
`  family ``=`` ``"binomial"``, curve ``=`` ``"lognormal"``, temps ``=`` `[`seq`](https://rdrr.io/r/base/seq.html)`(``32``, ``40``, by ``=`` ``2``)``,`\
`  times ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``15``, ``30``, ``60``, ``120``, ``240``)``, reps ``=`` ``4``, n ``=`` ``80``,`\
`  CTmax ``=`` ``36``, z ``=`` ``4``, tref ``=`` ``60``, seed ``=`` ``2`\
`)`\
`fit_ln`` ``<-`` `[`fit_lognormal`](https://itchyshin.github.io/freqTLS/reference/fit_lognormal.md)`(`\
`  ``d_ln``, y ``=`` ``survived``, n ``=`` ``total``, time ``=`` ``duration``, temp ``=`` ``temp``,`\
`  family ``=`` ``"binomial"``, tref ``=`` ``60`\
`)`\
`fit_ln``$``curve`\
`#> [1] "lognormal"`

## The direct `CTmax`/`z` parameterisation

`freqTLS` lets temperature enter the midpoint directly through the two
headline quantities. With z_i = \exp(\eta\_{\log z, i}) and
\mathrm{CTmax}\_i a function of the design,

\mathrm{mid}\_i = \log\_{10}(t\_\mathrm{ref}) - \frac{T_i -
\mathrm{CTmax}\_i}{z_i}.

This parameterisation makes the two biological quantities direct model
parameters, so profile likelihood can constrain them directly:

- At T_i = \mathrm{CTmax}\_i, the midpoint is exactly
  \log\_{10}(t\_\mathrm{ref}) — i.e. `CTmax` is the temperature at which
  the threshold crossing occurs at the reference time t\_\mathrm{ref}.
- The slope of the midpoint in temperature is
  \partial\\\mathrm{mid}/\partial T = -1/z, so `z` is the change in
  temperature per order of magnitude (a one-unit change in \log\_{10}
  duration) — the thermal sensitivity in degrees Celsius per 10-fold
  change in exposure duration.

Because `CTmax` and `z` are model parameters (not derived afterwards),
each can be profiled directly. We can check the two properties on a
fitted model:

\
[`set.seed`](https://rdrr.io/r/base/Random.html)`(``1``)`\
`dat`` ``<-`` `[`simulate_tls`](https://itchyshin.github.io/freqTLS/reference/simulate_tls.md)`(`\
`  family ``=`` ``"binomial"``, CTmax ``=`` ``36``, z ``=`` ``4``,`\
`  times ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``30``, ``60``, ``120``, ``240``, ``480``)``, tref ``=`` ``60``, seed ``=`` ``1`\
`)`\
`fit`` ``<-`` `[`fit_tls`](https://itchyshin.github.io/freqTLS/reference/fit_tls.md)`(``dat``, y ``=`` ``survived``, n ``=`` ``total``, time ``=`` ``duration``, temp ``=`` ``temp``,`\
`               family ``=`` ``"binomial"``, tref ``=`` ``60``)`\
`ct`` ``<-`` `[`get_ctmax`](https://itchyshin.github.io/freqTLS/reference/get_ctmax.md)`(``fit``)``$``estimate`\
`zz`` ``<-`` `[`get_z`](https://itchyshin.github.io/freqTLS/reference/get_z.md)`(``fit``)``$``estimate`\
\
`# (1) midpoint at temp = CTmax equals log10(tref) = log10(60)`\
[`predict`](https://rdrr.io/r/stats/predict.html)`(``fit``, `[`data.frame`](https://rdrr.io/r/base/data.frame.html)`(``temp ``=`` ``ct``, duration ``=`` ``60``)``, type ``=`` ``"midpoint"``)`\
`#> [1] 1.778151`\
\
`# (2) midpoint slope in temperature is -1/z`\
`mids`` ``<-`` `[`predict`](https://rdrr.io/r/stats/predict.html)`(``fit``, `[`data.frame`](https://rdrr.io/r/base/data.frame.html)`(``temp ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``ct``, ``ct`` ``+`` ``1``)``, duration ``=`` ``60``)``, type ``=`` ``"midpoint"``)`\
[`c`](https://rdrr.io/r/base/c.html)`(``slope ``=`` `[`diff`](https://rdrr.io/r/base/diff.html)`(``mids``)``, minus_one_over_z ``=`` ``-``1`` ``/`` ``zz``)`\
`#>            slope minus_one_over_z `\
`#>       -0.2501231       -0.2501231`

The first result, 1.778 on the log10 scale, is 60 minutes on the
original scale. The second result shows that raising the temperature by
1 °C reduces the midpoint log10 duration by about 0.25, as the fitted
`z` predicts.

## Disjoint-bounds asymptotes

The asymptotes use the bayesTLS
[`compute_4pl_bounds()`](https://itchyshin.github.io/freqTLS/reference/compute_4pl_bounds.md)
parameterisation: the feasible band \[\ell, u\] (default \[0, 1\]) is
split at its midpoint, and `low` and `up` each map an unconstrained
coefficient onto one half, so \mathrm{up} \> \mathrm{low} holds
automatically:

\mathrm{low} = \ell\_{\min} +
w\_\mathrm{low}\\\mathrm{logit}^{-1}(\beta\_\mathrm{low}), \qquad
\mathrm{up} = u\_{\min} +
w\_\mathrm{up}\\\mathrm{logit}^{-1}(\beta\_\mathrm{up}).

`low` is confined to the lower half-band \[\ell\_{\min}, \ell\_{\max}\]
and `up` to the upper half-band \[u\_{\min}, u\_{\max}\] (the bands
meet, with a tiny separating gap, at the midpoint). Any
(\beta\_\mathrm{low}, \beta\_\mathrm{up}) therefore gives a valid
ordered pair \ell \< \mathrm{low} \< \mathrm{up} \< u. This is
unconstrained and smooth, which keeps the optimiser and the profiles
well-behaved, and it matches bayesTLS exactly so the two packages share
the asymptote contract.

Under this parameterisation `up` is fitted through its own coordinate
\beta\_\mathrm{up}, just as `low` is fitted through \beta\_\mathrm{low}.
The limitation concerns interval computation, not fitting: freqTLS does
not yet profile \beta\_\mathrm{up}, so it reports a delta-method Wald
interval for `up` (or a bootstrap interval when requested). The full
table of parameters and links:

| Natural parameter     | Internal coordinate | Link                             |
|-----------------------|---------------------|----------------------------------|
| `low`                 | `beta_low`          | logit (onto the lower half-band) |
| `up`                  | `beta_up`           | logit (onto the upper half-band) |
| `k`                   | `beta_logk`         | natural log (`ln`)               |
| `CTmax` (per group)   | `beta_CT[g]`        | identity                         |
| `z` (per group)       | `beta_logz[g]`      | log                              |
| `phi` (beta-binomial) | `log_phi`           | log                              |

## Relative versus absolute thresholds

A “lethal time” such as the LT\_{50} is the duration at which survival
crosses a target probability. There are two conventions. A **relative
threshold** is a position between the fitted asymptotes; an **absolute
threshold** is a fixed survival probability on the response scale:

- **Relative** (the `freqTLS` default): the target is interpreted
  relative to the fitted asymptotes, so relative fraction 0.5 means
  halfway between `low` and `up` — which is exactly the mean-curve
  midpoint \mathrm{mid}. This is the configuration that matches the
  `bayesTLS` `target_surv = "relative"` setting and is what the
  benchmark uses (see
  [`vignette("comparing-to-bayesTLS")`](https://itchyshin.github.io/freqTLS/articles/comparing-to-bayesTLS.md)).
- **Absolute**: the target is an absolute survival probability,
  requiring p to lie strictly between `low` and `up`.

[`derive_lt()`](https://itchyshin.github.io/freqTLS/reference/derive_lt.md)
solves the selected mean curve for the duration at which survival
reaches its numeric absolute probability `p`, which must lie strictly
between `low` and `up`. At the relative midpoint, use
`p = (low + up) / 2`;
[`plot_tdt_curve()`](https://itchyshin.github.io/freqTLS/reference/plot_tdt_curve.md)
uses that midpoint by default and can plot another valid absolute `p`.
On the \log\_{10} d axis the relative-threshold crossing is the line
\log\_{10} d = \mathrm{mid}(T) = \log\_{10}(t\_\mathrm{ref}) - (T -
\mathrm{CTmax})/z, whose slope is -1/z — the classic log-linear thermal
death-time line.

\
`# Absolute 50% survival at three temperatures, in minutes`\
[`derive_lt`](https://itchyshin.github.io/freqTLS/reference/derive_lt.md)`(``fit``, p ``=`` ``0.5``, temp ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``35``, ``36``, ``37``)``)`\
`#> [1] 101.98811  57.33587  32.23319`

## The bridge to bayesTLS

For the matched constant-shape log-logistic configuration
(`temp_effects = "mid"`), `bayesTLS` parameterises the midpoint as a
line in temperature,

\mathrm{mid}(T) = b\_{\mathrm{mid,Intercept}} +
b\_{\mathrm{mid},T_c}\\(T - \bar T),

and reads the thermal sensitivity and critical thermal maximum off that
line:

z = -\frac{1}{b\_{\mathrm{mid},T_c}}, \qquad
\mathrm{CTmax}(t\_\mathrm{ref}) = \bar T +
\frac{\log\_{10}(t\_\mathrm{ref}) -
b\_{\mathrm{mid,Intercept}}}{b\_{\mathrm{mid},T_c}}.

Expanding the `freqTLS` midpoint as a line in T gives the inverse map:

\beta_1 = -\frac{1}{z}, \qquad \beta_0 = \log\_{10}(t\_\mathrm{ref}) +
\frac{\mathrm{CTmax} - \bar T}{z},

so

z = -\frac{1}{\beta_1}, \qquad \mathrm{CTmax} = \bar T +
\frac{\log\_{10}(t\_\mathrm{ref}) - \beta_0}{\beta_1}.

These are the midpoint-line identities used by `bayesTLS`. The
reparameterisation shares `(low, up, k)` and is smooth and invertible
while `z` is finite. Therefore a matched log-logistic, constant-shape,
relative-threshold likelihood has the same fitted curve under either
coordinate system. Current `bayesTLS` also offers direct CTmax/z
parameterisation and an absolute-threshold option; numerical comparisons
must still match data, formulas, bounds, threshold, and random-effect
structure. freqTLS’s distinct contribution is maximum-likelihood fitting
with direct profile-likelihood targets.

We can verify the bridge numerically without `bayesTLS`. Fit the
midpoint line directly from the model’s own predicted midpoints (linear
in T), then recover `CTmax` and `z` from the slope and intercept:

\
`Tbar`` ``<-`` `[`mean`](https://rdrr.io/r/base/mean.html)`(`[`c`](https://rdrr.io/r/base/c.html)`(``35``, ``37``)``)``               ``# any centring temperature works`\
`mids`` ``<-`` `[`predict`](https://rdrr.io/r/stats/predict.html)`(``fit``, `[`data.frame`](https://rdrr.io/r/base/data.frame.html)`(``temp ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``35``, ``37``)``, duration ``=`` ``60``)``, type ``=`` ``"midpoint"``)`\
`beta1`` ``<-`` `[`diff`](https://rdrr.io/r/base/diff.html)`(``mids``)`` ``/`` ``2``               ``# slope in T  (= -1/z)`\
`beta0`` ``<-`` ``mids``[``1``]`` ``-`` ``beta1`` ``*`` ``(``35`` ``-`` ``Tbar``)`` ``# intercept at T = Tbar`\
\
`z_recovered``     ``<-`` ``-``1`` ``/`` ``beta1`\
`ctmax_recovered`` ``<-`` ``Tbar`` ``+`` ``(`[`log10`](https://rdrr.io/r/base/Log.html)`(``fit``$``tref``)`` ``-`` ``beta0``)`` ``/`` ``beta1`\
\
[`stopifnot`](https://rdrr.io/r/base/stopifnot.html)`(`\
`  `[`isTRUE`](https://rdrr.io/r/base/Logic.html)`(`[`all.equal`](https://rdrr.io/r/base/all.equal.html)`(`[`unname`](https://rdrr.io/r/base/unname.html)`(``ctmax_recovered``)``, `[`unname`](https://rdrr.io/r/base/unname.html)`(``ct``)``, tolerance ``=`` ``1e-10``)``)``,`\
`  `[`isTRUE`](https://rdrr.io/r/base/Logic.html)`(`[`all.equal`](https://rdrr.io/r/base/all.equal.html)`(`[`unname`](https://rdrr.io/r/base/unname.html)`(``z_recovered``)``, `[`unname`](https://rdrr.io/r/base/unname.html)`(``zz``)``, tolerance ``=`` ``1e-10``)``)`\
`)`\
\
[`rbind`](https://rdrr.io/r/base/cbind.html)`(`\
`  fitted    ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``CTmax ``=`` ``ct``, z ``=`` ``zz``)``,`\
`  recovered ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``CTmax ``=`` ``ctmax_recovered``, z ``=`` ``z_recovered``)`\
`)`\
`#>              CTmax        z`\
`#> fitted    35.92586 3.998031`\
`#> recovered 35.92586 3.998031`

The recovered `CTmax` and `z` match the fitted values to numerical
precision, confirming that the direct parameterisation and the
`bayesTLS` line are two coordinate systems for the same curve.
Equivariance of the profile likelihood under this monotone map is why
the `z` interval equals \exp() of the internal `log_z` interval (see
[`vignette("profile-likelihood")`](https://itchyshin.github.io/freqTLS/articles/profile-likelihood.md)).
