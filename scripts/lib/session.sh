# Session events for every host. Hooks and shims call these through gq.

gq_mem_of() { _p=$(gq_find_profile "$1") && _m=$(gq_memory_dir "$_p") && [ -d "$_m" ] && printf '%s\n' "$_m"; }

gq_health_due() {
  _prof=$(gq_find_profile "$1") || return 1
  _stamp="$(dirname "$_prof")/.health"
  _sum=$(cat "$GQ_ROOT/.claude-plugin/plugin.json" "$(gq_schema_file)" "$_prof" "$(dirname "$_prof")/models.md" 2>/dev/null | cksum)
  [ "$(cat "$_stamp" 2>/dev/null)" = "$_sum" ] && return 1
  printf '%s\n' "$_sum" > "$_stamp"
}

# gq_start <cwd> <session id> <transcript> <host> <once>: prints message lines.
gq_start() {
  [ -n "${GHOSQUAD_WORKER:-}" ] && return 0
  _cwd=$1; _sid=$2; _tp=$3; _host=$4
  if [ "$5" = once ] && [ -n "$_sid" ] && _m=$(gq_mem_of "$_cwd"); then
    [ "$(cat "$_m/.started" 2>/dev/null)" = "$_sid" ] && return 0
    printf '%s\n' "$_sid" > "$_m/.started"
  fi
  if _prof=$(gq_find_profile "$_cwd"); then
    gq_preset_auto "$(dirname "$_prof")/models.md" "$_host"
    gq_quota_log_bg "$_prof" start
  fi
  if gq_health_due "$_cwd"; then
    _probs=$(gq_health "$_cwd")
    if [ -n "$_probs" ]; then
      _n=$(printf '%s\n' "$_probs" | wc -l | tr -d ' ')
      echo "Ghosquad setup needs an update ($_n): $(printf '%s\n' "$_probs" | head -3 | paste -sd ';' - | sed 's/;/; /g'). Run /ghosquad update."
    fi
  fi
  _prof=$(gq_find_profile "$_cwd") || return 0
  _m=$(gq_mem_of "$_cwd") || return 0
  gq_memory_hook_init "$_prof" "$_m"
  _mode=$(gq_get "$_prof" backup || echo ghosquad)
  if [ "$_mode" != manual ] && ! gq_writer_off "$_prof" && [ "$(gq_host_cap catch_up "$_host")" = yes ] \
     && [ -n "$_tp" ] && [ -d "$(dirname "$_tp")" ]; then
    gq_catch_up "$_m" "$_mode" "$(dirname "$_tp")" "$_sid"
  fi
  _err=$(gq_state_get "$_m/.state" backup_error)
  if [ -n "$_err" ]; then
    echo "Auto backup failed on $_err. Run /ghosquad backup in that session next time."
    gq_state_set "$_m/.state" backup_error ""
  fi
  if gq_sync_on "$_prof" && [ "$(gq_state_get "$_m/.state" sync_error_seen)" != 1 ]; then
    _err=$(gq_state_get "$_m/.state" sync_error)
    if [ -n "$_err" ]; then
      echo "Memory sync failed: $_err. Run /ghosquad backup to try again."
      gq_state_set "$_m/.state" sync_error_seen 1
    fi
  fi
  _vault=$(gq_get "$_prof" vault || echo off)
  [ "$_vault" != off ] && gq_vault_reminder "$_m"
  # Network git can outlive the hook timeout. Start last: both write .state.
  if [ -z "${GHOSQUAD_NO_WORKER:-}" ] && { [ -s "$_m/.queue" ] || gq_sync_on "$_prof"; }; then
    nohup bash "$GQ_ROOT/scripts/backup-worker.sh" "$_m" "$_prof" </dev/null >/dev/null 2>&1 &
  fi
  return 0
}

# gq_trigger <cwd> <session id>: prompt on stdin.
gq_trigger() {
  [ -n "${GHOSQUAD_WORKER:-}" ] && return 0
  _prompt=$(cat)
  printf '%s' "$_prompt" | grep -Eiq '^[[:space:]]*((g|squad)[[:space:]]*[,:]|/ghosquad)' || return 0
  case "$_prompt" in /ghosquad*) ;; *) echo "Ghosquad trigger: use the $(gq_skill_ref ghosquad) router skill for this request." ;; esac
  [ -n "$2" ] && _m=$(gq_mem_of "$1") && { grep -qxF "$2" "$_m/.used" 2>/dev/null || printf '%s\n' "$2" >> "$_m/.used"; }
  return 0
}

# gq_end <cwd> <session id> <ref> <host>: queues the session for backup.
gq_end() {
  [ -n "${GHOSQUAD_WORKER:-}" ] && return 0
  [ -n "$2" ] || return 0
  _prof=$(gq_find_profile "$1") || return 0
  gq_quota_log_bg "$_prof" end
  _m=$(gq_mem_of "$1") || return 0
  gq_writer_off "$_prof" && return 0
  _mode=$(gq_get "$_prof" backup || echo ghosquad)
  case "$_mode" in
    manual) return 0 ;;
    all) ;;
    *) grep -qxF "$2" "$_m/.used" 2>/dev/null \
         || { [ "$4" = claude-code ] && gq_session_counts ghosquad "$3"; } || return 0 ;;
  esac
  gq_memory_hook_init "$_prof" "$_m"
  gq_enqueue "$_m" "$2" "${3:-$2}" "$4"
}
