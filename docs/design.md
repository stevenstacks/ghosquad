# Ghosquad design

## Two parts

1. **Coordination.** A Leader agent does not write code. It splits the work and sends
   it to builders. Related work goes to one builder, so nothing is done twice.
2. **Trust.** Results are verified. Deterministic steps become scripts. Repeated mistakes become
   lint rules or tests. The developer samples results and corrects after the fact.

Ghosquad builds part 1 now. For part 2, the developer tests by hand with the Tester for now. A scripted
verification skill comes when manual testing gets slow or bugs come back.

Ghosquad can send routine tasks and one-shot opinions to cheaper models. This is safe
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

Ghosquad does not name models. It uses three tiers. Setup maps each role to a real model in
`<dir>/.ghosquad/models.md`. The developer sees roles; tiers are only selection rules.

| Tier | Use it for | What matters |
|---|---|---|
| **strong** | Leader, Skeptic, hard Builder tasks | Best judgment and planning |
| **standard** | Important Builder tasks, Inspector, Tester | Good code, few fix rounds, reads screenshots |
| **light** | Routine Builder tasks, scans, summaries | Large quota, long context, low cost |

Rules for the mapping:
- The Skeptic uses a **different model family** than the Leader. A model that shares the
  Leader's training tends to share its blind spots.
- The Inspector needs a model that reads images, for the design check.
- Check quotas, not only quality. A strong model with a small quota is good for the Skeptic
  (one request), but bad for a long Builder task.

The Leader logs results per model (accepted in round 1, needed fixes, rejected). Change the
mapping from that data, not from public benchmarks.

## Profile keys of schema 5

Each key has a "not used" value that keeps the old behavior.

| key | not used | effect |
|---|---|---|
| decide | `ask` | `auto` lets the Leader decide a choice that has a source, can be undone and can be tested. Hard limits are in the `lead` skill. They are prompt rules; a command allowlist is the job of the host. |
| sync | `off` | `git` syncs memory through git and gives each device its own log. |
| git_email | `off` | Health warns when the git email of a repo differs. |

`gq health --all` checks each folder in `~/.config/ghosquad/profiles.txt` (or under `XDG_CONFIG_HOME`).

## Runtime layer

A runtime starts and runs the Builders. `runtimes/list.md` holds each runtime and its CLI.
Each `runtimes/<name>/adapter.md` has a `## Capabilities` table and the actions.

| cap | meaning |
|---|---|
| cli | the CLI that health checks |
| agents | agents it can start (`any` or a list) |
| wait | how the Leader waits: `block`, `wake`, `poll` |
| send | how a note reaches a worker: `message`, `restart` |
| worktree | who makes the worktree: `leader`, `runtime`, `script` |
| report | how the Builder reports: `file`, `message` |
| nested | a worker can start its own workers |
| pane | can split a pane and set its title |

Skills ask for a cap, not a name. `gq runtime` prints the active runtime, and
`gq runtime cap <cap> [runtime]` prints one cap. The runtime comes from the profile.
`gq detect` only suggests a value in setup, so the profile always wins over it.
The env `GHOSQUAD_RUNTIME` is for tests.

## Skeptic review of this design (2026-12-09, 1 request)

The design itself went through the Skeptic. Leader verdicts:

| # | Objection | Verdict |
|---|---|---|
| 1 | No security rules for the path from a request to a launched executable | **Partly accepted.** The Leader sent old facts. Kept lesson: each repo lists its dangerous areas in `<dir>/.ghosquad/repos/<repo>.md`. |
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
