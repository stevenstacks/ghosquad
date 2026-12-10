---
name: ghosquad
description: "The Ghosquad router. Use for /ghosquad <request>, or when a prompt starts with 'G,' or 'Squad,'. Reads the intent and starts the right Ghosquad skill."
---

# Router

Read the request and invoke one skill with the Skill tool. Do not do the work here.

| The request is about | Invoke |
|---|---|
| A past session, "what did we…", "did we…" | `ghosquad:recall` |
| A ticket key (like `ABC-123`) | `ghosquad:lead` with the key |
| An idea, a feature, "help me build/brainstorm" | `ghosquad:lead` |
| Something broken now: outage, incident, urgent bug | `ghosquad:hotfix` |
| "back up", "save this session" | `ghosquad:backup` |
| "sync to vault" | `ghosquad:backup` with `vault` |
| Testing a PR | `ghosquad:tester` |
| Turning a role on or off, changing a model | `ghosquad:role` |
| Setup, "update ghosquad", a broken setup | `ghosquad:setup` or `ghosquad:update` |

If the intent is not clear, ask one short question with 2–3 options. Pass the rest of the request as the skill argument.
