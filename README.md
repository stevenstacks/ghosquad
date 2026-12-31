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
/ghosquad hotfix <problem> -> Leader finds the cause -> small fix -> PR -> you merge
```

## Requirements

- One Leader host: **Claude Code**, **OpenCode**, **AGY** (Antigravity CLI) or **OMP** (oh-my-pi).
- **bash**. On Windows, use Git Bash or WSL.
- Optional: **herdr** or **Orca** for worktrees, Builder launch and the message box between agents.
  The plain runtime needs no extra tool.
- Any agent CLI you want to use for a role, with the models you want.

A Leader on Claude Code uses your Claude plan. A Leader on AGY, OpenCode or OMP with a non-Claude
model does not.

## Runtime caps

The `runtime` key in your profile says which tool runs the Builders. Skills do not decide by its
name. They ask what it can do, for example how the Leader waits for a Builder.
`gq runtime` prints the active runtime. `gq runtime cap <cap>` prints one capability.
[docs/design.md](docs/design.md) lists the caps.

## Install

**Claude Code**

```
/plugin marketplace add stevenstacks/ghosquad
/plugin install ghosquad@ghosquad
```

**AGY, OpenCode or OMP**

```
git clone https://github.com/stevenstacks/ghosquad ~/ghosquad
bash ~/ghosquad/scripts/gq install agy           # or: opencode, omp
```

`gq install` links the skills into the host's skill folder, puts a small `gq` helper in
`~/.local/bin`, adds a short marked block to the host's global `AGENTS.md`, and adds a hook shim
or hook plugin. `--no-hooks` skips the hooks. `gq uninstall <host>` removes all of it. Your
profile and memory stay. OMP support is built from the docs and not tested live yet.

Then start your host in a project folder and type `G, setup`. Setup asks a few questions and
writes your profile to `<dir>/.ghosquad/profile.md` and your models to `<dir>/.ghosquad/models.md`.
These files stay outside your repos.

After an update (`/plugin marketplace update`, or `git pull` and `gq install <host>` again),
run `/ghosquad update`. `/ghosquad update check` changes nothing. It only reports.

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

`/ghosquad <name> [args]` works on every host. Claude Code also accepts `/ghosquad:<name>`.

| Command | Use |
|---|---|
| `/ghosquad <request>` | Main way in. The router sends the request to the right skill. |
| `/ghosquad setup` | First setup: team, solo or both; workflow; memory; models. |
| `/ghosquad update [check]` | After an update: fix the setup, ask only new questions. |
| `/ghosquad role [<role> on\|off\|model \| use <preset> \| preset ...]` | Show roles and models. Turn a role on or off. Change a model. Save or switch named model presets. |
| `/ghosquad lead [<KEY> \| idea]` | Ticket mode or brainstorm mode. |
| `/ghosquad hotfix <problem>` | Incident mode. The Leader fixes it alone. |
| `/ghosquad tester <PR>` | Test a PR with you. |
| `/ghosquad inspect <branch>` | Design, security and performance check. |
| `/ghosquad skeptic` | Challenge a plan once. |
| `/ghosquad backup [vault \| reminder-off \| reminder-on]` | Save the session to memory, or sync to the vault. |
| `/ghosquad recall <question>` | Ask the memory. |
| `/ghosquad quota` | Show what is left on each AI plan. |

## Quota

`gq quota` shows the 5-hour and weekly quota left on each plan that your roles or presets use.
`gq quota check <role>` checks the plan of one role. Exit codes: 0 ok, 3 low (under 20%), 4 empty,
5 unknown. It works for Claude Code and AGY. It calls only their own CLI and reads no login token.

Each session start and end adds the numbers to `<dir>/.ghosquad/quota.log`, at most once in 10
minutes. Set `GHOSQUAD_NO_QUOTA_LOG=1` to stop it.

## Memory

Memory is plain markdown. There is no database.

```
<memory>/
  index.md            table of contents, read first
  log/YYYY-MM-DD.md   a few lines per session (with a device name when synced)
  wiki/decisions.md   decision and reason
  wiki/lessons.md     repeated mistakes
  wiki/<topic>.md     facts about one topic, added by the Writer
```

- The Writer summarizes each Ghosquad session in the background when the session ends. It never
  writes secrets or copied code.
- Default scope is `backup: ghosquad`. Other values: `all` and `manual`.
- `/ghosquad backup` saves the current session now.
- `/ghosquad recall <question>` reads the index, then only the files it needs.
- Vault sync is optional and one-way. `/ghosquad backup vault` writes one digest note into your
  vault. After 5 backups without a sync, Ghosquad shows a reminder. Run
  `/ghosquad backup reminder-off` to stop it.

## Memory sync

Memory can follow you across devices through git. It is off by default (`sync: off`).

**Update every device before `sync: git`.** An older plugin version never pushes.

1. Put the memory folder in a git repo with an upstream branch, for example a notes repo.
2. Clone that repo on each device.
3. Set `sync: git` in each profile.
4. Optional: write a short device name into `~/.config/ghosquad/device`. The default is the host name.

- At session start, a background job pulls, writes and pushes. `/ghosquad backup` also pushes.
- Use a notes repo for memory, not a code repo: sync fast-forwards the whole branch.
- Sync git runs no repo hooks and does not sign commits.
- Each device writes its own log: `log/<date>-<device>.md`.
- Ghosquad commits only `index.md`, `log/*.md` and `wiki/*.md`, with a `memory:` subject.
- It does not push when other local commits wait for a push.
- When two devices add lines to one file, Ghosquad keeps both.
- It never stashes or resets your files. A sync problem never blocks the session. A later start shows it once.
- Ghosquad also keeps local state in dot files in the memory folder. Add them to `.gitignore`.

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

Before you merge a big PR, run the mock run: `bash tests/smoke.sh --herdr` from a folder with a Ghosquad
profile. It makes a throwaway repo and spawns each role with the agent and model from your
`models.md`: the Skeptic challenges a tiny plan, a Builder changes and commits a script, the
Inspector reviews the diff, the Tester decides READY TO MERGE or NOT YET, the Writer saves the
run to memory, and a Leader on each host (`--hosts claude-code,opencode`) must recall that memory.
It prints one table and `SMOKE PASS` or `SMOKE FAIL`. With `--herdr` it runs in a herdr terminal named
`ghosquad-smoke` that you can watch, and removes that terminal at the end. The run deletes its temp
repo and keeps no agent sessions.

## Status

v0.3.3. Leader hosts: Claude Code, OpenCode, AGY (Antigravity CLI) and OMP (OMP not tested live yet). Next: child terminals for each role (v0.3c).
