# Profile Likelihood

This document records the profile-likelihood algorithm, the per-target
transforms, and the 12 identifiability warnings. Any change to the algorithm,
targets, transforms, or warnings must update this file in the same commit
(AGENTS.md design rule 5). The implementation lives in `R/profile.R`,
`R/confint.R`, and `R/diagnostics.R`. The review checklist is the
`profile-ci-review` skill (Fisher).

## Algorithm (as implemented, Phase 3)

For a scalar target `psi`:

1. Fit the MLE, obtaining `(theta_hat, logLik_hat)`.
2. Fix the unconstrained internal coordinate that maps to `psi`; re-optimise the
   remaining coordinates to get the profile log-likelihood `logLik_p(psi)`.
3. Form the deviance `D(psi) = 2 * (logLik_hat - logLik_p(psi))`.
4. The confidence interval is `{psi : D(psi) <= qt(1 - alpha/2, df)^2}`, found by
   `uniroot` on each side of the MLE.
5. Transform the endpoints to the natural scale.

At the MLE, `|D| ~ 0` (checked to about `1e-4` in tests; the verification run
gives exactly `0`). The cutoff is the **squared Student-t quantile**
`qt(1 - alpha/2, df)^2` on `df = n - p` residual degrees of freedom (the
Bates–Watts profile-t cutoff), not `qchisq(level, 1)`; the two coincide as
`df -> Inf`. The interval is asymmetric in general, and freqTLS preserves the
asymmetry rather than symmetrising it.

`conf.status = "ok"` is reserved for a profile whose deviance is approximately
zero at the fitted estimate, whose grid refits all converged, whose sampled
curve is monotone on each side, and whose two endpoints closed. A non-zero
deviance at the fitted estimate returns `invalid_center` with unavailable
limits. A grid refit failure, an optimizer mismatch (negative deviance away
from the estimate), or a non-monotone curve receives its own status even when
finite central-crossing endpoints can be calculated. Such endpoints describe
the connected crossing around the estimate; they do not represent a possibly
disconnected confidence set. The profile plot caption repeats the status so an
irregular curve cannot appear to be a routine closed interval.

### Implementation choices (these differ from the draft above)

* **Map-refit, not `TMB::tmbprofile`.** Step 2 fixes the target coordinate with
  TMB's `map` mechanism (`factor(NA)` on that one slot of the corresponding
  `PARAMETER_VECTOR`) and re-optimises the rest with `nlminb` (BFGS fallback),
  warm-started at the fitted MLE. This is the single profile-NLL evaluator
  `D(theta)` reused for both the deviance curve (a grid) and the interval
  endpoints. It gives full control over the inner optimisation and a uniform path
  for the `up` and contrast special cases. The map-refit rebuilds the objective
  from the *clean* TMB inputs retained on the fit (`fit$tmb_inputs`), not from the
  mutated `obj$env` (whose mapped-out `log_phi` slot is length-0 and cannot be
  rebuilt directly).
* **Bracket-then-`uniroot` endpoints** (adapted from
  `drmTMB::R/profile.R:2314-2373`): step outward from the MLE along each
  direction (seeded from the curve grid when it already brackets, else
  geometrically with a curvature-scaled step) until `D` rises above the cutoff,
  then solve `D(theta) = cutoff` with `uniroot`. No bracket within the search
  means a non-closing side (warning 9) and the endpoint is returned `NA`.
* **`up` uses the delta-method Wald fallback.** Under disjoint bounds `up` already
  has its own coordinate `beta_up`, but the profile path is not yet wired for it
  (the work is symmetric with `low`); freqTLS takes the documented Wald/delta
  fallback meanwhile. `profile(fit, "up")` and
  `confint(fit, "up", method = "profile")` emit an informational message, return
  `interval_type = "wald"`, and carry `conf.status = "wald_fallback"`. The `up`
  row of `tidy_parameters(method = "profile")` is honestly labelled `"wald"`.
