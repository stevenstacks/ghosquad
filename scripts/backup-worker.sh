#!/usr/bin/env bash
# Usage: backup-worker.sh <memory dir> <profile.md>. Summarizes queued sessions.
set -u
export GHOSQUAD_WORKER=1
GQ_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
. "$GQ_ROOT/scripts/lib/all.sh"
mem=$1; prof=$2


if ! mkdir "$mem/.lock" 2>/dev/null; then
  [ -n "$(find "$mem/.lock" -maxdepth 0 -mmin +30 2>/dev/null)" ] || exit 0
  rm -rf "$mem/.lock"; mkdir "$mem/.lock" 2>/dev/null || exit 0
fi
printf '%s\n' "$$" > "$mem/.lock/pid"
trap '[ "$(cat "$mem/.lock/pid" 2>/dev/null)" = "$$" ] && rm -rf "$mem/.lock"' EXIT

# Pull before init, so init adds no blocking files.
gq_sync_on "$prof" && gq_sync_pull "$mem"
gq_memory_init "$mem"

summarize() {
  row=$(gq_role_row "$(dirname "$prof")/models.md" writer) || return 0
  set -- $row
  [ "$1" = on ] || return 0
  runner=$(gq_agent_runner "$2"); model=$3
  [ -f "$runner" ] || return 0

  run_agent() {
    if command -v timeout >/dev/null 2>&1; then timeout 300 bash "$runner" "$model"; else bash "$runner" "$model"; fi
  }

  tab=$(printf '\t')
  while IFS="$tab" read -r sid tp host; do
    [ -n "$sid" ] || continue
    gq_is_done "$mem" "$sid" && continue
    host=${host:-claude-code}
    if ! text=$(gq_transcript_text "$tp" "$host" 2>"$mem/.err"); then
      gq_state_set "$mem/.state" backup_error "$host: $(head -1 "$mem/.err")"
      printf '%s\n' "$sid" >> "$mem/.skipped"; continue
    fi
    out=$( { cat "$GQ_ROOT/scripts/prompts/writer-summary.md"; printf '%s\n' "$text"; } \
      | ( cd "${TMPDIR:-/tmp}" && run_agent ) ) && gq_write_summary "$mem" "$sid" "$out" "$prof" && {
      printf '%s\t%s\n' "$sid" "$tp" >> "$mem/.done"
      gq_backup_counted "$mem"
      continue
    }
    n=$(gq_state_get "$mem/.state" "attempts_$sid"); n=$(( ${n:-0} + 1 ))
    gq_state_set "$mem/.state" "attempts_$sid" "$n"
    [ "$n" -ge 3 ] && printf '%s\n' "$sid" >> "$mem/.skipped"
  done < "$mem/.queue"

  awk -F'\t' -v q="$mem/.queue" 'FILENAME != q { d[$1] = 1; next } !($1 in d)' "$mem/.done" "$mem/.skipped" "$mem/.queue" > "$mem/.queue.tmp" \
    && mv "$mem/.queue.tmp" "$mem/.queue"
  rm -f "$mem/.err"
}

summarize
gq_sync_on "$prof" && gq_sync_push "$mem"
exit 0
