#!/usr/bin/env bash
# Usage: start.sh <repo> <branch> <agent> <model> <brief.md> [--reuse]. Prints the run id.
set -eu
repo=$1; branch=$2; agent=$3; model=$4; brief=$5; reuse=${6:-}
[ "$agent" = claude ] || { echo "ERROR: plain runtime supports the claude agent only" >&2; exit 1; }
wt="${GHOSQUAD_WORKTREES:-$HOME/.ghosquad/worktrees}/$(basename "$repo")/$(printf '%s' "$branch" | tr '/' '-')"
id="$(date +%Y%m%d%H%M%S)-$$"
run="$HOME/.ghosquad/runs/$id"; mkdir -p "$run" "$(dirname "$wt")"
if [ "$reuse" = --reuse ] && [ -d "$wt" ]; then :; else git -C "$repo" worktree add -q "$wt" -b "$branch"; fi
cp "$brief" "$run/brief.md"
( cd "$wt" && GHOSQUAD_WORKER=1 GHOSQUAD_RUN_DIR="$run" nohup claude -p --model "$model" \
    --permission-mode acceptEdits --allowedTools "Bash(git add:*)" "Bash(git commit:*)" \
    < "$run/brief.md" > "$run/log.txt" 2>&1 & )
printf '%s\n' "$id"
