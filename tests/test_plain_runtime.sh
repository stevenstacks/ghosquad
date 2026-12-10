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
plain_stub() {
  printf '#!/usr/bin/env bash\ncat >/dev/null\necho done > "$GHOSQUAD_RUN_DIR/report.md"\n' > "$1/claude"; chmod +x "$1/claude"; echo brief > "$1/brief.md"
}
test_plain_branch_starts_from_origin_head() {
  o=$(mk_tmp); git init -q --bare "$o"; s=$(mk_tmp); git clone -q "$o" "$s" 2>/dev/null
  git -C "$s" checkout -q -b main 2>/dev/null; git -C "$s" commit -q --allow-empty -m base; git -C "$s" push -q origin main 2>/dev/null
  r=$(mk_tmp); git clone -q "$o" "$r" 2>/dev/null; git -C "$r" remote set-head origin main >/dev/null 2>&1
  git -C "$r" checkout -q -b side; git -C "$r" commit -q --allow-empty -m side-only
  w=$(mk_tmp); h=$(mk_tmp); plain_stub "$h"
  PATH="$h:$PATH" HOME="$h" GHOSQUAD_WORKTREES="$w" bash "$GQ_ROOT/runtimes/plain/start.sh" "$r" feat/y claude m "$h/brief.md" >/dev/null
  assert_eq "$(git -C "$r" rev-parse feat/y)" "$(git -C "$r" rev-parse origin/main)" "from origin/main"
}
test_plain_base_env_wins() {
  r=$(mk_tmp); git -C "$r" init -q; git -C "$r" commit -q --allow-empty -m one; git -C "$r" tag base1; git -C "$r" commit -q --allow-empty -m two
  w=$(mk_tmp); h=$(mk_tmp); plain_stub "$h"
  PATH="$h:$PATH" HOME="$h" GHOSQUAD_BASE=base1 GHOSQUAD_WORKTREES="$w" bash "$GQ_ROOT/runtimes/plain/start.sh" "$r" feat/z claude m "$h/brief.md" >/dev/null
  assert_eq "$(git -C "$r" rev-parse feat/z)" "$(git -C "$r" rev-parse base1)" "from GHOSQUAD_BASE"
}
test_plain_reuse_with_existing_branch_and_removed_worktree() {
  r=$(mk_tmp); git -C "$r" init -q; git -C "$r" commit -q --allow-empty -m init
  w=$(mk_tmp); h=$(mk_tmp); plain_stub "$h"
  run() { PATH="$h:$PATH" HOME="$h" GHOSQUAD_WORKTREES="$w" bash "$GQ_ROOT/runtimes/plain/start.sh" "$r" feat/x claude m "$h/brief.md" --reuse; }
  run >/dev/null
  git -C "$r" worktree remove --force "$w/$(basename "$r")/feat-x"
  assert_ok run
  assert_ok test -d "$w/$(basename "$r")/feat-x"
}
