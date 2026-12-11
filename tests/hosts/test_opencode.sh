FX="$GQ_ROOT/tests/hosts/fixtures"
test_opencode_reader_keeps_user_and_text_parts() {
  out=$(bash "$GQ_ROOT/hosts/opencode/transcript.sh" "$FX/opencode-export.json")
  assert_contains "$out" "USER: Fix the login bug in repo-a." "user"
  assert_contains "$out" "ASSISTANT: I found the cause in auth.ts. The fix is ready." "assistant text parts"
  assert_not_contains "$out" "Hidden reasoning" "no reasoning"
  assert_not_contains "$out" "idle" "no idle"
}
test_opencode_reader_fails_without_cli() {
  assert_fails env PATH=/nonexistent /bin/bash "$GQ_ROOT/hosts/opencode/transcript.sh" ses_none
}
test_opencode_reader_no_double_text_after_nested_object() {
  out=$(bash "$GQ_ROOT/hosts/opencode/transcript.sh" "$FX/opencode-export.json")
  assert_not_contains "$out" "ready. The fix is ready." "no double"
}
