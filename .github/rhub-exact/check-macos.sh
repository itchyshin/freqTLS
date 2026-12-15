#!/usr/bin/env bash
set -euo pipefail
archive="$PWD/.github/rhub-exact/freqTLS_1.4.0.tar.gz"
expected=$(cat .github/rhub-exact/archive.sha256)
source_commit=$(cat .github/rhub-exact/source.sha)
mkdir -p check
cd check
printf '%s  %s\n' "$expected" "$archive" > archive.sha256
shasum -a 256 -c archive.sha256
printf 'Candidate source: %s\n' "$source_commit"
if [[ "${1:-}" == "--verify-only" ]]; then
  exit 0
fi
{
  printf 'Candidate source: %s\n' "$source_commit"
  R --version
  R CMD config CXX
} | tee environment.log
set +e
R CMD check --as-cran --run-donttest --no-manual "$archive" 2>&1 | tee console.log
check_status=${PIPESTATUS[0]}
set -e
printf 'R CMD check exit status: %s\n' "$check_status" | tee -a environment.log
tail -n 45 freqTLS.Rcheck/00check.log
grep -m 2 -E 'clang.*profile_tls.cpp|clang version' freqTLS.Rcheck/00install.out || true
test "$check_status" -eq 0
grep -Eq '^Status: (OK|[0-9]+ NOTEs?)$' freqTLS.Rcheck/00check.log
