. "$GQ_ROOT/scripts/lib/all.sh"

# Temp home, bare remote and two clones. Memory is $A/$sub.
mk_sync() {
  T=$(mk_tmp); sub=${1:-notes/mem}
  TS+=("$T"); trap 'rm -rf "${TS[@]}"' EXIT
  export HOME="$T" XDG_CONFIG_HOME="$T/cfg" GIT_CONFIG_NOSYSTEM=1
  export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.com GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.com
  printf '[core]\n\tautocrlf = false\n[init]\n\tdefaultBranch = main\n' > "$T/.gitconfig"
  mkdir -p "$XDG_CONFIG_HOME/ghosquad"; echo pc > "$XDG_CONFIG_HOME/ghosquad/device"
  git init -q --bare "$T/o.git"; git clone -q "$T/o.git" "$T/a" 2>/dev/null
  echo code > "$T/a/app.txt"; gq_memory_init "$T/a/$sub"; (cd "$T/a/$sub" && rm .queue .done .state .skipped .since)
  git -C "$T/a" add .; git -C "$T/a" commit -qm init; git -C "$T/a" push -qu origin main 2>/dev/null
  git clone -q "$T/o.git" "$T/b"
  A="$T/a/$sub"; B="$T/b/$sub"; gq_memory_init "$A"; gq_memory_init "$B"
}
remote_file() { git -C "$T/o.git" show "main:$1"; }
remote_files() { git -C "$T/o.git" ls-tree -r --name-only main; }
sync_err() { gq_state_get "$1/.state" sync_error; }
add_line() { echo "$2" >> "$1/index.md"; echo "$2" >> "$1/wiki/decisions.md"; }
mk_sync_prof() {
  mkdir -p "$T/p/.ghosquad"
  sed -e "s#<memory path>#$1#" -e "s/^sync: .*/sync: ${2:-git}/" -e 's/^runtime: .*/runtime: plain/' \
    "$GQ_ROOT/templates/profile.solo.md" > "$T/p/.ghosquad/profile.md"
  cp "$GQ_ROOT/templates/models.md" "$T/p/.ghosquad/models.md"
}
start() { GHOSQUAD_NO_WORKER=1 gq_start "$T/p" s1 "" claude-code ""; }
job() { bash "$GQ_ROOT/scripts/backup-worker.sh" "$B" "$T/p/.ghosquad/profile.md"; }

