---
name: backup
description: "Save the current session to Ghosquad memory, sync memory to the notes vault, or turn the vault reminder off or on. Use for /ghosquad:backup, /ghosquad:backup vault, /ghosquad:backup reminder-off, /ghosquad:backup reminder-on."
---

# Backup

`<plugin>` is two folders above this skill's base directory. Run helpers with `bash "<plugin>/scripts/gq" <command>`. `<memory>` is `gq memory`. Run `gq memory-init` first.

Never write secrets, tokens, customer data or copied code into memory or the vault.

## No argument: back up this session

1. Write 5–10 lines for this session into `<memory>/log/YYYY-MM-DD.md` under `## HH:MM session`.
2. Move lasting facts: decisions with reasons into `wiki/decisions.md`, repeated mistakes into `wiki/lessons.md`. A topic that shows up 2–3 times gets its own `wiki/<topic>.md`.
3. Update `index.md`: one line per new log day or wiki page.
4. Run `gq backup-counted`.
5. Run `gq mark-done ${CLAUDE_SESSION_ID}`.

## `vault`

1. If the profile `vault` is `off`, say so and stop.
2. Write one digest note in the vault folder, named `YYYY-MM-DD <profile name>.md` (the `name` key), so profiles that share a vault never collide: new decisions, new lessons, and a short summary of the sessions since the last sync (`gq state get last_vault_sync`).
3. Use the vault format from the profile Rules body.
4. Write only inside the vault folder. Never read the vault for recall.
5. Run `gq vault-synced` and `gq state set last_vault_sync <today>`.

## `reminder-off` / `reminder-on`

Run `gq state set reminder off` (or `on`). Say in one line: "Vault reminder is off. `/ghosquad:backup vault` still works."
