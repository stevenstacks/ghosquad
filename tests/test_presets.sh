gq() { bash "$GQ_ROOT/scripts/gq" "$@"; }

mk_preset_dir() {
  d=$(mk_tmp); mkdir -p "$d/.ghosquad"
  cp "$GQ_ROOT/templates/profile.solo.md" "$d/.ghosquad/profile.md"
  cp "$GQ_ROOT/templates/models.md" "$d/.ghosquad/models.md"
  printf '%s\n' "$d"
}

test_preset_save_and_use_switches_roles_and_keeps_log() {
  d=$(mk_preset_dir); m="$d/.ghosquad/models.md"
  printf '| 2026-01-01 | task-1 | builder | model-a | yes | 0 | PASS |\n' >> "$m"
  (cd "$d" && gq role set leader on claude-code model-a && gq role set builder on claude-code model-b && gq role preset save cc+opencode)
  (cd "$d" && gq role set skeptic off && gq role set builder on agy model-c && gq role preset save cc+agy)

  assert_eq "$(cd "$d" && gq role preset active)" "cc+agy" "active after save"
  assert_ok sh -c "cd '$d' && bash '$GQ_ROOT/scripts/gq' role use cc+opencode"
  assert_eq "$(cd "$d" && gq role preset active)" "cc+opencode" "active after use"
  assert_eq "$(cd "$d" && gq role get builder)" "on claude-code model-b" "restored builder"
  assert_eq "$(cd "$d" && gq role get skeptic)" "on - -" "restored skeptic"
  assert_contains "$(cat "$m")" "task-1" "log preserved"

  assert_ok sh -c "cd '$d' && bash '$GQ_ROOT/scripts/gq' role preset use cc+agy"
  assert_eq "$(cd "$d" && gq role get builder)" "on agy model-c" "switched builder"
  assert_eq "$(cd "$d" && gq role get skeptic)" "off - -" "switched skeptic"
  assert_contains "$(cat "$m")" "task-1" "log still preserved"
}

test_preset_list_and_show() {
  d=$(mk_preset_dir)
  assert_eq "$(cd "$d" && gq role preset list)" "" "empty list"
  (cd "$d" && gq role set builder on agy model-x && gq role preset save cc+agy)
  (cd "$d" && gq role set builder on opencode prov/model-y && gq role preset save fast_1)

  out=$(cd "$d" && gq role preset list)
  assert_contains "$out" "cc+agy" "lists first"
  assert_contains "$out" "fast_1 (active)" "marks active"
  assert_not_contains "$out" "cc+agy (active)" "only one active"

  shown=$(cd "$d" && gq role preset show cc+agy)
  assert_contains "$shown" "builder on agy model-x" "show prints preset row"
}

test_preset_manual_role_set_clears_active() {
  d=$(mk_preset_dir)
  (cd "$d" && gq role preset save cc+agy)
  assert_eq "$(cd "$d" && gq role preset active)" "cc+agy" "active before edit"
  (cd "$d" && gq role set writer off)
  assert_fails sh -c "cd '$d' && bash '$GQ_ROOT/scripts/gq' role preset active"
  assert_not_contains "$(cd "$d" && gq role preset list)" "(active)" "no active after manual edit"
}

test_preset_delete() {
  d=$(mk_preset_dir)
  (cd "$d" && gq role preset save cc+agy)
  assert_ok sh -c "cd '$d' && bash '$GQ_ROOT/scripts/gq' role preset delete cc+agy"
  assert_eq "$(cd "$d" && gq role preset list)" "" "removed from list"
  assert_fails sh -c "cd '$d' && bash '$GQ_ROOT/scripts/gq' role preset active"
  assert_fails sh -c "cd '$d' && bash '$GQ_ROOT/scripts/gq' role use cc+agy"
  assert_fails sh -c "cd '$d' && bash '$GQ_ROOT/scripts/gq' role preset delete cc+agy"
}

test_preset_invalid_names_rejected() {
  d=$(mk_preset_dir)
  for bad in "" "../evil" "-flag" "+plus" "_under" "a b" "a/b" "a.b"; do
    assert_fails sh -c "cd '$d' && bash '$GQ_ROOT/scripts/gq' role preset save '$bad'"
  done
  for good in "1" "cc+agy" "fast_2-ok"; do
    assert_ok sh -c "cd '$d' && bash '$GQ_ROOT/scripts/gq' role preset save '$good'"
  done
}

test_preset_use_invalid_leader_off_is_atomic() {
  d=$(mk_preset_dir)
  (cd "$d" && gq role set builder on claude-code model-a && gq role preset save cc+agy)
  cat > "$d/.ghosquad/presets/broken.md" <<'EOT'
# Ghosquad preset: broken

| role | state | agent | model |
|---|---|---|---|
| leader | off | - | - |
| builder | on | agy | model-b |
EOT
  assert_fails sh -c "cd '$d' && bash '$GQ_ROOT/scripts/gq' role use broken"
  assert_eq "$(cd "$d" && gq role get builder)" "on claude-code model-a" "models unchanged"
  assert_eq "$(cd "$d" && gq role preset active)" "cc+agy" "active unchanged"
  assert_fails sh -c "cd '$d' && bash '$GQ_ROOT/scripts/gq' role use missing"
}

