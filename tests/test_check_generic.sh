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
