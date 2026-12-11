#!/usr/bin/env bash
# Usage: transcript.sh <session.jsonl>. Prints USER:/ASSISTANT: lines.
[ -f "${1:-}" ] || { echo "transcript not found: ${1:-}" >&2; exit 2; }
grep -E '"type":"(user|assistant)"' "$1" | grep -vE '"type":"tool_(use|result)"' | awk '
  function grab(line, pat, plen,   r) {
    r = ""
    while (match(line, pat)) {
      r = r (r == "" ? "" : " ") substr(line, RSTART + plen + 1, RLENGTH - plen - 2)
      line = substr(line, RSTART + RLENGTH)
    }
    return r
  }
  /"isMeta":true/ { next }
  {
    s = "\"([^\"\\\\]|\\\\.)*\""
    if ($0 ~ /"type":"assistant"/) { role = "ASSISTANT"; t = grab($0, "\"text\":" s, 7) }
    else { role = "USER"; t = grab($0, "\"content\":" s, 10); if (t == "") t = grab($0, "\"text\":" s, 7) }
    if (t != "") print role ": " t
  }'
