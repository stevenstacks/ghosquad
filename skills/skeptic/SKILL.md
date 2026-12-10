---
name: skeptic
description: "Send a finished plan once to the Skeptic, a cheaper model that looks for what will fail. Used by the Ghosquad Leader for large features. Use for /ghosquad:skeptic or 'ask the skeptic'."
---

# Skeptic

The Skeptic reads a plan with fresh context and lists what can fail. It is one shot. The Leader
judges the result. The Skeptic never talks to the developer directly.

## Run it

`<plugin>` is two folders above this skill's base directory.
1. `bash "<plugin>/scripts/gq" role get skeptic` gives `state agent model`. If the state is off, stop and tell the Leader.
2. If `<plugin>/scripts/agents/<agent>.sh` exists:
   `cat "<plugin>/scripts/prompts/skeptic.md" <plan.md> | bash "<plugin>/scripts/agents/<agent>.sh" <model> > <out.md>`
3. Else start a one-shot worker with the runtime adapter, with the prompt and the plan in one brief.
4. If no other model family is available, use a subagent on another model of your own family, and say that the Skeptic is weaker this time.

Expect 1–5 minutes and one request.

## Before sending

- The plan has the facts the Skeptic needs: stack, data, dangerous areas.
- Check those facts against the repo. Old facts make the critique miss.
- No secrets, tokens, personal data or personal paths in the plan.

## After

Judge each objection: accept, reject with a reason, or prototype. Then show the developer the
table. See step 3 of the `lead` skill.
