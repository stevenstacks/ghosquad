# Prints one line per problem. No output means healthy or no Ghosquad here.
gq_health() {
  _start=$(to_posix "${1:-$PWD}")
  _prof=$(gq_find_profile "$_start") || {
    gq_v1_config "$_start" >/dev/null && echo "v0.1 config found (.claude/ghosquad.md) and no profile"
    return 0
  }
  _dir=$(dirname "$_prof")
  _top=$(git -C "$(dirname "$_dir")" rev-parse --show-toplevel 2>/dev/null) && echo "profile folder is inside a git repo: $_top"

  _sv=$(gq_get "$_prof" schema || echo 0)
  [ "$_sv" -lt "$(gq_schema_version)" ] 2>/dev/null && echo "profile schema $_sv is older than $(gq_schema_version)"

  _tickets=$(gq_get "$_prof" tickets || echo none)
  while IFS='|' read -r _k _vals _when; do
    [ -n "$_k" ] || continue
    [ "$_when" = "tickets!=none" ] && [ "$_tickets" = none ] && continue
    _v=$(gq_get "$_prof" "$_k") || { echo "missing setting: $_k"; continue; }
    [ "$_vals" = "*" ] && continue
    case ",$_vals," in *",$_v,"*) ;; *) echo "invalid value for $_k: $_v (use $_vals)";; esac
  done <<EOT
$(gq_schema_keys)
EOT

  if _m=$(gq_get "$_prof" memory); then
    [ -d "$(expand_home "$(to_posix "$_m")")" ] || echo "memory folder not found: $_m"
  fi
  if _vault=$(gq_get "$_prof" vault) && [ "$_vault" != off ]; then
    [ -d "$(expand_home "$(to_posix "$_vault")")" ] || echo "vault folder not found: $_vault"
  fi

  case "$(gq_get "$_prof" runtime)" in
    herdr) command -v hc >/dev/null 2>&1 || echo "runtime herdr: hc is not installed" ;;
    orca) command -v orca >/dev/null 2>&1 || echo "runtime orca: orca is not installed" ;;
  esac

  _models="$_dir/models.md"
  [ -f "$_models" ] || { echo "models.md not found"; return 0; }
  for _r in $(gq_schema_roles); do
    _row=$(gq_role_row "$_models" "$_r") || { echo "new role: $_r"; continue; }
    set -- $_row
    [ "$1" = on ] || continue
    { [ "$2" = - ] || [ "$3" = - ]; } && { echo "role $_r has no model"; continue; }
    command -v "$2" >/dev/null 2>&1 || echo "role $_r: agent $2 is not installed"
    [ "$_r" = writer ] && [ ! -f "${GQ_AGENTS_DIR:-$GQ_ROOT/scripts/agents}/$2.sh" ] && echo "role writer: agent $2 cannot run background summaries (supported: claude, opencode)"
  done
  return 0
}
