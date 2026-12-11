---
schema: 5
name: work
type: team
runtime: plain
host: claude-code
tickets: jira
ticket_access: "<how Ghosquad reads and comments on tickets>"
ticket_flow: "Todo > In Progress > Code Review > Ready for QA > In QA > Done"
qa_status: "Ready for QA"
pr_host: bitbucket
pr_create: cli
branch: "{type}/{KEY}"
max_rounds: 3
approve: [plan, pr]
merge: developer
status_comment: true
tester_trigger: status
tester_when: after_merge
memory: "<memory path>"
backup: ghosquad
vault: off
decide: ask
sync: off
git_email: off
---

# Rules
- Read the QA comments first when a ticket goes back from QA to In Progress.

## Ticket status

Ghosquad keeps one "Agent Status" comment on each ticket it works on, and updates it at each step.

| Emoji | Step | Ticket status |
|---|---|---|
| 📝 | Plan ready, waiting for your yes | In Progress |
| ✅ | Plan approved | In Progress |
| 🔨 | Building | In Progress |
| 🚀 | PR open, waiting for your review and merge | Code Review |
| 🧪 | Testing with you | Ready for QA |
| 🎉 | QA passed | In QA → next status |
| ⛔ | Blocked, Ghosquad waits for you | any |
