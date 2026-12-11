# Runtime: orca

`<agent>` below is the Orca agent id of the role agent in `models.md`: `gq host cap cli <agent>` (for example `claude-code` → `claude`). `orca agent installed --json` lists the ids.
Orca starts each worker with its own env, so `GHOSQUAD_HOST` is not needed.

Add `--json` to each command. Write long text to a file and pass `--spec-file` or `--body-file`.

## Capabilities

| cap | value |
|---|---|
| cli | orca |
| agents | any |
| wait | wake |
| send | message |
| worktree | runtime |
| report | message |
| nested | yes |
| pane | yes |

## start worker
Once per feature. Save `runId`. Orca binds the run to your terminal.
    orca orchestration run-create --objective "<feature>" --json
Make the worktree first. `worker-start` has no branch flag, and its own new worktree starts from the repo base, not your branch.
    orca worktree create --name <name> --branch <branch> --base-branch <base> --parent-worktree current --setup skip --json
Create the task. It joins the bound run. Save `taskId`.
    orca orchestration task-create --spec-file <brief.md> --task-title "<title>" --json
Start the worker in that worktree. Save `dispatchId`.
    orca orchestration worker-start --task <taskId> --worktree name:<name> --agent <agent> --model <model> --json

## wait
End your turn. When a worker reports, asks or stops, Orca wakes you with a line that names a `check` command. Run that command and add `--json`:
    orca orchestration check --run <runId> --terminal <handle> --json
Each message has `type` (`worker_done`, `question`, `escalation`), `body`, and `payload.dispatchId`. Never poll: a plain `check` takes the mail, so Orca has nothing left to wake you with.

## send
    orca orchestration send --to dispatch:<dispatchId> --subject "Fix round <n>" --body-file <notes.md> --json
A finished worker gets the note as a follow-up task with a new `dispatchId`. Save it. Use it for the next `send` and `read`. Then end your turn.

## read
    orca orchestration worker-read --dispatch <dispatchId> --limit 20 --json

## stop
When the work is merged into your branch, release the worker and remove its worktree:
    orca orchestration worker-release --dispatch <dispatchId> --json
    orca worktree rm --worktree name:<name> --delete-branch --force --json

## Report
Orca gives the builder a preamble with its task and dispatch ids. The builder ends with one `worker_done`, with its report as the body:
    orca orchestration send --type worker_done --outcome succeeded --task-id <taskId> --dispatch-id <dispatchId> --subject "<title> done" --body-file <report.md>
Use `--outcome failed` only when the builder could not finish. Failing tests are a result, so the outcome is still `succeeded`.

## Notes
- Turn on Settings → Experimental → Orchestration.
- On Windows, run the commands in Git Bash.
- Tested on Orca 1.4.302, 2026-12-11.
