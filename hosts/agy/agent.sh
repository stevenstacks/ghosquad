#!/usr/bin/env bash
# One-shot prompt on stdin, answer on stdout. Read-only, no skills.
set -eu
model="${1:?model required}"
command -v agy >/dev/null 2>&1 || { echo "ERROR: agy not found" >&2; exit 1; }
tmp=$(mktemp); trap 'rm -f "$tmp"' EXIT
cat > "$tmp"
size=$(wc -c < "$tmp" | tr -d ' ')
if [ "$size" -le 16000 ]; then
  prompt=$(cat "$tmp")
  out=$(cd "${TMPDIR:-/tmp}" && GHOSQUAD_WORKER=1 agy --model "$model" --disable-slash-commands --output-format text --sandbox -p "$prompt" < /dev/null)
else
  wt="$tmp"; wd=$(dirname "$tmp")
  if command -v cygpath >/dev/null 2>&1; then wt=$(cygpath -w "$tmp"); wd=$(cygpath -w "$wd"); fi
  out=$(cd "${TMPDIR:-/tmp}" && GHOSQUAD_WORKER=1 agy --model "$model" --disable-slash-commands --output-format text --sandbox --add-dir "$wd" -p "Read $wt and follow its instructions exactly. Do not edit files or run commands." < /dev/null)
fi
[ -n "$out" ] || { echo "ERROR: empty answer" >&2; exit 1; }
printf '%s\n' "$out"
