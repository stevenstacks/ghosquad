#!/usr/bin/env bash
# Usage: transcript.sh <session id | export.json>. Prints USER:/ASSISTANT: lines.
if [ -f "${1:-}" ]; then cat "$1"
else (cd "${TMPDIR:-/tmp}" && opencode session export "${1:?session id}" 2>/dev/null) || { echo "opencode session export failed: $1" >&2; exit 2; }
fi | awk '
  function val(l) { sub(/^ *"text": "/, "", l); sub(/",?$/, "", l); return l }
  { sub(/\r$/, "") }
  /^    \{$/ { role = ""; mt = ""; out = ""; next }
  /^    \},?$/ {
    if (role == "USER" && mt != "") print "USER: " mt
    if (role == "ASSISTANT" && out != "") print "ASSISTANT: " out
    role = ""; next
  }
  /^      "type": "user",?$/ { role = "USER"; next }
  /^      "type": "assistant",?$/ { role = "ASSISTANT"; next }
  /^      "text": "/ { mt = val($0); next }
  /^        \{$/ { pt = ""; px = ""; next }
  /^          "type": "text",?$/ { pt = "text"; next }
  /^          "text": "/ { px = val($0); next }
  /^        \},?$/ { if (pt == "text" && px != "") out = out (out == "" ? "" : " ") px; pt = ""; px = ""; next }'
