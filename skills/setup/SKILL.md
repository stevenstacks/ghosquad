---
name: setup
description: "Set up Ghosquad in a project repo: read the repo and write .claude/ghosquad.md with the project facts the squad needs. Use for /ghosquad:setup or when .claude/ghosquad.md is missing."
---

# Setup

1. Read the repo, not the developer: README, build files, test config, UI styles, CI.
2. Fill the template in the plugin's `templates/ghosquad.md`. Use only facts you checked.
3. Ask the developer only what the repo cannot show: which areas feel risky, and which model
   to use per tier. Show the options from `orca agent installed` and `orca agent models`.
4. Write `.claude/ghosquad.md` (project facts, in git).
5. Write `.claude/ghosquad.local.md` from `templates/ghosquad.local.md` (models and log, not in git).
6. Add `.claude/ghosquad.local.md` to `.gitignore`. Check with `git check-ignore`.
7. Show a short summary and the open gaps (for example: no tests, no spacing tokens).
