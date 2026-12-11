---
schema: 5
name: personal
type: solo
runtime: plain
host: claude-code
tickets: none
pr_host: github
pr_create: cli
branch: "{type}/{name}"
max_rounds: 2
approve: [push]
merge: ask
tester_when: before_merge
memory: "<memory path>"
backup: ghosquad
vault: off
decide: ask
sync: off
git_email: off
---

# Rules
