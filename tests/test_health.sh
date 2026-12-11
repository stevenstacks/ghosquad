. "$GQ_ROOT/scripts/lib/all.sh"

healthy_dir() {
  d=$(mk_tmp); mkdir -p "$d/.ghosquad" "$d/mem"
  sed -e "s#<memory path>#$d/mem#" -e 's/^runtime: .*/runtime: plain/' "$GQ_ROOT/templates/profile.solo.md" > "$d/.ghosquad/profile.md"
  sed -e 's/| on | - | - |/| on | sh | model-x |/' "$GQ_ROOT/templates/models.md" > "$d/.ghosquad/models.md"
  mkdir -p "$d/hosts/sh"; touch "$d/hosts/sh/agent.sh"
  printf '%s\n' "$d"
}
health() { GQ_HOSTS_DIR="$1/hosts" gq_health "$1"; }

test_health_ok() { d=$(healthy_dir); assert_eq "$(health "$d")" "" "ok"; }
test_health_no_profile_silent() { d=$(mk_tmp); assert_eq "$(health "$d")" "" "none"; }
test_health_old_schema() { d=$(healthy_dir); sed 's/^schema: [0-9]*/schema: 1/' "$d/.ghosquad/profile.md" > "$d/x" && mv "$d/x" "$d/.ghosquad/profile.md"; assert_contains "$(health "$d")" "schema 1" "old"; }
test_health_missing_key() { d=$(healthy_dir); grep -v '^backup:' "$d/.ghosquad/profile.md" > "$d/x" && mv "$d/x" "$d/.ghosquad/profile.md"; assert_contains "$(health "$d")" "missing setting: backup" "missing"; }
test_health_bad_value() { d=$(healthy_dir); sed 's/^backup: .*/backup: sometimes/' "$d/.ghosquad/profile.md" > "$d/x" && mv "$d/x" "$d/.ghosquad/profile.md"; assert_contains "$(health "$d")" "backup" "bad"; }
test_health_conditional_key_skipped() { d=$(healthy_dir); assert_not_contains "$(health "$d")" "ticket_access" "skip"; }
test_health_memory_missing() { d=$(healthy_dir); rmdir "$d/mem"; assert_contains "$(health "$d")" "memory folder not found" "mem"; }
test_health_role_not_set() { d=$(healthy_dir); cp "$GQ_ROOT/templates/models.md" "$d/.ghosquad/models.md"; assert_contains "$(health "$d")" "role leader has no model" "role"; }
test_health_v1_only() {
  d=$(mk_tmp); git -C "$d" init -q; mkdir -p "$d/.claude"; echo x > "$d/.claude/ghosquad.md"
  assert_contains "$(health "$d")" "v0.1" "v1"
}
test_detect_pr_host() {
  d=$(mk_tmp); git -C "$d" init -q; git -C "$d" remote add origin git@bitbucket.org:team/repo-a.git
  assert_contains "$(cd "$d" && gq_detect)" "pr_host: bitbucket" "host"
}
test_scan_groups_repos() {
  d=$(mk_tmp); mkdir -p "$d/Work/repo-a"; git -C "$d/Work/repo-a" init -q
  git -C "$d/Work/repo-a" remote add origin https://bitbucket.org/team/repo-a.git
  assert_contains "$(gq_scan "$d")" "$d/Work	bitbucket.org" "scan"
}
test_health_profile_inside_git_repo() {
  d=$(healthy_dir); git -C "$d" init -q
  assert_contains "$(health "$d")" "profile folder is inside a git repo: " "in repo"
}
test_health_team_template_complete() {
  d=$(healthy_dir)
  sed -e "s#<memory path>#$d/mem#" -e 's/^runtime: .*/runtime: plain/' "$GQ_ROOT/templates/profile.team.md" > "$d/.ghosquad/profile.md"
  assert_not_contains "$(health "$d")" "missing setting" "team keys"
  assert_not_contains "$(health "$d")" "invalid value" "team values"
}
test_health_old_claude_agent_name() {
  d=$(healthy_dir); sed 's/| leader | on | sh | model-x |/| leader | on | claude | model-x |/' "$d/.ghosquad/models.md" > "$d/x" && mv "$d/x" "$d/.ghosquad/models.md"
  assert_contains "$(gq_health "$d")" "agent claude is renamed to claude-code" "rename"
}
test_health_model_form_mismatch() {
  d=$(healthy_dir); sed 's/| leader | on | sh | model-x |/| leader | on | opencode | model-x |/' "$d/.ghosquad/models.md" > "$d/x" && mv "$d/x" "$d/.ghosquad/models.md"
  assert_contains "$(gq_health "$d")" "does not fit agent opencode" "provider form"
  sed 's/| leader | on | opencode | model-x |/| leader | on | claude-code | prov\/model-x |/' "$d/.ghosquad/models.md" > "$d/x" && mv "$d/x" "$d/.ghosquad/models.md"
  assert_contains "$(gq_health "$d")" "does not fit agent claude-code" "plain form"
}
test_health_bad_host_value() {
  d=$(healthy_dir); sed 's/^host: .*/host: vim/' "$d/.ghosquad/profile.md" > "$d/x" && mv "$d/x" "$d/.ghosquad/profile.md"
  assert_contains "$(health "$d")" "invalid value for host" "host"
}
