---
name: backup
description: "Save the current session to Ghosquad memory, sync memory to the notes vault, or turn the vault reminder off or on. Use for /ghosquad:backup, /ghosquad:backup vault, /ghosquad:backup reminder-off, /ghosquad:backup reminder-on."
---

# Backup

Run helpers with `gq <command>`. If `scripts/gq` exists two folders above this skill's base directory, run that file with `bash`. Otherwise use `gq` from the PATH. `<plugin>` is the output of `gq root`. `<memory>` is `gq memory`. Run `gq memory-init` first.

Never write secrets, tokens, customer data or copied code into memory or the vault.

## No argument: back up this session

1. Run `gq log-file`. It prints today's log file. Write 5–10 lines for this session into that file under `## HH:MM session`.
2. Move lasting facts: decisions with reasons into `wiki/decisions.md`, repeated mistakes into `wiki/lessons.md`. A topic that shows up 2–3 times gets its own `wiki/<topic>.md`.
3. Update `index.md`: one line per new log day or wiki page.
4. Run `gq backup-counted`.
5. Run `gq mark-done "$(gq session-id)"`. If `gq session-id` prints nothing, skip this step and say so in one line.
6. Run `gq sync`. If `sync` is `off`, it does nothing. If it prints an error, show the line to the developer. Do not run other git commands to repair it unless the developer asks.

## `vault`

1. If the profile `vault` is `off`, say so and stop.
2. Write one digest note in the vault folder, named `YYYY-MM-DD <profile name>.md` (the `name` key), so profiles that share a vault never collide: new decisions, new lessons, and a short summary of the sessions since the last sync (`gq state get last_vault_sync`).
3. Use the vault format from the profile Rules body.
4. Write only inside the vault folder. Never read the vault for recall.
5. Run `gq vault-synced` and `gq state set last_vault_sync <today>`.

## `reminder-off` / `reminder-on`

Run `gq state set reminder off` (or `on`). Say in one line: "Vault reminder is off. `/ghosquad backup vault` still works."
