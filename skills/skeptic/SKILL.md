---
name: skeptic
description: "Send a finished plan once to the Skeptic, a cheaper model that looks for what will fail. Used by the Ghosquad Leader for large features. Use for /ghosquad:skeptic or 'ask the skeptic'."
---

# Skeptic

The Skeptic reads a plan with fresh context and lists what can fail. It is one shot. The Leader
judges the result. The Skeptic never talks to the developer directly.

## Run it

Use the Skeptic model and agent from `.claude/ghosquad.local.md`. It must be a different model family
than yours. The prompt is in `scripts/skeptic-prompt.md`.

1. If the agent is OpenCode, run the helper. It gives no tools and archives the session:
   `bash "<plugin>/scripts/runners/opencode.sh" <plan.md> <out.md> <model>`
2. Else, start it as a one-shot Orca worker with the prompt and the plan in one spec file:
   `orca orchestration worker-start --spec-file <spec.md> --agent <agent> --model <model> --task-title "Skeptic"`
   Then read the answer with `orca orchestration worker-read`.
3. If no other model family is available, use a subagent on another model of your own family,
   and say that the Skeptic is weaker this time.

Expect 1–5 minutes and one request.

## Before sending

- The plan has the facts the Skeptic needs: stack, data, dangerous areas.
- Check those facts against the repo. Old facts make the critique miss.
- No secrets, tokens, personal data or personal paths in the plan.

## After

Judge each objection: accept, reject with a reason, or prototype. Then show the developer the
table. See step 3 of the `lead` skill.
