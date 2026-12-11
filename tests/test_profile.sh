. "$GQ_ROOT/scripts/lib/all.sh"

mk_profile_dir() {
  d=$(mk_tmp); mkdir -p "$d/.ghosquad" "$d/repo-a/src"
  cat > "$d/.ghosquad/profile.md" <<'EOT'
---
schema: 2
name: work
branch: "{type}/{KEY}"    # type = feat | fix
tickets: none
---
# Rules
- name: not a key
EOT
  cp "$GQ_ROOT/templates/models.md" "$d/.ghosquad/models.md"
  printf '%s\n' "$d"
}

test_find_profile_walks_up() { d=$(mk_profile_dir); assert_eq "$(gq_find_profile "$d/repo-a/src")" "$d/.ghosquad/profile.md" "find"; }
test_find_profile_none() { d=$(mk_tmp); assert_fails gq_find_profile "$d"; }
test_get_strips_quotes_and_comment() { d=$(mk_profile_dir); assert_eq "$(gq_get "$d/.ghosquad/profile.md" branch)" "{type}/{KEY}" "branch"; }
test_get_ignores_body() { d=$(mk_profile_dir); assert_eq "$(gq_get "$d/.ghosquad/profile.md" name)" "work" "name"; }
test_get_missing_key_fails() { d=$(mk_profile_dir); assert_fails gq_get "$d/.ghosquad/profile.md" vault; }
test_get_crlf() {
  d=$(mk_tmp); printf -- '---\r\nname: w\r\n---\r\n' > "$d/p.md"
  assert_eq "$(gq_get "$d/p.md" name)" "w" "crlf"
}
test_schema_version() { assert_eq "$(gq_schema_version)" "5" "schema"; }
test_schema_keys_has_when() { assert_contains "$(gq_schema_keys)" "ticket_access|*|tickets!=none" "keys"; }
test_schema_roles() { assert_eq "$(gq_schema_roles | tr '\n' ' ')" "leader skeptic builder inspector tester writer " "roles"; }
test_role_row() { d=$(mk_profile_dir); assert_eq "$(gq_role_row "$d/.ghosquad/models.md" writer)" "on - -" "row"; }
test_role_set() {
  d=$(mk_profile_dir); m="$d/.ghosquad/models.md"
  gq_role_set "$m" skeptic off; gq_role_set "$m" writer on claude model-x
  assert_eq "$(gq_role_row "$m" skeptic)" "off - -" "off"
  assert_eq "$(gq_role_row "$m" writer)" "on claude model-x" "set"
}
test_role_set_leader_off_refused() { d=$(mk_profile_dir); assert_fails gq_role_set "$d/.ghosquad/models.md" leader off; }
test_role_add_missing() {
  d=$(mk_profile_dir); m="$d/.ghosquad/models.md"
  grep -v '^| writer ' "$m" > "$m.x" && mv "$m.x" "$m"
  gq_role_add_missing "$m"
  assert_eq "$(gq_role_row "$m" writer)" "on - -" "added"
  assert_eq "$(gq_role_row "$m" tester)" "on - -" "table intact"
}
