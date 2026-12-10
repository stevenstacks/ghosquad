---
schema: 2
name: work
type: team
runtime: plain
tickets: jira
ticket_access: "<how the Leader reads and comments on tickets>"
pr_host: bitbucket
pr_create: link
branch: "{type}/{KEY}"
max_rounds: 3
approve: [plan, pr, merge]
status_comment: true
tester_trigger: status
memory: "<memory path>"
backup: ghosquad
vault: off
---

# Rules
- Read the QA comments first when a ticket goes back from QA to In Progress.
