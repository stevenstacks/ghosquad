test_claude_wrapper_passes_stdin_and_no_tools() {
  d=$(mk_tmp)
  printf '#!/usr/bin/env bash\necho "ARGS:$*"; cat\n' > "$d/claude"; chmod +x "$d/claude"
  out=$(printf 'hello' | PATH="$d:$PATH" bash "$GQ_ROOT/scripts/agents/claude.sh" model-x)
  assert_contains "$out" "--model model-x" "model"
  assert_contains "$out" "--tools" "no tools"
  assert_contains "$out" "--strict-mcp-config" "no mcp"
  assert_contains "$out" "--disable-slash-commands" "no skills"
  assert_contains "$out" "--setting-sources" "no settings"
  assert_contains "$out" "hello" "stdin"
}
test_wrapper_fails_on_empty_answer() {
  d=$(mk_tmp); printf '#!/usr/bin/env bash\ncat >/dev/null\n' > "$d/claude"; chmod +x "$d/claude"
  assert_fails sh -c "printf x | PATH='$d:$PATH' bash '$GQ_ROOT/scripts/agents/claude.sh' m"
}
test_opencode_wrapper_is_read_only() {
  d=$(mk_tmp)
  printf '#!/usr/bin/env bash\nprintf "\\033[0m\\n> plan · m\\nARGS:%%s\\n" "$*"\n' > "$d/opencode"; chmod +x "$d/opencode"
  out=$(printf 'hello' | PATH="$d:$PATH" bash "$GQ_ROOT/scripts/agents/opencode.sh" model-x)
  assert_contains "$out" "--agent plan" "plan agent"
  assert_not_contains "$out" "> plan" "header removed"
}
