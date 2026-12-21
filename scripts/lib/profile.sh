gq_find_profile() {
  _d=$(to_posix "${1:-$PWD}")
  while :; do
    [ -f "$_d/.ghosquad/profile.md" ] && { printf '%s\n' "$_d/.ghosquad/profile.md"; return 0; }
    _p=$(dirname "$_d"); [ "$_p" = "$_d" ] && return 1; _d=$_p
  done
}

gq_v1_config() {
  _r=$(git -C "$(to_posix "$1")" rev-parse --show-toplevel 2>/dev/null) || return 1
  [ -f "$_r/.claude/ghosquad.md" ] && printf '%s\n' "$_r/.claude/ghosquad.md"
}

gq_get() {
  awk -v k="$2" '
    { sub(/\r$/, "") }
    NR == 1 && $0 != "---" { exit }
    NR > 1 && $0 == "---" { exit }
    NR > 1 {
      i = index($0, ":"); if (i == 0) next
      if (substr($0, 1, i - 1) != k) next
      v = substr($0, i + 1)
      sub(/[[:space:]]+#.*$/, "", v); sub(/^[[:space:]]+/, "", v); sub(/[[:space:]]+$/, "", v)
      if (v ~ /^".*"$/) v = substr(v, 2, length(v) - 2)
      print v; found = 1; exit
    }
    END { exit !found }' "$1"
}

gq_schema_file() { printf '%s\n' "$GQ_ROOT/templates/schema.md"; }
gq_schema_version() { sed -n 's/^schema: *//p' "$(gq_schema_file)" | head -1; }

# Prints "key|values|when" for each key.
gq_schema_keys() {
  awk -F'|' '
    /^## Keys/ { s = 1; next } /^## / { s = 0 }
    s && NF >= 8 {
      for (i = 2; i <= 7; i++) gsub(/^[ \t]+|[ \t]+$/, "", $i)
      if ($2 == "key" || $2 ~ /^-+$/) next
      print $2 "|" $4 "|" $5
    }' "$(gq_schema_file)"
}

gq_schema_roles() {
  awk -F'|' '
    /^## Roles/ { s = 1; next } /^## / { s = 0 }
    s && NF >= 6 {
      gsub(/^[ \t]+|[ \t]+$/, "", $2)
      if ($2 == "role" || $2 ~ /^-+$/) next
      print $2
    }' "$(gq_schema_file)"
}

# Prints "state agent model" for one role in models.md.
gq_role_row() {
  awk -F'|' -v r="$2" '
    { sub(/\r$/, "") }
    NF >= 6 {
      for (i = 2; i <= 5; i++) gsub(/^[ \t]+|[ \t]+$/, "", $i)
      if ($2 == r) { print $3 " " $4 " " $5; f = 1; exit }
    }
    END { exit !f }' "$1"
}

# gq_role_set <models.md> <role> <on|off> [agent model]
gq_role_set() {
  [ "$2" = leader ] && [ "$3" = off ] && { echo "The Leader cannot be off." >&2; return 1; }
  gq_role_row "$1" "$2" >/dev/null || { echo "Unknown role: $2" >&2; return 1; }
  _t="$1.tmp.$$"
  awk -F'|' -v OFS='|' -v r="$2" -v s="$3" -v a="${4:-}" -v m="${5:-}" '
    { x = $2; gsub(/^[ \t]+|[ \t]+$/, "", x) }
    NF >= 6 && x == r { $3 = " " s " "; if (a != "") { $4 = " " a " "; $5 = " " m " " } }
    { print }' "$1" > "$_t" && mv "$_t" "$1" || return 1
  # Clear active preset after a manual role edit.
  [ "$(basename "$1")" = models.md ] && rm -f "$(dirname "$1")/.preset"
  return 0
}

gq_preset_valid() {
  case "${1:-}" in
    ""|*[!A-Za-z0-9_+-]*|-*|+*|_*)
      echo "Invalid preset name: ${1:-} (start with a letter or digit; use letters, digits, +, -, _)" >&2
      return 1 ;;
  esac
  return 0
}

gq_preset_active() {
  _mk="$(dirname "$1")/.preset"
  [ -f "$_mk" ] || return 1
  _n=$(tr -d '\r\n' < "$_mk")
  [ -n "$_n" ] && [ -f "$(dirname "$1")/presets/$_n.md" ] || return 1
  printf '%s\n' "$_n"
}

gq_preset_save() {
  _m=$1; _n=$2
  gq_preset_valid "$_n" || return 1
  _dir="$(dirname "$_m")/presets"
  mkdir -p "$_dir" || return 1
  _f="$_dir/$_n.md"
  _t="$_f.tmp.$$"
  {
    printf '# Ghosquad preset: %s\n\n| role | state | agent | model |\n|---|---|---|---|\n' "$_n"
    for _r in $(gq_schema_roles); do
      _row=$(gq_role_row "$_m" "$_r") || _row="on - -"
      set -- $_row
      printf '| %s | %s | %s | %s |\n' "$_r" "$1" "${2:--}" "${3:--}"
    done
  } > "$_t" && mv "$_t" "$_f" || { rm -f "$_t"; return 1; }
  printf '%s\n' "$_n" > "$(dirname "$_m")/.preset"
}

