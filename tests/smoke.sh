#!/usr/bin/env bash
# Mock run with real agents. Run before you merge a big PR. It costs a few small requests per role.
# Usage: bash tests/smoke.sh [--models <models.md>] [--hosts claude-code,opencode] [--leaders-only] [--keep] [--herdr]
# --herdr runs it in a herdr terminal you can watch, and removes that terminal when done.
set -u
GQ_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
. "$GQ_ROOT/scripts/lib/all.sh"

models=; hosts=claude-code,opencode; keep=; lonly=; herdr=
args=; for a in "$@"; do [ "$a" = --herdr ] || args="$args '$a'"; done
while [ $# -gt 0 ]; do case "$1" in
  --models) models=$2; shift ;; --hosts) hosts=$2; shift ;; --keep) keep=1 ;; --leaders-only) lonly=1 ;;
  --herdr) herdr=1 ;;
  *) echo "Unknown option: $1" >&2; exit 2 ;; esac; shift; done
if [ -z "$models" ]; then p=$(gq_find_profile "$PWD") && models="$(dirname "$p")/models.md"; fi
[ -f "${models:-}" ] || { echo "No models.md. Run from a folder with a Ghosquad profile, or pass --models." >&2; exit 2; }

if [ -n "$herdr" ] && command -v hc >/dev/null 2>&1; then
  log=$(mktemp 2>/dev/null || mktemp -t gqsmoke)
  addr=$(hc run --bg --json --name ghosquad-smoke --cwd "$PWD" bash -c "bash '$0' $args 2>&1 | tee '$log'" | json_get address)
  [ -n "$addr" ] || { echo "Could not start a herdr terminal." >&2; exit 1; }
  echo "Watch the herdr terminal ghosquad-smoke ($addr)."
  until grep -q '^SMOKE \(PASS\|FAIL\)' "$log" 2>/dev/null; do sleep 5; hc ls 2>/dev/null | grep -q "\"$addr\"" || break; done
  sleep 2; hc kill "$addr" >/dev/null 2>&1; hc rm "$addr" >/dev/null 2>&1
  sed -n '/^| Step/,$p' "$log"; grep -q '^SMOKE PASS' "$log"; rc=$?; rm -f "$log"; exit $rc
fi

W=$(mktemp -d 2>/dev/null || mktemp -d -t gqsmoke)
[ -n "$keep" ] || trap 'git -C "$W/proj/repo-a" worktree prune 2>/dev/null; rm -rf "${W:?}"' EXIT
proj="$W/proj"; repo="$proj/repo-a"; mem="$proj/mem"; wt="$W/wt"
mkdir -p "$proj/.ghosquad" "$repo" "$mem"
git -C "$repo" init -q -b main
printf '#!/usr/bin/env bash\necho "hello"\n' > "$repo/greet.sh"; chmod +x "$repo/greet.sh"
git -C "$repo" add greet.sh && git -C "$repo" -c user.name=smoke -c user.email=smoke@example.com commit -q -m init
sed -e "s#<memory path>#$mem#" -e 's/^runtime: .*/runtime: plain/' "$GQ_ROOT/templates/profile.solo.md" > "$proj/.ghosquad/profile.md"
cp "$models" "$proj/.ghosquad/models.md"
gq_role_migrate "$proj/.ghosquad/models.md"
M="$proj/.ghosquad/models.md"


rows=; bad=0
report() { rows="$rows| $1 | $2 | $3 | $4 |
"; [ "$3" = PASS ] || [ "$3" = SKIP ] || bad=1; printf '%-10s %-12s %s %s\n' "$1" "$2" "$3" "$4"; }
role() { gq_role_row "$M" "$1"; }
ask() { ( cd "$proj" && printf '%s' "$3" | bash "$(gq_agent_runner "$1")" "$2" ) 2>"$W/err"; }
first() { printf '%s\n' "$1" | grep -v '^[[:space:]]*$' | head -1 | tr -d '*#`' | sed 's/^[[:space:]]*//'; }

echo "Ghosquad smoke run in $W"
TASK='Change greet.sh so that `./greet.sh Bob` prints `hello Bob`, and `./greet.sh` with no name still prints `hello`.'

if [ -z "$lonly" ]; then
# 1. Skeptic
set -- $(role skeptic)
if [ "$1" = on ]; then
  out=$(ask "$2" "$3" "$(cat "$GQ_ROOT/scripts/prompts/skeptic.md"; printf '\n\nPlan: %s One builder, one commit on branch smoke/greet.\n' "$TASK")")
  [ -n "$out" ] && report skeptic "$2" PASS "$(printf '%s' "$out" | wc -w | tr -d ' ') words" || report skeptic "$2" FAIL "$(head -1 "$W/err")"
else report skeptic - SKIP off; fi

# 2. Builder: a real worker in its own worktree
set -- $(role builder); bagent=$2; bmodel=$3
brief="$W/brief.md"
printf '%s\nCommit the change on the current branch with the message "feat: greet by name". Do not change other files.\n' "$TASK" > "$brief"
git -C "$repo" worktree add -q "$wt" -b smoke/greet
case "$bagent" in
  claude-code) ( cd "$wt" && GHOSQUAD_WORKER=1 claude -p --no-session-persistence --model "$bmodel" --permission-mode acceptEdits \
      --allowedTools "Bash(git add:*)" "Bash(git commit:*)" < "$brief" > "$W/builder.log" 2>&1 ) ;;
  opencode) ( cd "$wt" && GHOSQUAD_WORKER=1 opencode run --auto --archived --title ghosquad-smoke -m "$bmodel" "$(cat "$brief")" < /dev/null > "$W/builder.log" 2>&1 ) ;;
  *) echo "builder agent $bagent has no smoke runner" > "$W/builder.log" ;;
