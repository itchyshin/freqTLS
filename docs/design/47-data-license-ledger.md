# Data Licence and Redistribution Ledger

This ledger is the CRAN release gate for every file under `data/` and
`inst/extdata/`. It records provenance at the component level because the
licence on an upstream package does not override a more specific licence on a
dataset. `SHIP` means the file may enter the CRAN source tarball with the stated
attribution. `BLOCK` means it must be excluded until the named condition is
resolved. Generated summaries inherit restrictions from their input data.

The release manager must regenerate this inventory from
`find data -maxdepth 1 -name '*.rda'` and `find inst/extdata -type f` before each
submission. Any unlisted file is a release blocker.

## Package datasets (`data/*.rda`)

| Component | Source | Rights holder | Licence / permission | Transformation | Package consumer | CRAN verdict |
| --- | --- | --- | --- | --- | --- | --- |
| `data/aphid_tdt.rda` | Li et al. (2023), Dryad `10.5061/dryad.mcvdnck4j`; source `inst/extdata/data_lethal_TDT_aphid.csv` | Li, Chen, Jorgensen, Overgaard, Renault, Colinet, and Ma | CC0 1.0; attribution requested as scholarly practice | Relabel species; type columns; derive heat/cold branch; no rows dropped | `data(aphid_tdt)` and aphid case study | **SHIP**; retain dataset citation |
| `data/dsuzukii.rda` | Orsted et al. (2024), Zenodo `10.5281/zenodo.10821572`; source `inst/extdata/data_multitrait_TDT_drosophila_suzukii.csv` | Orsted, Willot, Olsen, Kongsgaard, and Overgaard | CC BY 4.0 | Type and reorder columns; no rows dropped; retain `t_coma` and `prod` | mortality uses `dead`; awake/coma counts use `is.na(t_coma)`; censored-time and hurdle-productivity analyses remain unsupported | **SHIP** with attribution and change notice |
| `data/zebrafish_o2.rda` | Saruhashi et al. (2026), Zenodo `10.5281/zenodo.20075355`; source `inst/extdata/data_lethal_TDT_zebrafish_oxygen.csv` | Stefane Saruhashi | CC BY 4.0 | Relabel ploidy and oxygen treatments; type and select columns; no rows dropped | oxygen-gradient case study | **SHIP** with attribution and change notice |
| `data/snowgum_psii.rda` | bayesTLS 1.3.0 data component, from Arnold et al. (2026), Zenodo `10.5281/zenodo.21403347` and authors' source revision `f90e84415561db67445802dde98bd7274893ae7c`. SHA-256 `20fd38c0dca50e29723b409371d60146197064641c9b51c579cf926d21e89864` | Pieter A. Arnold | MIT, with full notice in `inst/COPYRIGHTS` | 394 complete Eucalyptus observations with final / initial at most one, copied byte-for-byte from bayesTLS 1.3.0 and matching the July supplement object | Snow-gum PSII case study and exact-data tests | **SHIP** with MIT notice and source attribution |

## Raw and derived external data (`inst/extdata/**`)

| Component | Source | Rights holder | Licence / permission | Transformation | Package consumer | CRAN verdict |
| --- | --- | --- | --- | --- | --- | --- |
| `inst/extdata/data_lethal_TDT_aphid.csv` | Li et al. (2023), Dryad `10.5061/dryad.mcvdnck4j` | Li et al. | CC0 1.0 | Vendored `surv.txt`-derived CSV; model-ready copy relabels/types columns | builds `data/aphid_tdt.rda` | **SHIP**; retain citation |
| `inst/extdata/data_lethal_TDT_zebrafish_oxygen.csv` | Saruhashi et al. (2026), Zenodo `10.5281/zenodo.20075355` | Stefane Saruhashi | CC BY 4.0 | Vendored source sheet; downstream relabelling and column selection | builds `data/zebrafish_o2.rda` | **SHIP** with attribution and change notice |
| `inst/extdata/data_multitrait_TDT_drosophila_suzukii.csv` | Orsted et al. (2024), Zenodo `10.5281/zenodo.10821572`, `all_data_long_R3.csv` | Orsted et al. | CC BY 4.0 | Vendored long-form source; downstream type/order normalization | builds `data/dsuzukii.rda`; mortality and aggregated awake/coma count analyses are active, while censored-time and hurdle-productivity analyses are unsupported | **SHIP** with attribution and change notice |

## Maintainer-generated result caches (`inst/extdata/*.rds`)

