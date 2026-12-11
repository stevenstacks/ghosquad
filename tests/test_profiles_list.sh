. "$GQ_ROOT/scripts/lib/all.sh"

mk_home() { h=$(mk_tmp); export HOME="$h" XDG_CONFIG_HOME="$h/cfg"; }
mk_prof() {
  d=$(mk_tmp); mkdir -p "$d/.ghosquad" "$d/mem"
  sed -e "s#<memory path>#$d/mem#" -e 's/^runtime: .*/runtime: plain/' "$GQ_ROOT/templates/profile.solo.md" > "$d/.ghosquad/profile.md"
  sed -e 's/| on | - | - |/| on | sh | model-x |/' "$GQ_ROOT/templates/models.md" > "$d/.ghosquad/models.md"
  mkdir -p "$d/hosts/sh"; touch "$d/hosts/sh/agent.sh"
  (cd "$d" && pwd)
}
set_key() { sed "s#^$2:.*#$2: $3#" "$1/.ghosquad/profile.md" > "$1/x" && mv "$1/x" "$1/.ghosquad/profile.md"; }

test_health_schema_4_reports_new_keys() {
  mk_home; d=$(mk_prof); set_key "$d" schema 4
  grep -Ev '^(decide|sync|git_email):' "$d/.ghosquad/profile.md" > "$d/x" && mv "$d/x" "$d/.ghosquad/profile.md"
  out=$(GQ_HOSTS_DIR="$d/hosts" gq_health "$d")
  assert_contains "$out" "profile schema 4 is older than 5" "schema"
  for k in decide sync git_email; do assert_contains "$out" "missing setting: $k" "$k"; done
}
test_health_bad_decide_value() {
  mk_home; d=$(mk_prof); set_key "$d" decide always
  assert_contains "$(GQ_HOSTS_DIR="$d/hosts" gq_health "$d")" "invalid value for decide" "decide"
}
test_profiles_add_once() {
  mk_home; d=$(mk_prof); mkdir "$d/sub"
  gq_profiles_add "$d"; gq_profiles_add "$d/sub"
  assert_eq "$(cat "$XDG_CONFIG_HOME/ghosquad/profiles.txt")" "$d" "once"
}
test_profiles_add_no_profile_fails() { mk_home; assert_fails gq_profiles_add "$(mk_tmp)"; }
test_health_all() {
  mk_home; a=$(mk_prof); b=$(mk_prof); set_key "$b" backup sometimes
  gone="$(mk_tmp)/gone"
  mkdir -p "$XDG_CONFIG_HOME/ghosquad"
  printf '%s\r\n%s\n%s' "$a" "$gone" "$b" > "$XDG_CONFIG_HOME/ghosquad/profiles.txt"
  mkdir -p "$a/hosts2/sh"; touch "$a/hosts2/sh/agent.sh"
  out=$(GQ_HOSTS_DIR="$a/hosts2" gq_health_all)
  assert_contains "$out" "profile not found: $gone" "gone"
  assert_contains "$out" "$b:
invalid value for backup" "folder first"
  assert_not_contains "$out" "$a:" "healthy folder quiet"
}
test_gq_health_all_healthy() {
  mk_home; d=$(mk_prof); gq_profiles_add "$d"
  assert_eq "$(GQ_HOSTS_DIR="$d/hosts" bash "$GQ_ROOT/scripts/gq" health --all)" "healthy" "all healthy"
}
test_health_git_email() {
  mk_home; d=$(mk_prof); git -C "$d" init -q; git -C "$d" config user.email a@example.com
  set_key "$d" git_email b@example.com
  assert_contains "$(GQ_HOSTS_DIR="$d/hosts" gq_health "$d")" "git email is a@example.com, profile wants b@example.com" "differs"
  set_key "$d" git_email a@example.com
  assert_not_contains "$(GQ_HOSTS_DIR="$d/hosts" gq_health "$d")" "git email" "same"
  set_key "$d" git_email off
  assert_not_contains "$(GQ_HOSTS_DIR="$d/hosts" gq_health "$d")" "git email" "off"
}
