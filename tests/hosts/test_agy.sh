FX="$GQ_ROOT/tests/hosts/fixtures"
agy_hook() { printf "%s" "$2" | bash "$GQ_ROOT/hosts/agy/hooks/$1"; }

test_agy_reader_keeps_user_and_assistant_text() {
  out=$(bash "$GQ_ROOT/hosts/agy/transcript.sh" "$FX/agy-transcript.jsonl")
  assert_contains "$out" "USER: Fix the login bug in repo-a." "user"
  assert_contains "$out" "ASSISTANT: I found the cause in auth.ts. The fix is ready." "assistant"
  assert_not_contains "$out" "Hidden reasoning" "no thinking"
  assert_not_contains "$out" "tool output" "no tool output"
  assert_not_contains "$out" "tool arg should not appear" "no tool call args"
  assert_not_contains "$out" "ADDITIONAL_METADATA" "no metadata"
}
test_agy_reader_resolves_conversation_id() {
  d=$(mk_tmp); mkdir -p "$d/brain/conv-1/.system_generated/logs"
  cp "$FX/agy-transcript.jsonl" "$d/brain/conv-1/.system_generated/logs/transcript_full.jsonl"
  out=$(ANTIGRAVITY_APP_DATA_DIR="$d" bash "$GQ_ROOT/hosts/agy/transcript.sh" conv-1)
  assert_contains "$out" "USER: Fix the login bug in repo-a." "resolved by id"
}
test_agy_reader_missing_file_fails() {
  assert_fails bash "$GQ_ROOT/hosts/agy/transcript.sh" /nonexistent.jsonl
}
test_agy_hook_start_no_profile_returns_empty_json() {
  d=$(mk_tmp)
  assert_eq "$(agy_hook session-start "{\"cwd\":\"$d\"}")" "{}" "empty json"
}
test_agy_hook_start_problem_injects_system_message() {
  d=$(mk_tmp); mkdir -p "$d/.ghosquad"; printf -- '---\nschema: 1\n---\n' > "$d/.ghosquad/profile.md"
  out=$(agy_hook session-start "{\"cwd\":\"$d\"}")
  assert_contains "$out" '"injectSteps"' "injectSteps"
  assert_contains "$out" "/ghosquad update" "hint"
}
test_agy_hook_prompt_triggers_on_first_invocation_only() {
  out0=$(agy_hook prompt-submit '{"invocationNum":0,"lastUserInput":"G, plan it"}')
  assert_contains "$out0" '"injectSteps"' "first invocation injects"
  assert_contains "$out0" "ghosquad router skill" "router hint"
  out1=$(agy_hook prompt-submit '{"invocationNum":1,"lastUserInput":"G, plan it"}')
  assert_eq "$out1" "{}" "follow-up invocation skips"
}
test_agy_hook_prompt_ignores_normal_text() {
  assert_eq "$(agy_hook prompt-submit '{"invocationNum":0,"lastUserInput":"Go to the file"}')" "{}" "normal text"
}
test_agy_hook_stop_queues_used_session_and_returns_stop() {
  d=$(mk_tmp); mkdir -p "$d/.ghosquad"; . "$GQ_ROOT/scripts/lib/all.sh"; gq_memory_init "$d/mem"
  sed "s#<memory path>#$d/mem#" "$GQ_ROOT/templates/profile.solo.md" > "$d/.ghosquad/profile.md"
  cp "$GQ_ROOT/templates/models.md" "$d/.ghosquad/models.md"
  echo conv-9 > "$d/mem/.used"
  out=$(agy_hook session-end "{\"conversationId\":\"conv-9\",\"transcriptPath\":\"$FX/agy-transcript.jsonl\",\"cwd\":\"$d\",\"terminationReason\":\"NO_TOOL_CALL\"}")
  assert_eq "$out" '{"decision":"stop"}' "stop decision"
  assert_contains "$(cat "$d/mem/.queue")" "conv-9	$FX/agy-transcript.jsonl	agy" "queued with agy host"
}
