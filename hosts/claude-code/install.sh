#!/usr/bin/env bash
# Claude Code uses the plugin install. This only checks for it.
if ls -d "$HOME"/.claude/plugins/cache/*/ghosquad >/dev/null 2>&1; then
  echo "The Ghosquad plugin is installed in Claude Code. Nothing else to do." >&2
else
  echo "Install the plugin in Claude Code: /plugin marketplace add <ghosquad repo>, then /plugin install ghosquad" >&2
fi
