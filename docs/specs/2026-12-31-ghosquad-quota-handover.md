# Ghosquad: quota and handover

Status: agreed on 2026-12-31. Phase 1 is built. Phase 2 is not.

## Goal

Work continues when one AI plan reaches its limit.

| Phase | What | State |
|---|---|---|
| 1 | `gq quota` shows what is left on each plan | Specified here |
| 2 | Handover: another plan continues the work | Outlined here. Needs its own spec. |

Phase 1 comes first because phase 2 needs its numbers.

**Handover, not backup.** The normal preset runs until a limit stops it. Then another plan takes
over the task, the branch and the notes. In Ghosquad, "backup" already means saved memory.

## Phase 1: `gq quota`

### Commands

| Command | Result |
|---|---|
| `gq quota` | One table for each plan that `models.md` or a preset uses |
| `gq quota check <role>` | One line for the plan of that role, and an exit code |

```
AGENT        POOL     WINDOW  LEFT  RESETS
claude-code  all      5h      97%   Dec 31, 11:40am (Asia/Jakarta)
claude-code  all      week    80%   Jan 5, 2027, 12am (Asia/Jakarta)
agy          gemini   5h      100%  2026-12-31T05:29:19Z
agy          gemini   week    93%   2027-01-04T06:54:07Z
agy          other    5h      100%  -
agy          other    week    100%  -
```

A **pool** is a group of models that share one limit. One plan can have more than one pool.

| Exit code of `check` | Meaning | Rule |
|---|---|---|
| 0 | ok | Every window has 20% or more left |
| 3 | low | A window has less than 20% left |
| 4 | empty | A window has 0% left |
| 5 | unknown | No reader, or the reader failed |

The lowest window decides. 20% is a first guess. Change it after the trial.

### Readers

Each host can have a `hosts/<host>/usage.sh`. It prints one line for each window, with tabs:
`pool`, `window`, `percent left`, `reset text`. With a model argument, it prints only the pool of that model.

| Host | Source | Checked on 2026-12-31 |
|---|---|---|
| claude-code | `claude -p "/usage"` | Works on 2.1.358. About 1 s, 0 tokens. |
| agy | `agy usage` | Works on 1.6.1. About 3 s. |
| opencode, omp | none | Reports unknown |

Rules for the readers:

- Set `GHOSQUAD_WORKER=1`, so the call does not start Ghosquad hooks.
- Set `MSYS_NO_PATHCONV=1` for claude-code. Without it, Git Bash changes `/usage` to a path. The CLI then sends a normal prompt, which costs tokens.
- For claude-code, use JSON output and accept it only with `"local_command":"usage"`.
- Claude Code reports percent used, and AGY reports percent left. Always print percent left.
- Print the reset text as the CLI gives it. Do not calculate with it.
- Stop after 10 seconds and report unknown.
- Never read, copy or store a login token. Call only the official CLI.

The docs do not describe `claude -p "/usage"`, and its text can change. If a reader cannot parse the text, it reports **unknown**, never ok.

### Trial log

Session start and end add the table and the time to `.ghosquad/quota.log`. This runs in the background, because hooks have a short timeout. It runs at most once in 10 minutes, because some hosts fire the end hook after every turn.

### Not in phase 1

- No automatic model change
- No dashboard, notification or cost estimate
- No Codex reader until there is a Codex host

### Done when

- `gq quota` shows both plans on Windows (Git Bash) and macOS.
- Tests use saved CLI output for: ok, low, empty, changed text, timeout, missing CLI.
- `check` returns the correct code for each case.
- `bash tests/run.sh` and `bash scripts/check-generic.sh` pass.

## Phase 2: handover (outline)

### Two cases

| Case | Who acts |
|---|---|
| A worker's plan is empty (Builder, Skeptic, Inspector, Tester, Writer) | The Leader starts the role again on another plan |
| The Leader's plan is empty | The developer opens another host and types `G, continue` |

The second case is harder. **A Leader at its limit cannot write a handover note.** So the note must exist before the limit.

### Handover note

The Leader updates one file, `.ghosquad/handover/<repo>-<branch>.md`, after each step: plan approved, task started, task done, review done.

It holds: goal, decisions, task list with status, branch and worktree of each task, brief path, open findings, next step.

Git holds the code. The note holds only what git cannot show.

### Flow

1. Before each task, the Leader runs `gq quota check <role>`.
2. If the result is low or empty, the Leader selects a fallback preset with quota left.
3. If a worker stops at a limit, the Leader keeps its worktree and starts a new worker there. The new worker gets the brief, the diff and the open findings.
4. If the Leader stops, the new Leader reads the note, compares it with git, and continues from the next step.

### Fallback presets

Each plan needs a preset that uses only that plan, for example `cc-only` and `agy-only`. The profile gives the order.

Do not count the `other` pool of agy as a fallback. In real use, one simple prompt can empty it.
A pool at 100% can still be too small for a task.

### Problems to solve in the phase 2 spec

1. **Host binding overrides a fallback.** `gq_preset_auto` loads the bound preset at each session start. A handover to `agy-only` would change back to the preset bound to `agy`. A fallback needs a temporary mark that wins until the limit resets.
2. **The Skeptic rule.** It asks for a different model family than the Leader. A plan with one family cannot follow it.
3. **The plain runtime** starts only claude-code Builders, so it cannot hand a Builder to another plan.
4. **Uncommitted work.** Decide if a stopped worker's changes become a WIP commit or stay in the worktree.
5. **Limit detection.** Find what each CLI returns when the limit stops a run.

## Trial

Use phase 1 for two weeks on a real project. Record each limit stop, the time lost, and the unused weekly quota.
Build phase 2 if limit stops interrupt real work. If they do not, stop after phase 1.