gq_preset_new() {
  _m=$1; _n=$2; _from=${3:-}
  gq_preset_valid "$_n" || return 1
  _dir="$(dirname "$_m")/presets"
  _f="$_dir/$_n.md"
  [ -f "$_f" ] && { echo "Preset already exists: $_n" >&2; return 1; }
  if [ -n "$_from" ]; then
    gq_preset_valid "$_from" || return 1
    _src="$_dir/$_from.md"
    [ -f "$_src" ] || { echo "Preset not found: $_from" >&2; return 1; }
  else
    _src="$_m"
  fi
  mkdir -p "$_dir" || return 1
  _t="$_f.tmp.$$"
  {
    printf '# Ghosquad preset: %s\n\n| role | state | agent | model |\n|---|---|---|---|\n' "$_n"
    for _r in $(gq_schema_roles); do
      _row=$(gq_role_row "$_src" "$_r") || _row="on - -"
      set -- $_row
      printf '| %s | %s | %s | %s |\n' "$_r" "$1" "${2:--}" "${3:--}"
    done
  } > "$_t" && mv "$_t" "$_f" || { rm -f "$_t"; return 1; }
}

gq_preset_set() {
  _m=$1; _n=$2; _r=$3; _s=$4; _a=${5:-}; _mod=${6:-}
  gq_preset_valid "$_n" || return 1
  _f="$(dirname "$_m")/presets/$_n.md"
  [ -f "$_f" ] || { echo "Preset not found: $_n" >&2; return 1; }
  gq_role_set "$_f" "$_r" "$_s" "$_a" "$_mod" || return 1
  _act=$(gq_preset_active "$_m" 2>/dev/null || true)
  if [ "$_act" = "$_n" ]; then
    gq_preset_use "$_m" "$_n" || return 1
  fi
}

gq_preset_use() {
  _m=$1; _n=$2
  gq_preset_valid "$_n" || return 1
  _f="$(dirname "$_m")/presets/$_n.md"
  [ -f "$_f" ] || { echo "Preset not found: $_n" >&2; return 1; }
  _tmp="$_m.preset.$$"
  cp "$_m" "$_tmp" || return 1
  gq_role_add_missing "$_tmp" || { rm -f "$_tmp"; return 1; }
  for _r in $(gq_schema_roles); do
    _row=$(gq_role_row "$_f" "$_r") || continue
    set -- $_row
    gq_role_set "$_tmp" "$_r" "$1" "${2:-}" "${3:-}" || { rm -f "$_tmp"; return 1; }
  done
  mv "$_tmp" "$_m" || { rm -f "$_tmp"; return 1; }
  printf '%s\n' "$_n" > "$(dirname "$_m")/.preset"
}

