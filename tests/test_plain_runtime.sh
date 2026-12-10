wait_for() { i=0; while [ ! -f "$1" ] && [ $i -lt 100 ]; do sleep 0.1; i=$((i + 1)); done; }

test_plain_start_makes_worktree_and_run_dir() {
  r=$(mk_tmp); git -C "$r" init -q; git -C "$r" commit -q --allow-empty -m init
  w=$(mk_tmp); h=$(mk_tmp)
  printf '#!/usr/bin/env bash\necho "$*" > "$GHOSQUAD_RUN_DIR/args"\ncat > "$GHOSQUAD_RUN_DIR/seen"\necho done > "$GHOSQUAD_RUN_DIR/report.md"\n' > "$h/claude"; chmod +x "$h/claude"
  echo "brief" > "$h/brief.md"
  id=$(PATH="$h:$PATH" HOME="$h" GHOSQUAD_WORKTREES="$w" bash "$GQ_ROOT/runtimes/plain/start.sh" "$r" feat/x claude model-x "$h/brief.md")
  run="$h/.ghosquad/runs/$id"
  wait_for "$run/report.md"
  assert_ok test -d "$w/$(basename "$r")/feat-x"
  assert_eq "$(cat "$run/report.md")" "done" "report"
  assert_contains "$(cat "$run/seen")" "$run/report.md" "brief names the report path"
  assert_contains "$(cat "$run/args")" "--add-dir $run" "run dir allowed"
  assert_eq "$(git -C "$r" status --porcelain)" "" "repo clean"
  id2=$(PATH="$h:$PATH" HOME="$h" GHOSQUAD_WORKTREES="$w" bash "$GQ_ROOT/runtimes/plain/start.sh" "$r" feat/x claude model-x "$h/brief.md" --reuse)
  assert_ok test -n "$id2"
}
