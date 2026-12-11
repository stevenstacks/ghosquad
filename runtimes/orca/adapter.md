# Runtime: orca

`<agent>` below is the CLI of the role agent in `models.md`: `gq host cap cli <agent>` (for example `claude-code` → `claude`). Start each child with `GHOSQUAD_HOST=<agent>`, because a child inherits its parent's env.

Built from the Orca docs. Tested on Windows only.

## start worker
    orca orchestration run-create --objective "<feature>"      # once per feature
    orca orchestration worker-start --spec-file <brief.md> --task-title "<title>" --agent <agent> --model <model> --worktree new-top-level --name <branch> --repo path:<repo>

## wait
    orca orchestration check --wait --timeout-ms 600000

## send
    orca orchestration send --to dispatch:<id> --subject "Fix round <n>" --body-file <notes.md>

## read
    orca orchestration worker-read

## Report
The builder sends its report with:
    orca orchestration send --type worker_done --subject "<title>" --body-file <report.md>

List agents and models with `orca agent installed` and `orca agent models`.
