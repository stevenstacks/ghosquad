---
name: recall
description: "Answer a question from Ghosquad memory, for example 'what did we do yesterday?' or 'did we deploy X?'. Use for /ghosquad:recall <question>."
---

# Recall

Run helpers with `gq <command>`. If `scripts/gq` exists two folders above this skill's base directory, run that file with `bash`. Otherwise use `gq` from the PATH. `<plugin>` is the output of `gq root`. `<memory>` is `gq memory`.

1. Read `<memory>/index.md` first.
2. Read only the files the question needs. For a date question, read every `log/<date>*.md` file of that day. Each device can have its own file. For "why" questions, read `wiki/decisions.md`.
3. Answer in a few lines. Name the file and date for each fact.
4. If you find no answer, say: "No record. Only Ghosquad sessions are backed up. Run `/ghosquad backup` in that session, or set `backup: all`."

Never read the vault. Memory is the source of truth.