* **Contrasts are profiled by refitting on a treatment-coded design.** A
  `dCTmax:<a>-<b>` / `dlog_z:<a>-<b>` target rebuilds the objective with
  `model.matrix(~ relevel(group, b))`, so group `a`'s coefficient is exactly the
  written `a - b` contrast and can be profiled by the standard coordinate path. The
  refit starts nuisance coordinates at the stored MLE, then checks that the
  recoded objective reproduces the original likelihood within 1e-3 before it
  profiles. A failed check errors rather than defining a new center. The recoded
  `dCTmax` estimate equals `CTmax_a - CTmax_b` from the original fit to ~1e-4
  on the tested fixture.

## Targets and transforms

| Target | Profile on | Endpoint transform |
| --- | --- | --- |
| `z`, `z:grp` | `eta_logz[g]` | `exp` |
| `CTmax`, `CTmax:grp` | `beta_CT[g]` | identity |
| `low` | `beta_low` | `plogis` |
| `k` | `beta_logk` | `exp` |
| `phi` | `log_phi` | `exp` |
| `up` | re-root on the native `(up, low-fraction)` pair | identity (else Wald/delta) |
| contrasts `dCTmax`, `dlog_z` | reference + contrast recoding | identity (ratio `z = exp(dlog_z)`) |

`low` and `k` profiles are supported for shared coordinates and categorical
cell-mean designs. General continuous shape-regression coefficients are link
scale slopes, not response-scale `low` or `k` values; `profile()` rejects these
targets, while `confint()` reports their link-scale Wald intervals.

Because the profile is taken on the unconstrained coordinate and the endpoint is
then transformed by a monotone function, the interval is equivariant: the `z`
interval is `exp()` of the `log_z` interval. A test asserts `ci_z ==
exp(ci_log_z)` to about `1e-6`; this is the headline equivariance check.

`up` is the exception: under disjoint bounds it has its own coordinate `beta_up`,
but freqTLS does not yet profile it. The implemented Phase 3 takes the documented
Wald/delta fallback for `up` (see "Implementation choices" above); wiring a
`beta_up` profile is straightforward (it is symmetric with `low`) but not yet
done. The interval is therefore reported with `interval_type = "wald"` and a
message.

## The 12 identifiability diagnostics

The data-adequacy diagnostics (items 1-8) are surfaced by `check_tls()` on
request after fitting; several also warn during fitting. The profile-geometry
diagnostics (items 9-12) are emitted when `profile()` or `confint()` evaluates
the profile. These checks describe the fitted design and numerical result; they
do not guarantee identification or interval coverage.

1. Fewer than 3 temperatures.
2. Fewer than 3 durations (overall, and per temperature).
3. No mortality anywhere.
4. All mortality anywhere.
5. The mortality threshold is never crossed, checked within each fitted group
   as well as for an ungrouped fit. Opposing one-sided group designs do not
   count as a threshold crossing for either group.
6. An asymptote is never approached.
7. A fitted `CTmax` lies outside the assayed temperature range.
8. `phi` is at the binomial limit (beta-binomial collapsing to binomial).
9. The profile does not close (an open CI): warn "weakly identified -- consider
   bayesTLS or bootstrap" and set a `conf.status` marker (R-PROFILE).
   `confint(fallback = TRUE)` (the default) attempts a parametric-bootstrap
   interval for fixed-effects fits and uses Wald for random-effects fits;
   `fallback = FALSE` returns `NA` on the open side.
10. The profile deviance falls below zero away from the reported estimate:
    warn that a profile refit found a better likelihood, which may indicate a
    boundary or non-interior solution. Mark `optimizer_mismatch` and treat
    profile-t calibration as unreliable; this is an indirect diagnostic, not a
    direct boundary test.
11. The profile is non-monotone or multimodal: warn and mark the interval
    `non_monotone`.
