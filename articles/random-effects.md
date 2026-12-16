# Random effects: hierarchical thermal tolerance

This vignette is for a thermal biologist whose survival assays are
**grouped**: colonies, clutches, populations, tanks, or broods. It shows
how to model between-group variation without spending a fixed
coefficient on every group. That is exactly what a **random intercept**
does: it treats the per-group deviations as draws from a Gaussian,
estimates a single between-group standard deviation, and **shrinks**
each group’s estimate toward the overall mean (partial pooling). In
`freqTLS` a random intercept is available on the thermal-tolerance
midpoint `CTmax`, the thermal-sensitivity `log_z`, and the shape
coordinates `low` and `log_k`. `CTmax` accepts multiple additive
independent grouping terms, such as
`CTmax ~ 1 + (1 | plant) + (1 | meas_day)`.

``` r

library(freqTLS)
#> freqTLS 1.4.0
#> Please cite: Noble DWA, Arnold PA, Nakagawa S & Pottier P (2026) A flexible
#>   modelling framework for estimating thermal tolerance and sensitivity.
#>   bioRxiv. doi:10.64898/2026.07.16.738378
#> Run  citation("freqTLS")  for all entries.
#> 
#> Tutorial & online vignette: https://itchyshin.github.io/freqTLS/
```

## Fixed groups vs. a random intercept

