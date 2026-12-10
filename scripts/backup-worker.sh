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
trap 'rm -rf "$mem/.lock"' EXIT

row=$(gq_role_row "$(dirname "$prof")/models.md" writer) || exit 0
set -- $row
[ "$1" = on ] || exit 0
runner="$agents/$2.sh"; model=$3
[ -f "$runner" ] || exit 0

gq_memory_init "$mem"
tab=$(printf '\t')
while IFS="$tab" read -r sid tp; do
  [ -n "$sid" ] || continue
  gq_is_done "$mem" "$sid" && continue
  [ -f "$tp" ] || continue
  out=$( { cat "$GQ_ROOT/scripts/prompts/writer-summary.md"; gq_transcript_text "$tp"; } \
    | ( cd "${TMPDIR:-/tmp}" && bash "$runner" "$model" ) ) || continue
  gq_write_summary "$mem" "$sid" "$out" || continue
  printf '%s\t%s\n' "$sid" "$tp" >> "$mem/.done"
  gq_backup_counted "$mem"
done < "$mem/.queue"

awk -F'\t' 'NR == FNR { d[$1] = 1; next } !($1 in d)' "$mem/.done" "$mem/.queue" > "$mem/.queue.tmp"
mv "$mem/.queue.tmp" "$mem/.queue"
