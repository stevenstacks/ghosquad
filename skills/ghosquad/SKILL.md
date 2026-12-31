---
name: ghosquad
description: "The Ghosquad router. Use for /ghosquad <request>, or when a prompt starts with 'G,' or 'Squad,'. Reads the intent and starts the right Ghosquad skill."
---

# Router

Read the request and invoke one Ghosquad skill. Do not do the work here.

Run helpers with `gq <command>`. If `scripts/gq` exists two folders above this skill's base directory, run that file with `bash`. Otherwise use `gq` from the PATH. `<plugin>` is the output of `gq root`.

1. Run `gq start --once`. Show its output, if any, in one short block. If the output says multiple presets match this host, ask the user which preset to use (and run `gq role use <preset>`) before you continue.
2. If the request starts with a skill name (`setup`, `update`, `role`, `backup`, `recall`, `lead`, `hotfix`, `tester`, `inspect`, `skeptic`), invoke that skill with the rest of the request.
3. If the request is about quota, limits or usage left on a plan, run `gq quota`, show the table, and stop.
4. Else use the table. `gq skill <name>` prints the skill name to invoke on this host (for example `gq skill lead`).

| The request is about | Skill |
|---|---|
| A past session, "what did we…", "did we…" | `recall` |
| A ticket key (like `ABC-123`) | `lead` with the key |
| An idea, a feature, "help me build/brainstorm" | `lead` |
| Something broken now: outage, incident, urgent bug | `hotfix` |
| "back up", "save this session" | `backup` |
| "sync to vault" | `backup` with `vault` |
| Testing a PR | `tester` |
| Turning a role on or off, changing a model, saving or switching model presets | `role` |
| Setup, "update ghosquad", a broken setup | `setup` or `update` |

If the intent is not clear, ask one short question with 2–3 options. Pass the rest of the request as the skill argument.
