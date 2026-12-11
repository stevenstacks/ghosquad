. "$GQ_ROOT/scripts/lib/all.sh"
sess_dir() {
  d=$(mk_tmp); mkdir -p "$d/.ghosquad"; gq_memory_init "$d/mem"
  sed "s#<memory path>#$d/mem#" "$GQ_ROOT/templates/profile.solo.md" > "$d/.ghosquad/profile.md"
  cp "$GQ_ROOT/templates/models.md" "$d/.ghosquad/models.md"
  printf '%s\n' "$d"
}
gqc() { bash "$GQ_ROOT/scripts/gq" "$@"; }
test_trigger_marks_session_used() {
  d=$(sess_dir)
  out=$(cd "$d" && echo "G, plan it" | gqc trigger --host opencode --session ses_1)
  assert_contains "$out" "ghosquad router skill" "hint uses bare router name"
  assert_contains "$(cat "$d/mem/.used")" "ses_1" "used"
}
test_trigger_slash_command_marks_without_hint() {
  d=$(sess_dir)
  out=$(cd "$d" && echo "/ghosquad status" | gqc trigger --host opencode --session ses_2)
  assert_eq "$out" "" "no hint"
  assert_contains "$(cat "$d/mem/.used")" "ses_2" "used"
}
test_end_queues_used_session_with_host() {
  d=$(sess_dir); echo ses_3 > "$d/mem/.used"
  (cd "$d" && gqc end --host opencode --session ses_3)
  assert_eq "$(cat "$d/mem/.queue")" "ses_3	ses_3	opencode" "queued"
}
test_end_skips_unused_session_on_shim_host() {
  d=$(sess_dir); (cd "$d" && gqc end --host opencode --session ses_4)
  assert_eq "$(cat "$d/mem/.queue")" "" "not queued"
}
test_start_once_runs_once() {
  d=$(sess_dir); gq_state_set "$d/mem/.state" backup_error "omp: bad file"
  a=$(cd "$d" && GHOSQUAD_NO_WORKER=1 gqc start --once --host omp --session s1)
  assert_contains "$a" "Auto backup failed on omp: bad file" "error shown"
  gq_state_set "$d/mem/.state" backup_error "omp: again"
  b=$(cd "$d" && GHOSQUAD_NO_WORKER=1 gqc start --once --host omp --session s1)
  assert_eq "$b" "" "second run silent"
}
test_worker_env_skips_trigger() { assert_eq "$(echo 'G, x' | GHOSQUAD_WORKER=1 gqc trigger --host omp)" "" "worker"; }
