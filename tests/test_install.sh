fake_home() { h=$(mk_tmp); mkdir -p "$h/bin"; printf '%s\n' "$h"; }
inst() { h=$1; shift; HOME="$h" XDG_CONFIG_HOME="$h/.config" GQ_BIN_DIR="$h/bin" PI_CODING_AGENT_DIR= bash "$GQ_ROOT/scripts/gq" "$@"; }
test_install_opencode_links_skills_and_block() {
  h=$(fake_home); out=$(inst "$h" install opencode)
  assert_ok test -e "$h/.config/opencode/skills/ghosquad-lead/SKILL.md"
  assert_ok test -e "$h/.config/opencode/skills/ghosquad/SKILL.md"
  assert_ok test -f "$h/.config/opencode/commands/ghosquad.md"
  assert_ok test -f "$h/.config/opencode/agents/ghosquad-readonly.md"
  assert_ok grep -q "$GQ_ROOT/scripts/gq" "$h/.config/opencode/plugins/ghosquad.js"
  assert_contains "$(cat "$h/bin/gq")" "$GQ_ROOT/scripts/gq" "wrapper"
  assert_contains "$(cat "$h/.config/opencode/AGENTS.md")" "ghosquad:start" "block"
  assert_contains "$out" "G, setup" "next step"
}
test_install_twice_keeps_one_block() {
  h=$(fake_home); mkdir -p "$h/.config/opencode"; printf '# My rules\n' > "$h/.config/opencode/AGENTS.md"
  inst "$h" install opencode >/dev/null; inst "$h" install opencode >/dev/null
  assert_eq "$(grep -c 'ghosquad:start' "$h/.config/opencode/AGENTS.md")" "1" "one block"
  assert_contains "$(cat "$h/.config/opencode/AGENTS.md")" "# My rules" "user rules kept"
}
test_install_no_hooks_skips_shim() {
  h=$(fake_home); inst "$h" install opencode --no-hooks >/dev/null
  assert_fails test -f "$h/.config/opencode/plugins/ghosquad.js"
}
test_uninstall_removes_everything_ghosquad() {
  h=$(fake_home); mkdir -p "$h/.config/opencode"; printf '# My rules\n' > "$h/.config/opencode/AGENTS.md"
  inst "$h" install opencode >/dev/null; inst "$h" uninstall opencode >/dev/null
  assert_eq "$(ls "$h/.config/opencode/skills" | wc -l | tr -d ' ')" "0" "no skills"
  assert_fails test -f "$h/.config/opencode/plugins/ghosquad.js"
  assert_fails test -f "$h/bin/gq"
  assert_eq "$(cat "$h/.config/opencode/AGENTS.md")" "# My rules" "rules restored"
  assert_ok test -e "$GQ_ROOT/skills/lead/SKILL.md"
}
test_uninstall_keeps_wrapper_while_other_host_installed() {
  h=$(fake_home); inst "$h" install opencode >/dev/null; inst "$h" install omp >/dev/null
  inst "$h" uninstall opencode >/dev/null
  assert_ok test -f "$h/bin/gq"
  assert_ok test -f "$h/.omp/agent/extensions/ghosquad.ts"
  assert_ok test -e "$h/.omp/agent/skills/ghosquad-lead/SKILL.md"
}
test_install_unknown_host_fails() { h=$(fake_home); assert_fails inst "$h" install nope; }
test_install_keeps_foreign_gq() {
  h=$(fake_home); printf '#!/bin/sh\necho other\n' > "$h/bin/gq"
  inst "$h" install opencode >/dev/null 2>&1
  assert_contains "$(cat "$h/bin/gq")" "other" "foreign kept"
}
test_install_follows_xdg_config_home() {
  h=$(fake_home); x=$(mk_tmp)
  HOME="$h" XDG_CONFIG_HOME="$x" GQ_BIN_DIR="$h/bin" bash "$GQ_ROOT/scripts/gq" install opencode >/dev/null
  assert_ok test -e "$x/opencode/skills/ghosquad-lead/SKILL.md"
  assert_ok test -f "$x/opencode/AGENTS.md"
  assert_fails test -e "$h/.config/opencode/skills"
}
test_install_follows_omp_agent_dir() {
  h=$(fake_home); x=$(mk_tmp)
  HOME="$h" XDG_CONFIG_HOME="$h/.config" PI_CODING_AGENT_DIR="$x" GQ_BIN_DIR="$h/bin" bash "$GQ_ROOT/scripts/gq" install omp >/dev/null
  assert_ok test -e "$x/skills/ghosquad-lead/SKILL.md"
  assert_ok test -f "$x/extensions/ghosquad.ts"
}
test_uninstall_never_removes_foreign_manifest_paths() {
  h=$(fake_home); x=$(mk_tmp); touch "$x/keep.txt"
  mkdir -p "$h/.config/ghosquad"; printf '%s\n' "$x/keep.txt" > "$h/.config/ghosquad/installed-opencode.txt"
  inst "$h" uninstall opencode >/dev/null
  assert_ok test -f "$x/keep.txt"
}
test_install_agy_links_skills_and_hooks() {
  h=$(fake_home)
  out=$(HOME="$h" XDG_CONFIG_HOME="$h/.config" AGY_CONFIG_DIR="$h/.gemini/config" GQ_BIN_DIR="$h/bin" bash "$GQ_ROOT/scripts/gq" install agy)
  assert_ok test -e "$h/.gemini/config/skills/ghosquad-lead/SKILL.md"
  assert_ok test -e "$h/.gemini/config/skills/ghosquad/SKILL.md"
  assert_ok test -f "$h/.gemini/config/plugins/ghosquad-hooks/plugin.json"
  assert_ok test -f "$h/.gemini/config/plugins/ghosquad-hooks/hooks.json"
  assert_contains "$(cat "$h/.gemini/config/AGENTS.md")" "ghosquad:start" "block"
  assert_contains "$out" "G, setup" "next step"
}
test_install_agy_no_hooks_skips_plugin() {
  h=$(fake_home)
  HOME="$h" XDG_CONFIG_HOME="$h/.config" AGY_CONFIG_DIR="$h/.gemini/config" GQ_BIN_DIR="$h/bin" bash "$GQ_ROOT/scripts/gq" install agy --no-hooks >/dev/null
  assert_fails test -d "$h/.gemini/config/plugins/ghosquad-hooks"
}
test_uninstall_agy_removes_everything() {
  h=$(fake_home); mkdir -p "$h/.gemini/config"; printf '# My rules\n' > "$h/.gemini/config/AGENTS.md"
  HOME="$h" XDG_CONFIG_HOME="$h/.config" AGY_CONFIG_DIR="$h/.gemini/config" GQ_BIN_DIR="$h/bin" bash "$GQ_ROOT/scripts/gq" install agy >/dev/null
  HOME="$h" XDG_CONFIG_HOME="$h/.config" AGY_CONFIG_DIR="$h/.gemini/config" GQ_BIN_DIR="$h/bin" bash "$GQ_ROOT/scripts/gq" uninstall agy >/dev/null
  assert_eq "$(ls "$h/.gemini/config/skills" | wc -l | tr -d ' ')" "0" "no skills"
  assert_fails test -d "$h/.gemini/config/plugins/ghosquad-hooks"
  assert_eq "$(cat "$h/.gemini/config/AGENTS.md")" "# My rules" "rules restored"
}
