# Covariance recovery simulation

This maintainer check follows ADEMP from [Morris, White and Crowther (2019)](https://doi.org/10.1002/sim.8086) and the reporting items of [Williams et al. (2024)](https://doi.org/10.1111/2041-210X.14415).

## A — Aims

Check whether the formula API recovers population CTmax and z and delivers calibrated 95% profile intervals in two informative designs with a known covariance matrix. Describe what happens with fewer groups as a separate stress check.

## D — Data-generating mechanism

For each replicate, sample independent group-effect vectors
$b_{CT} \sim N(0, 0.85^2 A)$ and $b_{log_z} \sim N(0, 0.21^2 A)$.
Group $j$ has $CTmax_j = 36 + b_{CT,j}$ and
$z_j = \exp(\log(4) + b_{log_z,j})$. The separate scales give marginal
variances of 0.7225 and 0.0441 because every diagonal element of $A$ is 1.
The nonidentity matrix uses $A_{ij} = 0.45^{|i-j|}$, with labels
`sp01` onward.

In each group the design crosses seven temperatures (30–42 °C in 2 °C steps)
with seven durations (7.5–480 min, doubling each step). Each cell has 36
trials with an independent binomial draw conditional on the group effects.
The default log-logistic 4PL uses $mid = \log_{10}(60) + (CTmax_j-T)/z_j$
and survival probability

$$
p = 0.07 + (0.94-0.07)\,\mathrm{logit}^{-1}(-4.8[\log_{10}(duration)-mid]).
$$

The design places short and long exposures around the survival transition
while leaving observations near both asymptotes.

| Scenario | Groups | Covariance | Replicates |
|---|---:|---|---:|
| identity | 48 | Identity | 200 |
| nonidentity | 48 | AR(1), correlation 0.45 between adjacent groups | 200 |
| small | 6 | AR(1), correlation 0.45 between adjacent groups | 30 |

The approved 200 replicates per primary scenario give a coverage Monte Carlo
standard error of 0.0154 at 95% coverage. The 30-replicate stress check is
descriptive.

## E — Estimands

CTmax is the population critical thermal maximum at the 60-minute reference
time. The population z is the change in temperature associated with a
tenfold change in exposure duration for the group with zero random effect
on log_z. Compare the fit's fixed CTmax and z to 36 °C and 4 °C per decade.
Compare the squared fitted group-effect standard deviations to 0.7225 for
CTmax and 0.0441 for log_z. Shared shape targets are low = 0.07, up = 0.94
and k = 4.8. The binomial fit has no phi parameter.

## M — Methods

Use the standard `simulate_tls()` binomial generator with supplied group-level
CTmax and z. Fit via `fit_tls()` with a separate covariance-scaled random
intercept on CTmax and log_z. Use `confint(method = "profile", fallback = FALSE)`
for each population target. This experiment checks the generating model fit with
a known covariance matrix. The matched bayesTLS comparison is a separate check.
See [the freqTLS profile design](../../docs/design/04-profile-likelihood.md) for
the interval calculation.

## P — Performance measures

A fit qualifies for bias and variance recovery when the optimizer reports
code zero, the Hessian is positive definite, the log likelihood and all
target estimates are finite, and the group-effect scales are positive. A
replicate is usable when the fit qualifies and both profiles return a
finite, ordered interval with method `profile` and status `ok`. Coverage
for each target counts its valid covering intervals divided by every
scheduled replicate. A valid interval for either target counts even when
the other target fails.

For each primary scenario require usability of at least 0.95, absolute bias
strictly below 0.25 °C for CTmax and 0.4 °C per decade for z, and observed
coverage in [0.90, 0.99] for each 95% profile interval. Report bias as the
mean fitted minus generating value, with Monte Carlo SE given by the
standard deviation of the errors divided by the square root of the
qualifying fit count. For proportions use the binomial Monte Carlo SE
`sqrt(p * (1 - p) / n)`, where `n` is the scheduled replicate count.
Report elapsed times and their Monte Carlo SE among recorded attempts.
Checkpoints retain fit and interval errors, warnings, and statuses by
stage, including warnings from otherwise qualifying attempts.

| # | Williams reporting item | Evidence |
|---:|---|---|
| 1 | Aims | A above |
| 2 | Data generation and replication | D above |
| 3 | Targets | E above |
| 4 | Statistical method | M above |
| 5 | Performance measures | P above |
| 6 | Software and versions | Installed package fingerprint and R session record |
| 7 | Data-generation code | Driver |
| 8 | Summary code | Driver |
| 9 | Worked example | Standalone smoke command below |
| 10 | Performance table | Summary command after checkpoint collection |
| 11 | Monte Carlo uncertainty | Summary command and P above |

## Running and resuming

From the repository root, run the standalone smoke with any installed
freqTLS that provides the group-level `simulate_tls()` API. It takes about
one second on the development Mac and uses no model fits.

```sh
Rscript --vanilla scripts/simulations/freqtls130-covariance-smoke.R
```

For a local candidate pilot, point `R_LIBS` to the installed candidate
library. Use an output directory on a filesystem with hard links and supply
the source identity used to build that library. Use a separate output
directory for a different source, installed build or driver revision. The
following commands illustrate one replicate in each primary scenario.

```sh
OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 R_LIBS=/path/to/candidate/library \
  Rscript --vanilla scripts/simulations/freqtls130-covariance.R \
  run /path/to/pilot-output identity 1 1 candidate-source-id
OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 R_LIBS=/path/to/candidate/library \
  Rscript --vanilla scripts/simulations/freqtls130-covariance.R \
  run /path/to/pilot-output nonidentity 1 1 candidate-source-id
Rscript --vanilla scripts/simulations/freqtls130-covariance.R \
  summary /path/to/pilot-output
```

For the full study, assign each process a disjoint inclusive range within
a scenario. For example, `identity 1 10` and `identity 11 20` write to
the same output directory. Repeating a command resumes its range from
the existing checkpoints. A recorded numerical failure counts as an
attempt and is preserved. The manifest records the source identity, the
driver hash, hashes of the installed package files and the initial R
session. Retain the manifest and all replicate RDS files with the summary.
Partial primary summaries report `incomplete`. The full study needs a
wall-time estimate from an exact-candidate pilot before scheduling.