gq_preset_list() {
  _d="$(dirname "$1")/presets"
  [ -d "$_d" ] || return 0
  _act=$(gq_preset_active "$1" 2>/dev/null || true)
  _hb="$_d/.hosts"
  for _f in "$_d"/*.md; do
    [ -f "$_f" ] || continue
    _n=$(basename "$_f" .md)
    _tag=""
    [ "$_n" = "$_act" ] && _tag=" (active)"
    if [ -f "$_hb" ]; then
      _hs=$(awk -v p="$_n" '$2 == p { printf "%s%s", (c++ ? "," : ""), $1 }' "$_hb")
      [ -n "$_hs" ] && _tag="$_tag [host: $_hs]"
    fi
    printf '%s%s\n' "$_n" "$_tag"
  done | LC_ALL=C sort
}

gq_preset_show() {
  _m=$1; _n=$2
  gq_preset_valid "$_n" || return 1
  _f="$(dirname "$_m")/presets/$_n.md"
  [ -f "$_f" ] || { echo "Preset not found: $_n" >&2; return 1; }
  for _r in $(gq_schema_roles); do
    printf '%s %s\n' "$_r" "$(gq_role_row "$_f" "$_r" || echo missing)"
  done
}

gq_preset_delete() {
  _m=$1; _n=$2
  gq_preset_valid "$_n" || return 1
  _d="$(dirname "$_m")/presets"
  _f="$_d/$_n.md"
  [ -f "$_f" ] || { echo "Preset not found: $_n" >&2; return 1; }
  rm -f "$_f"
  _mk="$(dirname "$_m")/.preset"
  if [ -f "$_mk" ] && [ "$(tr -d '\r\n' < "$_mk")" = "$_n" ]; then rm -f "$_mk"; fi
  if [ -f "$_d/.hosts" ]; then
    awk -v p="$_n" '$2 != p { print }' "$_d/.hosts" > "$_d/.hosts.tmp.$$" && mv "$_d/.hosts.tmp.$$" "$_d/.hosts"
  fi
}

gq_preset_host_get() {
  _hb="$(dirname "$1")/presets/.hosts"
  [ -f "$_hb" ] || return 1
  awk -v h="$2" '$1 == h { print $2; f = 1; exit } END { exit !f }' "$_hb"
}

gq_preset_bind() {
  _m=$1; _h=$2; _n=$3
  [ -n "$_h" ] && [ -f "$GQ_ROOT/hosts/$_h/adapter.md" ] || { echo "Unknown host: $_h" >&2; return 1; }
  gq_preset_valid "$_n" || return 1
  _d="$(dirname "$_m")/presets"
  [ -f "$_d/$_n.md" ] || { echo "Preset not found: $_n" >&2; return 1; }
  _hb="$_d/.hosts"
  { [ -f "$_hb" ] && awk -v h="$_h" '$1 != h { print }' "$_hb"; printf '%s %s\n' "$_h" "$_n"; } > "$_hb.tmp.$$" && mv "$_hb.tmp.$$" "$_hb"
}

gq_preset_unbind() {
  _m=$1; _h=$2
  [ -n "$_h" ] || { echo "Host required" >&2; return 1; }
  _hb="$(dirname "$_m")/presets/.hosts"
  [ -f "$_hb" ] || return 0
  awk -v h="$_h" '$1 != h { print }' "$_hb" > "$_hb.tmp.$$" && mv "$_hb.tmp.$$" "$_hb"
}

# Auto-switches preset for host, or warns when several presets match.
gq_preset_auto() {
  _m=$1; _h=$2
  [ -n "$_h" ] && [ "$_h" != unknown ] || return 0
  _d="$(dirname "$_m")/presets"
  [ -d "$_d" ] || return 0
  _act=$(gq_preset_active "$_m" 2>/dev/null || true)

  if _b=$(gq_preset_host_get "$_m" "$_h") && [ -f "$_d/$_b.md" ]; then
    [ "$_act" = "$_b" ] && return 0
    gq_preset_use "$_m" "$_b" && echo "Ghosquad preset: $_b (for $_h)"
    return 0
  fi

  _cur=$(gq_role_row "$_m" leader 2>/dev/null || true)
  set -- $_cur
  [ "${2:-}" = "$_h" ] && return 0

  _cnt=0; _one=""; _all=""
  for _f in "$_d"/*.md; do
    [ -f "$_f" ] || continue
    _row=$(gq_role_row "$_f" leader 2>/dev/null || true)
    set -- $_row
    [ "${2:-}" = "$_h" ] || continue
    _pn=$(basename "$_f" .md)
    _cnt=$((_cnt + 1)); _one=$_pn
    _all="${_all:+$_all, }$_pn"
  done
  if [ "$_cnt" -eq 1 ]; then
    gq_preset_use "$_m" "$_one" && echo "Ghosquad preset: $_one (for $_h)"
  elif [ "$_cnt" -gt 1 ]; then
    echo "Ghosquad preset: multiple presets match $_h ($_all). Ask which one to use, or bind one with gq role preset bind $_h <preset>."
  fi
  return 0
}

# Adds rows for schema roles that models.md does not have yet.
gq_role_add_missing() {
  for _r in $(gq_schema_roles); do
    gq_role_row "$1" "$_r" >/dev/null && continue
    _t="$1.tmp.$$"
    awk -v row="| $_r | on | - | - |" '
      { lines[NR] = $0 }
      /^## Roles/ { inr = 1 } /^## Log/ { inr = 0 }
      inr && /^\| [a-z]+ \|/ && $2 != "role" { last = NR }
      END { for (i = 1; i <= NR; i++) { print lines[i]; if (i == last) print row } }' "$1" > "$_t" && mv "$_t" "$1"
  done
}

# Renames the old agent name claude to the host name claude-code.
gq_role_migrate() {
  awk -F'|' -v OFS='|' 'NF >= 6 { x = $4; gsub(/^[ \t]+|[ \t]+$/, "", x); if (x == "claude") $4 = " claude-code " } { print }' "$1" > "$1.tmp.$$" && mv "$1.tmp.$$" "$1"
}

gq_config_dir() { printf '%s\n' "${XDG_CONFIG_HOME:-$HOME/.config}/ghosquad"; }

# gq_profiles_add [dir]: lists the profile folder once.
gq_profiles_add() {
  _p=$(gq_find_profile "${1:-$PWD}") || return 1
  _d=$(cd "$(dirname "$_p")/.." && pwd) || return 1
  _f="$(gq_config_dir)/profiles.txt"
  mkdir -p "$(gq_config_dir)" || return 1
  [ -f "$_f" ] && tr -d '\r' < "$_f" | grep -qxF "$_d" && return 0
  [ -s "$_f" ] && [ -n "$(tail -c 1 "$_f")" ] && echo >> "$_f"
  printf '%s\n' "$_d" >> "$_f"
}
