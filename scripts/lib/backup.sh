GQ_COUNTING='lead|hotfix|tester|inspect|skeptic|builder-brief'

gq_session_counts() {
  [ -f "$2" ] || return 1
  case "$1" in all) return 0 ;; manual) return 1 ;; esac
  grep -Eq "(\"skill\"[[:space:]]*:[[:space:]]*\"|<command-name>/)ghosquad:($GQ_COUNTING)(\"|</command-name>)" "$2"
}

gq_memory_dir() { _m=$(gq_get "$1" memory) || return 1; expand_home "$(to_posix "$_m")"; }

gq_memory_init() {
  mkdir -p "$1/log" "$1/wiki"
  [ -f "$1/index.md" ] || printf '# Memory index\n\nRead this first.\n\n## Wiki\n- [decisions](wiki/decisions.md)\n- [lessons](wiki/lessons.md)\n\n## Log\n' > "$1/index.md"
  [ -f "$1/wiki/decisions.md" ] || printf '# Decisions\n\n' > "$1/wiki/decisions.md"
  [ -f "$1/wiki/lessons.md" ] || printf '# Lessons\n\n' > "$1/wiki/lessons.md"
  touch "$1/.queue" "$1/.done" "$1/.state" "$1/.skipped"
  [ -f "$1/.since" ] || touch "$1/.since"
}

gq_is_done() { awk -F'\t' -v id="$2" '$1 == id { f = 1 } END { exit !f }' "$1/.done"; }

gq_enqueue() {
  gq_is_done "$1" "$2" && return 0
  awk -F'\t' -v id="$2" '$1 == id { f = 1 } END { exit !f }' "$1/.queue" && return 0
  printf '%s\t%s\n' "$2" "$3" >> "$1/.queue"
}

gq_redact() {
  sed -E \
    -e 's/(sk-[A-Za-z0-9_-]{16,}|gh[pousr]_[A-Za-z0-9]{20,}|xox[abprs]-[A-Za-z0-9-]{10,}|AKIA[0-9A-Z]{16}|eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9._-]{10,})/[REDACTED]/g' \
    -e 's/([A-Za-z0-9_]*([Pp][Aa][Ss][Ss][Ww][Oo][Rr][Dd]|[Ss][Ee][Cc][Rr][Ee][Tt]|[Tt][Oo][Kk][Ee][Nn]|[Aa][Pp][Ii][_-]?[Kk][Ee][Yy])[A-Za-z0-9_]*\\?"?[[:space:]]*[:=][[:space:]]*\\?"?)[^[:space:]",}\\]+/\1[REDACTED]/g' \
    -e '/-----BEGIN [A-Z ]*PRIVATE KEY-----/d'
}

# Replace long fenced code spans (over 400 chars) in JSON lines.
gq_drop_code() {
  sed -E 's/```([^`]{200}){2}[^`]*```/[code removed]/g'
}

# One line per message: USER: or ASSISTANT: plus the text.
gq_extract_messages() {
  awk '
    function grab(line, pat, plen,   r) {
      r = ""
      while (match(line, pat)) {
        r = r (r == "" ? "" : " ") substr(line, RSTART + plen + 1, RLENGTH - plen - 2)
        line = substr(line, RSTART + RLENGTH)
      }
      return r
    }
    /"isMeta":true/ { next }
    {
      s = "\"([^\"\\\\]|\\\\.)*\""
      if ($0 ~ /"type":"assistant"/) { role = "ASSISTANT"; t = grab($0, "\"text\":" s, 7) }
      else { role = "USER"; t = grab($0, "\"content\":" s, 10); if (t == "") t = grab($0, "\"text\":" s, 7) }
      if (t != "") print role ": " t
    }'
}

