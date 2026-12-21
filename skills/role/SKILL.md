---
name: role
description: "Show Ghosquad roles and models, turn a role on or off, change its model, or build, save, and switch named model presets. Use for /ghosquad:role, '/ghosquad:role skeptic off', '/ghosquad:role preset new cc+agy', '/ghosquad:role use cc+agy', or 'turn off the skeptic'."
---

# Role

Run helpers with `gq <command>`. If `scripts/gq` exists two folders above this skill's base directory, run that file with `bash`. Otherwise use `gq` from the PATH. `<plugin>` is the output of `gq root`.

- No argument: run `gq role list` and `gq role preset active`. Show the active preset (if any) and a table: role, on/off, agent, model.
- `<role> off`: run `gq role set <role> off`. The Leader cannot be off. Say in one line what changes, for example "The Leader now skips the plan challenge."
- `<role> on`: if the role has no agent or model (`-`), ask for one first (A. Recommended / B. Cheap / C. Manual, with the rule from `<plugin>/templates/schema.md`). Then run `gq role set <role> on <agent> <model>`.
- `<role> model`: offer A / B / C for that role, then `gq role set <role> on <agent> <model>`.
- `preset new [<name>]`: guide the user to build a new preset step by step (see **New preset flow** below).
- `preset save <name>`: run `gq role preset save <name>`. Saves the current roles table into `.ghosquad/presets/<name>.md` and marks it active. Names start with a letter or digit and use letters, digits, `+`, `-`, or `_`.
- `use <name>` or `preset use <name>`: run `gq role use <name>`. Loads that preset into `models.md` without touching the Log, then show the updated table.
- `preset list`: run `gq role preset list`. Show all saved presets and which one is active.
- `preset show <name>`: run `gq role preset show <name>`. Show that preset's role table.
- `preset delete <name>`: run `gq role preset delete <name>`. Remove that preset.

## New preset flow

1. **Protect current setup.** Check `gq role preset active`. If no preset is active, ask if the user wants to save the current `models.md` as a preset first (so it is not lost).
2. **Name and agents.** If `<name>` is missing, ask for a preset name (for example `cc+agy`, `agy-only`, `cheap`). Run `gq detect`. If the choice of agents is not clear from the name, ask which detected agents this preset should use (or avoid).
3. **List models.** Run each chosen agent's model list command (for example `agy models`, `opencode models`). Apply the role rules in `<plugin>/templates/schema.md`.
4. **Propose options.** Print one markdown table: `Role | A. Recommended | B. Cheap`. Each cell is `agent / model`, or `off`. Add one short line under the table for each option: what it costs and what it gives up.
5. **Confirm.** Ask: "Which model set for `<name>`? See the table above." Options: **A. Recommended**, **B. Cheap**, **C. Manual** (type `role: agent / model` lines).
6. **Save and check.** Remember the previous active preset (if any). Run `gq role set <role> on|off [agent model]` for each role, then `gq role preset save <name>`, then `gq health`. Show the result. If a previous preset existed, ask whether to stay on `<name>` now or switch back (`gq role use <prev>`).

The change applies to the profile of the current folder only.
