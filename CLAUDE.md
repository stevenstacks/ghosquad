# Ghosquad repo rules

Ghosquad is a generic plugin. Other people install it.

- Never write a company, team, person, repo, channel or ticket-key name in a shipped file.
- Never write a model name or model ID. The plugin holds selection rules, not names.
- Never write a private tool name or an absolute or personal path.
- Examples use placeholders: `ABC-123`, `repo-a`, `<memory path>`.
- Setup and update ask only generic questions. Values for one machine go into the user's profile.
- Scripts are POSIX bash. No `sed -i`, `stat -f`/`-c`, `date -d`, `jq`, Python or Node.
- Run `bash tests/run.sh` and `bash scripts/check-generic.sh` before every commit.
- Turn on the commit check once per clone: `git config core.hooksPath .githooks`.
- Your personal deny list is `~/.config/ghosquad/denylist.txt`. It is never in git.
- Before you merge a big PR, run `bash tests/smoke.sh --herdr` from a folder with a Ghosquad profile (drop `--herdr` without herdr). It spawns every role with the real models in `models.md` (a few small requests each), then cleans up. The Tester's verdict decides. Merge only on `SMOKE PASS`.
