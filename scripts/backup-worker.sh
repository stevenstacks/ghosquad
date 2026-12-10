#!/usr/bin/env bash
# Usage: backup-worker.sh <memory dir> <profile.md>. Summarizes queued sessions.
set -u
export GHOSQUAD_WORKER=1
GQ_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
. "$GQ_ROOT/scripts/lib/all.sh"
mem=$1; prof=$2
agents="${GQ_AGENTS_DIR:-$GQ_ROOT/scripts/agents}"

if ! mkdir "$mem/.lock" 2>/dev/null; then
  [ -n "$(find "$mem/.lock" -maxdepth 0 -mmin +30 2>/dev/null)" ] || exit 0
  rm -rf "$mem/.lock"; mkdir "$mem/.lock" 2>/dev/null || exit 0
fi
printf '%s\n' "$$" > "$mem/.lock/pid"
trap '[ "$(cat "$mem/.lock/pid" 2>/dev/null)" = "$$" ] && rm -rf "$mem/.lock"' EXIT

row=$(gq_role_row "$(dirname "$prof")/models.md" writer) || exit 0
set -- $row
[ "$1" = on ] || exit 0
runner="$agents/$2.sh"; model=$3
[ -f "$runner" ] || exit 0

run_agent() {
  if command -v timeout >/dev/null 2>&1; then timeout 300 bash "$runner" "$model"; else bash "$runner" "$model"; fi
}

gq_memory_init "$mem"
tab=$(printf '\t')
while IFS="$tab" read -r sid tp; do
  [ -n "$sid" ] || continue
  gq_is_done "$mem" "$sid" && continue
  [ -f "$tp" ] || continue
  out=$( { cat "$GQ_ROOT/scripts/prompts/writer-summary.md"; gq_transcript_text "$tp"; } \
    | ( cd "${TMPDIR:-/tmp}" && run_agent ) ) && gq_write_summary "$mem" "$sid" "$out" && {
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
