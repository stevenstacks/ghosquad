#!/usr/bin/env bash
# Usage: usage.sh [model]. Prints: pool, window, percent left, reset.
set -u
. "$(cd "$(dirname "$0")/../.." && pwd)/scripts/lib/core.sh"
model=${1:-}
command -v claude >/dev/null 2>&1 || { echo "claude not found" >&2; exit 1; }
# Git Bash would turn /usage into a path, and that costs tokens.
json=$(cd "${TMPDIR:-/tmp}" && GHOSQUAD_WORKER=1 MSYS_NO_PATHCONV=1 claude -p "/usage" --output-format json \
  --tools "" --strict-mcp-config --setting-sources "" --no-session-persistence < /dev/null) || exit 1
printf '%s' "$json" | grep -q '"local_command"[[:space:]]*:[[:space:]]*"usage"' || { echo "claude did not run /usage" >&2; exit 1; }
printf '%s' "$json" | tr -d '\r\n' | sed 's/\\n/\
/g' | awk -v model="$model" '
  /Current (session|week)[^:]*: *[0-9.]+% used/ {
    pool = "all"; win = "5h"
    if ($0 ~ /Current week/) {
      win = "week"
      if (match($0, /\([^)]*\)/)) pool = tolower(substr($0, RSTART + 1, RLENGTH - 2))
      if (pool == "all models") pool = "all"
    }
    match($0, /[0-9.]+% used/); left = 100 - (substr($0, RSTART, RLENGTH) + 0)
    if (left < 0) left = 0
    reset = "-"
    if (match($0, /resets /)) reset = substr($0, RSTART + RLENGTH)
    sub(/".*/, "", reset)
    if (pool == "all") seen[win] = 1
    if (model != "" && pool != "all" && index(tolower(model), pool) == 0) next
    out = out sprintf("%s\t%s\t%d\t%s\n", pool, win, left, reset)
  }
  END { if (!seen["5h"] || !seen["week"]) exit 1; printf "%s", out }' || { echo "cannot read the claude usage text" >&2; exit 1; }