gq_transcript_text() {
  _tmp=$(mktemp 2>/dev/null || mktemp -t gq)
  grep -E '"type":"(user|assistant)"' "$1" | grep -vE '"type":"tool_(use|result)"' \
    | gq_extract_messages | gq_drop_code | gq_redact | cut -c1-4000 > "$_tmp"
  if [ "$(wc -c < "$_tmp")" -gt 120000 ]; then
    head -c 20000 "$_tmp"; printf '\n[middle removed]\n'; tail -c 100000 "$_tmp"
  else
    cat "$_tmp"
  fi
  rm -f "$_tmp"
}

gq_write_summary() {
  case "$3" in *LOG:*) ;; *) return 1 ;; esac
  _day=$(date +%Y-%m-%d)
  _sec() { printf '%s\n' "$2" | awk -v s="$1:" '$0 == s { on = 1; next } /^[A-Z]+:$/ { on = 0 } on && /^- / && $0 != "- none"'; }
  { printf '\n## %s session %s\n' "$(date +%H:%M)" "$(printf '%s' "$2" | cut -c1-8)"; _sec LOG "$3"; } >> "$1/log/$_day.md"
  _sec DECISIONS "$3" | sed "s/^- /- $_day: /" >> "$1/wiki/decisions.md"
  _sec LESSONS "$3" | sed "s/^- /- $_day: /" >> "$1/wiki/lessons.md"
  grep -qF "log/$_day.md" "$1/index.md" || printf -- '- [%s](log/%s.md)\n' "$_day" "$_day" >> "$1/index.md"
}

gq_backup_counted() {
  _c=$(gq_state_get "$1/.state" backups_since_vault); gq_state_set "$1/.state" backups_since_vault $(( ${_c:-0} + 1 ))
}

gq_vault_synced() { gq_state_set "$1/.state" backups_since_vault 0; gq_state_set "$1/.state" next_remind 5; }

gq_vault_reminder() {
  [ "$(gq_state_get "$1/.state" reminder)" = off ] && return 0
  _c=$(gq_state_get "$1/.state" backups_since_vault); _c=${_c:-0}
  _n=$(gq_state_get "$1/.state" next_remind); _n=${_n:-5}
  [ "$_c" -ge "$_n" ] || return 0
  gq_state_set "$1/.state" next_remind $(( _c + 10 ))
  printf '%s backups since the last vault sync. Run /ghosquad:backup vault to sync. If you change your mind, run /ghosquad:backup reminder-off to stop this reminder.\n' "$_c"
}

# gq_catch_up <mem> <mode> <transcript dir> <current session id>
gq_catch_up() {
  _l="$1/.new.tmp"
  # Skip sessions active in the last 10 minutes.
  find "$3" -maxdepth 1 -name '*.jsonl' -newer "$1/.since" -mmin +10 > "$_l" 2>/dev/null
  awk -F'\t' -v cur="$4" -v list="$_l" '
    FILENAME != list { k[$1] = 1; next }
    { n = split($0, p, "/"); id = p[n]; sub(/\.jsonl$/, "", id); if (id != cur && !(id in k)) print }
  ' "$1/.done" "$1/.queue" "$1/.skipped" "$_l" | while IFS= read -r _f; do
    _s=${_f##*/}; _s=${_s%.jsonl}
    if gq_session_counts "$2" "$_f"; then gq_enqueue "$1" "$_s" "$_f"; else printf '%s\n' "$_s" >> "$1/.skipped"; fi
  done
  rm -f "$_l"
}

gq_mark_done() {
  gq_is_done "$1" "$2" || printf '%s\t-\n' "$2" >> "$1/.done"
  awk -F'\t' -v id="$2" '$1 != id' "$1/.queue" > "$1/.queue.tmp" && mv "$1/.queue.tmp" "$1/.queue"
}

# gq_writer_off <profile.md>: true when the writer role is off.
gq_writer_off() {
  _r=$(gq_role_row "$(dirname "$1")/models.md" writer) || return 1
  [ "${_r%% *}" = off ]
}
