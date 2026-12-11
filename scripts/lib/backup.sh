GQ_COUNTING='lead|hotfix|tester|inspect|skeptic|builder-brief'

gq_session_counts() {
  [ -f "$2" ] || return 1
  case "$1" in all) return 0 ;; manual) return 1 ;; esac
  grep -Eq "(\"skill\"[[:space:]]*:[[:space:]]*\"|<command-name>/)ghosquad:($GQ_COUNTING)(\"|</command-name>)" "$2"
}

gq_memory_dir() { _m=$(gq_get "$1" memory) || return 1; expand_home "$(to_posix "$_m")"; }

# Untracked state only, safe before a pull.
gq_memory_state() {
  mkdir -p "$1/log" "$1/wiki"
  touch "$1/.queue" "$1/.done" "$1/.state" "$1/.skipped"
  [ -f "$1/.since" ] || touch "$1/.since"
}

# Hooks must not make files that block the first pull.
gq_memory_hook_init() { if gq_sync_on "$1"; then gq_memory_state "$2"; else gq_memory_init "$2"; fi; }

gq_memory_init() {
  gq_memory_state "$1"
  [ -f "$1/index.md" ] || printf '# Memory index\n\nRead this first.\n\n## Wiki\n- [decisions](wiki/decisions.md)\n- [lessons](wiki/lessons.md)\n\n## Log\n' > "$1/index.md"
  [ -f "$1/wiki/decisions.md" ] || printf '# Decisions\n\n' > "$1/wiki/decisions.md"
  [ -f "$1/wiki/lessons.md" ] || printf '# Lessons\n\n' > "$1/wiki/lessons.md"
}

gq_is_done() { awk -F'\t' -v id="$2" '$1 == id { f = 1 } END { exit !f }' "$1/.done"; }

gq_enqueue() {
  gq_is_done "$1" "$2" && return 0
  awk -F'\t' -v id="$2" '$1 == id { f = 1 } END { exit !f }' "$1/.queue" && return 0
  printf '%s\t%s\t%s\n' "$2" "$3" "${4:-claude-code}" >> "$1/.queue"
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

# gq_transcript_text <ref> [host]: cleaned text of one session.
gq_transcript_text() {
  _tmp=$(mktemp 2>/dev/null || mktemp -t gq)
  bash "$(gq_hosts_dir)/${2:-claude-code}/transcript.sh" "$1" \
    | gq_drop_code | gq_redact | cut -c1-4000 > "$_tmp"
  [ -s "$_tmp" ] || { rm -f "$_tmp"; echo "no messages in $1" >&2; return 2; }
  if [ "$(wc -c < "$_tmp")" -gt 120000 ]; then
    head -c 20000 "$_tmp"; printf '\n[middle removed]\n'; tail -c 100000 "$_tmp"
  else
    cat "$_tmp"
  fi
  rm -f "$_tmp"
}

# gq_write_topics <mem> <day> <topic lines>: appends facts to wiki pages.
gq_write_topics() {
  local LC_ALL=C line slug fact page
  while IFS= read -r line; do
    line=${line#- }
    case "$line" in *": "*) ;; *) continue ;; esac
    slug=${line%%: *}; fact=${line#*: }
    # The slug becomes a file name, so no paths.
    case "$slug" in ""|*[!a-z0-9-]*) continue ;; esac
    page="$1/wiki/$slug.md"
    [ -f "$page" ] || printf '# %s\n\n' "$slug" > "$page"
    [ -z "$(tail -c 1 "$page")" ] || echo >> "$page"
    printf -- '- %s: %s\n' "$2" "$fact" >> "$page"
    grep -qF "(wiki/$slug.md)" "$1/index.md" && continue
    awk -v row="- [$slug](wiki/$slug.md)" '
      { print; l = $0; sub(/\r$/, "", l) }
      l == "## Wiki" && !done { print row; done = 1 }
      END { if (!done) print row }' "$1/index.md" > "$1/index.md.tmp" && mv "$1/index.md.tmp" "$1/index.md"
  done <<EOT
$3
EOT
}

