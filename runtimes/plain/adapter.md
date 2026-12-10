# Runtime: plain

No extra tool. Builders run as background `claude -p` processes. Only the claude agent is supported.

## start worker
    bash "<plugin>/runtimes/plain/start.sh" <repo> <branch> claude <model> <brief.md>
It prints a run id. The run folder is `$HOME/.ghosquad/runs/<id>/`. Tell the builder in the brief: "Write your report to `$GHOSQUAD_RUN_DIR/report.md`."
The builder may edit files and run `git add` and `git commit`. Add the repo's test command to `--allowedTools` in the brief step if the builder must run tests.

## wait
Check every minute in the background until `$HOME/.ghosquad/runs/<id>/report.md` exists. Stop after 15 minutes and read the log.

## send
Write `<notes.md>`. Start the builder again in the same worktree with the brief plus the notes:
    cat brief.md notes.md > brief2.md
    bash "<plugin>/runtimes/plain/start.sh" <repo> <branch> claude <model> brief2.md --reuse

## read
    cat "$HOME/.ghosquad/runs/<id>/log.txt"
