#!/usr/bin/env bash
# Usage: install.sh install <yes|no hooks>. Prints each path it writes.
set -eu
. "$GQ_ROOT/scripts/lib/all.sh"
cfg="${XDG_CONFIG_HOME:-$HOME/.config}/opencode"
mkdir -p "$cfg/commands" "$cfg/agents"
cat > "$cfg/commands/ghosquad.md" <<'EOC'
---
description: "Ghosquad: plan, build and test with a small agent team"
---
Load the `ghosquad` skill and follow it for this request: $ARGUMENTS
EOC
echo "$cfg/commands/ghosquad.md"
cat > "$cfg/agents/ghosquad-readonly.md" <<'EOC'
---
description: "Ghosquad one-shot role: reads the prompt, changes nothing"
mode: primary
permission:
  edit: deny
  bash: deny
  webfetch: deny
---
Answer from the prompt only. Never change files or run commands.
EOC
echo "$cfg/agents/ghosquad-readonly.md"
if [ "${2:-yes}" = yes ]; then
  gq_shim_copy "$GQ_ROOT/hosts/opencode/shim/plugin.js" "$cfg/plugins/ghosquad.js"
  echo "$cfg/plugins/ghosquad.js"
fi
