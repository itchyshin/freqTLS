#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 2 || $# -gt 6 ]]; then
  echo "Usage: $0 /project/.../freqTLS /project/.../coverage.rds [shards=48] [concurrency=16] [fresh|resume=fresh] [estimate=3h]" >&2
  exit 2
fi
ROOT=$(cd "$1" && pwd -P)
OUT=$(python3 -c 'import os,sys; print(os.path.abspath(os.path.expanduser(sys.argv[1])))' "$2")
SHARDS=${3:-48}
CONCURRENCY=${4:-16}
MODE=${5:-fresh}
ESTIMATE=${6:-}
[[ "$SHARDS" =~ ^[1-9][0-9]*$ && "$CONCURRENCY" =~ ^[1-9][0-9]*$ ]] || { echo "Shard and concurrency values must be positive integers." >&2; exit 2; }
(( SHARDS >= 2 )) || { echo "Array mode requires at least 2 shards; use the serial runner for one shard." >&2; exit 2; }
[[ "$ROOT" == /project/* ]] || { echo "Candidate source root must be on persistent /project storage." >&2; exit 2; }
[[ "$OUT" == /project/* ]] || { echo "Study output must be on persistent /project storage." >&2; exit 2; }
[[ "$OUT" != "$ROOT"/* ]] || { echo "Study outputs must remain outside the package tree." >&2; exit 2; }
[[ "${OUT##*.}" == rds ]] || { echo "Full output path must end in .rds." >&2; exit 2; }
(( SHARDS <= 999 && CONCURRENCY <= SHARDS && CONCURRENCY <= 48 )) || { echo "Use 2..999 shards and concurrency no greater than 48." >&2; exit 2; }
[[ "$MODE" == fresh || "$MODE" == resume ]] || { echo "Mode must be fresh or resume." >&2; exit 2; }
[[ "$ESTIMATE" =~ ^[1-9][0-9]*(s|m|h|d)$ ]] || { echo "Supply a grounded sim_meter estimate such as 90m or 3h after the Totoro pre-run." >&2; exit 2; }
[[ -z "$(git -C "$ROOT" status --porcelain)" ]] || { echo "Candidate root must be clean." >&2; exit 2; }
SHA=$(git -C "$ROOT" rev-parse HEAD)
test -f "$ROOT/data-raw/re-interval-coverage-study.R"
test -f "$ROOT/tools/slurm/coverage-prebuild.sbatch"
mkdir -p "$(dirname "$OUT")"
if [[ "$MODE" == fresh ]]; then
  [[ ! -e "$OUT" && ! -e "$OUT.checkpoint.rds" && ! -e "$OUT.prebuild.txt" ]] || { echo "Output or prebuild receipt already exists." >&2; exit 2; }
  for ((i=1; i<=SHARDS; i++)); do
    SHARD=$(printf '%s.shard-%03d-of-%03d.rds' "${OUT%.rds}" "$i" "$SHARDS")
    [[ ! -e "$SHARD" && ! -e "$SHARD.checkpoint.rds" && ! -e "$SHARD.lock" ]] || { echo "Existing shard output/checkpoint/lock found: $SHARD" >&2; exit 2; }
  done
else
  [[ ! -e "$OUT" ]] || { echo "A merged result already exists; choose a new output path after reviewing it." >&2; exit 2; }
  [[ -f "$OUT.prebuild.txt" ]] || { echo "Resume requires the original prebuild receipt." >&2; exit 2; }
  grep -Fx "candidate_sha=$SHA" "$OUT.prebuild.txt" >/dev/null || { echo "Prebuild receipt belongs to another candidate." >&2; exit 2; }
  grep -Fx "root=$ROOT" "$OUT.prebuild.txt" >/dev/null || { echo "Prebuild receipt belongs to another source root." >&2; exit 2; }
fi
: "${R_LIBS_USER:?Set R_LIBS_USER to the pinned DRAC library}"
cd "$ROOT"

export FREQTLS_COVERAGE_ROOT="$ROOT" FREQTLS_COVERAGE_OUT="$OUT"
export FREQTLS_COVERAGE_SHA="$SHA" FREQTLS_COVERAGE_SHARDS="$SHARDS"
export FREQTLS_COVERAGE_MODE="$MODE"
BUILD=$(sbatch --parsable --output="${OUT}.build-%j.out" \
  --export=ALL tools/slurm/coverage-prebuild.sbatch)
ARRAY=$(sbatch --parsable --dependency="afterok:$BUILD" \
  --array="1-${SHARDS}%${CONCURRENCY}" --output="${OUT}.%A_%a.out" \
  --export=ALL \
  tools/slurm/coverage-array-task.sbatch)
MERGE=$(sbatch --parsable --dependency="afterok:$ARRAY" \
  --output="${OUT}.merge-%j.out" --export=ALL \
  tools/slurm/coverage-array-merge.sbatch)
printf 'COVERAGE_ARRAY_SUBMITTED mode=%s build=%s array=%s merge=%s candidate=%s shards=%s concurrency=%s\n' \
  "$MODE" "$BUILD" "$ARRAY" "$MERGE" "$SHA" "$SHARDS" "$CONCURRENCY"
SHARD_WIDTH=$(printf '%03d' "$SHARDS")
PATTERN="$(basename "${OUT%.rds}").shard-[0-9][0-9][0-9]-of-${SHARD_WIDTH}.rds"
printf 'SIM_METER_CMD=python3 ~/shinichi-brain/tools/sim_meter.py add --name freqtls-interval-coverage-%q --host cluster --slurm %q --dir %q --pattern %q --total %q --estimate %q\n' \
  "$ARRAY" "$ARRAY" "$(dirname "$OUT")" "$PATTERN" "$SHARDS" "$ESTIMATE"
