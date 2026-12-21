#!/usr/bin/env bash
# Usage: transcript.sh <transcript.jsonl | conversation_id>. Prints USER:/ASSISTANT: lines.
src="${1:-}"
if [ -n "$src" ] && [ ! -f "$src" ]; then
  base="${ANTIGRAVITY_APP_DATA_DIR:-$HOME/.gemini/antigravity-cli}"
  base=$(printf '%s' "$base" | sed 's#\\#/#g')
  for name in transcript_full.jsonl transcript.jsonl; do
    cand="$base/brain/$src/.system_generated/logs/$name"
    [ -f "$cand" ] && { src="$cand"; break; }
  done
fi
[ -f "$src" ] || { echo "transcript not found: ${1:-}" >&2; exit 2; }
# Prefer full transcript when compact transcript is passed.
if [ "$(basename "$src")" = "transcript.jsonl" ] && [ -f "$(dirname "$src")/transcript_full.jsonl" ]; then
  src="$(dirname "$src")/transcript_full.jsonl"
fi
awk '
  function grab(line, pat, plen,   r) {
    r = ""
    if (match(line, pat)) {
      r = substr(line, RSTART + plen + 1, RLENGTH - plen - 2)
    }
    return r
  }
  function clean_user(t) {
    if (match(t, /<USER_REQUEST>(\\n)?/)) {
      t = substr(t, RSTART + RLENGTH)
      sub(/(\\n)?<\/USER_REQUEST>.*/, "", t)
    }
    sub(/<ADDITIONAL_METADATA>.*/, "", t)
    gsub(/^(\\n|[ \t])+/, "", t)
    gsub(/(\\n|[ \t])+$/, "", t)
    return t
  }
  /"type":"USER_INPUT"/ {
    t = grab($0, "\"content\":\"([^\"\\\\]|\\\\.)*\"", 10)
    t = clean_user(t)
    if (t != "") print "USER: " t
    next
  }
  /"type":"PLANNER_RESPONSE"/ {
    line = $0
    sub(/,"tool_calls":\[.*/, "", line)
    t = grab(line, "\"content\":\"([^\"\\\\]|\\\\.)*\"", 10)
    if (t != "") print "ASSISTANT: " t
  }
' "$src"
