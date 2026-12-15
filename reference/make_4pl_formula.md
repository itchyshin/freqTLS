# Build a freqTLS 4PL formula from the direct CTmax/z interface

Translates the bayesTLS-style direct-mode arguments (`ctmax`, `z`, `up`,
`low`, `k`, `by`) into the engine's
[`tls_bf()`](https://itchyshin.github.io/freqTLS/reference/tls_bf.md)
`tls_formula` object. Supplying a `ctmax` and/or `z` formula is the
direct parameterisation. Alternatively, use `by` for a separate CTmax
and z at each observed combination of moderators. Omitted shapes then
have their own intercept and temperature slope in each observed
combination.

## Usage

``` r
make_4pl_formula(
  ctmax = NULL,
  z = NULL,
  up = NULL,
  low = NULL,
  k = NULL,
  by = NULL,
  family = "beta_binomial",
  temp_effects = NULL,
  random_effects = NULL
)
```

## Arguments

- ctmax, z, up, low, k:

  One-sided formulas (or `NULL`). `ctmax`/`z` set the CTmax and
  thermal-sensitivity structures. The formulas can have different fixed
  predictors. The `up`, `low`, and `k` formulas set the 4PL shape.
  Random intercepts are supported on `ctmax`, `z`, `low`, and `k`, but
  not `up`.

- by:

  Optional character vector of moderator column names. Use it in place
  of `ctmax` and `z` formulas. Explicit shape formulas still take
  precedence.

- family:

  `"beta_binomial"`, `"binomial"`, or `"beta"` (selects the response
  idiom: `n_surv | trials(n_total)` for counts, bare `survival` for the
  continuous-proportion beta family).

- temp_effects:

  For the midpoint shorthand, names of coordinates that vary with
  temperature. Include `"mid"` to estimate thermal sensitivity. For
  example, `"mid"` shares all three shapes across temperature. Omitted
  shapes named in the vector gain a `temp_c` slope. Explicit shape
  formulas and the `by` shorthand take precedence. Direct mode uses its
  formulas.

- random_effects:

  Optional character vector of midpoint random-intercept grouping
  columns or terms such as `"(1 | batch)"`. With shared z, these are
  expressed as CTmax random intercepts. In direct mode or with `by`, use
  an explicit `ctmax` formula to specify the desired variance structure.

## Value

A `tls_formula` object (as built by
[`tls_bf()`](https://itchyshin.github.io/freqTLS/reference/tls_bf.md)).

## Details

When `by` is omitted, the asymptotes and steepness (`up`, `low`, `k`)
default to **shared** (`~ 1`) so the temperature effect runs through the
midpoint (CTmax / z) only; pass an explicit formula to let a shape vary.
`ctmax` and `z` accept independent fixed-effect designs. Supported
random intercepts go inside the `ctmax`/`z`/`low`/`k` formulas; `up`
random effects are not supported. For example,
`ctmax = ~ 1 + (1 | batch)` keeps the same intercept-only fixed design
as the default `z = ~ 1` while adding a `CTmax` random intercept.

## See also

[`fit_4pl()`](https://itchyshin.github.io/freqTLS/reference/fit_4pl.md),
[`tls_bf()`](https://itchyshin.github.io/freqTLS/reference/tls_bf.md),
[`standardize_data()`](https://itchyshin.github.io/freqTLS/reference/standardize_data.md)

## Examples

``` r
make_4pl_formula()
#> <tls_formula>
#>   n_surv | trials(n_total) ~ time(duration) + temp(temp)
#>   low ~ 1
#>   up ~ 1
#>   log_k ~ 1
#>   CTmax ~ 1
#>   log_z ~ 1
make_4pl_formula(by = "population", family = "binomial")
#> <tls_formula>
#>   n_surv | trials(n_total) ~ time(duration) + temp(temp)
#>   low ~ 0 + tls_by_cells(population) + tls_by_cells(population):temp_c
#>   up ~ 0 + tls_by_cells(population) + tls_by_cells(population):temp_c
#>   log_k ~ 0 + tls_by_cells(population) + tls_by_cells(population):temp_c
#>   CTmax ~ 0 + tls_by_cells(population)
#>   log_z ~ 0 + tls_by_cells(population)
```
