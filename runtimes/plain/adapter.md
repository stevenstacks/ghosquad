# Runtime: plain

`<agent>` below is the CLI of the role agent in `models.md`: `gq host cap cli <agent>` (for example `claude-code` → `claude`). Start each child with `GHOSQUAD_HOST=<agent>`, because a child inherits its parent's env.

No extra tool. Builders run as background `claude -p` processes. Only the claude-code agent is supported.

## Capabilities

| cap | value |
|---|---|
| cli | - |
| agents | claude-code |
| wait | poll |
| send | restart |
| worktree | script |
| report | file |
| nested | no |
| pane | no |

## start worker
    bash "<plugin>/runtimes/plain/start.sh" <repo> <branch> claude-code <model> <brief.md>
It prints a run id. The run folder is `$HOME/.ghosquad/runs/<id>/`. The script adds the report path to the brief.
The builder may edit files and run `git add` and `git commit`. To let it run tests, set `GHOSQUAD_EXTRA_TOOLS="Bash(<test command>:*)"` before the start command.

## wait
Check every minute in the background until `$HOME/.ghosquad/runs/<id>/report.md` exists. Stop after 15 minutes and read the log.

## send
Write `<notes.md>`. Start the builder again in the same worktree with the brief plus the notes:
    cat brief.md notes.md > brief2.md
    bash "<plugin>/runtimes/plain/start.sh" <repo> <branch> claude-code <model> brief2.md --reuse

## read
    cat "$HOME/.ghosquad/runs/<id>/log.txt"
