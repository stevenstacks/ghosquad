#!/usr/bin/env bash
# Fails when a shipped file has personal or machine-specific text.
set -u
deny="${GHOSQUAD_DENYLIST:-$HOME/.config/ghosquad/denylist.txt}"
pattern='/Users/[A-Za-z]|/home/[a-z]|[A-Za-z]:\\Users\\|[Oo]pus|[Ss]onnet|[Hh]aiku|gpt-[0-9o]|[Gg]emini-[0-9]|claude-[a-z]+-[0-9]|[Ll]lama-?[0-9]|[Qq]wen|[Dd]eep[Ss]eek|[Kk]imi|glm-[0-9]'
skip='^(scripts/check-generic\.sh|tests/test_check_generic\.sh|docs/plans/|assets/)'
tmp=$(mktemp -d 2>/dev/null || mktemp -d -t gq); trap 'rm -rf "$tmp"' EXIT
git ls-files | grep -Ev "$skip" > "$tmp/files"
bad=0

if tr '\n' '\0' < "$tmp/files" | xargs -0 grep -nIE "$pattern" > "$tmp/hits" 2>/dev/null; then
  echo "Personal or machine-specific text (path or model name):"; cat "$tmp/hits"; bad=1
fi

# Host env names live only in hosts/.
envskip='^(hosts/|hooks/hooks\.json|docs/|tests/|scripts/check-generic\.sh)'
grep -Ev "$envskip" "$tmp/files" | tr '\n' '\0' | xargs -0 grep -nIE '(^|[^A-Za-z0-9_])(CLAUDE|PI)_[A-Z_]{3,}' > "$tmp/env" 2>/dev/null
[ -s "$tmp/env" ] && { echo "Host env name outside hosts/:"; cat "$tmp/env"; bad=1; }

# Every host folder has the same parts.
for h in $(sed -n 's#^hosts/\([^/]*\)/.*#\1#p' "$tmp/files" | sort -u); do
  for f in adapter.md install.sh agent.sh transcript.sh; do
    grep -qx "hosts/$h/$f" "$tmp/files" || { echo "Host $h has no $f"; bad=1; }
  done
done

# Skills read these caps, so no runtime may skip one.
for r in $(sed -n 's#^runtimes/\([^/]*\)/.*#\1#p' "$tmp/files" | sort -u); do
  f="runtimes/$r/adapter.md"
  grep -qx "$f" "$tmp/files" || { echo "Runtime $r has no adapter.md"; bad=1; continue; }
  awk '/^## Capabilities/ { s = 1; next } /^## / { s = 0 } s' "$f" > "$tmp/caps"
  for c in cli agents wait send worktree report nested pane; do
    grep -qE "^\|[[:space:]]*$c[[:space:]]*\|" "$tmp/caps" || { echo "Runtime $r has no cap $c"; bad=1; }
  done
done
if grep -qx runtimes/list.md "$tmp/files"; then
  for r in $(awk -F'|' 'NF >= 4 { gsub(/[ \t\r]/, "", $2); if ($2 != "runtime" && $2 !~ /^-+$/) print $2 }' runtimes/list.md); do
    grep -q "^runtimes/$r/" "$tmp/files" || { echo "Runtime $r in runtimes/list.md has no folder"; bad=1; }
  done
fi

if [ -f "$deny" ]; then
  grep -v -e '^#' -e '^[[:space:]]*$' "$deny" > "$tmp/deny"
  if [ -s "$tmp/deny" ]; then
    tr '\n' '\0' < "$tmp/files" | xargs -0 grep -nIiF -f "$tmp/deny" > "$tmp/dhits" 2>/dev/null
    while IFS= read -r line; do
      s=$line
      if [ -f .generic-allow ]; then
        while IFS= read -r a; do [ -n "$a" ] && s=${s//"$a"/}; done < .generic-allow
      fi
      printf '%s\n' "$s" | grep -qiF -f "$tmp/deny" && { echo "Deny-list word: $line"; bad=1; }
    done < "$tmp/dhits"
  fi
else
  echo "Note: no deny list at $deny. Only generic patterns checked."
fi

[ "$bad" -eq 0 ] && echo "check-generic: OK"
exit "$bad"
