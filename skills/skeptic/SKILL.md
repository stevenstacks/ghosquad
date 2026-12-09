---
name: skeptic
description: "Send a finished plan once to the Skeptic, a cheaper model that looks for what will fail. Used by the Ghosquad Leader for large features. Use for /ghosquad:skeptic or 'ask the skeptic'."
---

# Skeptic

The Skeptic reads a plan with fresh context and lists what can fail. It is one shot. The Leader
judges the result. The Skeptic never talks to the developer directly.

## Run it

```bash
bash "<plugin>/scripts/skeptic.sh" <plan.md> <out.md> [model]
```

- Default model: `opencode-go/kimi-k3.1-pro`. Second choice: `opencode-go/glm-5.4`.
- The script uses the OpenCode CLI, gives no tools, and archives the session.
- Expect 1–5 minutes and one request.

If OpenCode is missing or fails, run the same prompt (in `scripts/skeptic-prompt.md`) with a
Claude subagent on a model other than yours, and say so.

## Before sending

- The plan has the facts the Skeptic needs: stack, data, dangerous areas.
- Check those facts against the repo. Old facts make the critique miss.
- No secrets, tokens, personal data or personal paths in the plan.

## After

Judge each objection: accept, reject with a reason, or prototype. Then show the developer the
table. See step 3 of the `lead` skill.
