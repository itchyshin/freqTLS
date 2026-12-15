# Snow-gum retained PSII after heat exposure

Retained photosystem-II function for snow gum (*Eucalyptus pauciflora*)
leaf sections after a temperature x duration heat dose and either Dark
or Light recovery. `fvfm_prop` is post-exposure Fv/Fm divided by the
pre-exposure value. It is a continuous proportion, so the canonical
model uses the experimental Beta family rather than a count likelihood.

## Usage

``` r
snowgum_psii
```

## Format

A data frame with 394 rows and 8 variables:

- Temp:

  Assay temperature (degrees C).

- Time:

  Exposure duration (minutes).

- recovery:

  Recovery condition: `Dark` or `Light`.

- plant:

  Plant identifier for the CTmax random intercept.

- meas_day:

  Measurement-day identifier.

- initial_fvfm:

  Pre-exposure Fv/Fm.

- final_fvfm:

  Post-exposure Fv/Fm.

- fvfm_prop:

  Retained PSII proportion.

## Source

Arnold, Harris, Aitken, Hoek, Cook, Leigh, and Nicotra (2026),
[doi:10.64898/2026.04.09.717599](https://doi.org/10.64898/2026.04.09.717599)
. The 394-row object is redistributed from the MIT-licensed data
component of bayesTLS 1.3.0. The authors' source data and code are
archived at
[doi:10.5281/zenodo.21403347](https://doi.org/10.5281/zenodo.21403347) .
Retain the notice in `inst/COPYRIGHTS`.

## Details

Plant and recovery condition are part of the split-plot design. The
source excludes two incomplete or out-of-range observations. The example
treats retained proportions below an illustrative ratio-scale threshold
of 0.1 as censored.

## Examples

``` r
# \donttest{
std <- standardize_data(snowgum_psii, temp = "Temp", duration = "Time",
                        proportion = "fvfm_prop", duration_unit = "minutes",
                        detection_limit = 0.1)
#> Warning: standardize_data() clamped 1 of 394 finite proportion values into [0.001, 0.999] for the Beta likelihood. Check whether boundary values and this epsilon are scientifically appropriate.
wf <- fit_4pl(std, ctmax = ~ 0 + recovery + (1 | plant),
              z = ~ 0 + recovery, low = ~ 1, up = ~ 1, k = ~ 1,
              family = "beta", t_ref = 60, method = "wald", quiet = TRUE)
tls(wf, by = "recovery", lethal = FALSE, method = "wald")
#> <tls> z (relative-midpoint thermal sensitivity), CTmax at relative threshold (wald intervals, pdHess = TRUE)
#> CTmax reference duration: 60 minutes
#> # A tibble: 4 × 5
#>   recovery quantity median lower upper
#>   <fct>    <chr>     <dbl> <dbl> <dbl>
#> 1 Dark     z          4.12  3.69  4.60
#> 2 Dark     CTmax     45.8  45.4  46.2 
#> 3 Light    z          3.38  2.96  3.86
#> 4 Light    CTmax     44.6  44.2  45.0 
# }
```
