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

<table>
  <tr>
    <td align="center" width="120"><img src="assets/roles/leader.png" width="96" alt=""><br><b>Leader</b></td>
    <td>Plans with you. Sizes the feature, splits it into tasks, reviews every diff and filters every opinion. The only agent you talk to while planning.<br><sub>Model: strong · When: Always</sub></td>
  </tr>
  <tr>
    <td align="center" width="120"><img src="assets/roles/skeptic.png" width="96" alt=""><br><b>Skeptic</b></td>
    <td>Reads a big plan with fresh eyes and gives max 5 objections, once. May say "no serious objection".<br><sub>Model: strong, from a different model family than the Leader · When: Large features only</sub></td>
  </tr>
  <tr>
    <td align="center" width="120"><img src="assets/roles/builder.png" width="96" alt=""><br><b>Builder</b></td>
    <td>Codes one task in its own worktree, runs the tests and reports what changed and how to test it.<br><sub>Model: standard or light · When: One per task</sub></td>
  </tr>
  <tr>
    <td align="center" width="120"><img src="assets/roles/inspector.png" width="96" alt=""><br><b>Inspector</b></td>
    <td>Checks the diff for design, security and performance. Every finding comes with evidence.<br><sub>Model: standard, can read images · When: Diff touches UI, risky areas or hot paths</sub></td>
  </tr>
  <tr>
    <td align="center" width="120"><img src="assets/roles/tester.png" width="96" alt=""><br><b>Tester</b></td>
    <td>Tests the PR together with you, step by step, and says <code>READY TO MERGE</code> or <code>NOT YET</code>.<br><sub>Model: standard · When: Every PR</sub></td>
  </tr>
</table>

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
