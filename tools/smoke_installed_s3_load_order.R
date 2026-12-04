#!/usr/bin/env Rscript

# Install the current freqTLS source into a temporary library, then check S3
# dispatch from fresh R processes in both load orders against bayesTLS source.
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L) {
  stop("Supply the bayesTLS source directory.")
}
freq_source <- normalizePath(".", mustWork = TRUE)
freq_library <- tempfile("freqTLS-installed-smoke-", tmpdir = tempdir())
dir.create(freq_library)
bayes_source <- normalizePath(args[[1L]], mustWork = TRUE)

install_output <- system2(
  file.path(R.home("bin"), "R"),
  c("CMD", "INSTALL", paste0("--library=", shQuote(freq_library)),
    shQuote(freq_source)),
  stdout = TRUE,
  stderr = TRUE
)
install_status <- attr(install_output, "status")
cat(paste(install_output, collapse = "\n"), "\n")
if (!is.null(install_status) && install_status != 0L) {
  stop("Could not install the current freqTLS source for the smoke test.")
}

child <- paste0(
  "args <- commandArgs(TRUE); order <- args[[1]]; ",
  "lib <- args[[2]]; bayes_source <- args[[3]]; ",
  "if (order == 'bayesTLS-first') { ",
  "pkgload::load_all(bayes_source, attach=TRUE, quiet=TRUE); ",
  "library(freqTLS, lib.loc=lib) } else { ",
  "library(freqTLS, lib.loc=lib); ",
  "pkgload::load_all(bayes_source, attach=TRUE, quiet=TRUE) }; ",
  "freq <- structure(list(summary=data.frame(quantity='CTmax', median=36, ",
  "lower=35, upper=37), meta=list(mode='relative', params='CTmax', ",
  "method='wald', pdHess=TRUE)), class=c('freq_tls_summary','tls','list')); ",
  "bayes <- structure(list(summary=data.frame(quantity='CTmax', median=36, ",
  "lower=35, upper=37), meta=list(mode='relative', params='CTmax')), ",
  "class=c('tls','list')); ",
  "a <- capture.output(print(freq)); b <- capture.output(print(bayes)); ",
  "stopifnot(any(grepl('pdHess', a)), any(grepl('<tls>', b))); ",
  "cat('INSTALLED_LOAD_ORDER_OK:', order, '\\n')"
)

for (order in c("bayesTLS-first", "freqTLS-first")) {
  output <- system2(
    file.path(R.home("bin"), "Rscript"),
    c("--vanilla", "-e", shQuote(child), shQuote(order),
      shQuote(freq_library), shQuote(bayes_source)),
    stdout = TRUE, stderr = TRUE
  )
  status <- attr(output, "status")
  cat(paste(output, collapse = "\n"), "\n")
  if (!is.null(status) && status != 0L) {
    stop("Installed-package load-order smoke failed: ", order)
  }
  marker <- paste0("INSTALLED_LOAD_ORDER_OK: ", order)
  if (!any(grepl(marker, output, fixed = TRUE))) {
    stop("Installed-package load-order smoke omitted marker: ", order)
  }
}
cat("INSTALLED_S3_LOAD_ORDER_SMOKE_OK\n")
