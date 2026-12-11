#!/usr/bin/env bash
# Usage: transcript.sh <session.jsonl>. Prints USER:/ASSISTANT: lines.
# Experimental: the OMP line format is a guess until an OMP user checks it.
[ -f "${1:-}" ] || { echo "transcript not found: ${1:-}" >&2; exit 2; }
grep -E '"role":"(user|assistant)"' "$1" | awk '
  function grab(line, pat, plen,   r) {
    r = ""
    while (match(line, pat)) {
      r = r (r == "" ? "" : " ") substr(line, RSTART + plen + 1, RLENGTH - plen - 2)
      line = substr(line, RSTART + RLENGTH)
    }
    return r
  }
  {
    s = "\"([^\"\\\\]|\\\\.)*\""
    role = ($0 ~ /"role":"assistant"/) ? "ASSISTANT" : "USER"
    t = grab($0, "\"text\":" s, 7)
    if (t == "" && role == "USER") t = grab($0, "\"content\":" s, 10)
    if (t != "") print role ": " t
  }'
