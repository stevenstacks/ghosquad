---
name: setup
description: "Set up Ghosquad in a project repo: read the repo and write .claude/ghosquad.md with the project facts the squad needs. Use for /ghosquad:setup or when .claude/ghosquad.md is missing."
---

# Setup

1. Read the repo, not the developer: README, build files, test config, UI styles, CI.
2. Fill the template in the plugin's `templates/ghosquad.md`. Use only facts you checked.
3. Ask the developer only what the repo cannot show, for example which areas feel risky.
4. Write `.claude/ghosquad.md`. Make `.claude/ghosquad-log.md` with the log table header.
5. Show a short summary and the open gaps (for example: no tests, no spacing tokens).
