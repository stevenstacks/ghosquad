#!/usr/bin/env bash
# Runs every test_* function in tests/test_*.sh, each in a subshell.
cd "$(dirname "$0")/.." || exit 1
# One folder for all temp files, so a run leaves nothing.
run_tmp=$(mktemp -d "${TMPDIR:-/tmp}/gq-run.XXXXXX") || exit 1
trap 'rm -rf "$run_tmp"' EXIT
export TMPDIR="$run_tmp"
total=0; bad=0
for f in tests/test_*.sh tests/hosts/test_*.sh; do
  for t in $(grep -oE '^test_[a-z0-9_]+' "$f"); do
    total=$((total + 1))
    if ! ( . tests/lib.sh; . "$f"; "$t"; exit "$fail" ); then
      echo "  in $f::$t"; bad=$((bad + 1))
    fi
  done
done
echo "$((total - bad))/$total passed"
[ "$bad" -eq 0 ]
