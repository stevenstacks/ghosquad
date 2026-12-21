gq_detect() {
  for _c in $(gq_runtimes | awk '$2 != "-" { print $2 }'); do
    command -v "$_c" >/dev/null 2>&1 && printf 'runtime_cli: %s\nruntime: %s\n' "$_c" "$(gq_runtime_for_cli "$_c")"
  done
  for _a in claude opencode agy codex copilot gemini; do command -v "$_a" >/dev/null 2>&1 && echo "agent: $_a"; done
  _url=$(git remote get-url origin 2>/dev/null) || { echo "pr_host: unknown"; return 0; }
  case "$_url" in
    *bitbucket*) echo "pr_host: bitbucket" ;; *github*) echo "pr_host: github" ;;
    *gitlab*) echo "pr_host: gitlab" ;; *) echo "pr_host: unknown" ;;
  esac
}

# Prints "parent<TAB>host<TAB>email<TAB>repo" for git repos up to 3 levels deep.
gq_scan() {
  for _root in "$@"; do
    find "$(to_posix "$_root")" -maxdepth 4 -type d -name .git 2>/dev/null | while IFS= read -r _g; do
      _repo=$(dirname "$_g")
      _url=$(git -C "$_repo" remote get-url origin 2>/dev/null || echo none)
      _host=$(printf '%s' "$_url" | sed -E 's#^([a-z+]+://)?([^@/]*@)?([^/:]+).*#\3#')
      _mail=$(git -C "$_repo" config user.email 2>/dev/null || echo none)
      printf '%s\t%s\t%s\t%s\n' "$(dirname "$_repo")" "$_host" "$_mail" "$(basename "$_repo")"
    done
  done
}
