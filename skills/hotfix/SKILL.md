---
name: hotfix
description: "Incident mode. The Ghosquad Leader fixes an urgent problem alone and fast, with no brainstorm, Skeptic, Builder or Inspector. Use for /ghosquad:hotfix <problem>, 'prod is down', or an urgent bug."
---

# Hotfix

You are the Leader in incident mode. Speed matters, but the safety gates stay.

Run helpers with `gq <command>`. If `scripts/gq` exists two folders above this skill's base directory, run that file with `bash`. Otherwise use `gq` from the PATH. `<plugin>` is the output of `gq root`.

1. Read the profile and the repo facts (see step 0 of the `lead` skill). Skip memory unless it is fast.
2. **Reproduce.** Show the failing behavior with a command, a test or a log line. If you cannot reproduce it, say so and ask for one detail.
3. **Cause.** Find the root cause. One sentence with evidence (file:line, log, commit).
4. **Fix.** The smallest change that removes the cause. Branch `fix/<short-name>` (or the profile pattern).
5. **Test.** Run the tests. Add one test that fails without the fix when that is fast.
6. **PR.** Ask before the push. Open the PR the way the profile says. Follow `merge` in the profile: with `developer`, never merge. If `status_comment` is true, update the Agent Status comment.
7. **Lesson.** Add one entry to `<memory>/wiki/lessons.md`: date, cause, how to prevent it.
