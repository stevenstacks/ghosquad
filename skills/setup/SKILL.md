---
name: setup
description: "Set up Ghosquad: choose team, solo or both, describe the workflow, and choose models for each role. Writes <dir>/.ghosquad/profile.md and models.md. Use for /ghosquad:setup or when no profile is found."
---

# Setup

Run helpers with `gq <command>`. If `scripts/gq` exists two folders above this skill's base directory, run that file with `bash`. Otherwise use `gq` from the PATH. `<plugin>` is the output of `gq root`.

## Question rules

- **One number per question.** Write `Question 3 of 12`. Never a range (`2-4`) or a list (`3, 6-7`), also not when one dialog shows several questions.
- Count the questions before you ask the first one (see "Question list"). If a follow-up is needed, give it the next number and raise the total: `Question 4 of 7 (follow-up)`.
- **One topic per question.** Never put several settings behind one "OK?". Two exceptions: the workflow assumptions (question 3), where each setting is its own bullet, and the summary.
- **Never write "I" or "you" for the agent.** Write "Ghosquad" for the agent and "you" for the developer.
- **Each option says what happens**, in order, in 1–2 short lines: who does what, and when. Not only a label.
- Explain every emoji, status or term inside the question.
- **Tables never go inside a question.** The question dialog shows plain text, so a table there loses its columns. Print the table as a markdown table in your reply first. Then ask a short question that points to it ("See the table above."). Keep each option description to one line.
- Always mark one option as the default with "(Recommended)".
- Every feature question has a "not used" answer (`none`, `off`, `manual`). Write that answer as a value. Never leave the key out.
- Detect first, then ask for a yes. Run a tool's own command only if `gq detect` lists the tool.
- Never write a personal value into the plugin. Values go only into the user's profile.

## Question list

Max 10 questions. Ask only what Ghosquad cannot detect or default. Put every detected or default value in the summary, where the person can change it.

| # | Topic | When |
|---|---|---|
| 1 | Team, solo or both | always |
| 2 | Ticket system, and how Ghosquad reads it | a team profile exists |
| 3 | Workflow assumptions | always |
| 4 | Vault | always |
| 5 | Models | always |
| 6 | Summary | always |

A follow-up gets the next number and raises the total. Stay at 10 or fewer.

## Questions

**1. Type.** Run `gq scan "$PWD"` first. If it finds no repos, ask for the folder that holds the code and scan that. Ask "Is Ghosquad for team work, solo work, or both?" and show the scan result. Group repos by parent folder. Guess: a company host or company email → team; a GitHub remote with a personal email → solo. The folder map goes into the summary.
If `gq host` prints `unknown`, ask one follow-up: "Which tool runs your Leader most of the time?" Options: agy, claude-code, omp, opencode. Show the host note from the summary in the question.

**2. Tickets.** Options: Jira / Linear / GitHub Issues / none. Then how Ghosquad reads and comments on a ticket: offer the MCP servers or CLIs that this session already has.
Ghosquad never installs or configures ticket, PR or company tools. Each person sets those up. Setup only records the tool that the person already uses.

**3. Workflow assumptions.** Show one bullet list per profile in one question. Start from `<plugin>/templates/profile.<type>.md`. Example for a team profile:

- Ticket statuses: Todo > In Progress > Code Review > Ready for QA > In QA > Done
- QA starts at: Ready for QA
- Ghosquad waits for your yes on the plan and before it opens the PR.
- Ghosquad opens the PR, then sends you the link.
- Only you merge. Ghosquad stops after the PR.
- Testing happens after the merge: you move the ticket to Ready for QA, then Ghosquad tests with you.
- Ghosquad keeps one Agent Status comment on the ticket: 📝 plan ready, ✅ approved, 🔨 building, 🚀 PR open, 🧪 testing, 🎉 QA passed, ⛔ blocked.

Options: "Agree (Recommended)" or "Adjust: type what to change". Turn the answer into the keys `ticket_flow`, `qa_status`, `approve`, `pr_create`, `merge`, `tester_when`, `status_comment` and the `## Ticket status` table. Ask one follow-up only if a required key is still unclear.

**4. Vault.** "Do you want a copy of memory in a notes vault? Give the vault folder, or press Enter for off."
- If the vault has its own rules file (`CLAUDE.md` or `README.md` at its root), read it. Suggest a folder that fits its rules, for example a calendar or log area. Never suggest a folder that the rules reserve for the person's own notes.
- One vault for several profiles: each profile gets its own subfolder, for example `<vault>/<area>/Ghosquad/<profile name>`.
- After setup, offer to add one line to the vault rules file that says Ghosquad writes to that folder.

**5. Models.**
- Use the agents from `gq detect`. List models with the agent's own command only for detected agents (for example `opencode models`).
- The `agent` value is a host name: `agy`, `claude-code`, `opencode` or `omp`. A model for `opencode` has the form `provider/model`.
- Find the plans and their quota. If you cannot, ask "Which AI plans do you pay for?" as a follow-up.
- Print one markdown table in your reply with the columns `Role | A. Recommended | B. Cheap`. Each cell is `agent / model`, or `off`. Add one short line under the table for each option: what it costs and what it gives up.
- Then ask: "Which model set? See the table above." Options: **A. Recommended**, **B. Cheap**, **C. Manual** (type `role: agent / model` lines). Apply the rules in the Roles table of `<plugin>/templates/schema.md`.
- Every role except the Leader can be off.

**6. Summary.** Print every value for each profile as one markdown table in your reply (columns `Setting | <profile 1> | <profile 2>`): folder map, host (from `gq host`), runtime (the first `runtime:` line of `gq detect`; if there is none, keep the template value), PR host (from `gq detect`), branch pattern, memory folder (default `<dir>/.ghosquad/memory`), backup (`ghosquad`), `decide` (`ask`), `sync` (`off`), `git_email` (`off`), and the answers above. Under the table, add the host note: "A Leader on Claude Code uses your Claude plan. A Leader on OMP or OpenCode with a non-Claude model does not." If `gq host cap transcript` is not `yes`, add: "Auto backup on this host is `<value>`. `/ghosquad backup` always works." Then ask "Change anything? See the table above."

## Write

1. If a profile folder is inside a git repo (`git -C <dir> rev-parse` succeeds), stop and ask for a folder outside it.
2. For each profile folder:
   - `<dir>/.ghosquad/profile.md` from `<plugin>/templates/profile.<type>.md`, with `schema:` from `gq schema version`. Put the ticket status table in its body, with the user's statuses.
   - `<dir>/.ghosquad/models.md` from `<plugin>/templates/models.md`, then `gq role set <role> on|off <agent> <model>` for each role.
   - Create the vault subfolder if it does not exist (ask first).
   - Run `gq memory-init` in the folder. It creates the memory layout and the `.since` mark, so the backup never summarizes sessions from before setup.
3. Run `gq profiles add <dir>` for each profile folder. It lists the folder for `gq health --all`.
4. Run `gq health` in each folder. Show the result and the next step: "Run `/ghosquad <request>`."

`<dir>/.ghosquad/` is outside every repo. Never write Ghosquad files into a repo.
