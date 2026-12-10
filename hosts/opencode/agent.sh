#!/usr/bin/env bash
# One-shot prompt on stdin, answer on stdout. Archived session, read-only agent.
set -eu
model="${1:?model required}"
oc="$(command -v opencode || true)"
if [ -z "$oc" ] && [ -n "${APPDATA:-}" ]; then
  oc="$(ls -d "$(cygpath -u "$APPDATA" 2>/dev/null || echo "$APPDATA")"/orca/agent-runtimes/opencode/*/opencode.exe 2>/dev/null | sort | tail -1 || true)"
fi
[ -n "$oc" ] || { echo "ERROR: opencode not found" >&2; exit 1; }
tmp=$(mktemp); trap 'rm -f "$tmp"' EXIT
cat > "$tmp"
run() { (cd "${TMPDIR:-/tmp}" && GHOSQUAD_WORKER=1 "$oc" run --archived --agent "$1" --title "ghosquad" -m "$model" -f "$tmp" "Follow the instructions in the attached file." < /dev/null) || true; }
out=
# The background service may not know the new agent yet; then use plan.
[ -f "${XDG_CONFIG_HOME:-$HOME/.config}/opencode/agents/ghosquad-readonly.md" ] && out=$(run ghosquad-readonly)
[ -n "$out" ] || out=$(run plan)
[ -n "$out" ] || { echo "ERROR: empty answer" >&2; exit 1; }
printf '%s\n' "$out" | tr -d '\033' | sed -e 's/^\[[0-9;]*m//' | grep -v '^> [a-z-]* · '
