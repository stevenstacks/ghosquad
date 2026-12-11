gq_runtimes_dir() { printf '%s\n' "${GQ_RUNTIMES_DIR:-$GQ_ROOT/runtimes}"; }

# Prints "runtime cli" rows from runtimes/list.md.
gq_runtimes() {
  awk -F'|' 'NF >= 4 { for (i = 2; i <= 3; i++) gsub(/^[ \t]+|[ \t]+$/, "", $i)
    if ($2 == "runtime" || $2 ~ /^-+$/) next; print $2 " " $3 }' "$(gq_runtimes_dir)/list.md"
}

gq_runtime_for_cli() { gq_runtimes | awk -v c="$1" '$2 == c { print $1; f = 1; exit } END { exit !f }'; }

gq_runtime_listed() { gq_runtimes | R="$1" awk '$1 == ENVIRON["R"] { f = 1 } END { exit !f }'; }

# gq_runtime_cap <cap> [runtime]
gq_runtime_cap() {
  _rt=${2:-$(gq_runtime)} || return 1
  gq_runtime_listed "$_rt" || return 1
  [ -f "$(gq_runtimes_dir)/$_rt/adapter.md" ] || return 1
  awk -F'|' -v k="$1" '
    /^## Capabilities/ { s = 1; next } /^## / { s = 0 }
    s && NF >= 4 { for (i = 2; i <= 3; i++) gsub(/^[ \t]+|[ \t]+$/, "", $i)
      if ($2 == k) { print $3; f = 1; exit } }
    END { exit !f }' "$(gq_runtimes_dir)/$_rt/adapter.md"
}

# Only the profile decides, so detect can never override it.
gq_runtime() {
  _v=${GHOSQUAD_RUNTIME:-}
  [ -n "$_v" ] || { _p=$(gq_find_profile "$PWD") && _v=$(gq_get "$_p" runtime); } || _v=
  [ -n "$_v" ] || _v=plain
  # The Leader runs adapter commands, so allow listed names only.
  gq_runtime_listed "$_v" || { echo "Unknown runtime: $_v" >&2; return 1; }
  printf '%s\n' "$_v"
}