With a handful of well-sampled groups you can give each its own
**fixed** `CTmax` (`CTmax ~ group`, see
[`vignette("freqTLS")`](https://itchyshin.github.io/freqTLS/articles/freqTLS.md)).
With many groups, or when you regard groups as a sample from a
population, a **random intercept** `CTmax ~ 1 + (1 | group)` is the
better tool: it costs one variance parameter instead of one coefficient
per group, and the group estimates borrow strength from each other. The
deviations `b_g ~ N(0, sigma_CTmax^2)` are integrated out by `TMB`’s
Laplace approximation; `sigma_CTmax` is estimated by marginal maximum
likelihood. A formula without `(1 | group)` uses the ordinary
fixed-effects objective. Adding `(1 | group)` is not a no-op: it adds
and integrates a group-level Gaussian block, even when its fitted
variance is near zero.

## Crossed plant and measurement-day effects

For assays that sample plants across measurement days, the scientific
question may be whether thermal tolerance varies among plants and
whether some days shift all observations. This simulated design includes
both crossed grouping columns and fits additive independent random
intercepts. `CTmax` is the critical thermal maximum at reference time
`tref`. Here, exposure duration is in minutes and `tref = 60` gives a
one-hour `CTmax`. Thermal sensitivity `z` is the change in temperature
in degrees Celsius per tenfold change in exposure duration. The model
idea comes from the bayesTLS framework introduced by Noble, Arnold,
Nakagawa and Pottier; this example shows the crossed random-intercept
extension in freqTLS. The simulated lower and upper survival asymptotes
are 0.04 and 0.96.

``` r

set.seed(81)
crossed <- expand.grid(
  plant = factor(sprintf("P%02d", 1:12)),
  meas_day = factor(sprintf("D%02d", 1:8)),
  temp = c(33, 35, 37, 39),
  duration = c(30, 60, 120, 240),
  KEEP.OUT.ATTRS = FALSE
)
crossed$ctmax_i <- 36 + rnorm(12, 0, 0.8)[crossed$plant] +
  rnorm(8, 0, 0.35)[crossed$meas_day]
mid <- log10(60) - (crossed$temp - crossed$ctmax_i) / 4
crossed$prob <- 0.04 + 0.92 * plogis(-5 * (log10(crossed$duration) - mid))
crossed$total <- 12L
crossed$survived <- rbinom(nrow(crossed), crossed$total, crossed$prob)

crossed_fit <- fit_tls(
  tls_bf(survived | trials(total) ~ time(duration) + temp(temp),
         CTmax ~ 1 + (1 | plant) + (1 | meas_day)),
  data = crossed, family = "binomial", tref = 60, quiet = TRUE
)
check_tls(crossed_fit)
crossed_fit$estimates[
  crossed_fit$estimates$parameter %in% c("CTmax", "sigma_CTmax:plant",
                                          "sigma_CTmax:meas_day"),
  c("parameter", "estimate", "std.error")
]
#>              parameter   estimate std.error
#> 4                CTmax 35.8410603 0.2218653
#> 6    sigma_CTmax:plant  0.6732177 0.1394959
#> 7 sigma_CTmax:meas_day  0.2910934 0.0790797
```

Population prediction sets both random intercepts to zero. Conditional
prediction adds the fitted plant and day deviations, so `newdata` must
contain both grouping columns:

``` r

new_crossed <- data.frame(
  temp = 36, duration = 60,
  plant = as.character(crossed$plant[1]),
  meas_day = as.character(crossed$meas_day[1])
)
crossed_predictions <- data.frame(
  prediction = c("population", "plant and day conditional"),
  survival = c(
    predict(crossed_fit, new_crossed, type = "survival", re.form = "population"),
    predict(crossed_fit, new_crossed, type = "survival", re.form = "conditional")
  )
)
crossed_predictions
#>                  prediction  survival
#> 1                population 0.4564985
#> 2 plant and day conditional 0.2294591
```

At 36 °C for 60 minutes, the population curve predicts 46% survival with
both deviations set to zero. For plant P01 on day D01, the two fitted
deviations give a prediction of 23% at the same temperature and
duration.

These terms assume independent plant and day deviations; they do not
estimate a plant-by-day interaction or correlation between grouping
factors. Real studies need enough independent plants and days to
estimate both variance components.

## A random intercept on CTmax

We simulate 14 colonies whose `CTmax` varies with a between-colony SD of
1.5 °C, then fit a single random intercept. The simulated exposures span
0.5 to 8 minutes and `tref = 1` gives `CTmax` at one minute.

``` r

set.seed(1)
d <- simulate_tls(family = "binomial", CTmax = 36, z = 4,
                  times = c(0.5, 1, 2, 4, 8), tref = 1,
                  re_sd = 1.5, n_re_groups = 14, re_group_name = "colony", seed = 1)
fit <- fit_tls(
  tls_bf(survived | trials(total) ~ time(duration) + temp(temp),
         CTmax ~ 1 + (1 | colony)),
  data = d, family = "binomial", tref = 1, quiet = TRUE)

# The estimates table carries the population CTmax / z and the between-colony SD.
est <- fit$estimates
est[est$parameter %in% c("CTmax", "z", "sigma_CTmax"),
    c("parameter", "estimate", "std.error")]
#>     parameter  estimate  std.error
#> 4       CTmax 36.010947 0.38977872
#> 5           z  3.952015 0.05042902
#> 6 sigma_CTmax  1.454802 0.27579903
```

`sigma_CTmax` is the estimated between-colony standard deviation of
`CTmax`, in °C; it is directly interpretable on the thermal-tolerance
scale. It is a maximum- likelihood variance component and can be weakly
identified with few groups. The table reports results from the package’s
earlier recovery study. Repository maintainers can regenerate that study
with the source-only `data-raw/re-recovery-study.R` script, which is not
installed:

| n groups | mean sigma_CTmax | rel. bias | CTmax 95% coverage |
|---------:|-----------------:|----------:|-------------------:|
|        3 |            1.044 |    -0.304 |              0.740 |
|        5 |            1.199 |    -0.200 |              0.853 |
|        8 |            1.352 |    -0.099 |              0.893 |
|       14 |            1.430 |    -0.047 |              0.933 |
|       30 |            1.448 |    -0.035 |              0.920 |

Random-intercept recovery vs number of groups (true sigma_CTmax = 1.5;
150 sims/cell). The ML SD and fixed-effect CTmax Wald coverage are shown
for this simulation design. {.table}

The table describes one simulation design and the Wald interval. A
separate binomial random-intercept comparison found substantial
undercoverage at three groups across the evaluated methods. Treat
variance estimates and interval limits cautiously with few groups. The
`sigma_CTmax` estimate is the model’s between-group standard deviation.

The conditional modes (BLUPs), each colony’s shrunken deviation from the
population `CTmax`, come from
[`ranef()`](https://itchyshin.github.io/freqTLS/reference/ranef.md):

``` r

head(ranef(fit), 4)
#> # A tibble: 4 × 4
#>   group   term  estimate std.error
#>   <chr>   <chr>    <dbl>     <dbl>
#> 1 colony1 CTmax   -0.906     0.396
#> 2 colony2 CTmax    0.160     0.396
#> 3 colony3 CTmax   -1.29      0.396
#> 4 colony4 CTmax    2.41      0.396
```

Prediction distinguishes the population curve from an observed colony’s
conditional curve. Population predictions set the random intercept to
zero; conditional predictions add the fitted BLUP and require the
grouping column in `newdata`:

``` r

colony_1 <- as.character(ranef(fit)$group[1])
new_colony <- data.frame(temp = 36, duration = 2, colony = colony_1)
data.frame(
  target = c("population", "colony"),
  survival = c(
    predict(fit, new_colony, re.form = "population"),
    predict(fit, new_colony, re.form = "conditional")
  )
)
#>       target   survival
#> 1 population 0.19888224
#> 2     colony 0.08525094
```

Calling [`predict()`](https://rdrr.io/r/stats/predict.html) without
`re.form` on a random-effects fit warns and returns the population
prediction. An unseen group cannot receive an estimated BLUP, so
conditional prediction stops and points to `re.form = "population"`.

[`confint()`](https://rdrr.io/r/stats/confint.html) routes uncertainty
by target. It gives a positive, log-scale Wald interval for
`sigma_CTmax`. It profiles the population `CTmax` under the random
effect, re-running the Laplace approximation at each grid point, so this
is slower than a fixed-effects profile. If that fixed-effect profile
does not close, the default fallback is Wald; request
`method = "bootstrap"` to redraw the random effects and refit the full
model instead.

``` r

suppressMessages(confint(fit, "sigma_CTmax", method = "wald"))[
  , c("parameter", "conf.low", "conf.high")]
#> # A tibble: 1 × 3
#>   parameter   conf.low conf.high
#>   <chr>          <dbl>     <dbl>
#> 1 sigma_CTmax     1.00      2.11
suppressMessages(confint(fit, "CTmax", method = "profile", npoints = 8))[
  , c("parameter", "conf.low", "conf.high", "method")]
#> # A tibble: 1 × 4
#>   parameter conf.low conf.high method 
#>   <chr>        <dbl>     <dbl> <chr>  
#> 1 CTmax         35.2      36.8 profile
```

The Confidence Eye always uses Wald intervals for a random-effects fit,
even when `method = "profile"` is requested, because a profile eye would
re-run the Laplace approximation at every grid point for every row. Use
`confint(fit, method = "profile")` for fixed-effect profiles or
`confint(fit, method = "bootstrap")` for random-effects-aware bootstrap
intervals. The eye remains a confidence-interval display, never a
posterior.

``` r

suppressMessages(plot_confidence_eye(fit, parm = "CTmax")) +
  ggplot2::labs(subtitle = "Population CTmax, Wald interval", caption = NULL)
```

![A pale lens spans the population CTmax Wald confidence interval around
a hollow estimate near 36 degrees
Celsius.](random-effects_files/figure-html/eye-1.png)

The lens spans the 95% Wald confidence interval for population CTmax at
one minute. The hollow circle marks the estimate in degrees Celsius.

## Random effects on sensitivity and curve shape

The same `(1 | group)` syntax works on `log_z` (thermal sensitivity) and
on the shape coordinates `low` (the lower, long-exposure asymptote) and
`log_k` (the steepness). One nuance matters: because `z`, `low`, and `k`
are modelled on transformed scales, their variance components live on
those scales: `sigma_logz` is a standard deviation on `log(z)`,
`sigma_low` on `logit((low - low_min) / low_w)`, and `sigma_logk` on
`log(k)`. Here `low_min` and `low_w` are the lower endpoint and width of
the fitted band for `low`. For independent intercepts, a
one-standard-deviation increase in `log_z` multiplies `z` by
`exp(sigma_logz)`.

``` r

set.seed(2)
dz <- simulate_tls(family = "binomial", CTmax = 36, z = 4,
                   times = c(30, 60, 120, 240, 480), tref = 60,
                   re_sd_z = 0.3, n_re_groups = 14, re_group_name = "colony", seed = 2)
fit_z <- fit_tls(
  tls_bf(survived | trials(total) ~ time(duration) + temp(temp),
         log_z ~ 1 + (1 | colony)),
  data = dz, family = "binomial", tref = 60, quiet = TRUE)
sg <- fit_z$estimates$estimate[fit_z$estimates$parameter == "sigma_logz"]
c(sigma_logz = round(sg, 3),
  approx_fold_spread_in_z = round(exp(sg), 3))
#>              sigma_logz approx_fold_spread_in_z 
#>                   0.265                   1.303
```

The upper asymptote `up` can have fixed predictors and a delta-method
confidence interval. If the scientific model requires group-level random
variation in `up`, use a model that supports that term.

## Combining random effects, and what is out of scope

You can place random intercepts on more than one coordinate. When two or
more share the **same** grouping factor, `freqTLS` fits them as
**independent** variances (all cross-correlations forced to zero) and
warns:

``` r

set.seed(3)
db <- simulate_tls(family = "binomial", CTmax = 36, z = 4,
                   times = c(30, 60, 120, 240, 480), tref = 60,
                   re_sd = 1.2, re_sd_z = 0.3, n_re_groups = 14, re_group_name = "colony", seed = 3)
# Both random intercepts on the same `colony` grouping. This fits, but emits a
# warning that the two variances are independent (no correlation term); we pass
# `quiet = TRUE` to silence it here and discuss it below.
fit_both <- fit_tls(
  tls_bf(survived | trials(total) ~ time(duration) + temp(temp),
         CTmax ~ 1 + (1 | colony), log_z ~ 1 + (1 | colony)),
  data = db, family = "binomial", tref = 60, quiet = TRUE)
fit_both$estimates$parameter[grepl("^sigma", fit_both$estimates$parameter)]
#> [1] "sigma_CTmax" "sigma_logz"
```

The model estimates a separate variance for each coordinate. If the
scientific question requires estimating correlation between `CTmax` and
`log_z` deviations, use a model that supports cross-coordinate
correlation. The known covariance example below addresses relatedness
among species within each coordinate.

## Related species with a supplied covariance matrix

Use a covariance matrix when the design gives you information about how
the species are related. The fitted deviations then borrow information
among species according to that matrix. Here we simulate a simple matrix
whose entries decline with distance in a sequence of 12 species. For a
real phylogenetic analysis, supply a matrix derived from the study tree
with the species names used in the observations.

``` r

set.seed(812)
species <- sprintf("species_%02d", seq_len(12))
distance <- abs(outer(seq_along(species), seq_along(species), "-"))
A <- 0.5 ^ distance
dimnames(A) <- list(species, species)
L <- t(chol(A))
b_ct <- drop(L %*% rnorm(length(species), sd = 0.9))
b_logz <- drop(L %*% rnorm(length(species), sd = 0.2))

related <- expand.grid(
  species = species, temp = seq(30, 42, by = 3),
  duration = c(15, 30, 60, 120, 240, 480)
)
i <- match(related$species, species)
ct <- 36 + b_ct[i]
z <- 4 * exp(b_logz[i])
eta <- 5 * (log10(related$duration / 60) + (related$temp - ct) / z)
related$total <- 48L
related$survived <- rbinom(nrow(related), related$total, 0.04 + 0.92 * plogis(-eta))

related_fit <- fit_tls(
  tls_bf(
    survived | trials(total) ~ time(duration) + temp(temp),
    CTmax ~ 1 + (1 | gr(species, cov = A)),
    log_z ~ 1 + (1 | gr(species, cov = A))
  ),
  data = related, family = "binomial", tref = 60,
  data2 = list(A = A), quiet = TRUE
)
check_tls(related_fit)
```

The matrix describes covariance **among species within each term**. The
fit estimates one multiplier for `CTmax` and one for `log_z`. With a
unit diagonal, each multiplier is the group-level standard deviation on
its coordinate scale. With a different diagonal, the group standard
deviation is the multiplier times the square root of its diagonal entry.
Inspect the fit diagnostics before interpreting either estimate. The
numerical example uses independent draws for the two coordinates, and
the fitted model uses that same independence assumption.

``` r

scenarios <- data.frame(
  species = species[1:3], temp = 36, duration = 60
)
data.frame(
  species = scenarios$species,
  population = predict(related_fit, scenarios, re.form = "population"),
  conditional = predict(related_fit, scenarios, re.form = "conditional")
)
#>      species population conditional
#> 1 species_01  0.3688667   0.1565632
#> 2 species_02  0.3688667   0.4514769
#> 3 species_03  0.3688667   0.2955867
```

Conditional predictions use fitted effects for species present in the
model. Use population predictions for species without a fitted effect.

## The likelihood view of shrinkage

A Gaussian random effect is a distributional model for the latent group
deviations, not a prior placed on the reported population parameters.
Its conditional modes (BLUPs) have an empirical-Bayes interpretation and
shrink toward zero. The fixed effects and variance components are
estimated by marginal maximum likelihood, and their intervals are
profile-likelihood intervals for fixed-effect coordinates, log-scale
Wald intervals for variance components, or parametric-bootstrap
intervals when explicitly requested; they are not credible intervals.
That is the same complementary stance the rest of `freqTLS` takes toward
`bayesTLS` (see
[`vignette("frequentist-and-bayesian")`](https://itchyshin.github.io/freqTLS/articles/frequentist-and-bayesian.md)):
the random effect buys you partial pooling without committing to priors
on the parameters you report.
