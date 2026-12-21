#!/usr/bin/env bash
# Usage: install.sh install <yes|no hooks>. Prints each path it writes.
set -eu
. "$GQ_ROOT/scripts/lib/all.sh"
cfg="${AGY_CONFIG_DIR:-$HOME/.gemini/config}"
if [ "${2:-yes}" = yes ]; then
  plug="$cfg/plugins/ghosquad-hooks"
  mkdir -p "$plug"
  hook_cmd="$GQ_ROOT/hosts/agy/hooks/run-hook.cmd"
  if command -v cygpath >/dev/null 2>&1; then hook_cmd=$(cygpath -m "$hook_cmd"); fi
  ver=$(json_get version < "$GQ_ROOT/.claude-plugin/plugin.json" 2>/dev/null || true)
  ver=${ver:-0.1.0}
  cat > "$plug/plugin.json" <<EOP
{
  "name": "ghosquad-hooks",
  "version": "$ver",
  "description": "Ghosquad lifecycle hooks for Antigravity CLI"
}
EOP
  cat > "$plug/hooks.json" <<EOH
{
  "ghosquad": {
    "SessionStart": [
      { "type": "command", "command": "\"$hook_cmd\" session-start", "timeout": 10 }
    ],
    "PreInvocation": [
      { "type": "command", "command": "\"$hook_cmd\" prompt-submit", "timeout": 5 }
    ],
    "Stop": [
      { "type": "command", "command": "\"$hook_cmd\" session-end", "timeout": 10 }
    ]
  }
}
EOH
  echo "$plug"
fi
