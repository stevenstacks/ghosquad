gq_hosts_dir() { printf '%s\n' "${GQ_HOSTS_DIR:-$GQ_ROOT/hosts}"; }

# Prints "host marker" rows from hosts/list.md, in order.
gq_hosts() {
  awk -F'|' 'NF >= 4 { for (i = 2; i <= 3; i++) gsub(/^[ \t]+|[ \t]+$/, "", $i)
    if ($2 == "host" || $2 ~ /^-+$/) next; print $2 " " $3 }' "$(gq_hosts_dir)/list.md"
}

# gq_host_cap <cap> [host]
gq_host_cap() {
  _h=${2:-$(gq_host)} || return 1
  awk -F'|' -v k="$1" '
    /^## Capabilities/ { s = 1; next } /^## / { s = 0 }
    s && NF >= 4 { for (i = 2; i <= 3; i++) gsub(/^[ \t]+|[ \t]+$/, "", $i)
      if ($2 == k) { print $3; f = 1; exit } }
    END { exit !f }' "$(gq_hosts_dir)/$_h/adapter.md" 2>/dev/null
}

gq_host() {
  [ -n "${GHOSQUAD_HOST:-}" ] && { printf '%s\n' "$GHOSQUAD_HOST"; return 0; }
  while read -r _h _m; do
    eval "_v=\${$_m:-}"
    [ -n "$_v" ] && { printf '%s\n' "$_h"; return 0; }
  done <<EOT
$(gq_hosts)
EOT
  _p=$(gq_find_profile "$PWD") && _v=$(gq_get "$_p" host) && { printf '%s\n' "$_v"; return 0; }
  echo unknown; return 1
}

gq_session_id() {
  _e=$(gq_host_cap session_id) || return 0
  eval "printf '%s\n' \"\${$_e:-}\""
}

gq_skill_ref() {
  _r=$(gq_host_cap skill_ref) || _r='ghosquad-{name}'
  [ "$1" = ghosquad ] && [ "$_r" = 'ghosquad-{name}' ] && { echo ghosquad; return 0; }
  printf '%s\n' "$_r" | sed "s/{name}/$1/"
}

# Old models.md rows say claude; the host is claude-code.
gq_agent_host() { [ "$1" = claude ] && echo claude-code || printf '%s\n' "$1"; }
gq_agent_runner() { printf '%s/%s/agent.sh\n' "$(gq_hosts_dir)" "$(gq_agent_host "$1")"; }

# Path caps may use ${VAR:-default} and ~/.
gq_host_path() {
  _v=$(gq_host_cap "$1" "${2:-}") || return 1
  [ "$_v" = - ] && { echo -; return 0; }
  _v=$(printf '%s' "$_v" | sed 's#~/#$HOME/#g')
  eval "printf '%s\n' \"$_v\""
}
