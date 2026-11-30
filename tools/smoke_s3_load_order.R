#!/usr/bin/env Rscript

# Check S3 dispatch from fresh R sessions using the explicitly named local
# package sources. Pass both roots so the smoke is independent of the caller's
# working directory.
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 2L) stop("Supply freqTLS and bayesTLS source directories.")
freq_source <- normalizePath(args[[1L]], mustWork = TRUE)
bayes_source <- normalizePath(args[[2L]], mustWork = TRUE)

child <- paste0(
  "args <- commandArgs(TRUE); order <- args[[1]]; ",
  "if (order == 'bayesTLS-first') { ",
  "pkgload::load_all(args[[2]], attach=TRUE, quiet=TRUE); ",
  "pkgload::load_all(args[[3]], attach=TRUE, quiet=TRUE) } else { ",
  "pkgload::load_all(args[[3]], attach=TRUE, quiet=TRUE); ",
  "pkgload::load_all(args[[2]], attach=TRUE, quiet=TRUE) }; ",
  "freq <- structure(list(summary=data.frame(quantity='CTmax', median=36, ",
  "lower=35, upper=37), meta=list(mode='relative', params='CTmax', ",
  "method='wald', pdHess=TRUE)), class=c('freq_tls_summary','tls','list')); ",
  "bayes <- structure(list(summary=data.frame(quantity='CTmax', median=36, ",
  "lower=35, upper=37), meta=list(mode='relative', params='CTmax')), ",
  "class=c('tls','list')); ",
  "a <- capture.output(print(freq)); b <- capture.output(print(bayes)); ",
  "stopifnot(any(grepl('pdHess', a)), any(grepl('<tls>', b))); ",
  "cat('LOAD_ORDER_OK\\n')"
)

for (order in c("bayesTLS-first", "freqTLS-first")) {
  output <- system2(file.path(R.home("bin"), "Rscript"),
                    c("--vanilla", "-e", shQuote(child), shQuote(order),
                      shQuote(bayes_source), shQuote(freq_source)),
                    stdout = TRUE, stderr = TRUE)
  status <- attr(output, "status")
  cat(paste(output, collapse = "\n"), "\n")
  if (!is.null(status) && status != 0L)
    stop("Fresh-session load-order smoke failed: ", order)
  if (!any(grepl("LOAD_ORDER_OK", output, fixed = TRUE)))
    stop("Fresh-session load-order smoke did not emit its success marker: ", order)
}
cat("S3_LOAD_ORDER_SMOKE_OK\n")
