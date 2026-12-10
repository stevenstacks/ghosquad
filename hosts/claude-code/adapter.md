# Host: claude-code

Ghosquad installs as a Claude Code plugin. The plugin hooks call `gq start`, `gq trigger` and `gq end`.

## Capabilities

| cap | value |
|---|---|
| cli | claude |
| skill_ref | ghosquad:{name} |
| hooks | native |
| session_id | CLAUDE_CODE_SESSION_ID |
| transcript | yes |
| catch_up | yes |
| model_form | plain |
| skill_dir | - |
| rules_file | - |

## Notes

- Install: `/plugin marketplace add <ghosquad repo>`, then `/plugin install ghosquad`.
- Session files are JSONL in one folder per project, so missed sessions can be caught up.
