. "$GQ_ROOT/scripts/lib/all.sh"

transcript() {
  f="$(mk_tmp)/s1.jsonl"
  cat > "$f" <<'EOT'
{"type":"user","message":{"role":"user","content":"fix the login bug, token=abc123secret"}}
{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Skill","input":{"skill":"ghosquad:lead"}}]}}
{"type":"user","message":{"content":[{"type":"tool_result","content":"big output"}]}}
{"type":"assistant","message":{"content":[{"type":"text","text":"I fixed it. Key sk-abcdefghijklmnopqrstuv"}]}}
EOT
  printf '%s\n' "$f"
}

test_counts_ghosquad_session() { assert_ok gq_session_counts ghosquad "$(transcript)"; }
test_recall_only_does_not_count() {
  f="$(mk_tmp)/s.jsonl"; echo '{"type":"assistant","message":{"content":[{"type":"tool_use","input":{"skill":"ghosquad:recall"}}]}}' > "$f"
  assert_fails gq_session_counts ghosquad "$f"
}
test_manual_never_counts() { assert_fails gq_session_counts manual "$(transcript)"; }
test_all_counts_any() { f="$(mk_tmp)/s.jsonl"; echo '{}' > "$f"; assert_ok gq_session_counts all "$f"; }
test_transcript_text_drops_tools_and_secrets() {
  t=$(gq_transcript_text "$(transcript)")
  assert_not_contains "$t" "tool_result" "tool"
  assert_not_contains "$t" "abc123secret" "token"
  assert_not_contains "$t" "sk-abcdefghij" "key"
  assert_contains "$t" "I fixed it" "text"
}
test_enqueue_once() {
  m=$(mk_tmp); gq_memory_init "$m"
  gq_enqueue "$m" s1 /t/s1.jsonl; gq_enqueue "$m" s1 /t/s1.jsonl
  assert_eq "$(wc -l < "$m/.queue" | tr -d ' ')" "1" "once"
}
test_write_summary() {
  m=$(mk_tmp); gq_memory_init "$m"
  gq_write_summary "$m" s1abcdef "LOG:
- Fixed the login bug.
DECISIONS:
- Use short tokens — fewer leaks.
LESSONS:
- none"
  day=$(date +%Y-%m-%d)
  assert_contains "$(cat "$m/log/$day.md")" "Fixed the login bug." "log"
  assert_contains "$(cat "$m/wiki/decisions.md")" "Use short tokens" "decision"
  assert_not_contains "$(cat "$m/wiki/lessons.md")" "none" "no none"
  assert_contains "$(cat "$m/index.md")" "log/$day.md" "index"
}
test_write_summary_rejects_bad_output() { m=$(mk_tmp); gq_memory_init "$m"; assert_fails gq_write_summary "$m" s1 "I cannot help"; }
test_vault_reminder_schedule() {
  m=$(mk_tmp); gq_memory_init "$m"
  for i in 1 2 3 4; do gq_backup_counted "$m"; done
  assert_eq "$(gq_vault_reminder "$m")" "" "4: none"
  gq_backup_counted "$m"; assert_contains "$(gq_vault_reminder "$m")" "5 backups" "5: shown"
  assert_eq "$(gq_vault_reminder "$m")" "" "not twice"
  for i in $(seq 10); do gq_backup_counted "$m"; done
  assert_contains "$(gq_vault_reminder "$m")" "15 backups" "15: shown"
  gq_state_set "$m/.state" reminder off
  for i in $(seq 10); do gq_backup_counted "$m"; done
  assert_eq "$(gq_vault_reminder "$m")" "" "off"
}
test_counts_slash_command_form() {
  f="$(mk_tmp)/s.jsonl"
  echo '{"message":{"content":"<command-message>ghosquad:lead</command-message>\n<command-name>/ghosquad:lead</command-name>\n<command-args>ABC-123</command-args>"}}' > "$f"
  assert_ok gq_session_counts ghosquad "$f"
}
test_slash_recall_does_not_count() {
  f="$(mk_tmp)/s.jsonl"
  echo '{"message":{"content":"<command-name>/ghosquad:recall</command-name>"}}' > "$f"
  assert_fails gq_session_counts ghosquad "$f"
}
test_redact_env_and_json_forms() {
  in='DB_PASSWORD=hunter2 API_KEY=abc TOKEN=x AWS_SECRET_ACCESS_KEY=xyz {\"password\": \"pw1\"} "password":"pw2" "api_key": "k3" Secret: s4'
  out=$(printf '%s\n' "$in" | gq_redact)
  for v in hunter2 abc xyz pw1 pw2 k3 s4; do assert_not_contains "$out" "$v" "redact $v"; done
  assert_contains "$out" "DB_PASSWORD" "keeps key name"
}
test_transcript_text_drops_long_code_fence() {
  f="$(mk_tmp)/s.jsonl"
  code=$(awk 'BEGIN{for(i=0;i<60;i++) printf "line%d of code\\n", i}')
  printf '{"type":"assistant","message":{"content":[{"type":"text","text":"before ```%s``` after"}]}}\n' "$code" > "$f"
  t=$(gq_transcript_text "$f")
  assert_not_contains "$t" "line30" "code gone"
  assert_contains "$t" "[code removed]" "marker"
  assert_contains "$t" "before" "text kept"
}
test_transcript_text_keeps_short_code_fence() {
  f="$(mk_tmp)/s.jsonl"
  printf '{"type":"assistant","message":{"content":[{"type":"text","text":"run ```ls -la``` ok"}]}}\n' > "$f"
  assert_contains "$(gq_transcript_text "$f")" "ls -la" "short kept"
}
