gq() { bash "$GQ_ROOT/scripts/gq" "$@"; }
mk() {
  d=$(mk_tmp); mkdir -p "$d/.ghosquad"
  cp "$GQ_ROOT/templates/profile.solo.md" "$d/.ghosquad/profile.md"
  cp "$GQ_ROOT/templates/models.md" "$d/.ghosquad/models.md"
  printf '%s\n' "$d"
}
test_gq_profile() { d=$(mk); assert_eq "$(cd "$d" && gq profile)" "$d/.ghosquad/profile.md" "profile"; }
test_gq_get() { d=$(mk); assert_eq "$(cd "$d" && gq get type)" "solo" "get"; }
test_gq_cap_no_name_usage() {
  assert_fails gq runtime cap; assert_contains "$(gq runtime cap 2>&1)" "usage: gq runtime cap" "runtime"
  assert_contains "$(gq host cap 2>&1)" "usage: gq host cap" "host"
}
test_gq_cap_unknown_message() {
  assert_fails gq runtime cap nope orca
  assert_contains "$(gq runtime cap nope orca 2>&1)" "No runtime cap nope for orca" "runtime"
  assert_contains "$(gq host cap nope claude-code 2>&1)" "No host cap nope for claude-code" "host"
}
test_gq_role_off_on() {
  d=$(mk); (cd "$d" && gq role set skeptic off)
  assert_contains "$(cd "$d" && gq role list)" "skeptic off" "off"
}
test_gq_role_leader_off_fails() { d=$(mk); assert_fails sh -c "cd '$d' && bash '$GQ_ROOT/scripts/gq' role set leader off"; }
test_gq_unknown_command() { assert_fails gq nope; }

test_gq_reminder_off() {
  d=$(mk); m="$d/mem"; sed "s#<memory path>#$m#" "$d/.ghosquad/profile.md" > "$d/x" && mv "$d/x" "$d/.ghosquad/profile.md"; mkdir "$m"
  (cd "$d" && gq state set reminder off)
  assert_eq "$(cd "$d" && gq state get reminder)" "off" "off"
}
test_gq_role_migrate_renames_claude() {
  d=$(mk); (cd "$d" && gq role set builder on claude model-x && gq role migrate)
  assert_contains "$(cd "$d" && gq role get builder)" "claude-code model-x" "migrated"
}
test_gq_health_no_profile() {
  d=$(mk_tmp); assert_fails bash -c "cd '$d' && bash '$GQ_ROOT/scripts/gq' health"
  assert_contains "$(cd "$d" && gq health)" "no Ghosquad profile here" "no profile"
}
