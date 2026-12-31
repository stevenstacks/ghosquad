. "$GQ_ROOT/scripts/lib/all.sh"
gq() { bash "$GQ_ROOT/scripts/gq" "$@"; }

# Fake CLIs print $T/cc and $T/agy.
mk_quota() {
  T=$(mk_tmp); mkdir -p "$T/bin" "$T/p/.ghosquad"
  cp "$GQ_ROOT/templates/profile.solo.md" "$T/p/.ghosquad/profile.md"
  cp "$GQ_ROOT/templates/models.md" "$T/p/.ghosquad/models.md"
  printf '#!/usr/bin/env bash\necho "$*" >> "%s/args"\ncat "%s/cc"\n' "$T" "$T" > "$T/bin/claude"
  printf '#!/usr/bin/env bash\ncat "%s/agy"\n' "$T" > "$T/bin/agy"
  chmod +x "$T/bin/claude" "$T/bin/agy"
  export PATH="$T/bin:$PATH"
  cc_out 3 20; agy_out 100 93 100 100
  cd "$T/p" || return 1
  gq role set leader on claude-code model-a
  gq role set builder on agy gemini-x
}
cc_out() {
  printf '{"is_error":false,"result":"Using your subscription\\n\\nCurrent session: %s%% used · 49m of 5h · resets Dec 31, 11:40am (Asia/Jakarta)\\nCurrent week (all models): %s%% used · day 3 of 7 · resets Jan 5, 12am (Asia/Jakarta)%s\\n\\nLast 24h\\n  31%%  Other text","local_command":"usage","type":"result"}\n' "$1" "$2" "${3:-}" > "$T/cc"
}
agy_out() {
  printf 'Gemini Models\tWeekly Limit Remaining\t%s%%\t2027-01-04T06:54:07Z\nGemini Models\tFive Hour Limit Remaining\t%s%%\t2026-12-31T05:26:49Z\nOther models\tWeekly Limit Remaining\t%s%%\t\nOther models\tFive Hour Limit Remaining\t%s%%\t\n' "$2" "$1" "$4" "$3" > "$T/agy"
}
check() { out=$(gq quota check "$1" 2>&1); rc=$?; }

test_quota_table_shows_every_plan() {
  mk_quota; out=$(gq quota | tr -s ' ')
  assert_contains "$out" "claude-code all 5h 97% Dec 31, 11:40am (Asia/Jakarta)" "cc 5h"
  assert_contains "$out" "claude-code all week 80% Jan 5, 12am (Asia/Jakarta)" "cc week"
  assert_contains "$out" "agy gemini week 93% 2027-01-04T06:54:07Z" "agy week"
  assert_contains "$out" "agy other 5h 100% -" "no reset"
}
test_quota_table_reads_presets_and_marks_unknown() {
  mk_quota; gq role preset new later; gq role preset set later writer on opencode prov/model-z
  assert_contains "$(gq quota | tr -s ' ')" "opencode - - unknown -" "no reader"
}
test_quota_check_codes() {
  mk_quota
  check leader; assert_eq "$rc" 0 "ok"; assert_contains "$out" "leader claude-code ok: all week 80% left" "ok line"
  cc_out 81 20; check leader; assert_eq "$rc" 3 "low"
  cc_out 80 20; check leader; assert_eq "$rc" 0 "20 is ok"
  cc_out 5 100; check leader; assert_eq "$rc" 4 "empty"
}
test_quota_check_uses_the_pool_of_the_model() {
  mk_quota; agy_out 90 90 0 0
  check builder; assert_eq "$rc" 0 "gemini pool"
  gq role set builder on agy model-b; check builder; assert_eq "$rc" 4 "other pool"
}
test_quota_check_model_week_limit() {
  mk_quota; cc_out 5 5 '\nCurrent week (Big): 100% used · resets Jan 5'
  check leader; assert_eq "$rc" 0 "other model"
  gq role set leader on claude-code model-big-1; check leader; assert_eq "$rc" 4 "own model"
}
test_quota_unknown_is_never_ok() {
  mk_quota
  printf '{"result":"Usage is fine","local_command":"usage"}\n' > "$T/cc"; check leader; assert_eq "$rc" 5 "changed text"
  printf '{"result":"Current session: 1%% used\\nCurrent week (all models): 1%% used"}\n' > "$T/cc"; check leader; assert_eq "$rc" 5 "model answer"
  echo "please log in" > "$T/agy"; check builder; assert_eq "$rc" 5 "agy text"
  gq role set writer on opencode prov/m; check writer; assert_eq "$rc" 5 "no reader"
}
test_quota_missing_cli_is_unknown() {
  mk_quota; printf '#!/usr/bin/env bash\nexit 127\n' > "$T/bin/claude"
  check leader; assert_eq "$rc" 5 "cli fails"
}
test_quota_timeout_is_unknown() {
  mk_quota; printf '#!/usr/bin/env bash\nsleep 5\n' > "$T/bin/claude"
  export GHOSQUAD_QUOTA_TIMEOUT=1; check leader; assert_eq "$rc" 5 "timeout"
}
test_quota_timeout_without_the_timeout_command() {
  command() { [ "$2" = timeout ] && return 1; builtin command "$@"; }
  assert_eq "$(gq_timeout 5 echo hi)" "hi" "fast command"
  assert_fails gq_timeout 1 sleep 4
}
test_quota_check_bad_role() {
  mk_quota; check nobody; assert_eq "$rc" 2 "unknown role"
  gq role set writer off; check writer; assert_eq "$rc" 2 "role off"
}
test_quota_claude_call_has_no_tools() {
  mk_quota; gq quota >/dev/null
  assert_contains "$(cat "$T/args")" "-p /usage" "path not converted"
  assert_contains "$(cat "$T/args")" "--no-session-persistence" "no session"
}
test_quota_log_adds_rows() {
  mk_quota; gq quota log start; gq quota log end; f="$T/p/.ghosquad/quota.log"
  assert_eq "$(grep -c . "$f")" 12 "6 rows each"
  assert_contains "$(cat "$f")" "$(printf 'end\tclaude-code\tall\t5h\t97')" "row"
}
test_quota_log_bg_limits_and_switch() {
  mk_quota; p="$T/p/.ghosquad/profile.md"; f="$T/p/.ghosquad/quota.log"
  gq_quota_log_bg "$p" start; [ -e "$f" ] && { echo "FAIL: switch ignored"; fail=1; }
  unset GHOSQUAD_NO_QUOTA_LOG
  gq_quota_log_bg "$p" start; gq_quota_log_bg "$p" end
  i=0; while [ ! -s "$f" ] && [ $i -lt 20 ]; do sleep 1; i=$((i + 1)); done; sleep 2
  assert_eq "$(grep -c . "$f")" 6 "one entry in 10 minutes"
}
