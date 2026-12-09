---
name: builder-brief
description: "Write a complete brief for a Ghosquad builder, and define the report the builder sends back. Used by the Leader before worker-start."
---

# Builder brief

A Builder on another agent CLI does not read these skills. The brief is all they know. Write it
so a new developer could do the task from the brief alone.

## Brief template

```markdown
# Task: <title>

## Goal
<what the user can do after this change, 1–3 sentences>

## Context
- Repo: <name>. Stack: <from .claude/ghosquad.md>.
- Read first: <files>
- Do not touch: <files or areas>

## Done when
- <observable result 1>
- <observable result 2>
- Tests pass: `<test command>`

## Rules
- Branch: `<feat|fix|chore>/<name>` (release branches are `release/vX.Y.Z`). Small commits with clear messages.
- Comments: max 2 short sentences, say why, not what.
- UI: use only the spacing tokens and components in <design file>. No free padding values.
- Do not push. Do not merge. Do not change other branches.
- If the brief is wrong or unclear, stop and report BLOCKED with the question.

## Report
When done, send the report below with:
`orca orchestration send --type worker_done --subject "<title>" --body-file <report.md>`
```

## Report format (builder fills it)

```markdown
Status: PASS | ISSUES | BLOCKED

## Changed
- <file>: <what and why, one line>

## Tests
- Command: `<command>`  Result: <pass/fail, counts>

## Manual test steps (max 5)
1. <step the developer can do in the app>

## Open points
- <anything not done or unsure>
```

## Check before sending

- Done conditions are observable, not "code compiles".
- Dangerous areas from `.claude/ghosquad.md` that this task touches are named in Context.
- No secrets or personal paths in the brief.