| Component | Source | Rights holder | Licence / permission | Transformation | Package consumer | CRAN verdict |
| --- | --- | --- | --- | --- | --- | --- |
| `inst/extdata/canonical_bayesTLS_cache.rds` | Totoro refits of the six locked canonical analysis units using bayesTLS 1.0.0 at commit `76510412e06c594c96894a1baba1f0e1a34a5aea`; published-file SHA-256 `3b04bb161250abb1628e3018ff25648984b7c6a4131272e6e9c0557b15c3b2f0` | freqTLS maintainers for the compilation; source-data holders retain rights in inputs | Package-generated summaries with source attribution; the historical Snow-gum input was used with Pieter A. Arnold's recorded permission under CC BY-NC 4.0 | Curated posterior medians, intervals, provenance and diagnostics only; raw fits remain local | active `comparing-to-bayesTLS` article and cache-integrity tests | **SHIP** with source-specific attribution and historical Snow-gum provenance |
| `data-raw/results/beta_binomial_phi_results.rds` | `data-raw/beta-binomial-phi-study.R`; simulated parameter-recovery study | freqTLS maintainers | GPL (>= 3) as package-generated evidence | Aggregate simulated coverage and dispersion summaries with metadata | retained generated evidence; no active article consumes it | **BUILD-EXCLUDED** |
| `inst/extdata/calibration_results.rds` | `data-raw/calibration-study.R`; simulated calibration study | freqTLS maintainers | GPL (>= 3) as package-generated evidence | Aggregate coverage/width results by calibration cell | `vignettes/frequentist-and-bayesian.Rmd` | **SHIP** |
| `inst/extdata/coverage_results.rds` | `data-raw/coverage-study.R`; simulated profile-likelihood coverage study | freqTLS maintainers | GPL (>= 3) as package-generated evidence | Store metadata, coverage summaries, and available raw simulation results | `vignettes/profile-likelihood.Rmd` | **SHIP** |
| `data-raw/results/performance_results.rds` | `data-raw/performance-study.R`; simulated speed, accuracy, and coverage study | freqTLS maintainers | GPL (>= 3) as package-generated evidence | Aggregate timing, bias/RMSE, and interval coverage with metadata | retained generated evidence; no active article consumes it | **BUILD-EXCLUDED** |
| `inst/extdata/re_recovery_results.rds` | `data-raw/re-recovery-study.R`; simulated random-effect recovery study | freqTLS maintainers | GPL (>= 3) as package-generated evidence | Aggregate recovery across numbers of grouping levels with metadata | `vignettes/random-effects.Rmd` | **SHIP** |

## Build-excluded licensing-pending material

| Component | Source and terms | Release treatment |
| --- | --- | --- |
| `data-raw/licensing-pending/snowgum/snowgum_psii.rda` | Source/provenance copy of the installed development object; Arnold et al. (2026), `10.64898/2026.04.09.717599`; **CC BY-NC 4.0** | Build-excluded provenance copy. The installed data are sourced independently from the byte-identical MIT-licensed object listed above. |
| `data-raw/licensing-pending/snowgum/data_function_PSII_TDT_snowgum.csv` | Arnold et al. (2026), Experiment 1; **CC BY-NC 4.0** | Not installed or consumed by package code. |
| `data-raw/licensing-pending/snowgum/data_function_PSII_TDT_snowgum_glasshouse.csv` | Exact file-level holder statement and standalone grant not recorded; conservatively treated under the snow-gum restriction | Not installed; provenance and compatible permission are required before use. |
| `data-raw/licensing-pending/snowgum/case-study-leaf-psii.Rmd` | Analysis source derived from the restricted snow-gum data | Not built or linked by pkgdown. |
| `data-raw/licensing-pending/kristineberg/kristineberg_sea_temp_hourly.csv.gz` | University of Gothenburg / Sven Loven Centre; no explicit redistribution licence found | Not installed; written redistribution terms required before restoration. |
| `data-raw/licensing-pending/kristineberg/README.md` | Maintainer provenance note for the adjacent extract | Retained with the blocked data, outside the package build. |
| `data-raw/licensing-pending/environmental-traces/data_temp_trace_aphid_summer2016.csv` | Open-Meteo Historical Weather API / ERA5-derived extract; a complete primary redistribution chain for every underlying provider was not recorded | Not installed or consumed; compatible primary terms or written permission are required before restoration. |
| `data-raw/licensing-pending/environmental-traces/orsted_2024/orsted2024_nichemapr_rennes_2018_hourly.csv.gz` | Orsted et al. (2024) Zenodo `10.5281/zenodo.10821572` NicheMapR/NCEP-derived output; the workflow licence does not alone establish redistribution authority for the derived environmental values | Not installed or consumed; compatible underlying-data terms or written permission are required before restoration. |

## Closed packaging actions

1. Snow-gum raw files remain in the build-excluded licensing-pending tree. The
   installed data come from the MIT-licensed bayesTLS 1.3.0 distribution.
   Comparator summaries retain the provenance of the identical July input.
2. The retired legacy cache is excluded from the source archive. Its provenance
   can be recovered from prior release commits.
3. The Kristineberg extract and provenance note were moved to the same
   build-excluded tree.
4. The two unused environmental traces were moved out of `inst/extdata/` because
   their complete underlying-data redistribution chains were not established.
5. The final source-tarball inventory must confirm that no build-excluded raw
   path is included. The installed `data/snowgum_psii.rda` is the deliberate,
   documented separately licensed teaching dataset.

The release manager should preserve copies outside the CRAN package if these
materials are needed for private validation or manuscript reproduction. Their
exclusion is a packaging decision, not deletion of research provenance.
