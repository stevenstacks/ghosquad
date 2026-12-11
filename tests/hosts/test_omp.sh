FX="$GQ_ROOT/tests/hosts/fixtures"
test_omp_reader_keeps_user_and_assistant_text() {
  out=$(bash "$GQ_ROOT/hosts/omp/transcript.sh" "$FX/omp-session.jsonl")
  assert_contains "$out" "USER: Fix the login bug." "user"
  assert_contains "$out" "ASSISTANT: The fix is ready." "assistant"
  assert_not_contains "$out" "Hidden reasoning" "no thinking"
  assert_not_contains "$out" "tool output" "no tool result"
}
test_omp_reader_missing_file_fails() { assert_fails bash "$GQ_ROOT/hosts/omp/transcript.sh" /nonexistent.jsonl; }
