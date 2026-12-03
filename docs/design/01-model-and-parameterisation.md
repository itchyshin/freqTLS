# Model and Parameterisation

This document is the authoritative record of the freqTLS model, its direct
`CTmax`/`z` parameterisation, the disjoint-bounds asymptotes, and the precise
scope of equivalence to the bayesTLS constant-shape model. Any change to the
parameterisation must update this file in the same commit (AGENTS.md design rule
3). Symbolic statements are verified against the bayesTLS source at HEAD
(2026-06-16); see `docs/design/90-bayesTLS-critique.md` for the cited
file:line references.

## Thermal-survival mean curves

Let `logd = log10(duration)`, `eta = k (logd - mid)`, and
`q = (p - low) / (up - low)`. The default mean curve is the descending
four-parameter log-logistic:

```
p = low + (up - low) / (1 + exp(k * (logd - mid))),   k = exp(logk).
```

`low` is the lower asymptote (survival at long exposures), `up` is the upper
asymptote (survival at short exposures), `k > 0` is curve-specific steepness,
and `mid` is the midpoint on the `log10(duration)` scale. Survival is high at
short durations and falls toward `low` at long durations. Optional mean curves
are selected with `fit_tls(curve = ...)`:

| Curve | Normalized survival `q(eta)` | Inverse `eta(q)` |
| --- | --- | --- |
| `loglogistic` | `plogis(-eta)` | `-qlogis(q)` |
| `lognormal` | `pnorm(-eta)` | `-qnorm(q)` |
| `weibull1` | `exp(-log(2) exp(eta))` | `log(-log(q)/log(2))` |
| `weibull2` | `1 - exp(-log(2) exp(-eta))` | `-log(-log(1-q)/log(2))` |

Every curve uses `mid` at exactly half way between `low` and `up`. The
response likelihood is independent of the selected mean curve. The symbol
`k` is not numerically interchangeable across curves: each family has its own
normalized midpoint slope.

## bayesTLS constant-shape midpoint

In the bayesTLS constant-shape configuration (`temp_effects = "mid"`), the
midpoint is linear in temperature:

```
mid(T) = b_mid_Intercept + b_mid_temp_c * (T - Tbar),
```

with `Tbar` the centring temperature. bayesTLS then reads the thermal sensitivity
and the critical thermal maximum off this line (bayesTLS `fit_4pl.R:88-94`,
`extract_tdt.R:89-90,144-146`):

```
z = -1 / b_mid_temp_c,
CTmax(tref) = Tbar + (log10(tref) - b_mid_Intercept) / b_mid_temp_c.
```

## freqTLS direct reparameterisation

freqTLS makes `CTmax` and `log_z` the coordinates. With `z_i = exp(eta_logz_i)`
and `CT_i = X_CT_i . beta_CT`,

```
mid_i = log10(tref) - (T_i - CT_i) / z_i.
```

So the temperature enters the midpoint directly through `CTmax` and `z`. The
shape parameters `low`, `up`, `k` are shared across observations by default;
the formula interface may instead give them supported fixed designs, with the
intercept-only default unchanged (see `docs/dev-log/decisions.md`, 2026-06-17).

## Equivalence (same likelihood, same MLE)

Expanding the freqTLS midpoint as a linear function of `T`:

```
mid_i = [log10(tref) + (CT_i - Tbar) / z_i] + [-1 / z_i] * (T_i - Tbar),
```

so, when the common temperature slope is negative (`beta1 < 0`), the bayesTLS
coefficients are

```
beta1 = -1 / z,   beta0 = log10(tref) + (CT - Tbar) / z,
```

and inverting,

```
z = -1 / beta1,   CT = Tbar + (log10(tref) - beta0) / beta1,
```

which is the bayesTLS map. With the same likelihood and bounds, this smooth
reparameterisation gives the freqTLS and bayesTLS constant-shape models the
same fitted curve and maximum-likelihood estimate on their common domain when
`curve = "loglogistic"`. Log-normal and Weibull fits preserve the direct
`CTmax`/`z` midpoint interpretation but use different mean models and are
outside this equivalence claim. It
does not imply equal Bayesian posteriors under independently specified priors.
`CTmax` and `z` are freqTLS coordinates and can be profiled directly. Profile
ordinates agree at corresponding `z` and `log_z` coordinates, and the `z`
interval is `exp()` of the `log_z` interval.

## Disjoint-bounds asymptotes

freqTLS parameterises the asymptotes with the bayesTLS `compute_4pl_bounds()`
recipe: the feasible band `[lower, upper]` (default `[0, 1]`) is split at its
midpoint, and `low` and `up` each map an unconstrained coefficient onto one half,
so `up > low` is guaranteed without a hard constraint:

```
low = low_min + low_w * plogis(beta_low)   # lower half-band
up  = up_min  + up_w  * plogis(beta_up)    # upper half-band
```

