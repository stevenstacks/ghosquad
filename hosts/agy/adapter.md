# Host: agy

Antigravity CLI (`agy`). Checked on a live install.

## Capabilities

| cap | value |
|---|---|
| cli | agy |
| skill_ref | ghosquad-{name} |
| hooks | native |
| session_id | ANTIGRAVITY_CONVERSATION_ID |
| transcript | yes |
| catch_up | no |
| model_form | plain |
| skill_dir | ${AGY_CONFIG_DIR:-~/.gemini/config}/skills |
| rules_file | ${AGY_CONFIG_DIR:-~/.gemini/config}/AGENTS.md |

## Notes

- Install: `gq install agy` links skills into `~/.gemini/config/skills/`, adds the rules block to `~/.gemini/config/AGENTS.md`, and writes a hook plugin at `~/.gemini/config/plugins/ghosquad-hooks/`.
- Hooks: `SessionStart`, `PreInvocation` (on `invocationNum == 0`), and `Stop` call `gq start`, `gq trigger`, and `gq end`.
- One-shot read-only: `agy --model <model> --disable-slash-commands --output-format text --sandbox -p <prompt>`. Prompts over 16 KB pass through a temp file with `--add-dir`.
- Transcript: JSONL at `$ANTIGRAVITY_APP_DATA_DIR/brain/<conversationId>/.system_generated/logs/transcript_full.jsonl` (or `transcript.jsonl`).