test_push_only_memory_files() {
  mk_sync
  echo x > "$A/wiki/page.md"; echo x > "$A/.DS_Store"; echo x > "$A/log/.hidden.md"; echo x > "$A/other.txt"
  echo x > "$A/log/day.md"; echo staged > "$T/a/staged.txt"; git -C "$T/a" add staged.txt; echo more >> "$T/a/app.txt"
  assert_ok gq_sync_push "$A"
  files=$(remote_files)
  assert_contains "$files" "notes/mem/wiki/page.md" "wiki"
  assert_contains "$files" "notes/mem/log/day.md" "log"
  for f in DS_Store hidden other.txt staged.txt; do assert_not_contains "$files" "$f" "$f"; done
  assert_eq "$(git -C "$T/a" diff --cached --name-only)" "staged.txt" "stays staged"
  assert_eq "$(remote_file app.txt)" "code" "code untouched"
  assert_contains "$(git -C "$T/o.git" log -1 --format=%s main)" "memory: pc " "subject"
}
test_push_blocked_by_other_commit() {
  mk_sync
  echo more >> "$T/a/app.txt"; git -C "$T/a" commit -qam "feat: wip"; add_line "$A" "- a"
  assert_fails gq_sync_push "$A"
  assert_contains "$(sync_err "$A")" "not memory commits" "error"
  assert_eq "$(remote_file app.txt)" "code" "not pushed"
}
test_two_clones_append_both_lines_stay() {
  mk_sync
  add_line "$A" "- from a"; add_line "$B" "- from b"
  assert_ok gq_sync_push "$A"
  assert_ok gq_sync_push "$B"
  for f in index.md wiki/decisions.md; do
    out=$(remote_file "notes/mem/$f")
    assert_contains "$out" "- from a" "a in $f"
    assert_contains "$out" "- from b" "b in $f"
    assert_not_contains "$out" "<<<<<<<" "no markers"
  done
  assert_eq "$(sync_err "$B")" "" "no error"
  assert_eq "$(git -C "$T/b" worktree list | wc -l | tr -d ' ')" 1 "one worktree"
}
test_union_works_at_repo_root_and_odd_folder() {
  for s in . 'my notes [x]/mem'; do
    mk_sync "$s"
    add_line "$A" "- from a"; add_line "$B" "- from b"
    gq_sync_push "$A"; assert_ok gq_sync_push "$B"
    p="$s/"; [ "$s" = . ] && p=
    assert_contains "$(remote_file "${p}index.md")" "- from a" "a at $s"
    assert_contains "$(remote_file "${p}wiki/decisions.md")" "- from b" "b at $s"
  done
}
test_conflict_aborts_and_sets_error() {
  mk_sync
  echo x > "$A/wiki/page.md"; gq_sync_push "$A"; gq_sync_pull "$B"
  rm "$A/wiki/page.md"; gq_sync_push "$A"
  echo y >> "$B/wiki/page.md"
  assert_fails gq_sync_push "$B"
  assert_contains "$(sync_err "$B")" "rebase failed" "error"
  assert_eq "$(git -C "$T/b" symbolic-ref --short HEAD)" "main" "rebase aborted"
  assert_eq "$(git -C "$T/b" worktree list | wc -l | tr -d ' ')" 1 "one worktree"
  assert_contains "$(git -C "$T/b" log -1 --format=%s)" "memory:" "commit kept"
}
# B has a memory commit and A has new code upstream.
diverge_with_code() {
  add_line "$B" "- b"; git -C "$T/b" commit -qm "memory: b" -- "$B/index.md" "$B/wiki/decisions.md"
  add_line "$A" "- a"; echo new > "$T/a/app.txt"; git -C "$T/a" add .; git -C "$T/a" commit -qm "memory: a"; git -C "$T/a" push -q
}
one_worktree() { assert_eq "$(git -C "$T/b" worktree list | wc -l | tr -d ' ')" 1 "one worktree"; }
test_edit_during_sync_stays() {
  mk_sync
  add_line "$A" "- a"; gq_sync_push "$A"; add_line "$B" "- b"; echo dirty >> "$T/b/app.txt"
  assert_ok gq_sync_push "$B"
  assert_eq "$(cat "$T/b/app.txt")" "code
dirty" "kept"
  assert_eq "$(git -C "$T/b" stash list)" "" "no stash"
  assert_contains "$(remote_file notes/mem/index.md)" "- b" "pushed"
  one_worktree
}
test_keep_refuses_touched_file() {
  mk_sync; diverge_with_code; echo mine > "$T/b/app.txt"; head=$(git -C "$T/b" rev-parse HEAD)
  assert_fails gq_sync_pull "$B"
  assert_contains "$(sync_err "$B")" "local changes block" "error"
  assert_eq "$(cat "$T/b/app.txt")" mine "kept"
  assert_eq "$(git -C "$T/b" rev-parse HEAD)" "$head" "head kept"
  one_worktree
}
test_commit_during_sync_is_not_lost() {
  mk_sync; diverge_with_code
  # The stub commits in the developer worktree while the cherry-pick runs.
  real=$(command -v git); mkdir "$T/bin"
  printf '#!/usr/bin/env bash\ncase "$*" in *cherry-pick*) %s -C "%s/b" commit -q --allow-empty -m mine ;; esac\nexec %s "$@"\n' "$real" "$T" "$real" > "$T/bin/git"
  chmod +x "$T/bin/git"
  PATH="$T/bin:$PATH" gq_sync_pull "$B"
  assert_eq "$(git -C "$T/b" log -1 --format=%s)" mine "commit kept"
  assert_contains "$(sync_err "$B")" "local changes block" "error"
  one_worktree
}
test_pull_ignores_autostash_config() {
  mk_sync
  git -C "$T/b" config merge.autoStash true; git -C "$T/b" config rebase.autoStash true
  echo new > "$T/a/app.txt"; git -C "$T/a" commit -qam "memory: x"; git -C "$T/a" push -q
  echo mine > "$T/b/app.txt"
  assert_fails gq_sync_pull "$B"
  assert_eq "$(cat "$T/b/app.txt")" "mine" "kept"
  assert_eq "$(git -C "$T/b" stash list)" "" "no stash"
}
test_start_pulls() {
  mk_sync; mk_sync_prof "$B"
  add_line "$A" "- from a"; gq_sync_push "$A"
  start >/dev/null; job
  assert_contains "$(cat "$B/index.md")" "- from a" "pulled"
}
test_start_rebases_diverged_memory_commits() {
  mk_sync; mk_sync_prof "$B"
  add_line "$A" "- from a"; gq_sync_push "$A"
  add_line "$B" "- from b"; git -C "$T/b" commit -qm "memory: b" -- "$B/index.md" "$B/wiki/decisions.md"
  start >/dev/null; job
  assert_contains "$(cat "$B/index.md")" "- from a" "a"
  assert_contains "$(cat "$B/index.md")" "- from b" "b"
  assert_eq "$(sync_err "$B")" "" "no error"
}
test_start_prints_error_once() {
  mk_sync; mk_sync_prof "$B"
  echo x > "$T/b/work.txt"; git -C "$T/b" add work.txt; git -C "$T/b" commit -qm "feat: mine"
  add_line "$A" "- a"; gq_sync_push "$A"
  job; assert_contains "$(start)" "Memory sync failed: " "first"
  gq_state_set "$B/.state" sync_error "kept"; gq_state_set "$B/.state" sync_error_seen 1
  git -C "$T/b" remote set-url origin "$T/b/.git"
  assert_not_contains "$(start)" "kept" "second"
}
test_good_push_clears_error() {
  mk_sync; gq_sync_fail "$A" boom; add_line "$A" "- a"
  assert_ok gq_sync_push "$A"
  assert_eq "$(sync_err "$A")" "" "cleared"
}
test_sync_off_runs_no_git() {
  mk_sync; mk_sync_prof "$A" off
  mkdir "$T/bin"; printf '#!/usr/bin/env bash\necho "$@" >> "%s/gitlog"\n' "$T" > "$T/bin/git"; chmod +x "$T/bin/git"
  gq_health_due "$T/p"
  PATH="$T/bin:$PATH" start >/dev/null
  assert_eq "$(PATH="$T/bin:$PATH"; cd "$T/p" && bash "$GQ_ROOT/scripts/gq" sync)" "sync is off" "sync"
  gq_write_summary "$A" sid1 "LOG:
- did it" "$T/p/.ghosquad/profile.md"
  assert_ok test -f "$A/log/$(date +%Y-%m-%d).md"
  assert_ok test ! -e "$T/gitlog"
}
test_write_summary_device_log() {
  mk_sync; mk_sync_prof "$A"; day=$(date +%Y-%m-%d)
  printf 'My PC_01.local\r\n' > "$XDG_CONFIG_HOME/ghosquad/device"
  gq_write_summary "$A" sid1 "LOG:
- did it" "$T/p/.ghosquad/profile.md"
  assert_ok test -f "$A/log/$day-my-pc-01-local.md"
  assert_contains "$(cat "$A/index.md")" "(log/$day-my-pc-01-local.md)" "link"
  assert_eq "$(cd "$T/p" && bash "$GQ_ROOT/scripts/gq" log-file)" "$A/log/$day-my-pc-01-local.md" "log-file"
}
test_device_defaults_to_host_name() {
  export XDG_CONFIG_HOME="$(mk_tmp)"
  trap 'rm -rf "$XDG_CONFIG_HOME"' EXIT
  assert_eq "$(gq_device)" "$(uname -n | tr 'A-Z' 'a-z' | tr -c 'a-z0-9\n' '-')" "uname"
}
test_gq_sync_command() {
  mk_sync; mk_sync_prof "$A"; add_line "$A" "- a"
  assert_eq "$(cd "$T/p" && bash "$GQ_ROOT/scripts/gq" sync)" "memory synced" "sync"
  assert_contains "$(remote_file notes/mem/index.md)" "- a" "pushed"
}
test_health_sync_without_repo() {
  mk_sync; mkdir "$T/plain"; mk_sync_prof "$T/plain"
  assert_contains "$(gq_health "$T/p")" "sync is git but memory is not in a git repo" "health"
}
test_worker_pushes_after_write() {
  mk_sync; mk_sync_prof "$A"; mkdir -p "$T/hosts/fake" "$T/hosts/claude-code"
  cp "$GQ_ROOT/hosts/claude-code/transcript.sh" "$T/hosts/claude-code/"
  sed 's/| writer | on | - | - |/| writer | on | fake | model-x |/' "$GQ_ROOT/templates/models.md" > "$T/p/.ghosquad/models.md"
  printf '#!/usr/bin/env bash\ncat >/dev/null\nprintf "LOG:\\n- Did work.\\n"\n' > "$T/hosts/fake/agent.sh"
  echo '{"type":"user","message":{"content":"hi"}}' > "$T/s1.jsonl"
  printf 's1\t%s\n' "$T/s1.jsonl" > "$A/.queue"
  GQ_HOSTS_DIR="$T/hosts" bash "$GQ_ROOT/scripts/backup-worker.sh" "$A" "$T/p/.ghosquad/profile.md"
  assert_contains "$(remote_file "notes/mem/log/$(date +%Y-%m-%d)-pc.md")" "Did work." "pushed"
}
test_push_blocked_by_memory_subject_with_code() {
  mk_sync
  echo secret >> "$T/a/app.txt"; git -C "$T/a" commit -qam "memory: sneaky"
  echo code > "$T/a/app.txt"; git -C "$T/a" commit -qam "memory: revert"
  add_line "$A" "- a"
  assert_fails gq_sync_push "$A"
  assert_contains "$(sync_err "$A")" "not memory commits" "error"
  assert_eq "$(git -C "$T/o.git" log --format=%s main)" "init" "not pushed"
}
test_start_hook_runs_no_git() {
  mk_sync; mk_sync_prof "$B"; rm -rf "$T/b/notes/mem/index.md"
  mkdir "$T/bin"
  printf '#!/usr/bin/env bash\necho "$@" >> "%s/gitlog"\n' "$T" > "$T/bin/git"
  printf '#!/usr/bin/env bash\necho "$@" >> "%s/jobs"\n' "$T" > "$T/bin/nohup"
  chmod +x "$T/bin/git" "$T/bin/nohup"
  gq_health_due "$T/p"
  PATH="$T/bin:$PATH" gq_start "$T/p" s1 "" claude-code "" >/dev/null; wait
  assert_contains "$(cat "$T/jobs")" "backup-worker.sh $B" "job with empty queue"
  assert_ok test ! -e "$T/gitlog"
  assert_ok test ! -e "$B/index.md"
}
test_network_git_is_bounded() {
  mk_sync; mkdir "$T/bin"; unset GIT_SSH_COMMAND GIT_SSH
  printf '#!/usr/bin/env bash\nshift; exec "$@"\n' > "$T/bin/timeout"; chmod +x "$T/bin/timeout"
  # The ssh default needs an empty core.sshCommand.
  printf '#!/usr/bin/env bash\ncase "$*" in "config core.sshCommand") exit 1 ;; esac\necho "$GIT_SSH_COMMAND" "$@" >> "%s/gitlog"\n' "$T" > "$T/bin/git"; chmod +x "$T/bin/git"
  PATH="$T/bin:$PATH" gq_git "$A" fetch -q
  out=$(cat "$T/gitlog")
  assert_contains "$out" "BatchMode=yes -o ConnectTimeout=10" "ssh"
  assert_contains "$out" "http.lowSpeedLimit=1000" "limit"
  assert_contains "$out" "http.lowSpeedTime=20" "time"
}
test_sync_skips_hooks_and_signing() {
  mk_sync
  for h in pre-commit commit-msg pre-push pre-rebase post-commit; do
    printf '#!/bin/sh\necho %s >> "%s/ran"\nexit 1\n' "$h" "$T" > "$T/b/.git/hooks/$h"; chmod +x "$T/b/.git/hooks/$h"
  done
  git -C "$T/b" config commit.gpgSign true; git -C "$T/b" config gpg.program false
  add_line "$A" "- a"; gq_sync_push "$A"; add_line "$B" "- b"
  assert_ok gq_sync_push "$B"
  assert_ok test ! -e "$T/ran"
  assert_contains "$(remote_file notes/mem/index.md)" "- b" "pushed"
}
test_local_or_unknown_upstream_refused() {
  mk_sync
  git -C "$T/a" branch other; git -C "$T/a" config branch.main.remote .; git -C "$T/a" config branch.main.merge refs/heads/other
  add_line "$A" "- a"; before=$(git -C "$T/a" rev-parse other)
  assert_fails gq_sync_push "$A"
  assert_contains "$(sync_err "$A")" "not a configured remote" "dot"
  assert_eq "$(git -C "$T/a" rev-parse other)" "$before" "local branch kept"
  git -C "$T/a" config branch.main.remote "$T/o.git"
  assert_fails gq_sync_pull "$A"
  assert_contains "$(sync_err "$A")" "not a configured remote" "url"
}
