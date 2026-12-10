#!/usr/bin/env bash
# One-shot prompt on stdin, answer on stdout. Read-only tools, no saved session.
set -eu
model="${1:?model required}"
command -v omp >/dev/null 2>&1 || { echo "ERROR: omp not found" >&2; exit 1; }
tmp=$(mktemp); trap 'rm -f "$tmp"' EXIT
cat > "$tmp"
out=$(cd "${TMPDIR:-/tmp}" && GHOSQUAD_WORKER=1 omp -p --no-session --no-extensions --mode text \
  --tools read,grep,glob,find --model "$model" < "$tmp")
[ -n "$out" ] || { echo "ERROR: empty answer" >&2; exit 1; }
printf '%s\n' "$out"
