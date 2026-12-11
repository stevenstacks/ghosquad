gen_repo() {
  r=$(mk_tmp); git -C "$r" init -q
  printf '%s\n' "$1" > "$r/file.md"
  git -C "$r" add file.md
  printf '%s\n' "$r"
}
run_check() { ( cd "$1" && GHOSQUAD_DENYLIST="${2:-/nonexistent}" bash "$GQ_ROOT/scripts/check-generic.sh" ); }

test_clean_file_passes() { r=$(gen_repo "Use <memory path> and ABC-123."); assert_ok run_check "$r"; }
test_home_path_fails() { r=$(gen_repo "see /Users/bob/notes"); assert_fails run_check "$r"; }
test_windows_path_fails() { r=$(gen_repo 'see C:\Users\bob\notes'); assert_fails run_check "$r"; }
test_model_name_fails() { r=$(gen_repo "use gpt-5 here"); assert_fails run_check "$r"; }
test_deny_word_fails() {
  r=$(gen_repo "ticket at acmecorp"); d=$(mk_tmp); printf '# words\n\nacmecorp\n' > "$d/deny"
  assert_fails run_check "$r" "$d/deny"
}
test_allowed_string_passes() {
  r=$(gen_repo "author: acmecorp-dev"); printf 'acmecorp-dev\n' > "$r/.generic-allow"; git -C "$r" add .generic-allow
  d=$(mk_tmp); printf 'acmecorp\n' > "$d/deny"
  assert_ok run_check "$r" "$d/deny"
}
test_host_env_name_outside_hosts_fails() { r=$(gen_repo 'run gq mark-done ${CLAUDE_SESSION_ID}'); assert_fails run_check "$r"; }
test_host_env_name_inside_hosts_passes() {
  r=$(gen_repo "ok"); mkdir -p "$r/hosts/x"
  for f in adapter.md install.sh agent.sh transcript.sh; do echo 'PI_SESSION_ID' > "$r/hosts/x/$f"; done
  git -C "$r" add hosts; assert_ok run_check "$r"
}
test_host_folder_missing_part_fails() {
  r=$(gen_repo "ok"); mkdir -p "$r/hosts/x"; echo a > "$r/hosts/x/adapter.md"; git -C "$r" add hosts
  assert_fails run_check "$r"
}
gen_runtime() {
  r=$(gen_repo "ok"); mkdir -p "$r/runtimes/x"; echo '## Capabilities' > "$r/runtimes/x/adapter.md"
  for c in "$@"; do echo "| $c | v |" >> "$r/runtimes/x/adapter.md"; done
  git -C "$r" add runtimes; printf '%s\n' "$r"
}
test_runtime_with_all_caps_passes() {
  r=$(gen_runtime cli agents wait send worktree report nested pane); assert_ok run_check "$r"
}
test_runtime_missing_cap_fails() {
  r=$(gen_runtime cli agents wait send worktree report nested); assert_fails run_check "$r"
}
test_runtime_in_list_without_folder_fails() {
  r=$(gen_runtime cli agents wait send worktree report nested pane)
  printf '| runtime | cli |\n|---|---|\n| y | - |\n' > "$r/runtimes/list.md"; git -C "$r" add runtimes
  assert_fails run_check "$r"
}
test_api_key_word_passes() { r=$(gen_repo "set OPENAI_API_KEY first"); assert_ok run_check "$r"; }
