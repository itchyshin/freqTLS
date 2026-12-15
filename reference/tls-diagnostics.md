# Identifiability and data-adequacy diagnostics for thermal-load-sensitivity fits

Data-adequacy diagnostics check whether the assay supports a fitted
thermal curve. Profile diagnostics check whether a confidence interval
closes on both sides of the estimate.

## Details

All warnings use
[`cli::cli_warn()`](https://cli.r-lib.org/reference/cli_abort.html) so
they can be caught with
[`withCallingHandlers()`](https://rdrr.io/r/base/conditions.html) /
[`tryCatch()`](https://rdrr.io/r/base/conditions.html) and silenced with
[`suppressWarnings()`](https://rdrr.io/r/base/warning.html).
