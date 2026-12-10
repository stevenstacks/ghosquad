setup_worker() {
  d=$(mk_tmp); mkdir -p "$d/.ghosquad" "$d/hosts/fake"
  m="$d/mem"; . "$GQ_ROOT/scripts/lib/all.sh"; gq_memory_init "$m"
  for h in claude-code opencode; do mkdir -p "$d/hosts/$h"; cp "$GQ_ROOT/hosts/$h/transcript.sh" "$d/hosts/$h/"; done
  sed "s#<memory path>#$m#" "$GQ_ROOT/templates/profile.solo.md" > "$d/.ghosquad/profile.md"
  sed 's/| writer | on | - | - |/| writer | on | fake | model-x |/' "$GQ_ROOT/templates/models.md" > "$d/.ghosquad/models.md"
  printf '#!/usr/bin/env bash\ncat >/dev/null\nprintf "LOG:\\n- Did work.\\nDECISIONS:\\n- none\\nLESSONS:\\n- none\\n"\n' > "$d/hosts/fake/agent.sh"
  echo '{"type":"user","message":{"content":"hi"}}' > "$d/s1.jsonl"
  printf 's1\t%s\n' "$d/s1.jsonl" > "$m/.queue"
  printf '%s\n' "$d"
}
test_worker_summarizes_queue() {
  d=$(setup_worker)
  GQ_HOSTS_DIR="$d/hosts" bash "$GQ_ROOT/scripts/backup-worker.sh" "$d/mem" "$d/.ghosquad/profile.md"
  assert_contains "$(cat "$d/mem/log/"*.md)" "Did work." "log"
  assert_contains "$(cat "$d/mem/.done")" "s1" "done"
  assert_eq "$(cat "$d/mem/.queue")" "" "queue empty"
  assert_ok test ! -d "$d/mem/.lock"
}
test_worker_lock_blocks_second() {
  d=$(setup_worker); mkdir "$d/mem/.lock"
  GQ_HOSTS_DIR="$d/hosts" bash "$GQ_ROOT/scripts/backup-worker.sh" "$d/mem" "$d/.ghosquad/profile.md"
  assert_contains "$(cat "$d/mem/.queue")" "s1" "still queued"
}
. "$GQ_ROOT/scripts/lib/all.sh"
run_worker() { GQ_HOSTS_DIR="$1/hosts" bash "$GQ_ROOT/scripts/backup-worker.sh" "$1/mem" "$1/.ghosquad/profile.md"; }
test_worker_skips_after_three_failures() {
  d=$(setup_worker); printf '#!/usr/bin/env bash\ncat >/dev/null\nexit 1\n' > "$d/hosts/fake/agent.sh"
  run_worker "$d"
  assert_eq "$(gq_state_get "$d/mem/.state" attempts_s1)" "1" "attempt 1"
  assert_contains "$(cat "$d/mem/.queue")" "s1" "still queued"
  run_worker "$d"; run_worker "$d"
  assert_eq "$(gq_state_get "$d/mem/.state" attempts_s1)" "3" "attempt 3"
  assert_eq "$(cat "$d/mem/.queue")" "" "dropped from queue"
  assert_contains "$(cat "$d/mem/.skipped")" "s1" "skipped"
  assert_eq "$(cat "$d/mem/.done")" "" "not done"
}
test_worker_keeps_foreign_lock() {
  d=$(setup_worker)
  printf '#!/usr/bin/env bash\ncat >/dev/null\necho 1 > "%s/mem/.lock/pid"\nexit 1\n' "$d" > "$d/hosts/fake/agent.sh"
  run_worker "$d"
  assert_ok test -d "$d/mem/.lock"
}
test_worker_takes_over_stale_lock() {
  d=$(setup_worker); mkdir "$d/mem/.lock"; touch -t 202001010000 "$d/mem/.lock"
  run_worker "$d"
  assert_contains "$(cat "$d/mem/.done")" "s1" "done after takeover"
  assert_ok test ! -d "$d/mem/.lock"
}
test_worker_uses_timeout_when_present() {
  d=$(setup_worker); mkdir "$d/bin"
  printf '#!/usr/bin/env bash\necho "$@" > "%s/targs"\nshift\nexec "$@"\n' "$d" > "$d/bin/timeout"; chmod +x "$d/bin/timeout"
  PATH="$d/bin:$PATH" run_worker "$d"
  assert_contains "$(cat "$d/targs")" "300" "timeout 300"
  assert_contains "$(cat "$d/mem/.done")" "s1" "still done"
}
test_worker_records_reader_error() {
  d=$(setup_worker); printf 's2\t/nonexistent.jsonl\tclaude-code\n' > "$d/mem/.queue"
  run_worker "$d"
  assert_contains "$(gq_state_get "$d/mem/.state" backup_error)" "claude-code: transcript not found" "error"
  assert_contains "$(cat "$d/mem/.skipped")" "s2" "skipped"
}
test_worker_reads_opencode_queue_line() {
  d=$(setup_worker); mkdir -p "$d/hosts/opencode"; cp "$GQ_ROOT/hosts/opencode/transcript.sh" "$d/hosts/opencode/"
  printf 's3\t%s\topencode\n' "$GQ_ROOT/tests/hosts/fixtures/opencode-export.json" > "$d/mem/.queue"
  run_worker "$d"
  assert_contains "$(cat "$d/mem/.done")" "s3" "done"
}
