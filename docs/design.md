# Ghosquad design

## Two parts

1. **Coordination.** A Leader agent does not write code. It splits the work and sends
   it to builders. Related work goes to one builder, so nothing is done twice.
2. **Trust.** Results are verified. Deterministic steps become scripts. Repeated mistakes become
   lint rules or tests. The developer samples results and corrects after the fact.

Ghosquad builds part 1 now. For part 2, the developer tests by hand with the Tester for now. A scripted
verification skill comes when manual testing gets slow or bugs come back.

Ghosquad sends routine tasks and one-shot opinions to cheaper OpenCode models. This is safe
only when the result is checked: by Leader review, by tests, and by the Tester.

## Feature size

The Leader sizes each idea after brainstorming.

| Size | Signs | Flow |
|---|---|---|
| Small | One file or a few lines, clear change | Leader or one builder. No Skeptic. |
| Medium | One PR, a few files, known pattern | Plan, builder(s), review, Tester. No Skeptic. |
| Large | More than one PR, a big code change, or a big new feature | Plan, **Skeptic once**, then as medium. |

## Splitting tasks

- Independent tasks run in parallel worktrees, one PR each.
- Dependent tasks are stacked: task 2 starts from task 1's branch.
- If the plan fixes the contract first (for example a JSON shape), dependent tasks can run in
  parallel.
- Tasks that change the same files are merged into one task or put in order.
- Tiny tasks are merged. One PR for three lines costs more in review than it saves.

## Review before PR

The Leader reviews every builder diff for correctness. If there are problems, the Leader sends notes
back to the same builder. Max 2 fix rounds. After that, the Leader rewrites the brief, moves the
task to a stronger model, or does the change itself.

The Inspector checks design, security and performance in **one combined pass** by default. It
splits into separate passes only when pilot data shows that it helps.

## Model choice

| Job | Default | Why |
|---|---|---|
| Leader | Claude Opus | Best judgment. It filters everything. |
| Skeptic | `opencode-go/kimi-k3.1-pro` or `glm-5.4` | Strong, different vendor, few requests needed |
| Builder, important | Claude Sonnet | High quality, few fix rounds |
| Builder, routine | `opencode-go/deepseek-v4-pro` | Large quota (~1,000 requests / 5 h), long context |
| Scans, summaries | `opencode-go/deepseek-v4.1-flash` | Very large quota |
| Inspector, Tester | Claude Sonnet | Reads screenshots, talks clearly with the developer |

No public benchmark compares these OpenCode models for coding. The Leader logs results per model
(accepted in round 1, needed fixes, rejected) and the defaults change from that data.

## Skeptic review of this design (2026-12-09, kimi-k3.1-pro, 1 request)

The design itself went through the Skeptic. Leader verdicts:

| # | Objection | Verdict |
|---|---|---|
| 1 | No security rules for the path from a request to a launched executable | **Partly accepted.** The Leader sent old facts (GhostPlay no longer has an HTTP server). Kept lesson: each project lists its dangerous areas in `.claude/ghosquad.md`. |
| 2 | Parallel worktrees share ports, data and processes | **Accepted, changed.** Each project says how to run an isolated instance (data dir, single-instance lock). |
| 3 | PRs pass Tester alone but break `main` together | **Accepted, simple form.** After each merge, rebase the other PRs and run a smoke test on `main`. |
| 4 | Design rules have no objective check | **Accepted.** Spacing tokens, a CSS lint, standard components and a fixed screenshot list in each UI brief. |
| 5 | No time or quota budget | **Accepted.** One combined Inspector pass by default. Caps on parallel builders by feature size. |

Lesson for the Leader: check the facts before sending a plan out. Stale memory made part of the
critique miss.

## Not now

- Bots and scheduled automations. Add a weekly scan automation after 2–3 features work. Add a
  bot only when input comes from outside (GitHub issues, phone).
- A scripted verification skill that runs the app and captures evidence.
