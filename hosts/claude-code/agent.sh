#!/usr/bin/env bash
# One-shot prompt on stdin, answer on stdout. No tools, no saved session.
set -eu
model="${1:?model required}"
command -v claude >/dev/null 2>&1 || { echo "ERROR: claude not found" >&2; exit 1; }
out=$(GHOSQUAD_WORKER=1 claude -p --model "$model" --tools "" --strict-mcp-config --disable-slash-commands --setting-sources "" --no-session-persistence)
[ -n "$out" ] || { echo "ERROR: empty answer" >&2; exit 1; }
printf '%s\n' "$out"
