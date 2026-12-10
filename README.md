<p align="center">
  <img src="assets/ghosquad-icon.png" width="160" alt="">
  <br>
  <img src="assets/ghosquad-text.png" width="320" alt="Ghosquad">
</p>

<p align="center">A small agent team that works behind the screen for a solo developer.</p>

Ghosquad (ghost + squad) turns one coding agent into a small team. You talk to one agent, the
**Leader**. The Leader plans with you, splits the work, sends tasks to **Builders**, and filters
every opinion before it reaches you. You test the result together with the **Tester**, and you
merge. A **Writer** keeps the memory.

Each role can run on a different model. Use a strong model where judgment matters and a
cheaper one where the work is routine. Setup maps each role to a model. You can change it later.

## The squad

<table>
  <tr>
    <td align="center" width="120"><img src="assets/roles/leader.png" width="96" alt=""><br><b>Leader</b></td>
    <td>Plans with you. Sizes the feature, splits it into tasks, reviews every diff and filters every opinion. The only agent you talk to while planning.<br><sub>Model: strong · When: Always</sub></td>
  </tr>
  <tr>
    <td align="center" width="120"><img src="assets/roles/skeptic.png" width="96" alt=""><br><b>Skeptic</b></td>
    <td>Reads a big plan with fresh eyes and gives max 5 objections, once. May say "no serious objection".<br><sub>Model: strong, from a different model family than the Leader · When: Large features only</sub></td>
  </tr>
  <tr>
    <td align="center" width="120"><img src="assets/roles/builder.png" width="96" alt=""><br><b>Builder</b></td>
    <td>Codes one task in its own worktree, runs the tests and reports what changed and how to test it.<br><sub>Model: standard or light · When: One per task</sub></td>
  </tr>
  <tr>
    <td align="center" width="120"><img src="assets/roles/inspector.png" width="96" alt=""><br><b>Inspector</b></td>
    <td>Checks the diff for design, security and performance. Every finding comes with evidence.<br><sub>Model: standard, can read images · When: Diff touches UI, risky areas or hot paths</sub></td>
  </tr>
  <tr>
    <td align="center" width="120"><img src="assets/roles/tester.png" width="96" alt=""><br><b>Tester</b></td>
    <td>Tests the PR together with you, step by step, and says <code>READY TO MERGE</code> or <code>NOT YET</code>.<br><sub>Model: standard · When: Every PR</sub></td>
  </tr>
  <tr>
    <td align="center" width="120"><img src="assets/roles/writer.png" width="96" alt=""><br><b>Writer</b></td>
    <td>Writes the session summary into memory. Later also PR descriptions and ticket comments.<br><sub>Model: mid-level · When: After each Ghosquad session</sub></td>
  </tr>
</table>

You see roles, not tiers. Any role except the Leader can be off. See
[docs/design.md](docs/design.md) for how to choose models.

## Flow

Normal mode:

```
You <-> Leader (brainstorm) -> Leader sizes the feature
  -> large? Skeptic, once -> Leader judges -> you decide
  -> tasks -> Builders in their own worktrees
  -> Leader review + Inspector (max 2 fix rounds) -> PR
  -> Tester + you -> you merge -> Tester smoke test on main
```

Ticket mode. Give the Leader a ticket key. It reads the ticket, plans, builds, opens the PR
and comments on the ticket:

```
/ghosquad ABC-123 -> Leader reads the ticket -> plan -> you approve
  -> Builders -> review -> PR -> status comment -> Tester + you -> merge
```

Hotfix mode. For an incident. The Leader fixes it alone, with no Builders and no Skeptic:

```
/ghosquad:hotfix <problem> -> Leader finds the cause -> small fix -> PR -> you merge
```

## Requirements

- **Claude Code** to run the plugin and its skills.
- **bash**. On Windows, use Git Bash or WSL.
- Optional: **herdr** or **Orca** for worktrees, Builder launch and the message box between agents.
  The plain runtime needs no extra tool.
- Any agent CLI you want to use for a role, with the models you want.

## Install

```
/plugin marketplace add stevenstacks/ghosquad
/plugin install ghosquad@ghosquad
```

Then run `/ghosquad:setup`. It asks a few questions and writes your profile to
`<dir>/.ghosquad/profile.md` and your models to `<dir>/.ghosquad/models.md`. These files stay
outside your repos.

After each plugin update, run `/plugin marketplace update`, then `/ghosquad:update`.
`/ghosquad:update check` changes nothing. It only reports.

## Talk to the squad

Start with `/ghosquad <request>`. The router reads your request and starts the right skill.

```
/ghosquad what did we do yesterday?
/ghosquad I have ticket ABC-123, read it and do it
/ghosquad prod is down, checkout fails
```

Shortcuts: start a prompt with `G,` or `Squad,` and the router takes over.

```
G, what did we do yesterday?
Squad, I have ticket ABC-123
```

A prompt like `Go to the file` does nothing special.

## Commands

| Command | Use |
|---|---|
| `/ghosquad <request>` | Main way in. The router sends the request to the right skill. |
| `/ghosquad:setup` | First setup: team, solo or both; workflow; memory; models. |
| `/ghosquad:update [check]` | After a plugin update: fix the setup, ask only new questions. |
| `/ghosquad:role [<role> on\|off\|model]` | Show roles and models. Turn a role on or off. Change a model. |
| `/ghosquad:lead [<KEY> \| idea]` | Ticket mode or brainstorm mode. |
| `/ghosquad:hotfix <problem>` | Incident mode. The Leader fixes it alone. |
| `/ghosquad:tester <PR>` | Test a PR with you. |
| `/ghosquad:inspect <branch>` | Design, security and performance check. |
| `/ghosquad:skeptic` | Challenge a plan once. |
| `/ghosquad:backup [vault \| reminder-off \| reminder-on]` | Save the session to memory, or sync to the vault. |
| `/ghosquad:recall <question>` | Ask the memory. |

## Memory

Memory is plain markdown. There is no database.

```
<memory>/
  index.md            table of contents, read first
  log/YYYY-MM-DD.md   a few lines per session
  wiki/decisions.md   decision and reason
  wiki/lessons.md     repeated mistakes
```

- The Writer summarizes each Ghosquad session in the background when the session ends. It never
  writes secrets or copied code.
- Default scope is `backup: ghosquad`. Other values: `all` and `manual`.
- `/ghosquad:backup` saves the current session now.
- `/ghosquad:recall <question>` reads the index, then only the files it needs.
- Vault sync is optional and one-way. `/ghosquad:backup vault` writes one digest note into your
  vault. After 5 backups without a sync, Ghosquad shows a reminder. Run
  `/ghosquad:backup reminder-off` to stop it.

## Rules the squad follows

- The plugin holds the way of working. Your profile holds your choices. Repo facts live in
  `<dir>/.ghosquad/repos/<repo>.md`.
- Every brief is complete. A Builder on another agent CLI does not read these skills.
- Every finding needs evidence. No evidence, no finding.
- A lesson that repeats goes into a lint rule, a test or a script, not into more text.
- Irreversible actions (merge, force-push, delete data) wait for you.

## Contributing

Ghosquad is generic. Do not write company, person, model or path names in shipped files.
Turn on the commit check once per clone:

```
git config core.hooksPath .githooks
```

It runs `scripts/check-generic.sh`. You can keep a personal deny list at
`~/.config/ghosquad/denylist.txt`. It is never in git. Run `bash tests/run.sh` before each commit.

## Status

v0.2. Profiles, roles by model, runtime adapters, memory with backup, and the router.
