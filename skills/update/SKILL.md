---
name: update
description: "Fix the Ghosquad setup after a plugin update: show what changed, ask only new or unanswered questions, and move a v0.1 setup. Use for /ghosquad:update, /ghosquad:update check, or when the session-start message says to run it."
---

# Update

Run helpers with `gq <command>`. If `scripts/gq` exists two folders above this skill's base directory, run that file with `bash`. Otherwise use `gq` from the PATH. `<plugin>` is the output of `gq root`.

## `check` mode

Run `gq health --all`. Also run `gq health` in the current folder if it has no profile. Show each line. Change nothing. Stop.

## Full mode

1. Run `gq profiles add` (an error here is fine). Then run `gq health --all`. If the current folder has no profile, also run `gq health`. If there is a v0.1 config, go to step 2. If no profile is listed, run the `setup` skill and stop. If all is `healthy`, say so and stop.
2. **v0.1 setup.** If the health check reports a v0.1 config:
   - Read `.claude/ghosquad.md` and `.claude/ghosquad.local.md`.
   - Ask where the profile folder goes (default: the parent folder of the repo).
   - Run the `setup` steps, but fill answers from the v0.1 files where they exist.
   - Move the repo facts into `<dir>/.ghosquad/repos/<repo>.md`. Move the model log into `models.md`.
   - Show the diff. Delete the old files only after a yes.
3. **Each profile.** Do this step and steps 4 to 7 for each folder with problems. Run the commands with that folder as the current directory. For `profile not found`, tell the developer and ask before you remove the line from `profiles.txt`.
   **What changed.** List each key and role whose `since` (in `<plugin>/templates/schema.md`) is greater than the profile `schema`.
4. **Ask only what is missing.** For each `missing setting`, ask the question from the schema. Offer the `not_used` value when there is one. For each `new role`, run `gq role add-missing`, explain the role in one line, and offer A. Recommended / B. Cheap / C. Manual / D. Off.
5. **Fix with approval.** Create missing folders. Fix invalid values with the user's answer. For `missing setting: host`, offer the value from `gq host` as the recommended answer. For `agent claude is renamed`, run `gq role migrate`.
6. Set `schema:` in the profile to `gq schema version`.
7. **Report.** Run `gq health --all` again. Show what you fixed and what is still open.

Follow the question rules in the `setup` skill.
