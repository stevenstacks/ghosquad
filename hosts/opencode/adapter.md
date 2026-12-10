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
| skill_dir | ~/.config/opencode/skills |
| rules_file | ~/.config/opencode/AGENTS.md |

## Notes

- Shim: `~/.config/opencode/plugins/ghosquad.js` on `session.created`, `chat.message`, `session.idle`.
- Slash command: `~/.config/opencode/commands/ghosquad.md` gives `/ghosquad`.
- One-shot read-only: `opencode run --agent ghosquad-readonly`. Install writes that agent with edit and shell denied.
- Transcript: `opencode session export <id>` prints JSON.
- OpenCode also reads `~/.claude/skills`. Ghosquad never installs there.
