<p align="center">
  <img src="assets/ghosquad-icon.png" width="160" alt="">
  <br>
  <img src="assets/ghosquad-text.png" width="320" alt="Ghosquad">
</p>

<p align="center">A small agent team that works behind the screen for a solo developer.</p>

Ghosquad (ghost + squad) turns one coding agent into a small team. You talk to one agent, the
**Leader**. The Leader plans with you, splits the work, sends tasks to **Builders**, and filters
every opinion before it reaches you. You test the result together with the **Tester**, and you
merge.

Each role can run on a different model. Use a strong model where judgment matters and a
cheaper one where the work is routine. You choose the models per project.

## The squad

| Role | Job | Model tier | When |
|---|---|---|---|
| **Leader** | Brainstorm, size the feature, plan, split tasks, review, filter | strong | Always |
| **Skeptic** | Challenge the plan once, max 5 objections | strong, from a different model family than the Leader | Large features only |
| **Builder** | Code in its own worktree, run tests, report | standard or light | One per task |
| **Inspector** | Check the diff for design, security and performance, in one pass by default | standard, can read images | Diff touches risky areas |
| **Tester** | Test with you, give `READY TO MERGE` or `NOT YET` | standard | Every PR |

The tiers map to real models in `.claude/ghosquad.local.md` in each project. That file is personal
and stays out of git, because each developer has different model access. See
[docs/design.md](docs/design.md) for how to choose.

## Flow

```
You <-> Leader (brainstorm) -> Leader sizes the feature
  -> large? Skeptic, once -> Leader judges -> you decide
  -> tasks -> Builders in their own worktrees
  -> Leader review + Inspector (max 2 fix rounds) -> PR
  -> Tester + you -> you merge -> Tester smoke test on main
```

## Requirements

- **Claude Code** to run the plugin and its skills.
- **Orca** for worktrees, Builder launch and the message box between agents.
- Any agent CLI that Orca can start (for example Claude Code, OpenCode or Copilot), with the
  models you want to use.

## Install

```
/plugin marketplace add <path-to>/ghosquad
/plugin install ghosquad@ghosquad
```

Then, in a project repo:

1. Run `/ghosquad:setup`. It writes `.claude/ghosquad.md` with the project facts (in git) and
   `.claude/ghosquad.local.md` with your models and log (not in git).
2. Run `/ghosquad:lead` and describe what you want to build.
3. When a PR is ready, run `/ghosquad:tester <PR>`.

## Rules the squad follows

- The plugin holds the way of working. Each project holds its facts in `.claude/ghosquad.md`.
- Every brief is complete. A Builder on another agent CLI does not read these skills.
- Every finding needs evidence. No evidence, no finding.
- A lesson that repeats goes into a lint rule, a test or a script, not into more text.
- Irreversible actions (merge, force-push, delete data) wait for you.

## Status

v0.1. All five roles and the setup skill exist. Not tested in a real project yet.
