---
name: role
description: "Show Ghosquad roles and models, turn a role on or off, change its model, or save and switch named model presets. Use for /ghosquad:role, '/ghosquad:role skeptic off', '/ghosquad:role use cc+agy', or 'turn off the skeptic'."
---

# Role

Run helpers with `gq <command>`. If `scripts/gq` exists two folders above this skill's base directory, run that file with `bash`. Otherwise use `gq` from the PATH. `<plugin>` is the output of `gq root`.

- No argument: run `gq role list` and `gq role preset active`. Show the active preset (if any) and a table: role, on/off, agent, model.
- `<role> off`: run `gq role set <role> off`. The Leader cannot be off. Say in one line what changes, for example "The Leader now skips the plan challenge."
- `<role> on`: if the role has no agent or model (`-`), ask for one first (A. Recommended / B. Cheap / C. Manual, with the rule from `<plugin>/templates/schema.md`). Then run `gq role set <role> on <agent> <model>`.
- `<role> model`: offer A / B / C for that role, then `gq role set <role> on <agent> <model>`.
- `preset save <name>`: run `gq role preset save <name>`. Saves the current roles table into `.ghosquad/presets/<name>.md` and marks it active. Names start with a letter or digit and use letters, digits, `+`, `-`, or `_`.
- `use <name>` or `preset use <name>`: run `gq role use <name>`. Loads that preset into `models.md` without touching the Log, then show the updated table.
- `preset list`: run `gq role preset list`. Show all saved presets and which one is active.
- `preset show <name>`: run `gq role preset show <name>`. Show that preset's role table.
- `preset delete <name>`: run `gq role preset delete <name>`. Remove that preset.

The change applies to the profile of the current folder only.