esac
if [ "$(git -C "$wt" rev-list --count main..HEAD 2>/dev/null)" -ge 1 ]; then report builder "$bagent" PASS "$(git -C "$wt" log -1 --format=%s)"
else report builder "$bagent" FAIL "no commit, see builder.log"; fi
diff=$(git -C "$wt" diff main..HEAD 2>/dev/null)
t1=$(cd "$wt" && ./greet.sh Bob 2>&1); t2=$(cd "$wt" && ./greet.sh 2>&1)
tests="./greet.sh Bob -> $t1
./greet.sh -> $t2"

# 3. Inspector
set -- $(role inspector)
if [ "$1" = on ]; then
  out=$(ask "$2" "$3" "You are the Inspector. Review this diff for bugs, security and style. First line: PASS or FAIL. Then max 3 short points.

$diff")
  case "$(first "$out")" in PASS*|FAIL*) report inspector "$2" PASS "verdict $(first "$out")" ;; *) report inspector "$2" FAIL "no verdict: $(first "$out")" ;; esac
else report inspector - SKIP off; fi

# 4. Tester decides
set -- $(role tester)
verdict=
if [ "$1" = on ]; then
  out=$(ask "$2" "$3" "You are the Tester. Decide if this change is ready to merge.
Goal: $TASK
Diff:
$diff
Test output:
$tests
First line: READY TO MERGE or NOT YET. Then one line with the reason.")
  verdict=$(first "$out")
  case "$verdict" in "READY TO MERGE"*) report tester "$2" PASS "$verdict" ;; *) report tester "$2" FAIL "${verdict:-no answer}" ;; esac
else report tester - SKIP off; fi

# 5. Writer through the real backup worker
set -- $(role writer)
if [ "$1" = on ]; then
  tp="$W/s-smoke.jsonl"
  printf '{"type":"user","message":{"content":"Mock run: %s"}}\n{"type":"assistant","message":{"content":[{"type":"text","text":"Builder committed. Tester said %s."}]}}\n' "greet by name" "$verdict" > "$tp"
  gq_memory_init "$mem"; gq_enqueue "$mem" s-smoke "$tp" claude-code
  bash "$GQ_ROOT/scripts/backup-worker.sh" "$mem" "$proj/.ghosquad/profile.md" 2>/dev/null
  grep -q 's-smoke' "$mem/.done" && report writer "$2" PASS "log written" || report writer "$2" FAIL "$(gq_state_get "$mem/.state" backup_error)"
else report writer - SKIP off; fi

else
  gq_memory_init "$mem"; printf '\n## 09:00 session s-smoke\n- Mock run: the builder changed greet.sh to greet by name.\n' >> "$mem/log/$(date +%Y-%m-%d).md"
  grep -qF "log/$(date +%Y-%m-%d).md" "$mem/index.md" || printf -- '- [%s](log/%s.md)\n' "$(date +%Y-%m-%d)" "$(date +%Y-%m-%d)" >> "$mem/index.md"
fi

# 6. Leader hosts: the router and the hook or shim. One retry, because live models vary.
last() { printf '%s\n' "$1" | tr -d '\033' | sed 's/\[[0-9;]*m//g' | grep -v '^[[:space:]]*$' | tail -1 | cut -c1-120; }
leader_check() {
  h=$1; shift; n=0
  while [ $n -lt 2 ]; do
    n=$((n + 1)); : > "$mem/.used"
    out=$(cd "$proj" && GHOSQUAD_NO_WORKER=1 "$@" < /dev/null 2>&1); printf '%s\n' "$out" > "$W/leader-$h.log"
    [ "$h" = opencode ] && for s in $(cat "$mem/.used"); do opencode session delete "$s" >/dev/null 2>&1; done
    [ -s "$mem/.used" ] && printf '%s' "$out" | grep -qi greet && { report leader "$h" PASS "hook fired, recall found the writer log (try $n)"; return; }
  done
  if [ ! -s "$mem/.used" ]; then report leader "$h" FAIL "hook did not fire"
  else report leader "$h" FAIL "recall missed the log: $(last "$out")"; fi
}
set -- $(role leader); lmodel=$3
Q="G, what did we do today? Answer in one line."
case ",$hosts," in *,claude-code,*)
  if command -v claude >/dev/null 2>&1; then
    leader_check claude-code claude -p --no-session-persistence --plugin-dir "$GQ_ROOT" --model "$lmodel" --allowedTools "Bash(bash:*),Bash(gq:*),Read,Skill" -- "$Q"
  else report leader claude-code SKIP "claude not installed"; fi ;;
esac
case ",$hosts," in *,opencode,*)
  if command -v opencode >/dev/null 2>&1; then
    omodel=$(awk -F'|' '$4 ~ /^ *opencode *$/ { gsub(/ /, "", $5); print $5; exit }' "$M")
    XDG_CONFIG_HOME="$W/oc" GQ_BIN_DIR="$W/bin" bash "$GQ_ROOT/scripts/gq" install opencode >/dev/null 2>&1
    leader_check opencode env XDG_CONFIG_HOME="$W/oc" PATH="$W/bin:$PATH" opencode run --standalone --auto --archived -m "$omodel" "$Q"
  else report leader opencode SKIP "opencode not installed"; fi ;;
esac

echo
echo "| Step | Agent | Result | Note |"
echo "|---|---|---|---|"
printf '%s' "$rows"
[ -n "$keep" ] && echo "Kept: $W"
[ "$bad" -eq 0 ] && echo "SMOKE PASS" || echo "SMOKE FAIL"
exit "$bad"
