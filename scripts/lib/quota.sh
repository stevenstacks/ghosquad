# Quota left on each plan. The readers live in hosts/<host>/usage.sh.

# gq_timeout <seconds> <command...>. macOS has no timeout command.
gq_timeout() {
  _s=$1; shift
  if command -v timeout >/dev/null 2>&1; then timeout "$_s" "$@"; return; fi
  "$@" & _pid=$!
  ( sleep "$_s"; pkill -P "$_pid"; kill "$_pid" ) >/dev/null 2>&1 &
  _w=$!
  wait "$_pid"; _rc=$?
  { pkill -P "$_w"; kill "$_w"; wait "$_w"; } >/dev/null 2>&1
  return "$_rc"
}

# gq_quota_read <agent> [model]: tab lines of pool, window, percent left, reset.
gq_quota_read() {
  _qf="$(gq_hosts_dir)/$(gq_agent_host "$1")/usage.sh"
  [ -f "$_qf" ] || return 1
  _qm=${2:-}; [ "$_qm" = - ] && _qm=
  _qo=$(gq_timeout "${GHOSQUAD_QUOTA_TIMEOUT:-10}" bash "$_qf" "$_qm" 2>/dev/null) && [ -n "$_qo" ] || return 1
  printf '%s\n' "$_qo"
}

# Agents of roles that are on, in models.md and in every preset.
gq_quota_agents() {
  for _qf in "$1" "$(dirname "$1")"/presets/*.md; do
    [ -f "$_qf" ] || continue
    for _qr in $(gq_schema_roles); do
      _row=$(gq_role_row "$_qf" "$_qr") || continue
      set -- $_row
      [ "$1" = on ] && [ "${2:--}" != - ] && gq_agent_host "$2"
    done
  done | LC_ALL=C sort -u
}

gq_quota_rows() {
  gq_quota_agents "$1" | while read -r _qa; do
    if _ql=$(gq_quota_read "$_qa" < /dev/null); then
      printf '%s\n' "$_ql" | awk -v a="$_qa" '{ print a "\t" $0 }'
    else
      printf '%s\t-\t-\tunknown\t-\n' "$_qa"
    fi
  done
}

gq_quota_table() {
  gq_quota_rows "$1" | awk -F'\t' '
    BEGIN { f = "%-12s %-8s %-7s %-8s %s\n"; printf f, "AGENT", "POOL", "WINDOW", "LEFT", "RESETS" }
    { printf f, $1, $2, $3, ($4 == "unknown" ? $4 : $4 "%"), $5 }'
}

# gq_quota_check <models.md> <role>: 0 ok, 3 low, 4 empty, 5 unknown.
gq_quota_check() {
  _row=$(gq_role_row "$1" "$2") || { echo "Unknown role: $2" >&2; return 2; }
  _role=$2
  set -- $_row
  [ "$1" = on ] || { echo "Role $_role is off." >&2; return 2; }
  _ql=$(gq_quota_read "${2:--}" "${3:-}") || { echo "$_role ${2:--} unknown"; return 5; }
  printf '%s\n' "$_ql" | awk -F'\t' -v r="$_role" -v a="$2" '
    NR == 1 || $3 + 0 < min { min = $3 + 0; line = $1 " " $2 " " $3 "% left, resets " $4 }
    END {
      s = "ok"; c = 0
      if (min <= 0) { s = "empty"; c = 4 } else if (min < 20) { s = "low"; c = 3 }
      print r " " a " " s ": " line; exit c }'
}

# gq_quota_log <models.md> <event>: adds the rows to quota.log.
gq_quota_log() {
  _qn=$(date +%Y-%m-%dT%H:%M:%S)
  _qrows=$(gq_quota_rows "$1")
  [ -n "$_qrows" ] || return 0
  printf '%s\n' "$_qrows" | awk -v t="$_qn" -v e="$2" '{ print t "\t" e "\t" $0 }' >> "$(dirname "$1")/quota.log"
}

# Runs in the background: hooks have a short timeout.
gq_quota_log_bg() {
  [ -z "${GHOSQUAD_NO_QUOTA_LOG:-}" ] || return 0
  _qd=$(dirname "$1")
  # Some hosts fire the end hook after every turn.
  [ -z "$(find "$_qd/.quota-stamp" -mmin -10 2>/dev/null)" ] || return 0
  : > "$_qd/.quota-stamp" || return 0
  (cd "$_qd/.." && GHOSQUAD_WORKER=1 nohup bash "$GQ_ROOT/scripts/gq" quota log "$2" </dev/null >/dev/null 2>&1 &)
}
