. "$GQ_ROOT/scripts/lib/all.sh"
clean() { env -u ANTIGRAVITY_AGENT -u PI_SESSION_ID -u OPENCODE -u CLAUDECODE -u GHOSQUAD_HOST "$@"; }
test_host_env_override() { assert_eq "$(GHOSQUAD_HOST=omp gq_host)" "omp" "override"; }
test_host_marker_order() {
  assert_eq "$(clean OPENCODE=1 CLAUDECODE=1 bash -c ". '$GQ_ROOT/scripts/lib/all.sh'; cd /; gq_host")" "opencode" "opencode first"
}
test_host_unknown_fails() { assert_fails clean bash -c ". '$GQ_ROOT/scripts/lib/all.sh'; cd /; gq_host"; }
test_host_from_profile() {
  d=$(mk_tmp); mkdir -p "$d/.ghosquad"; printf -- '---\nhost: omp\n---\n' > "$d/.ghosquad/profile.md"
  assert_eq "$(cd "$d" && clean bash -c ". '$GQ_ROOT/scripts/lib/all.sh'; gq_host")" "omp" "profile"
}
test_host_cap() {
  assert_eq "$(gq_host_cap cli opencode)" "opencode" "cli"
  assert_eq "$(gq_host_cap cli claude-code)" "claude" "cc cli"
  assert_eq "$(gq_host_cap cli agy)" "agy" "agy cli"
}
test_skill_ref() {
  assert_eq "$(GHOSQUAD_HOST=claude-code gq_skill_ref lead)" "ghosquad:lead" "cc"
  assert_eq "$(GHOSQUAD_HOST=opencode gq_skill_ref lead)" "ghosquad-lead" "oc"
  assert_eq "$(GHOSQUAD_HOST=agy gq_skill_ref lead)" "ghosquad-lead" "agy"
  assert_eq "$(GHOSQUAD_HOST=agy gq_skill_ref ghosquad)" "ghosquad" "agy router"
}
test_session_id() {
  assert_eq "$(GHOSQUAD_HOST=opencode OPENCODE_SESSION_ID=ses_1 gq_session_id)" "ses_1" "sid"
  assert_eq "$(GHOSQUAD_HOST=agy ANTIGRAVITY_CONVERSATION_ID=conv_1 gq_session_id)" "conv_1" "agy sid"
}
test_host_agy_marker() {
  assert_eq "$(clean ANTIGRAVITY_AGENT=1 bash -c ". '$GQ_ROOT/scripts/lib/all.sh'; cd /; gq_host")" "agy" "agy marker"
}
test_gq_root() { assert_eq "$(bash "$GQ_ROOT/scripts/gq" root)" "$GQ_ROOT" "root"; }
