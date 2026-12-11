. "$GQ_ROOT/scripts/lib/all.sh"
unset GHOSQUAD_RUNTIME

caps_of() {
  _o=
  for _k in cli agents wait send worktree report nested pane; do _o="$_o $(gq_runtime_cap "$_k" "$1")"; done
  printf '%s\n' "${_o# }"
}
rt_profile() {
  d=$(mk_tmp); mkdir -p "$d/.ghosquad"; printf -- '---\nruntime: %s\n---\n' "$1" > "$d/.ghosquad/profile.md"
  printf '%s\n' "$d"
}
fake_runtimes() {
  d=$(mk_tmp); mkdir -p "$d/x"
  printf '| runtime | cli |\n|---|---|\n| x | %s |\n' "$1" > "$d/list.md"
  printf '## Capabilities\n\n| cap | value |\n|---|---|\n| cli | %s |\n' "$1" > "$d/x/adapter.md"
  printf '%s\n' "$d"
}

test_runtime_caps_herdr() { assert_eq "$(caps_of herdr)" "hc any block message leader file yes yes" "herdr"; }
test_runtime_caps_orca() { assert_eq "$(caps_of orca)" "orca any wake message runtime message yes yes" "orca"; }
test_runtime_caps_plain() { assert_eq "$(caps_of plain)" "- claude-code poll restart script file no no" "plain"; }
test_runtime_unknown_cap_fails() { assert_fails bash "$GQ_ROOT/scripts/gq" runtime cap nope orca; }
test_runtime_unknown_runtime_fails() { assert_fails bash "$GQ_ROOT/scripts/gq" runtime cap wait nope; }
test_runtime_path_value_fails() {
  d=$(mk_tmp); mkdir -p "$d/runtimes" "$d/evil"
  printf '| runtime | cli |\n|---|---|\n| x | - |\n' > "$d/runtimes/list.md"
  printf '## Capabilities\n\n| cap | value |\n|---|---|\n| wait | block |\n' > "$d/evil/adapter.md"
  GQ_RUNTIMES_DIR="$d/runtimes"
  assert_fails gq_runtime_cap wait ../evil
}
test_runtime_env_unlisted_fails() { assert_fails env GHOSQUAD_RUNTIME=../x bash "$GQ_ROOT/scripts/gq" runtime; }
test_runtime_profile_unlisted_fails() {
  d=$(rt_profile ../x); cd "$d" || return
  assert_fails bash "$GQ_ROOT/scripts/gq" runtime
  assert_eq "$(gq_runtime 2>&1)" "Unknown runtime: ../x" "message"
}
test_runtime_env_wins() { d=$(rt_profile orca); assert_eq "$(cd "$d" && GHOSQUAD_RUNTIME=herdr gq_runtime)" "herdr" "env"; }
test_runtime_from_profile() {
  d=$(rt_profile orca); assert_eq "$(cd "$d" && bash "$GQ_ROOT/scripts/gq" runtime)" "orca" "profile"
  assert_eq "$(cd "$d" && bash "$GQ_ROOT/scripts/gq" runtime cap wait)" "wake" "active cap"
}
test_runtime_default_plain() { d=$(mk_tmp); assert_eq "$(cd "$d" && gq_runtime)" "plain" "default"; }
test_runtime_health_missing_cli() {
  d=$(rt_profile x); r=$(fake_runtimes gq-no-such-cli)
  assert_contains "$(GQ_RUNTIMES_DIR=$r gq_health "$d")" "runtime x: gq-no-such-cli is not installed" "missing"
}
test_runtime_health_found_cli() {
  d=$(rt_profile x); r=$(fake_runtimes sh)
  assert_not_contains "$(GQ_RUNTIMES_DIR=$r gq_health "$d")" "is not installed" "found"
}
test_runtime_for_cli() { assert_eq "$(gq_runtime_for_cli hc)" "herdr" "map"; assert_fails gq_runtime_for_cli nope; }
test_runtime_detect_maps_cli() {
  r=$(fake_runtimes sh); o=$(GQ_RUNTIMES_DIR=$r gq_detect)
  assert_contains "$o" "runtime_cli: sh" "cli"
  assert_contains "$o" "runtime: x" "name"
}
