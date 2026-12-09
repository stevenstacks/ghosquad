<p align="center"><img src="assets/ghosquad-logo.png" alt="Ghosquad" width="600"></p>

# Ghosquad

Ghost + squad. A small agent team that works behind the screen for a solo developer.

You talk to one agent, the **Leader**. The Leader plans with you, splits the work,
sends tasks to builders, and filters every opinion before it reaches you. You test the result
together with the **Tester** and you merge.

Built for Claude Code + Orca + OpenCode.

## The squad

| Role | Job | Default model | When |
|---|---|---|---|
| Leader | Brainstorm, size the feature, plan, split tasks, review, filter | Claude Opus | Always |
| Skeptic | Challenge the plan once, max 5 objections | OpenCode `kimi-k3.1-pro` | Large features only |
| Builder | Code in its own worktree, run tests, report | Sonnet or OpenCode `deepseek-v4-pro` | One per task |
| Inspector | Check the diff: design, security, performance, in one pass by default | Sonnet | Diff touches risky areas |
| Tester | Test with you, give `READY TO MERGE` or `NOT YET` | Sonnet | Every PR |

Status: v0.1. All five roles and setup exist. Nothing is tested in a real project yet. See [docs/design.md](docs/design.md) for the full design and the reasons.

## Flow

```
You <-> Leader (brainstorm) -> Leader sizes the feature
  -> large? Skeptic, once -> Leader judges -> you decide
  -> tasks -> builders in Orca worktrees
  -> Leader review (max 2 fix rounds) -> PR
  -> Tester + you -> you merge -> Tester smoke test on main
```

## Install

```
/plugin marketplace add <path-to>/ghosquad
/plugin install ghosquad@ghosquad
```

Then, in a project repo, run `/ghosquad:setup`. It writes `.claude/ghosquad.md` with the
project facts. Start work with `/ghosquad:lead`.

## Rules the squad follows

- The plugin holds the way of working. Each project holds its facts in `.claude/ghosquad.md`.
- Every brief is complete. OpenCode builders do not read Claude skills.
- Every finding needs evidence. No evidence, no finding.
- A lesson that repeats goes into a lint rule, a test or a script, not into more text.
- Irreversible actions (merge, force-push, delete data) wait for you.