gq_write_summary() {
  case "$3" in *LOG:*) ;; *) return 1 ;; esac
  _day=$(date +%Y-%m-%d)
  _log=$(gq_log_name "${4:-}" "$_day")
  _sec() { printf '%s\n' "$2" | awk -v s="$1:" '$0 == s { on = 1; next } /^[A-Z]+:$/ { on = 0 } on && /^- / && $0 != "- none"'; }
  { printf '\n## %s session %s\n' "$(date +%H:%M)" "$(printf '%s' "$2" | cut -c1-8)"; _sec LOG "$3"; } >> "$1/log/$_log.md"
  _sec DECISIONS "$3" | sed "s/^- /- $_day: /" >> "$1/wiki/decisions.md"
  _sec LESSONS "$3" | sed "s/^- /- $_day: /" >> "$1/wiki/lessons.md"
  grep -qF "log/$_log.md" "$1/index.md" || printf -- '- [%s](log/%s.md)\n' "$_log" "$_log" >> "$1/index.md"
  gq_write_topics "$1" "$_day" "$(_sec TOPICS "$3")"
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
  printf '%s backups since the last vault sync. Run /ghosquad backup vault to sync. If you change your mind, run /ghosquad backup reminder-off to stop this reminder.\n' "$_c"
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

gq_sync_on() { [ "$(gq_get "$1" sync)" = git ]; }

gq_device() {
  local n
  n=$(head -n 1 "$(gq_config_dir)/device" 2>/dev/null)
  [ -n "$n" ] || n=$(uname -n)
  n=$(printf '%s' "$n" | tr 'A-Z' 'a-z' | tr -c 'a-z0-9' '-' | sed 's/--*/-/g; s/^-//; s/-$//')
  printf '%s\n' "${n:-device}"
}

# gq_log_name <profile.md> <day>: one log per device stops conflicts.
gq_log_name() {
  if [ -n "$1" ] && gq_sync_on "$1"; then printf '%s-%s\n' "$2" "$(gq_device)"; else printf '%s\n' "$2"; fi
}

# A hook must not hit another repo or wait for a password.
gq_git() (
  # Git Bash does not convert a path with [ for git -C.
  cd "$1" || exit 1; shift
  unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR
  export GIT_TERMINAL_PROMPT=0 GCM_INTERACTIVE=never
  # The developer's hooks and gpg must not run here.
  nohooks="$(gq_config_dir)/no-hooks"; mkdir -p "$nohooks" 2>/dev/null
  run=git
  case " $* " in *" fetch "*|*" push "*)
    [ -n "${GIT_SSH_COMMAND:-}${GIT_SSH:-}" ] || git config core.sshCommand >/dev/null \
      || export GIT_SSH_COMMAND='ssh -o BatchMode=yes -o ConnectTimeout=10'
    timeout 60 true >/dev/null 2>&1 && run='timeout 60 git' ;;
  esac
  # User config must not stash or move other branches.
  $run -c core.hooksPath="$nohooks" -c commit.gpgSign=false -c tag.gpgSign=false -c push.gpgSign=false \
    -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=20 -c diff.relative=false -c core.quotePath=false \
    -c merge.autoStash=false -c rebase.autoStash=false -c rebase.updateRefs=false -c submodule.recurse=false "$@" </dev/null
)

gq_sync_repo() { [ "$(gq_git "$1" rev-parse --is-inside-work-tree 2>/dev/null)" = true ]; }

gq_sync_fail() { gq_state_set "$1/.state" sync_error "$2"; gq_state_set "$1/.state" sync_error_seen 0; return 1; }

