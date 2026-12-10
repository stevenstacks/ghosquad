#!/usr/bin/env bash
# One-shot prompt on stdin, answer on stdout. Archived session, no follow-up.
set -eu
model="${1:?model required}"
oc="$(command -v opencode || true)"
if [ -z "$oc" ] && [ -n "${APPDATA:-}" ]; then
  oc="$(ls -d "$(cygpath -u "$APPDATA" 2>/dev/null || echo "$APPDATA")"/orca/agent-runtimes/opencode/*/opencode.exe 2>/dev/null | sort | tail -1 || true)"
fi
[ -n "$oc" ] || { echo "ERROR: opencode not found" >&2; exit 1; }
tmp=$(mktemp); trap 'rm -f "$tmp"' EXIT
cat > "$tmp"
out=$(GHOSQUAD_WORKER=1 "$oc" run --archived --title "ghosquad" -m "$model" -f "$tmp" "Follow the instructions in the attached file." < /dev/null)
[ -n "$out" ] || { echo "ERROR: empty answer" >&2; exit 1; }
printf '%s\n' "$out"
