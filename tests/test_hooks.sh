hook() { printf '%s' "$2" | CLAUDE_PLUGIN_ROOT="$GQ_ROOT" bash "$GQ_ROOT/hooks/$1"; }

test_start_no_profile_silent() { d=$(mk_tmp); assert_eq "$(hook session-start "{\"cwd\":\"$d\"}")" "" "silent"; }
test_start_problem_shows_message() {
  d=$(mk_tmp); mkdir -p "$d/.ghosquad"; printf -- '---\nschema: 1\n---\n' > "$d/.ghosquad/profile.md"
  out=$(hook session-start "{\"cwd\":\"$d\"}")
  assert_contains "$out" '"systemMessage"' "json"
  assert_contains "$out" "/ghosquad:update" "hint"
}
test_start_message_once_per_change() {
  d=$(mk_tmp); mkdir -p "$d/.ghosquad"; printf -- '---\nschema: 1\n---\n' > "$d/.ghosquad/profile.md"
  hook session-start "{\"cwd\":\"$d\"}" >/dev/null
  assert_eq "$(hook session-start "{\"cwd\":\"$d\"}")" "" "second run silent"
}
test_start_worker_env_skips() { d=$(mk_tmp); assert_eq "$(GHOSQUAD_WORKER=1 hook session-start "{\"cwd\":\"$d\"}")" "" "worker"; }

. "$GQ_ROOT/scripts/lib/all.sh"
mem_profile() {
  d=$(mk_tmp); mkdir -p "$d/.ghosquad"; . "$GQ_ROOT/scripts/lib/all.sh"; gq_memory_init "$d/mem"
  sed "s#<memory path>#$d/mem#" "$GQ_ROOT/templates/profile.solo.md" > "$d/.ghosquad/profile.md"
  cp "$GQ_ROOT/templates/models.md" "$d/.ghosquad/models.md"
  printf '%s\n' "$d"
}
test_end_enqueues_ghosquad_session() {
  d=$(mem_profile); t="$d/s9.jsonl"; echo '{"input":{"skill":"ghosquad:lead"}}' > "$t"
  hook session-end "{\"session_id\":\"s9\",\"transcript_path\":\"$t\",\"cwd\":\"$d\"}"
  assert_contains "$(cat "$d/mem/.queue")" "s9" "queued"
}
test_end_skips_plain_session() {
  d=$(mem_profile); t="$d/s8.jsonl"; echo '{}' > "$t"
  hook session-end "{\"session_id\":\"s8\",\"transcript_path\":\"$t\",\"cwd\":\"$d\"}"
  assert_eq "$(cat "$d/mem/.queue")" "" "not queued"
}
test_start_catches_up_missed_session() {
  d=$(mem_profile); mkdir "$d/t"; touch -t 202001010000 "$d/mem/.since"
  echo '{"input":{"skill":"ghosquad:lead"}}' > "$d/t/old.jsonl"; touch -t 202501010000 "$d/t/old.jsonl"
  echo '{"input":{"skill":"ghosquad:lead"}}' > "$d/t/busy.jsonl"
  echo '{}' > "$d/t/plain.jsonl"; touch -t 202501010000 "$d/t/plain.jsonl"
  echo '{}' > "$d/t/now.jsonl"
  GHOSQUAD_NO_WORKER=1 hook session-start "{\"session_id\":\"now\",\"transcript_path\":\"$d/t/now.jsonl\",\"cwd\":\"$d\"}" >/dev/null
  assert_contains "$(cat "$d/mem/.queue")" "old" "caught up"
  assert_not_contains "$(cat "$d/mem/.queue")" "busy" "active session left alone"
  assert_contains "$(cat "$d/mem/.skipped")" "plain" "non-counting remembered"
}
test_start_shows_vault_reminder() {
  d=$(mem_profile); mkdir "$d/vault"
  sed "s#^vault: off#vault: $d/vault#" "$d/.ghosquad/profile.md" > "$d/x" && mv "$d/x" "$d/.ghosquad/profile.md"
  gq_state_set "$d/mem/.state" backups_since_vault 5
  out=$(GHOSQUAD_NO_WORKER=1 hook session-start "{\"cwd\":\"$d\"}")
  assert_contains "$out" "reminder-off" "reminder"
}

test_prompt_g_comma_triggers() { assert_contains "$(hook prompt-submit '{"prompt":"G, what did we do?"}')" "router" "g"; }
test_prompt_squad_colon_triggers() { assert_contains "$(hook prompt-submit '{"prompt":"  squad: fix it"}')" "router" "squad"; }
test_prompt_go_does_not_trigger() { assert_eq "$(hook prompt-submit '{"prompt":"Go to the file"}')" "" "go"; }
test_prompt_g_string_does_not_trigger() { assert_eq "$(hook prompt-submit '{"prompt":"G string test"}')" "" "gstring"; }

test_run_hook_works_with_posix_sh() {
  for s in sh dash; do
    command -v "$s" >/dev/null 2>&1 || continue
    out=$(printf '{"prompt":"G, hi"}' | CLAUDE_PLUGIN_ROOT="$GQ_ROOT" "$s" "$GQ_ROOT/hooks/run-hook.cmd" prompt-submit 2>&1)
    assert_contains "$out" "router" "run-hook via $s"
  done
}
test_run_hook_windows_part_looks_for_user_git_and_skips_wsl() {
  t=$(cat "$GQ_ROOT/hooks/run-hook.cmd")
  assert_contains "$t" 'LOCALAPPDATA%\Programs\Git\bin\bash.exe' "user git"
  assert_contains "$t" 'System32' "skip wsl"
}
test_catch_up_is_fast_with_many_known_sessions() {
  d=$(mem_profile); mkdir "$d/t"; touch -t 202001010000 "$d/mem/.since"
  i=0; while [ $i -lt 500 ]; do
    echo '{}' > "$d/t/s$i.jsonl"; touch -t 202501010000 "$d/t/s$i.jsonl"; echo "s$i" >> "$d/mem/.skipped"; i=$((i+1))
  done
  SECONDS=0; gq_catch_up "$d/mem" ghosquad "$d/t" cur
  [ "$SECONDS" -lt 3 ] || { echo "FAIL: catch_up took ${SECONDS}s"; fail=1; }
  assert_eq "$(wc -l < "$d/mem/.skipped" | tr -d ' ')" "500" "no dupes"
}
test_end_skips_when_writer_off() {
  d=$(mem_profile); gq_role_set "$d/.ghosquad/models.md" writer off
  t="$d/s7.jsonl"; echo '{"input":{"skill":"ghosquad:lead"}}' > "$t"
  hook session-end "{\"session_id\":\"s7\",\"transcript_path\":\"$t\",\"cwd\":\"$d\"}"
  assert_eq "$(cat "$d/mem/.queue")" "" "not queued"
}
test_start_catch_up_skips_when_writer_off() {
  d=$(mem_profile); gq_role_set "$d/.ghosquad/models.md" writer off; mkdir "$d/t"; touch -t 202001010000 "$d/mem/.since"
  echo '{"input":{"skill":"ghosquad:lead"}}' > "$d/t/old.jsonl"; touch -t 202501010000 "$d/t/old.jsonl"
  echo '{}' > "$d/t/now.jsonl"
  GHOSQUAD_NO_WORKER=1 hook session-start "{\"session_id\":\"now\",\"transcript_path\":\"$d/t/now.jsonl\",\"cwd\":\"$d\"}" >/dev/null
  assert_eq "$(cat "$d/mem/.queue")" "" "not queued"
}
