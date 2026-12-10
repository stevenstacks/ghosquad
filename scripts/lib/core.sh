# Read a top-level string field from one-line JSON on stdin.
json_get() {
  tr -d '\n\r' \
    | sed -nE "s/.*\"$1\"[[:space:]]*:[[:space:]]*\"(([^\"\\\\]|\\\\.)*)\".*/\1/p" \
    | sed -e 's/\\\\/__GQBS__/g' -e 's/\\"/"/g' -e 's/\\[nt]/ /g' -e 's/__GQBS__/\\/g'
}

json_escape() {
  printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' | awk 'NR > 1 { printf "\\n" } { printf "%s", $0 }'
}

to_posix() {
  case "$1" in
    [A-Za-z]:\\*|[A-Za-z]:/*)
      if command -v cygpath >/dev/null 2>&1; then cygpath -u "$1"; return; fi
      d=$(printf '%s' "$1" | cut -c1 | tr 'A-Z' 'a-z')
      printf '/%s%s\n' "$d" "$(printf '%s' "$1" | cut -c3- | tr '\\' '/')" ;;
    *) printf '%s\n' "$1" ;;
  esac
}

expand_home() {
  case "$1" in
    "~") printf '%s\n' "$HOME" ;;
    "~/"*) printf '%s/%s\n' "$HOME" "${1#\~/}" ;;
    *) printf '%s\n' "$1" ;;
  esac
}

gq_state_get() { [ -f "$1" ] && sed -n "s/^$2=//p" "$1" | tail -1; }

gq_state_set() {
  _t="$1.tmp.$$"
  { [ -f "$1" ] && grep -v "^$2=" "$1"; printf '%s=%s\n' "$2" "$3"; } > "$_t"
  mv "$_t" "$1"
}
