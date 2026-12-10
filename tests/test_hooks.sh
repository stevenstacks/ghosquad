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
