---
name: setup
description: "Set up Ghosquad: choose team, solo or both, describe the workflow, and choose models for each role. Writes <dir>/.ghosquad/profile.md and models.md. Use for /ghosquad:setup or when no profile is found."
---

# Setup

`<plugin>` is two folders above this skill's base directory. Run helpers with `bash "<plugin>/scripts/gq" <command>`.

## Question rules

- **One number per question.** Write `Question 3 of 12`. Never a range (`2-4`) or a list (`3, 6-7`), also not when one dialog shows several questions.
- Count the questions before you ask the first one (see "Question list"). If a follow-up is needed, give it the next number and raise the total: `Question 6 of 13 (follow-up)`.
- **One topic per question.** Never put several settings behind one "OK?". The summary at the end is the only place that lists many values.
- **Never write "I" or "you" for the agent.** Write "Ghosquad" for the agent and "you" for the developer.
- **Each option says what happens**, in order, in 1–2 short lines: who does what, and when. Not only a label.
- Explain every emoji, status or term inside the question.
- Always mark one option as the default with "(Recommended)".
- Every feature question has a "not used" answer (`none`, `off`, `manual`). Write that answer as a value. Never leave the key out.
- Detect first, then ask for a yes. Run a tool's own command only if `gq detect` lists the tool.
- Never write a personal value into the plugin. Values go only into the user's profile.

## Question list

Make this list first, then count it. Skip a question when the answer is already given in the request or by detection (then only confirm it in the summary).

| # | Topic | When |
|---|---|---|
| 1 | Team, solo or both | always |
| 2 | Which folder is which | always (confirm the guess) |
| 3 | Ticket system, and how Ghosquad reads it | team profile |
| 4 | Ticket statuses in order | team profile, tickets not `none` |
| 5 | Which status starts QA | team profile, tickets not `none` |
| 6 | Status comment on the ticket, and its emoji | team profile, tickets not `none` |
| 7 | Who opens the PR | each profile |
| 8 | Who merges | each profile |
| 9 | When testing happens | each profile |
| 10 | Runtime | always (confirm detection) |
| 11 | Memory and automatic backup | always |
| 12 | Vault | always |
| 13 | Models | always |
| 14 | Summary | always |

With "both", questions 7–9 are asked once per profile. Each gets its own number.

## Questions

**1. Type.** "Is this for team work, solo work, or both?"

**2. Folders.** Run `gq scan "$PWD"` first. If it finds no repos, ask for the folder that holds your code, and scan that. Group by parent folder. Guess: a company host or company email → team; a GitHub remote with a personal email → solo. Show `<folder> → team (12 repos, bitbucket)` and ask "Correct, or type your own folders?"

**3. Tickets.** Options: Jira / Linear / GitHub Issues / none. Then how Ghosquad reads and comments on a ticket: offer the MCP servers or CLIs that this session already has.
Ghosquad never installs or configures ticket, PR or company tools. Each person sets those up. Setup only records the tool that the person already uses.

**4. Ticket statuses.** "List your ticket statuses in order." Example: `Todo > In Progress > Code Review > Ready for QA > In QA > Done`. Store as `ticket_flow`.

**5. QA status.** "Which status means QA can start?" Offer the statuses from question 4. Store as `qa_status`.

**6. Status comment.** Explain: "Ghosquad keeps one 'Agent Status' comment on each ticket that you give it, and updates that comment at each step." Show the emoji table from `<plugin>/templates/profile.team.md` (section `## Ticket status`), with each emoji mapped to a status from question 4. Options: use it / change some / no comment (`status_comment: false`).

**7. PR.** Options:
- "Ghosquad opens the PR (with a CLI or a tool), then sends you the link." → `pr_create: cli`
- "Ghosquad pushes the branch and gives you a link. You open the PR." → `pr_create: link`

**8. Merge.** Options:
- "Only you merge. Ghosquad stops after the PR." → `merge: developer` (default for team)
- "Ghosquad may merge after you say yes." → `merge: ask` (default for solo)

**9. Testing.** Options:
- "Before merge: Ghosquad tests the PR branch with you. Then you merge." → `tester_when: before_merge`
- "After merge: you merge and move the ticket to `<qa_status>`. Then Ghosquad tests with you." → `tester_when: after_merge`
- "No Tester: Ghosquad gives you a short test list." → tester role off

**10. Runtime.** Run `gq detect`. `hc` → herdr, `orca` → orca, none → plain. Ask for a yes.

**11. Memory.** Default `<dir>/.ghosquad/memory`. Then: "Back up Ghosquad sessions automatically?" Default `ghosquad`. Not used: `manual`.

**12. Vault.** "Do you want a copy of memory in a notes vault? Give the vault folder, or press Enter for off."
- If the vault has its own rules file (`CLAUDE.md` or `README.md` at its root), read it. Suggest a folder that fits its rules, for example a calendar or log area. Never suggest a folder that the rules reserve for the person's own notes.
- One vault for several profiles: each profile gets its own subfolder, for example `<vault>/<area>/Ghosquad/<profile name>`.
- After setup, offer to add one line to the vault rules file that says Ghosquad writes to that folder.

**13. Models.**
- Use the agents from `gq detect`. List models with the agent's own command only for detected agents (for example `opencode models`).
- Find the plans and their quota. If you cannot, ask "Which AI plans do you pay for?"
- Offer **A. Recommended**, **B. Cheap** and **C. Manual**. Apply the rules in the Roles table of `<plugin>/templates/schema.md`. Each option shows the full table: role, agent, model.
- Every role except the Leader can be off.

**14. Summary.** Show every value for each profile in one table, including template defaults. Ask "Change anything?"

## Write

1. If a profile folder is inside a git repo (`git -C <dir> rev-parse` succeeds), stop and ask for a folder outside it.
2. For each profile folder:
   - `<dir>/.ghosquad/profile.md` from `<plugin>/templates/profile.<type>.md`, with `schema:` from `gq schema version`. Put the ticket status table in its body, with the user's statuses.
   - `<dir>/.ghosquad/models.md` from `<plugin>/templates/models.md`, then `gq role set <role> on|off <agent> <model>` for each role.
   - Create the vault subfolder if it does not exist (ask first).
   - Run `gq memory-init` in the folder. It creates the memory layout and the `.since` mark, so the backup never summarizes sessions from before setup.
3. Run `gq health` in each folder. Show the result and the next step: "Run `/ghosquad <request>`."

`<dir>/.ghosquad/` is outside every repo. Never write Ghosquad files into a repo.
