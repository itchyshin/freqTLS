#!/bin/bash
#SBATCH --job-name=freqtls-cov
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --time=18:00:00
set -euo pipefail
: "${FREQTLS_COVERAGE_ROOT:?}"
: "${FREQTLS_COVERAGE_OUT:?}"
: "${FREQTLS_COVERAGE_SHA:?}"
cd "$FREQTLS_COVERAGE_ROOT"
test "$(git rev-parse HEAD)" = "$FREQTLS_COVERAGE_SHA"
test -z "$(git status --porcelain)"
RECEIPT="${FREQTLS_COVERAGE_OUT}.prebuild.txt"
grep -Fx "candidate_sha=$FREQTLS_COVERAGE_SHA" "$RECEIPT"
DLL_SHA=$(sed -n 's/^dll_sha256=//p' "$RECEIPT")
test "${#DLL_SHA}" -eq 64
export R_LIBS_USER="${R_LIBS_USER:?}"
export FREQTLS_PREBUILT=1
export FREQTLS_PREBUILT_DLL_SHA256="$DLL_SHA"
export FREQTLS_INTERVAL_COVERAGE_OUT="$FREQTLS_COVERAGE_OUT"
SHARD_OUT=$(Rscript --vanilla -e 'source("tools/interval-coverage-checks.R"); cat(coverage_shard_output_path(Sys.getenv("FREQTLS_COVERAGE_OUT"), as.integer(Sys.getenv("SLURM_ARRAY_TASK_ID")), as.integer(Sys.getenv("FREQTLS_COVERAGE_SHARDS"))))')
RESUME=()
if [[ -f "${SHARD_OUT}.checkpoint.rds" ]]; then RESUME=(--resume); fi
Rscript --vanilla data-raw/re-interval-coverage-study.R full --approved \
  "${RESUME[@]}" --shard-index "$SLURM_ARRAY_TASK_ID" \
  --shard-count "$FREQTLS_COVERAGE_SHARDS"
