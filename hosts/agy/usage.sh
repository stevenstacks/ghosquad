#!/usr/bin/env bash
# Usage: usage.sh [model]. Prints: pool, window, percent left, reset.
set -u
model=${1:-}
command -v agy >/dev/null 2>&1 || { echo "agy not found" >&2; exit 1; }
out=$(cd "${TMPDIR:-/tmp}" && GHOSQUAD_WORKER=1 agy usage < /dev/null) || exit 1
printf '%s\n' "$out" | tr -d '\r' | awk -F'\t' -v model="$model" '
  function pool_of(s) { return tolower(s) ~ /^gemini/ ? "gemini" : "other" }
  $3 ~ /^[0-9.]+%$/ {
    win = $2 ~ /^Weekly/ ? "week" : ($2 ~ /^Five Hour/ ? "5h" : "")
    if (win == "") next
    pool = pool_of($1)
    if (model != "" && pool != pool_of(model)) next
    seen[win] = 1
    out = out sprintf("%s\t%s\t%d\t%s\n", pool, win, $3 + 0, ($4 == "" ? "-" : $4))
  }
  END { if (!seen["5h"] || !seen["week"]) exit 1; printf "%s", out }' || { echo "cannot read the agy usage text" >&2; exit 1; }
