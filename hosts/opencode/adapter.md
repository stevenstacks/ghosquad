# Host: opencode

OpenCode. Checked on a live install.

## Capabilities

| cap | value |
|---|---|
| cli | opencode |
| skill_ref | ghosquad-{name} |
| hooks | shim |
| session_id | OPENCODE_SESSION_ID |
| transcript | yes |
| catch_up | no |
| model_form | provider |
| skill_dir | ${XDG_CONFIG_HOME:-~/.config}/opencode/skills |
| rules_file | ${XDG_CONFIG_HOME:-~/.config}/opencode/AGENTS.md |

## Notes

- Shim: `plugins/ghosquad.js`, OpenCode 2.x API: `setup(api)` with the `context` session hook (start and trigger) and the `session.execution.succeeded` event (end). Checked live.
- Slash command: `~/.config/opencode/commands/ghosquad.md` gives `/ghosquad`.
- One-shot read-only: `opencode run --agent ghosquad-readonly`. Install writes that agent with edit and shell denied. A running background service may not know the new agent yet; then the runner uses `plan`.
- Transcript: `opencode session export <id>` prints JSON.
- OpenCode also reads `~/.claude/skills`. Ghosquad never installs there.
