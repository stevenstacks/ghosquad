#!/usr/bin/env bash
# Usage: install.sh install <yes|no hooks>. Prints each path it writes.
set -eu
. "$GQ_ROOT/scripts/lib/all.sh"
dir="${PI_CODING_AGENT_DIR:-$HOME/.omp/agent}"
mkdir -p "$dir/prompts"
cat > "$dir/prompts/ghosquad.md" <<'EOC'
---
description: "Ghosquad: plan, build and test with a small agent team"
---
Load the `ghosquad` skill and follow it for this request: $ARGUMENTS
EOC
echo "$dir/prompts/ghosquad.md"
if [ "${2:-yes}" = yes ]; then
  gq_shim_copy "$GQ_ROOT/hosts/omp/shim/extension.ts" "$dir/extensions/ghosquad.ts"
  echo "$dir/extensions/ghosquad.ts"
fi
