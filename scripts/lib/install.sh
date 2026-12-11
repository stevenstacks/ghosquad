# gq install / uninstall for hosts that load skills from a folder.

gq_manifest() { printf '%s/ghosquad/installed-%s.txt\n' "${XDG_CONFIG_HOME:-$HOME/.config}" "$1"; }

# Removes only manifest paths whose file name starts with ghosquad.
gq_remove_manifest() {
  _mf=$(gq_manifest "$1"); [ -f "$_mf" ] || return 0
  while IFS= read -r _p; do
    case "${_p##*/}" in ghosquad*) rm -rf "${_p:?}" ;; esac
  done < "$_mf"
  rm -f "$_mf"
}

GQ_BLOCK_START='<!-- ghosquad:start -->'
GQ_BLOCK_END='<!-- ghosquad:end -->'

gq_block_remove() {
  [ -f "$1" ] || return 0
  awk -v s="$GQ_BLOCK_START" -v e="$GQ_BLOCK_END" '$0 == s { skip = 1; next } $0 == e { skip = 0; next } !skip' "$1" > "$1.tmp.$$" \
    && mv "$1.tmp.$$" "$1"
}

gq_block_set() {
  mkdir -p "$(dirname "$1")"; gq_block_remove "$1"
  [ -s "$1" ] && printf '\n' >> "$1"
  cat >> "$1" <<EOB
$GQ_BLOCK_START
## Ghosquad
- A prompt that starts with "G," or "Squad," is a Ghosquad request. Load the \`ghosquad\` skill and pass it the request.
- \`/ghosquad <name> [args]\` runs the Ghosquad skill \`ghosquad-<name>\`.
- Ghosquad skills run helpers with \`gq <command>\`.
$GQ_BLOCK_END
EOB
}

gq_bin() { printf '%s\n' "${GQ_BIN_DIR:-$HOME/.local/bin}"; }

gq_wrapper_write() {
  _w="$(gq_bin)/gq"
  if [ -f "$_w" ] && ! grep -q '^# ghosquad wrapper$' "$_w"; then
    echo "Skipped $_w: another file is there." >&2; return 0
  fi
  mkdir -p "$(gq_bin)"
  printf '#!/usr/bin/env bash\n# ghosquad wrapper\nexec bash "%s/scripts/gq" "$@"\n' "$GQ_ROOT" > "$_w"
  chmod +x "$_w"
}

# Copies a shim and puts the gq path into it.
gq_shim_copy() {
  mkdir -p "$(dirname "$2")"
  awk -v gq="$GQ_ROOT/scripts/gq" '{ i = index($0, "__GQ__"); if (i) $0 = substr($0, 1, i - 1) gq substr($0, i + 6); print }' "$1" > "$2"
}

# gq_install <host> [--no-hooks]
gq_install() {
  _h=$1; _hooks=yes; [ "${2:-}" = --no-hooks ] && _hooks=no
  _hd="$(gq_hosts_dir)/$_h"
  [ -f "$_hd/adapter.md" ] || { echo "Unknown host: $_h. Hosts: $(gq_hosts | cut -d' ' -f1 | tr '\n' ' ')" >&2; return 2; }
  _sd=$(gq_host_path skill_dir "$_h")
  if [ "$_sd" = - ]; then GQ_ROOT="$GQ_ROOT" bash "$_hd/install.sh" install "$_hooks"; return; fi

  gq_remove_manifest "$_h"
  _mf=$(gq_manifest "$_h"); mkdir -p "$(dirname "$_mf")" "$_sd"; : > "$_mf"
  _mode=link
  for _s in "$GQ_ROOT"/skills/*/; do
    _n=$(basename "$_s"); _t="ghosquad-$_n"; [ "$_n" = ghosquad ] && _t=ghosquad
    rm -rf "${_sd:?}/${_t:?}"
    ln -s "${_s%/}" "$_sd/$_t" 2>/dev/null || { cp -R "${_s%/}" "$_sd/$_t"; _mode=copy; }
    [ -L "$_sd/$_t" ] || _mode=copy
    printf '%s\n' "$_sd/$_t" >> "$_mf"
  done
  gq_wrapper_write
  _rf=$(gq_host_path rules_file "$_h")
  [ "$_rf" != - ] && gq_block_set "$_rf"
  GQ_ROOT="$GQ_ROOT" bash "$_hd/install.sh" install "$_hooks" >> "$_mf" || return 1
  echo "Ghosquad installed for $_h:"
  echo "- skills: $_sd/ghosquad* ($_mode)"
  echo "- helper: $(gq_bin)/gq"
  [ "$_rf" != - ] && echo "- rules block: $_rf"
  [ "$_hooks" = yes ] && echo "- hook shim: on" || echo "- hook shim: off"
  case ":$PATH:" in *":$(gq_bin):"*) ;; *) echo "Add this line to your shell profile: export PATH=\"$(gq_bin):\$PATH\"" ;; esac
  [ "$_mode" = copy ] && echo "Skills are copies. Run gq install $_h again after each update."
  echo "Next: start $_h in a project folder and type: G, setup"
}

gq_uninstall() {
  _hd="$(gq_hosts_dir)/$1"
  [ -f "$_hd/adapter.md" ] || { echo "Unknown host: $1" >&2; return 2; }
  gq_remove_manifest "$1"
  _rf=$(gq_host_path rules_file "$1")
  [ "$_rf" != - ] && gq_block_remove "$_rf"
  ls "$(dirname "$(gq_manifest "$1")")"/installed-*.txt >/dev/null 2>&1 \
    || { grep -q '^# ghosquad wrapper$' "$(gq_bin)/gq" 2>/dev/null && rm -f "$(gq_bin)/gq"; }
  echo "Ghosquad removed for $1. Profiles and memory are kept."
}
