---
name: role
description: "Show Ghosquad roles and models, turn a role on or off, or change its model. Use for /ghosquad:role, '/ghosquad:role skeptic off', or 'turn off the skeptic'."
---

# Role

Run helpers with `gq <command>`. If `scripts/gq` exists two folders above this skill's base directory, run that file with `bash`. Otherwise use `gq` from the PATH. `<plugin>` is the output of `gq root`.

- No argument: run `gq role list`. Show a table: role, on/off, agent, model.
- `<role> off`: run `gq role set <role> off`. The Leader cannot be off. Say in one line what changes, for example "The Leader now skips the plan challenge."
- `<role> on`: if the role has no agent or model (`-`), ask for one first (A. Recommended / B. Cheap / C. Manual, with the rule from `<plugin>/templates/schema.md`). Then run `gq role set <role> on <agent> <model>`.
- `<role> model`: offer A / B / C for that role, then `gq role set <role> on <agent> <model>`.

The change applies to the profile of the current folder only.
