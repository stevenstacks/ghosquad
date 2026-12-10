setup_worker() {
  d=$(mk_tmp); mkdir -p "$d/.ghosquad" "$d/agents"
  m="$d/mem"; . "$GQ_ROOT/scripts/lib/all.sh"; gq_memory_init "$m"
  sed "s#<memory path>#$m#" "$GQ_ROOT/templates/profile.solo.md" > "$d/.ghosquad/profile.md"
  sed 's/| writer | on | - | - |/| writer | on | fake | model-x |/' "$GQ_ROOT/templates/models.md" > "$d/.ghosquad/models.md"
  printf '#!/usr/bin/env bash\ncat >/dev/null\nprintf "LOG:\\n- Did work.\\nDECISIONS:\\n- none\\nLESSONS:\\n- none\\n"\n' > "$d/agents/fake.sh"
  echo '{"type":"user","message":{"content":"hi"}}' > "$d/s1.jsonl"
  printf 's1\t%s\n' "$d/s1.jsonl" > "$m/.queue"
  printf '%s\n' "$d"
}
test_worker_summarizes_queue() {
  d=$(setup_worker)
  GQ_AGENTS_DIR="$d/agents" bash "$GQ_ROOT/scripts/backup-worker.sh" "$d/mem" "$d/.ghosquad/profile.md"
  assert_contains "$(cat "$d/mem/log/"*.md)" "Did work." "log"
  assert_contains "$(cat "$d/mem/.done")" "s1" "done"
  assert_eq "$(cat "$d/mem/.queue")" "" "queue empty"
  assert_ok test ! -d "$d/mem/.lock"
}
test_worker_lock_blocks_second() {
  d=$(setup_worker); mkdir "$d/mem/.lock"
  GQ_AGENTS_DIR="$d/agents" bash "$GQ_ROOT/scripts/backup-worker.sh" "$d/mem" "$d/.ghosquad/profile.md"
  assert_contains "$(cat "$d/mem/.queue")" "s1" "still queued"
}
