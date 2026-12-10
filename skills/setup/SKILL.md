---
name: setup
description: "Set up Ghosquad: choose team, solo or both, describe the workflow, and choose models for each role. Writes <dir>/.ghosquad/profile.md and models.md. Use for /ghosquad:setup or when no profile is found."
---

# Setup

`<plugin>` is two folders above this skill's base directory. Run helpers with `bash "<plugin>/scripts/gq" <command>`.

## Question rules

- One short sentence per question. Simple words.
- Always show a default. Enter (an empty answer) accepts it.
- Show progress, for example `(3/7)`.
- Explain any technical term with a short example.
- Every feature question has a "not used" answer (`none`, `off`, `manual`). Write that answer as a value. Never leave the key out.
- Ask nothing that the machine can show. Detect first, then ask for a yes.
- Never write a personal value into the plugin. Values go only into the user's profile.

## Steps

1. **Type (1/7).** "Is this for team work, solo work, or both?"
2. **Folders (only for both).** Run `gq scan <code folders>`. Use common code folders under the home folder, max 3 levels deep. Group by parent folder. Guess: a company host or company email → team; a GitHub remote with a personal email → solo. Show: `<folder> → team (12 repos, bitbucket)`. Ask: "Correct, or type your own folders?" For one type, use the current folder's parent of repos as the default and ask for a yes.
3. **Workflow (2/7), once per profile.** "How do you want to work in <team|solo> projects?" Give 1–2 examples:
   - team: "I start from a Jira ticket. You comment the status on the ticket. QA tests after I move the ticket."
   - solo: "I start from a chat. You open the PR, and I review it."
   Start from `<plugin>/templates/profile.<type>.md`. Turn the answer into keys. Ask a follow-up only when a required key is still empty (see `gq schema keys`; `tickets!=none` keys are required only with tickets).
4. **Runtime (3/7).** Run `gq detect`. `hc` → herdr, `orca` → orca, none → plain. Ask for a yes.
5. **PR host (4/7).** From `gq detect`. Ask for a yes.
6. **Memory (5/7).** Default `<dir>/.ghosquad/memory`. Ask for a yes. Ask "Back up Ghosquad sessions automatically?" Default `ghosquad`. Not used: `manual`.
7. **Vault (6/7).** "Do you also want a copy in a notes vault? Give a path, or press Enter for off."
8. **Models (7/7).**
   - Use the agents from `gq detect`. List models per agent with the agent's own command when one exists (for example `opencode models`, `orca agent models`).
   - Try to find the user's plans from the agents. If you cannot, ask "Which AI plans do you pay for?"
   - Offer: **A. Recommended**, **B. Cheap**, **C. Manual**. Apply the rules in the Roles table of `<plugin>/templates/schema.md`.
   - Show a table: role, on/off, agent, model. Every role except the Leader can be off.
9. **Summary.** Show all values, including template defaults. Ask "Change anything?"
10. **Write.** If `<dir>` is inside a git repo, stop and ask for a folder outside it. For each profile folder:
    - `<dir>/.ghosquad/profile.md` with `schema:` from `gq schema version`.
    - `<dir>/.ghosquad/models.md` from `<plugin>/templates/models.md`, then `gq role set <role> on|off <agent> <model>` for each role.
    - Create the vault folder if it does not exist (ask first). Run `gq memory-init` in each profile folder. It creates the memory layout and the `.since` mark, so the backup never summarizes sessions from before setup.
11. **Check.** Run `gq health` in each folder. Show the result and the next step: "Run `/ghosquad <request>`."

`<dir>/.ghosquad/` is outside every repo. Never write Ghosquad files into a repo.
