#!/usr/bin/env bash
# Usage: start.sh <repo> <branch> <agent> <model> <brief.md> [--reuse]. Prints the run id.
set -eu
repo=$1; branch=$2; agent=$3; model=$4; brief=$5; reuse=${6:-}
case "$agent" in claude|claude-code) ;; *) echo "ERROR: plain runtime supports the claude-code agent only" >&2; exit 1 ;; esac
wt="${GHOSQUAD_WORKTREES:-$HOME/.ghosquad/worktrees}/$(basename "$repo")/$(printf '%s' "$branch" | tr '/' '-')"
id="$(date +%Y%m%d%H%M%S)-$$"
run="$HOME/.ghosquad/runs/$id"; mkdir -p "$run" "$(dirname "$wt")"
if [ "$reuse" = --reuse ] && [ -d "$wt" ]; then :
elif git -C "$repo" show-ref -q --verify "refs/heads/$branch"; then git -C "$repo" worktree add -q "$wt" "$branch"
else
  base="${GHOSQUAD_BASE:-}"
  [ -n "$base" ] || base=$(git -C "$repo" symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null) || base=HEAD
  git -C "$repo" worktree add -q "$wt" -b "$branch" "$base"
fi
{ cat "$brief"; printf '\n\nWrite your report to this exact file: %s/report.md\n' "$run"; } > "$run/brief.md"
( cd "$wt" && GHOSQUAD_WORKER=1 GHOSQUAD_RUN_DIR="$run" nohup claude -p --model "$model" \
    --permission-mode acceptEdits --add-dir "$run" \
    --allowedTools "Bash(git add:*)" "Bash(git commit:*)" ${GHOSQUAD_EXTRA_TOOLS:+"$GHOSQUAD_EXTRA_TOOLS"} \
    < "$run/brief.md" > "$run/log.txt" 2>&1 & )
printf '%s\n' "$id"