12. Inner re-optimisation does not converge: warn and mark the interval
    `optimization_failed`, even if the remaining grid points yield endpoints.

## Ship stance

The profile gives fast, prior-free, asymmetry-respecting confidence intervals
when the MLE is interior and the data identify `psi`. For boundary asymptotes,
very sparse designs, overdispersion concentrated at zero, or weakly identified
random-effects fits, the profile may not close. freqTLS warns in that regime
and uses a fit-specific fallback. Fixed-effects fits attempt the parametric
bootstrap; random-effects fits route non-closing profiles to Wald. General
continuous shape coefficients and variance components use Wald intervals
without profile searches. A fallback can also be unavailable and return `NA`;
neither freqTLS nor bayesTLS guarantees a finite interval. freqTLS never claims
the profile is universally superior.

## Parametric bootstrap fallback

For fixed-effects fits, a non-closing profile or non-positive-definite Hessian
(`pdHess = FALSE`) makes `confint(method = "profile", fallback = TRUE)` (the
default) attempt a prior-free **parametric bootstrap** percentile interval. For
random-effects fits, non-closing profiles route to Wald; request
`confint(method = "bootstrap")` for random-effects-aware refits. The bootstrap
is also available directly through `confint(method = "bootstrap")`.
An `invalid_center` status is not sent to fallback: a non-zero deviance at the
fitted estimate shows that the profile refit does not reproduce the fitted
likelihood, and a bootstrap cannot resolve that inconsistency. It returns no
interval so the fit and profile implementation can be inspected.

The procedure regenerates responses at the *observed* design from the fitted
4PL (`p_fitted` from the compiled model): counts are drawn binomial or
beta-binomial per the fit's family and `phi`, while Beta fits redraw latent
proportions and apply each row's declared limit to create new censor flags. It
refits the model `nboot` times through the same retained TMB inputs the profile
uses (warm-started at the MLE), and takes the percentile interval of the
replicate estimates. Percentiles are taken on each
parameter's construction scale (`z`/`k`/`phi` on log, `low` on logit,
`CTmax`/`up` on identity) and back-transformed, so the bootstrap is exactly
equivariant in the same sense the profile is: the `z` interval equals `exp()` of
the `log_z` interval. For Beta censoring, both the response and censor flags
change between replicates while assay limits remain fixed. It is a prior-free
likelihood-path alternative to the prior-informed bayesTLS posterior interval.
No Stan and no model recompilation are involved. A target
with too few converged replicates returns `NA` with `conf.status =
"bootstrap_unstable"` rather than a fabricated bound.

Derived absolute-threshold bootstrap quantities have a separate inversion
status. A converged parameter draw is usable only when its fitted asymptotes
bracket the absolute target. With temperature-varying shapes, the draw must
also have one crossing detected by the 201-point bounded scan over the pooled
fitted temperature range; crossings closer than the grid spacing may not be
distinguished. Other draws remain in the returned draw table as `NA` with
`.valid = FALSE`. Percentile intervals are conditional on usable refits and are
withheld below 20 usable draws per fitted group. `extract_tdt()` reports
requested, usable, and unusable inversion counts in `meta$inversion_counts`.

The refits are independent, so `cores > 1` runs them in parallel via process
forking (`parallel::mclapply`; sequential fallback on Windows). The response
vectors are pre-drawn sequentially under `boot_seed` and the refits consume no
RNG, so the interval is identical for a given seed regardless of `cores`.

## Display

Profile intervals are displayed as Confidence Eyes (see
`docs/design/07-collaboration-and-site.md` and the `figure-visual-audit` skill).
A non-closing strict profile renders a hollow point with no lens, never a
fabricated interval shape. A bootstrap fallback interval renders as its own
distinctly coloured lens ("bootstrap interval"), so it is never mistaken for a
profile interval. The interval source (profile, Wald, or bootstrap) and the
transformation scale are exposed in the caption. freqTLS prose and figures use
"confidence" language and never "posterior" / "credible".