test_preset_new_and_set_without_touching_active_models() {
  d=$(mk_preset_dir)
  (cd "$d" && gq role set builder on claude-code model-a && gq role preset save cc+opencode)

  assert_ok sh -c "cd '$d' && bash '$GQ_ROOT/scripts/gq' role preset new cc+agy cc+opencode"
  assert_fails sh -c "cd '$d' && bash '$GQ_ROOT/scripts/gq' role preset new cc+agy"
  assert_ok sh -c "cd '$d' && bash '$GQ_ROOT/scripts/gq' role preset set cc+agy builder on agy model-b"
  assert_ok sh -c "cd '$d' && bash '$GQ_ROOT/scripts/gq' role preset set cc+agy skeptic off"

  assert_eq "$(cd "$d" && gq role preset active)" "cc+opencode" "active unchanged"
  assert_eq "$(cd "$d" && gq role get builder)" "on claude-code model-a" "models unchanged"
  assert_contains "$(cd "$d" && gq role preset show cc+agy)" "builder on agy model-b" "preset updated"
  assert_contains "$(cd "$d" && gq role preset show cc+agy)" "skeptic off" "preset skeptic off"
  assert_fails sh -c "cd '$d' && bash '$GQ_ROOT/scripts/gq' role preset set cc+agy leader off"
}

test_preset_set_on_active_syncs_models_and_keeps_log() {
  d=$(mk_preset_dir); m="$d/.ghosquad/models.md"
  printf '| 2026-01-01 | task-2 | writer | model-a | yes | 0 | PASS |\n' >> "$m"
  (cd "$d" && gq role set writer on opencode prov/model-a && gq role preset save cc+opencode)

  assert_ok sh -c "cd '$d' && bash '$GQ_ROOT/scripts/gq' role preset set cc+opencode writer on agy model-c"
  assert_eq "$(cd "$d" && gq role preset active)" "cc+opencode" "stays active"
  assert_eq "$(cd "$d" && gq role get writer)" "on agy model-c" "models synced"
  assert_contains "$(cat "$m")" "task-2" "log preserved"
}

test_preset_auto_single_match_switches() {
  d=$(mk_preset_dir)
  (cd "$d" && gq role set leader on claude-code model-a && gq role preset save cc-1)
  (cd "$d" && gq role preset new agy-1 && gq role preset set agy-1 leader on agy model-b)

  out=$(cd "$d" && gq role preset auto agy)
  assert_contains "$out" "Ghosquad preset: agy-1 (for agy)" "auto switched"
  assert_eq "$(cd "$d" && gq role preset active)" "agy-1" "active is agy-1"
  assert_eq "$(cd "$d" && gq role get leader)" "on agy model-b" "leader updated"
  assert_eq "$(cd "$d" && gq role preset auto agy)" "" "quiet when already matching"
}

test_preset_auto_ambiguous_prompts_until_bound() {
  d=$(mk_preset_dir)
  (cd "$d" && gq role set leader on claude-code model-a && gq role preset save cc-1)
  (cd "$d" && gq role preset new agy-1 && gq role preset set agy-1 leader on agy model-b)
  (cd "$d" && gq role preset new agy-2 && gq role preset set agy-2 leader on agy model-c)

  out=$(cd "$d" && gq role preset auto agy)
  assert_contains "$out" "multiple presets match agy" "warns ambiguous"
  assert_contains "$out" "agy-1" "lists first"
  assert_contains "$out" "agy-2" "lists second"
  assert_eq "$(cd "$d" && gq role preset active)" "cc-1" "did not guess"

  assert_ok sh -c "cd '$d' && bash '$GQ_ROOT/scripts/gq' role preset bind agy agy-2"
  assert_contains "$(cd "$d" && gq role preset list)" "agy-2 [host: agy]" "list shows bind"
  out2=$(cd "$d" && gq role preset auto agy)
  assert_contains "$out2" "Ghosquad preset: agy-2 (for agy)" "bound switches"
  assert_eq "$(cd "$d" && gq role preset active)" "agy-2" "active is bound"

  assert_ok sh -c "cd '$d' && bash '$GQ_ROOT/scripts/gq' role preset unbind agy"
  assert_not_contains "$(cd "$d" && gq role preset list)" "[host: agy]" "unbind clears"
}

test_preset_start_hook_triggers_auto_and_delete_cleans_bind() {
  d=$(mk_preset_dir); m="$d/mem"; mkdir -p "$m"
  sed "s#<memory path>#$m#" "$d/.ghosquad/profile.md" > "$d/p" && mv "$d/p" "$d/.ghosquad/profile.md"
  (cd "$d" && gq role set leader on claude-code model-a && gq role preset save cc-1)
  (cd "$d" && gq role preset new agy-1 && gq role preset set agy-1 leader on agy model-b)
  (cd "$d" && gq role preset bind agy agy-1)

  out=$(cd "$d" && GHOSQUAD_NO_WORKER=1 gq start --once --session s1 --host agy)
  assert_contains "$out" "Ghosquad preset: agy-1 (for agy)" "start auto switched"
  assert_eq "$(cd "$d" && gq role preset active)" "agy-1" "active after start"

  (cd "$d" && gq role preset delete agy-1)
  assert_not_contains "$(cat "$d/.ghosquad/presets/.hosts")" "agy-1" "delete cleans bind"
}
