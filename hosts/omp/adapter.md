# Host: omp

OMP (oh-my-pi). Built from the docs at omp.sh. Not tested live yet: an OMP user must check the shim and the transcript reader.

## Capabilities

| cap | value |
|---|---|
| cli | omp |
| skill_ref | ghosquad-{name} |
| hooks | shim |
| session_id | PI_SESSION_ID |
| transcript | experimental |
| catch_up | no |
| model_form | any |
| skill_dir | ${PI_CODING_AGENT_DIR:-~/.omp/agent}/skills |
| rules_file | ${PI_CODING_AGENT_DIR:-~/.omp/agent}/AGENTS.md |

## Notes

- Shim: `~/.omp/agent/extensions/ghosquad.ts` on `session_start`, `input`, `session_shutdown`.
- Slash command: `~/.omp/agent/prompts/ghosquad.md` gives `/ghosquad`. Skills also run as `/skill:ghosquad-<name>`.
- One-shot read-only: `omp -p --no-session --mode text --tools read,grep,glob,find`.
- Transcript: the JSONL file in `PI_SESSION_FILE`. The line format is a guess.
