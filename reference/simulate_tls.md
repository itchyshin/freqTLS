# Simulate survival-count data from a thermal-load-sensitivity model

`simulate_tls()` computes survival probabilities on a grid of
temperatures, exposure durations, and replicates from a
thermal-load-sensitivity model. It draws binomial or beta-binomial
counts or Beta proportions from the selected mean curve. The `truth`
attribute records the parameters used.

## Usage

``` r
simulate_tls(
  temps = seq(30, 42, by = 2),
  times = c(30, 60, 120, 240, 480),
  reps = 3,
  n = 20,
  low = 0.02,
  up = 0.98,
  k = 5,
  CTmax = 36,
  z = 4,
  phi = NULL,
  family = c("binomial", "beta_binomial", "beta"),
  group = NULL,
  re_sd = NULL,
  re_sd_z = NULL,
  re_sd_low = NULL,
  re_sd_logk = NULL,
  n_re_groups = NULL,
  re_group_name = "group",
  tref = 60,
  seed = NULL,
  curve = "loglogistic",
  re_cor = NULL,
  re_rho = 0,
  re_sd_ind = 0,
  re_sd_z_ind = 0,
  re_rho_ind = 0
)
```

## Arguments

- temps:

  Numeric vector of assay temperatures (degrees C).

- times:

  Numeric vector of exposure durations in minutes.

- reps:

  Number of replicate observations per temperature-by-duration cell (per
  group).

- n:

  Number of individuals per observation (binomial size).

- low, up:

  Lower and upper survival asymptotes (`0 <= low < up <= 1`). A scalar
  (shared) or, for a grouped simulation, one value per group.

- k:

  Steepness of the logistic on the `log10(duration)` scale (`k > 0`). A
  scalar (shared) or, for a grouped simulation, one value per group. Its
  scale is curve-specific when `curve` is not `"loglogistic"`.

- CTmax:

  Critical thermal maximum at `tref`. A scalar (ungrouped) or, for a
  grouped simulation, a vector with one value per group.

- z:

  Thermal sensitivity (`z > 0`). A scalar or, when grouped, a vector
  with one value per group.

- phi:

  Dispersion (sum of Beta shapes); `NULL` for the binomial family.
  Required when `family = "beta_binomial"` or `family = "beta"`.

- family:

  One of `"binomial"`, `"beta_binomial"`, or `"beta"` (a continuous
  proportion returned in a `prop` column).

- group:

  Optional **atomic** vector of group labels (character, factor, or
  numeric). When supplied, `CTmax` and `z` must each be either a single
  scalar (shared across groups) or a vector with one value per
  *distinct* group level, in the order the levels first appear. Passing
  a list (for example `group = list(A = list(CTmax = 34))`) is an error:
  use the parallel vector API instead, e.g.
  `simulate_tls(group = c("A", "B"), CTmax = c(34, 38), z = c(3, 5))`.

- re_sd:

  Optional standard deviation of a **random intercept on `CTmax`**.
  Supply `n_re_groups` or a matrix in `re_cor` to define the groups.
  Each group's data use `CTmax_g = CTmax + b_g`. Without a matrix, the
  `b_g` have standard deviation `re_sd` and are independent across
  groups. This is the data-generating analogue of
  `CTmax ~ 1 + (1 | group)`. `CTmax` and `z` must be scalars and `group`
  must be omitted. The realised deviations are returned in
  `attr(data, "truth")$b`.

- re_sd_z:

  Optional standard deviation of a **random intercept on `log(z)`**.
  Each group's data use `z_g = exp(log(z) + c_g)`. This is the
  data-generating analogue of `log_z ~ 1 + (1 | group)`. The deviations
  can share a grouping with the `CTmax` deviations. Their realised
  values are returned in `attr(data, "truth")$b_logz`.

- re_sd_low, re_sd_logk:

  Optional standard deviations of **random intercepts on the lower
  asymptote `low` (logit scale)** and on the steepness **`log(k)`** —
  the shape-coordinate analogues of `re_sd` / `re_sd_z`
  (`low_g = plogis(qlogis(low) + d_g)`, `k_g = exp(log(k) + e_g)`; `up`
  tracks `low` by a fixed head-room fraction). The simulator can
  generate these deviations alongside `re_sd` / `re_sd_z`; realised
  deviations are in `attr(, "truth")$b_low` / `$b_logk`.

- n_re_groups:

  Number of random-effect groups. Adds a group column even when all
  deviations are zero. Defaults to the size of `re_cor` when a matrix is
  supplied.

- re_group_name:

  Name of the random grouping column (default `"group"`). When the
  matrix supplies no group labels, this name prefixes the numbered group
  levels.

- tref:

  Reference time at which `CTmax` is defined, in minutes. The default is
  `60`, with durations `c(30, 60, 120, 240, 480)`.

- seed:

  Optional integer seed for reproducibility.

- curve:

  Mean-survival curve: `"loglogistic"` (default), `"lognormal"`,
  `"weibull1"`, or `"weibull2"`.

- re_cor:

  Optional positive semidefinite correlation or covariance matrix among
  groups for the `CTmax` and `log(z)` deviations. Its dimensions
  determine the number of groups and its row names, when given,
  determine their labels. A diagonal entry other than one scales that
  group's variance. For existing calls, a scalar `re_cor` is accepted
  with a message directing users to `re_rho`.

- re_rho:

  Correlation between a group's deviations on `CTmax` and `log(z)`, from
  -1 to 1. Defaults to zero.

- re_sd_ind, re_sd_z_ind, re_rho_ind:

  Standard deviations for `CTmax` and `log(z)` and their within-group
  correlation for the independent deviations added to the
  matrix-correlated deviations. Require a matrix in `re_cor` when
  nonzero. These arguments control simulation.

## Value

A base `data.frame` with the group column first when grouped, followed
by `temp`, `duration`, and survival probability `p`. The count families
add `total` and `survived`. The Beta family adds `prop`. Rows are
ordered by group, temperature, duration, and replicate, using their
input order. The `truth` attribute records the data-generating
parameters. For random groups it includes total deviations `b` and
`b_logz`, their matrix-correlated components `b_cor` and `b_logz_cor`,
and their additive independent components `b_ind` and `b_logz_ind`.

## Details

### The `phi` convention

For the beta-binomial family, `phi` is the **sum of the Beta shape
parameters**. For each observation the simulator draws
`prob <- rbeta(1, p * phi, (1 - p) * phi)`, then
`rbinom(1, size = n, prob = prob)`. The Beta mean is `p` and its
variance is `p (1 - p) / (phi + 1)`, so **larger `phi` means less
overdispersion** and the binomial is recovered as `phi -> Inf`. This
matches the engine's parameterisation in
[`beta_binomial_tls()`](https://itchyshin.github.io/freqTLS/reference/tls_family.md).

## Examples

``` r
d <- simulate_tls(family = "binomial", CTmax = 36, z = 4, seed = 1)
head(d)
#>   temp duration         p total survived
#> 1   30       30 0.9798821    20       20
#> 2   30       30 0.9798821    20       19
#> 3   30       30 0.9798821    20       20
#> 4   30       60 0.9794693    20       19
#> 5   30       60 0.9794693    20       19
#> 6   30       60 0.9794693    20       20
attr(d, "truth")$CTmax
#> [1] 36
```
