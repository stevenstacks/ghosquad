test_plain_start_makes_worktree_and_run_dir() {
  r=$(mk_tmp); git -C "$r" init -q; git -C "$r" commit -q --allow-empty -m init
  w=$(mk_tmp); h=$(mk_tmp)
  printf '#!/usr/bin/env bash\necho done > "$GHOSQUAD_RUN_DIR/report.md"\n' > "$h/claude"; chmod +x "$h/claude"
  echo "brief" > "$h/brief.md"
  id=$(PATH="$h:$PATH" HOME="$h" GHOSQUAD_WORKTREES="$w" bash "$GQ_ROOT/runtimes/plain/start.sh" "$r" feat/x claude model-x "$h/brief.md")
  sleep 1
  assert_ok test -d "$w/$(basename "$r")/feat-x"
  assert_eq "$(cat "$h/.ghosquad/runs/$id/report.md")" "done" "report"
  assert_eq "$(git -C "$r" status --porcelain)" "" "repo clean"
  id2=$(PATH="$h:$PATH" HOME="$h" GHOSQUAD_WORKTREES="$w" bash "$GQ_ROOT/runtimes/plain/start.sh" "$r" feat/x claude model-x "$h/brief.md" --reuse)
  assert_ok test -n "$id2"
}
