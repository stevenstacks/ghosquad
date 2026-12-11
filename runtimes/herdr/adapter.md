# Runtime: herdr

`<agent>` below is the CLI of the role agent in `models.md`: `gq host cap cli <agent>` (for example `claude-code` → `claude`). Start each child with `GHOSQUAD_HOST=<agent>`, because a child inherits its parent's env.

Worktrees go to `${GHOSQUAD_WORKTREES:-$HOME/.ghosquad/worktrees}/<repo>/<branch>`, outside the repo.
The task id is a terminal address, for example `t7`. Use `--name` for a fixed name.

## Capabilities

| cap | value |
|---|---|
| cli | hc |
| agents | any |
| wait | block |
| send | message |
| worktree | leader |
| report | file |
| nested | yes |
| pane | yes |

## start worker
    git -C <repo> worktree add <worktree> -b <branch>
    hc run --bg --json --name <name> --label herdr.space=<repo> --label herdr.tab=<branch> --cwd <worktree> <agent> <agent args> "<brief text>"
Save the terminal address from the JSON output. `--bg` returns at once. Without `--bg`, `hc run` waits like a shell.
A worker is a child of the terminal that starts it. It ends when the parent ends. Add `--outlive-parent` to keep it.

## wait
    hc wait <task id> --timeout 600
It returns when the worker stops, blocks or fails. It also returns after the timeout, so check the status and wait again.
For many workers: `hc wait --children all`.

## send
`hc send` takes text as an argument. It has no stdin mode.
    hc send <task id> "$(cat <notes.md>)"
For a long file, copy it next to the terminal and send a short line:
    hc put <task id> <notes.md>
    hc send <task id> "Read the file <path printed by hc put> and fix the points."

## read
    hc read <task id> --lines 200

## Report
The builder writes its report to `$HOME/.ghosquad/runs/<repo>-<branch with / as ->/report.md`. Put this absolute path in the brief before `hc run`. Never inside the worktree.