# Returns 3 when another sync runs.
gq_sync_locked() {
  local rc lock="$1/.sync.lock"
  if ! mkdir "$lock" 2>/dev/null; then
    [ -n "$(find "$lock" -maxdepth 0 -mmin +10 2>/dev/null)" ] || return 3
    rmdir "$lock" 2>/dev/null; mkdir "$lock" 2>/dev/null || return 3
  fi
  "$2" "$1"; rc=$?
  rmdir "$lock" 2>/dev/null
  return $rc
}

# gq_sync_is_memory <path in memory folder>: no subfolders, no dot files.
gq_sync_is_memory() {
  case "$1" in
    .*|*/.*|log/*/*|wiki/*/*) return 1 ;;
    index.md|log/*.md|wiki/*.md) return 0 ;;
  esac
  return 1
}

# A subject proves nothing, so check every touched path.
gq_sync_only_memory() {
  local subjects merges paths pre p
  subjects=$(gq_git "$1" log --format=%s '@{u}..HEAD') || return 1
  printf '%s\n' "$subjects" | grep -v '^memory:' | grep -q . && return 1
  merges=$(gq_git "$1" rev-list --merges '@{u}..HEAD') && [ -z "$merges" ] || return 1
  # Per commit, so a later revert hides nothing.
  paths=$(gq_git "$1" log --no-renames --name-only --format= '@{u}..HEAD') || return 1
  pre=$(gq_git "$1" rev-parse --show-prefix) || return 1
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    case "$p" in "$pre"*) gq_sync_is_memory "${p#"$pre"}" || return 1 ;; *) return 1 ;; esac
  done <<EOT
$paths
EOT
}

# Rebases in a temp worktree: the developer works in this one.
# Returns 1 when local changes block it, 2 when it fails.
gq_sync_rebase() (
  mem=$1
  head=$(gq_git "$mem" rev-parse HEAD) && ref=$(gq_git "$mem" symbolic-ref -q HEAD) || exit 2
  gq_sync_only_memory "$mem" || exit 2
  commits=$(gq_git "$mem" rev-list --reverse "@{u}..$head") || exit 2
  base=$(gq_git "$mem" rev-parse '@{u}') || exit 2
  pat=$(gq_git "$mem" rev-parse --show-prefix | sed -e 's/[][*?\\]/\\&/g' -e 's/[\\"]/\\&/g')
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/gq-sync.XXXXXX") || exit 2
  trap 'gq_git "$mem" worktree remove --force "$tmp/w" >/dev/null 2>&1; rm -rf "$tmp"; gq_git "$mem" worktree prune >/dev/null 2>&1' EXIT
  trap 'exit 2' HUP INT TERM
  gq_git "$mem" worktree add -q --detach "$tmp/w" "$base" >/dev/null 2>&1 || exit 2
  # Memory is append only, so keep both sides.
  for file in index.md 'log/*.md' 'wiki/*.md'; do printf '"/%s%s" merge=union\n' "$pat" "$file"; done > "$tmp/attr"
  gq_git "$tmp/w" -c core.attributesFile="$tmp/attr" cherry-pick --allow-empty --keep-redundant-commits $commits >/dev/null 2>&1 \
    || { gq_git "$tmp/w" cherry-pick --abort >/dev/null 2>&1; exit 2; }
  new=$(gq_git "$tmp/w" rev-parse HEAD) || exit 2
  # A commit or branch switch since the start must not be lost.
  [ "$(gq_git "$mem" rev-parse HEAD)" = "$head" ] && [ "$(gq_git "$mem" symbolic-ref -q HEAD)" = "$ref" ] || exit 1
  gq_git "$mem" reset -q --keep "$new" >/dev/null 2>&1 || exit 1
)

gq_sync_rebase_or_fail() {
  gq_sync_rebase "$1"
  case $? in
    0) return 0 ;;
    1) gq_sync_fail "$1" "local changes block the update; commit them first" ;;
    *) gq_sync_fail "$1" "rebase failed; resolve it by hand in the memory repo" ;;
  esac
}

# Remote "." would make push move a local branch.
gq_sync_upstream() {
  local branch remote
  branch=$(gq_git "$1" symbolic-ref -q --short HEAD) && remote=$(gq_git "$1" config "branch.$branch.remote") \
    || { gq_sync_fail "$1" "the branch has no upstream"; return 1; }
  [ "$remote" != . ] && gq_git "$1" config "remote.$remote.url" >/dev/null \
    || { gq_sync_fail "$1" "the upstream is not a configured remote"; return 1; }
  gq_git "$1" rev-parse '@{u}' >/dev/null 2>&1 || { gq_sync_fail "$1" "the branch has no upstream"; return 1; }
}

gq_sync_pull_run() {
  gq_sync_upstream "$1" || return 1
  gq_git "$1" fetch -q >/dev/null 2>&1 || { gq_sync_fail "$1" "pull failed: cannot reach the remote"; return 1; }
  gq_git "$1" merge --ff-only -q '@{u}' >/dev/null 2>&1 && return 0
  if [ "$(gq_git "$1" rev-list --count '@{u}..HEAD')" -gt 0 ] && [ "$(gq_git "$1" rev-list --count 'HEAD..@{u}')" -gt 0 ] \
     && gq_sync_only_memory "$1"; then
    gq_sync_rebase_or_fail "$1"
  else
    gq_sync_fail "$1" "pull failed: a local file or commit blocks a fast-forward"
  fi
}

gq_sync_send() {
  local branch remote ref
  branch=$(gq_git "$1" symbolic-ref --short HEAD) || return 1
  remote=$(gq_git "$1" config "branch.$branch.remote") || return 1
  ref=$(gq_git "$1" config "branch.$branch.merge") || return 1
  gq_git "$1" push -q --no-verify --no-follow-tags --recurse-submodules=no "$remote" "HEAD:$ref" >/dev/null 2>&1
}

gq_sync_push_run() {
  local f
  gq_sync_upstream "$1" || return 1
  set -- "$1"
  while IFS= read -r -d '' f; do
    gq_sync_is_memory "$f" && set -- "$@" "$f"
  done < <(gq_git "$1" ls-files -z --cached --others --exclude-standard -- index.md log wiki)
  local mem=$1; shift
  if [ $# -gt 0 ]; then
    gq_git "$mem" --literal-pathspecs add -- "$@" >/dev/null 2>&1 || { gq_sync_fail "$mem" "git add failed"; return 1; }
    if ! gq_git "$mem" --literal-pathspecs diff --cached --quiet -- "$@"; then
      gq_git "$mem" --literal-pathspecs commit -q -m "memory: $(gq_device) $(date +%Y-%m-%d)" -- "$@" >/dev/null 2>&1 \
        || { gq_sync_fail "$mem" "git commit failed"; return 1; }
    fi
  fi
  [ "$(gq_git "$mem" rev-list --count '@{u}..HEAD')" = 0 ] && return 0
  gq_sync_only_memory "$mem" || { gq_sync_fail "$mem" "not pushed: some local commits are not memory commits"; return 1; }
  if ! gq_sync_send "$mem"; then
    gq_git "$mem" fetch -q >/dev/null 2>&1 || { gq_sync_fail "$mem" "push failed: cannot reach the remote"; return 1; }
    gq_sync_only_memory "$mem" || { gq_sync_fail "$mem" "not pushed: some local commits are not memory commits"; return 1; }
    gq_sync_rebase_or_fail "$mem" || return 1
    gq_sync_send "$mem" || { gq_sync_fail "$mem" "push was rejected"; return 1; }
  fi
  gq_state_set "$mem/.state" sync_error ""
}

# Callers check gq_sync_on first.
gq_sync_pull() { gq_sync_repo "$1" || return 0; gq_sync_locked "$1" gq_sync_pull_run; }
gq_sync_push() { gq_sync_repo "$1" || return 0; gq_sync_locked "$1" gq_sync_push_run; }
