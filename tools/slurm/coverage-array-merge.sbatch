#!/bin/bash
#SBATCH --job-name=freqtls-cov-merge
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --time=00:30:00
set -euo pipefail
: "${FREQTLS_COVERAGE_ROOT:?}"
: "${FREQTLS_COVERAGE_OUT:?}"
cd "$FREQTLS_COVERAGE_ROOT"
test "$(git rev-parse HEAD)" = "$FREQTLS_COVERAGE_SHA"
test -z "$(git status --porcelain)"
R_LIBS_USER="${R_LIBS_USER:?}" Rscript --vanilla \
  tools/merge-interval-coverage-shards.R \
  "$FREQTLS_COVERAGE_OUT" "$FREQTLS_COVERAGE_SHARDS" "$FREQTLS_COVERAGE_ROOT"
R_LIBS_USER="$R_LIBS_USER" Rscript --vanilla \
  tools/check-interval-coverage-results.R \
  "$FREQTLS_COVERAGE_OUT" "$FREQTLS_COVERAGE_SHA" "$FREQTLS_COVERAGE_ROOT"
