test_claude_wrapper_passes_stdin_and_no_tools() {
  d=$(mk_tmp)
  printf '#!/usr/bin/env bash\necho "ARGS:$*"; cat\n' > "$d/claude"; chmod +x "$d/claude"
  out=$(printf 'hello' | PATH="$d:$PATH" bash "$GQ_ROOT/hosts/claude-code/agent.sh" model-x)
  assert_contains "$out" "--model model-x" "model"
  assert_contains "$out" "--tools" "no tools"
  assert_contains "$out" "--strict-mcp-config" "no mcp"
  assert_contains "$out" "--disable-slash-commands" "no skills"
  assert_contains "$out" "--setting-sources" "no settings"
  assert_contains "$out" "hello" "stdin"
}
test_wrapper_fails_on_empty_answer() {
  d=$(mk_tmp); printf '#!/usr/bin/env bash\ncat >/dev/null\n' > "$d/claude"; chmod +x "$d/claude"
  assert_fails sh -c "printf x | PATH='$d:$PATH' bash '$GQ_ROOT/hosts/claude-code/agent.sh' m"
}
test_opencode_wrapper_is_read_only() {
  d=$(mk_tmp)
  printf '#!/usr/bin/env bash\nprintf "\\033[0m\\n> plan · m\\nARGS:%%s\\n" "$*"\n' > "$d/opencode"; chmod +x "$d/opencode"
  out=$(printf 'hello' | PATH="$d:$PATH" bash "$GQ_ROOT/hosts/opencode/agent.sh" model-x)
  assert_contains "$out" "--agent plan" "plan agent"
  assert_not_contains "$out" "> plan" "header removed"
}
test_opencode_wrapper_uses_readonly_agent_when_installed() {
  d=$(mk_tmp); h=$(mk_tmp); mkdir -p "$h/opencode/agents"; touch "$h/opencode/agents/ghosquad-readonly.md"
  printf '#!/usr/bin/env bash\necho "ARGS:$*"\n' > "$d/opencode"; chmod +x "$d/opencode"
  out=$(printf 'hi' | XDG_CONFIG_HOME="$h" PATH="$d:$PATH" bash "$GQ_ROOT/hosts/opencode/agent.sh" m)
  assert_contains "$out" "--agent ghosquad-readonly" "readonly agent"
}
test_omp_wrapper_is_read_only() {
  d=$(mk_tmp)
  printf '#!/usr/bin/env bash\necho "ARGS:$*"; cat\n' > "$d/omp"; chmod +x "$d/omp"
  out=$(printf 'hello' | PATH="$d:$PATH" bash "$GQ_ROOT/hosts/omp/agent.sh" model-x)
  assert_contains "$out" "--tools read,grep,glob,find" "read-only tools"
  assert_contains "$out" "--no-session" "no session"
  assert_contains "$out" "--model model-x" "model"
  assert_contains "$out" "hello" "stdin"
}
test_gq_agent_run_maps_old_claude_name() {
  . "$GQ_ROOT/scripts/lib/all.sh"
  assert_eq "$(gq_agent_runner claude)" "$GQ_ROOT/hosts/claude-code/agent.sh" "old name"
}
test_opencode_wrapper_uses_readonly_agent_when_installed() {
  d=$(mk_tmp); h=$(mk_tmp); mkdir -p "$h/opencode/agents"; touch "$h/opencode/agents/ghosquad-readonly.md"
  printf '#!/usr/bin/env bash\necho "ARGS:$*"\n' > "$d/opencode"; chmod +x "$d/opencode"
  out=$(printf 'hi' | XDG_CONFIG_HOME="$h" PATH="$d:$PATH" bash "$GQ_ROOT/hosts/opencode/agent.sh" m)
  assert_contains "$out" "--agent ghosquad-readonly" "readonly agent"
}
test_omp_wrapper_is_read_only() {
  d=$(mk_tmp)
  printf '#!/usr/bin/env bash\necho "ARGS:$*"; cat\n' > "$d/omp"; chmod +x "$d/omp"
  out=$(printf 'hello' | PATH="$d:$PATH" bash "$GQ_ROOT/hosts/omp/agent.sh" model-x)
  assert_contains "$out" "--tools read,grep,glob,find" "read-only tools"
  assert_contains "$out" "--no-session" "no session"
  assert_contains "$out" "--model model-x" "model"
  assert_contains "$out" "hello" "stdin"
}
test_agent_runner_maps_old_claude_name() {
  . "$GQ_ROOT/scripts/lib/all.sh"
  assert_eq "$(gq_agent_runner claude)" "$GQ_ROOT/hosts/claude-code/agent.sh" "old name"
}
test_opencode_wrapper_falls_back_to_plan() {
  d=$(mk_tmp); h=$(mk_tmp); mkdir -p "$h/opencode/agents"; touch "$h/opencode/agents/ghosquad-readonly.md"
  printf '#!/usr/bin/env bash\ncase "$*" in *ghosquad-readonly*) echo "Agent not found" >&2; exit 1;; esac\necho "ARGS:$*"\n' > "$d/opencode"; chmod +x "$d/opencode"
  out=$(printf 'hi' | XDG_CONFIG_HOME="$h" PATH="$d:$PATH" bash "$GQ_ROOT/hosts/opencode/agent.sh" m 2>/dev/null)
  assert_contains "$out" "--agent plan" "fallback"
}
test_agy_wrapper_passes_prompt_and_flags() {
  d=$(mk_tmp)
  printf '#!/usr/bin/env bash\necho "ARGS:$*"\n' > "$d/agy"; chmod +x "$d/agy"
  out=$(printf 'hello' | PATH="$d:$PATH" bash "$GQ_ROOT/hosts/agy/agent.sh" model-x)
  assert_contains "$out" "--model model-x" "model"
  assert_contains "$out" "--disable-slash-commands" "no skills"
  assert_contains "$out" "--sandbox" "sandbox"
  assert_contains "$out" "-p hello" "prompt"
}
