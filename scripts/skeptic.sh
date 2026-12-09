#!/usr/bin/env bash
# Send a plan to the Skeptic model once. Usage: skeptic.sh <plan.md> <out.md> [model]
set -euo pipefail

plan="$1"
out="$2"
model="${3:-opencode-go/kimi-k3.1-pro}"
here="$(cd "$(dirname "$0")" && pwd)"

# Orca keeps its own OpenCode copy when none is on PATH.
oc="$(command -v opencode || true)"
if [ -z "$oc" ] && [ -n "${APPDATA:-}" ]; then
  oc="$(ls -d "$(cygpath -u "$APPDATA" 2>/dev/null || echo "$APPDATA")"/orca/agent-runtimes/opencode/*/opencode.exe 2>/dev/null | sort -V | tail -1 || true)"
fi
[ -n "$oc" ] || { echo "ERROR: opencode not found" >&2; exit 1; }

timeout 600 "$oc" run --archived --title "ghosquad skeptic" -m "$model" \
  -f "$plan" "$(cat "$here/skeptic-prompt.md")" < /dev/null > "$out"

[ -s "$out" ] || { echo "ERROR: empty answer" >&2; exit 1; }
echo "OK: $out ($model)"
