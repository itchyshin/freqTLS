#!/bin/bash
#SBATCH --job-name=freqtls-cov-build
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --time=00:45:00
set -euo pipefail
: "${FREQTLS_COVERAGE_ROOT:?Set persistent candidate root}"
: "${FREQTLS_COVERAGE_OUT:?Set persistent full-output path}"
: "${FREQTLS_COVERAGE_SHA:?Set frozen candidate SHA}"
cd "$FREQTLS_COVERAGE_ROOT"
test -d /project
test "$(git rev-parse HEAD)" = "$FREQTLS_COVERAGE_SHA"
test -z "$(git status --porcelain)"
RECEIPT="${FREQTLS_COVERAGE_OUT}.prebuild.txt"
hash_file() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print $1}'
  else
    shasum -a 256 "$1" | awk '{print $1}'
  fi
}
if [[ "${FREQTLS_COVERAGE_MODE:-fresh}" == "resume" ]]; then
  BUILT_DLL="src/freqTLS${DYN_LIB_EXT:-.so}"
  [[ -f "$RECEIPT" && -f "$BUILT_DLL" ]] || {
    echo "Resume requires the original prebuild receipt and persistent DLL." >&2
    exit 2
  }
  DLL_SHA=$(sed -n 's/^dll_sha256=//p' "$RECEIPT")
  BUILT_SHA=$(hash_file "$BUILT_DLL")
  export FREQTLS_PREBUILD_DLL_SHA="$DLL_SHA"
  export FREQTLS_COVERAGE_RECEIPT="$RECEIPT"
  RECEIPT_OK=$(Rscript --vanilla -e 'source("tools/interval-coverage-checks.R"); cat(coverage_prebuild_receipt_valid(readLines(Sys.getenv("FREQTLS_COVERAGE_RECEIPT")), Sys.getenv("FREQTLS_COVERAGE_SHA"), getwd(), Sys.getenv("FREQTLS_PREBUILD_DLL_SHA")))')
  [[ "$DLL_SHA" == "$BUILT_SHA" && "$RECEIPT_OK" == "TRUE" ]] || {
    echo "Resume DLL or receipt differs from the original runtime; use a new output path." >&2
    exit 2
  }
  echo "COVERAGE_PREBUILD_REUSED sha=$DLL_SHA"
  exit 0
fi
export R_LIBS_USER="${R_LIBS_USER:?Set the pinned R library path}"
export FREQTLS_COVERAGE_PREBUILD_RECEIPT="$RECEIPT"
Rscript --vanilla -e 'pkgload::load_all(".", compile = TRUE, quiet = TRUE); hash <- function(p) { h <- Sys.which("sha256sum"); s <- Sys.which("shasum"); if (nzchar(h)) { cmd <- h; a <- p } else { cmd <- s; a <- c("-a", "256", p) }; stopifnot(nzchar(cmd)); z <- system2(cmd, a, stdout=TRUE); strsplit(z[[1L]], "[[:space:]]+")[[1L]][[1L]] }; p <- getLoadedDLLs()[["freqTLS"]][["path"]]; d <- hash(p); built <- file.path("src", paste0("freqTLS", .Platform$dynlib.ext)); stopifnot(grepl("^[0-9a-f]{64}$", d), file.exists(built), identical(d, hash(built))); writeLines(c(paste0("candidate_sha=", Sys.getenv("FREQTLS_COVERAGE_SHA")), paste0("dll_sha256=", d), paste0("root=", getwd())), Sys.getenv("FREQTLS_COVERAGE_PREBUILD_RECEIPT"))'
DLL_SHA=$(sed -n 's/^dll_sha256=//p' "${FREQTLS_COVERAGE_OUT}.prebuild.txt")
test "${#DLL_SHA}" -eq 64
echo "COVERAGE_PREBUILD_OK sha=$DLL_SHA"