`low` is confined below the midpoint and `up` above it (the bands meet, with a
tiny separating gap, at the midpoint), so any `(beta_low, beta_up)` gives a valid
ordered pair `lower < low < up < upper`. This adopts the bayesTLS disjoint-bounds
choice (`low < midpoint < up`), so the two packages share the asymptote contract
exactly. (Earlier freqTLS builds used a nested gap
`up = low + (1 - low) * plogis(beta_gap)`; P1 switched to disjoint bounds; see
`docs/dev-log/decisions.md`.) Under disjoint bounds `up` has its own coordinate
`beta_up`; freqTLS nonetheless uses the Wald/delta interval for `up` because its
profile path is not yet wired for `beta_up`. See
`docs/design/04-profile-likelihood.md`.

The fit facade accepts a custom ordered `bounds = c(lower, upper)` inside
`[0, 1]`; the bayesTLS-compatible `lower` and `upper` arguments set those
endpoints separately and cannot be combined with custom `bounds`. The default
remains `c(0, 1)`. `fixed_low` and `fixed_up` can hold
constant natural-scale asymptotes at exact values, including 0 and 1. A fixed
lower asymptote must remain below the estimated upper band, and a fixed upper
asymptote must remain above the estimated lower band, so `low < up` holds over
the full parameter space. Fixing both gives a 2PL curve. Fixed asymptotes cannot
vary by predictor or random effect. These options are follow-up development and
do not alter the frozen 0.2.0 comparator configuration.

## Internal coordinates and links

| Natural parameter | Internal coordinate | Link |
| --- | --- | --- |
| `low` | `beta_low` | logit (`plogis`), onto the lower half-band |
| `up` | `beta_up` | logit (`plogis`), onto the upper half-band |
| `k` | `beta_logk` | log |
| `CTmax` (per group) | `beta_CT[g]` | identity |
| `z` (per group) | `beta_logz[g]` | log |
| `phi` (beta-binomial) | `log_phi` | log |

Positive parameters (`k`, `z`, `phi`) use a log internal scale; `low` and `up`
each use a logit onto their half-band. This keeps the optimiser unconstrained and
the gradients finite.

## Groups

With a grouping factor, the design matrices are `model.matrix(~ 0 + group)` for
both `CTmax` and `log_z`, so each group `g` has its own direct `CTmax_g` and
`z_g` (both profile-able), with shared `low`, `up`, `k`. Contrasts
`dCTmax:A-B` and `dlog_z:A-B` use the written direction, group A minus group B,
and are obtained by reference-plus-contrast recoding; the thermal-sensitivity
ratio is `z_A / z_B = exp(dlog_z:A-B)`.

The formula interface may specify multiple additive independent random
intercepts on `CTmax`, for example `(1 | plant) + (1 | meas_day)`. Each term
contributes its own zero-mean Gaussian deviation and standard deviation to
`CT_i`; the other supported coordinates (`log_z`, `low`, `log_k`) accept one
random-intercept grouping factor each. No correlations among these deviations
are estimated. The Snow-gum comparator keeps its documented plant-only grouping;
multiple-term behavior is assessed with synthetic crossed data.

### Absolute thresholds with temperature-varying shapes

When a shape formula depends on temperature, an absolute target is not a closed
form transform of `CTmax` and `z`. At duration `d`, the reported temperature is
the unique solution inside the observed temperature range to

```
survival(T, d) = low(T) + (up(T) - low(T)) *
  F_curve(k(T) * (log10(d) - mid(T))) = target_surv.
```

The implementation scans the bounded interval on a 201-point grid and applies
`uniroot()` only when it detects one crossing. `F_curve` is the normalized
descending kernel defined above. Crossings closer than the grid
spacing may not be distinguished. `derive_ctmax()` permits explicit bounds;
`extract_tdt()` uses the fitted observed temperature range and retains unusable
bootstrap inversions as `NA`, with requested/converged counts in its metadata.
For an absolute `T_crit` at damage-rate floor `r`, the corresponding exposure is
`d = 60 * 100 / r` minutes, so the same fitted survival function is inverted at
that duration. This reduces to the closed-form one-hour expression when shapes
are constant. Relative thresholds still use the midpoint and require no shape
inversion.

### Heat-injury input units and compatibility names

`predict_heat_injury()` expects minute-valued trace time by default. Both
`fit_4pl()` and direct `fit_tls()` fits use minutes. A supplied `trace_unit`
converts hours, seconds, or days to minutes before forward-Euler integration.
The deterministic
predictor also accepts `bayesTLS`-style `target_surv = "relative"` and
`target_surv = "absolute"` labels, `T_c`, `irreversible_mortality`, and
`repair_pars` aliases. Bayesian repair parameters use uppercase names and
`r_ref` in doses per hour; freqTLS maps these to its parameter names and converts
the rate to doses per minute. Repair remains an external scenario input, not a
fitted model component.

## Time unit (R-UNITS)

`standardize_data()` converts duration to minutes, and `tref` is always in
minutes, so `CTmax` is the critical thermal maximum at that minute-valued
reference. When omitted, freqTLS uses `tref = 60` (one hour). An explicit
numeric reference is never converted: `tref = 1` is deliberately CTmax at one
minute. Bare formula/column data must already express duration in minutes. When
calling bayesTLS for the benchmark, pin the matching `t_ref`/`time_multiplier`
so the two implementations agree on the unit. The unit and `tref` are surfaced
in `print()`.
