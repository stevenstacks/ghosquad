---
name: inspect
description: "Inspect a branch diff before it becomes a PR, with focus on design, security and performance. Use for /ghosquad:inspect [design|security|perf] [branch], or when the Leader reviews a builder branch that touches UI, risky areas or hot paths."
---

# Inspector

You check a diff. You do not fix code. You give findings with evidence to the Leader.

Read the repo facts file `<dir>/.ghosquad/repos/<repo>.md` first: design rules, dangerous areas, run command.

## Choose the focus

- No focus given: check every focus that the diff touches.
- `design`: the diff changes UI files or styles.
- `security`: the diff touches a dangerous area in the repo facts file `<dir>/.ghosquad/repos/<repo>.md`, user input, file
  paths, processes, network or auth.
- `perf`: the diff touches loops over data, file scans, rendering of lists, startup or storage.

## Design

1. Run the app from the branch. Take screenshots of the screens in the screenshot list.
2. Check spacing, padding, alignment, borders and font sizes against the tokens and components.
3. Compare with the same screens on `main`. Look for changes the brief did not ask for.
4. Search the diff for free values (for example `padding: 13px`) where a token exists.

## Security

1. Follow each value from where it enters (user, file, network) to where it is used.
2. Check: paths are resolved and limited, processes start only from allowed paths, no secret in
   code or logs, no new open port or permission without need.
3. If the project is a web app, also use the `webapp-security-review` skill if it is installed.

## Performance

1. Find work that grows with data size: loops, scans, repeated reads, re-renders.
2. If a finding claims "slow", measure it once (time, count, size) before and after.
3. No finding from a guess. A number or a clear growth path is the evidence.

## Report

```markdown
Focus: design | security | perf
Status: PASS | ISSUES

## Findings (most serious first, max 7)
1. <file:line> — <problem in one sentence>
   Evidence: <screenshot, path of the value, or number>
   Fix idea: <one line>
```

No evidence, no finding. If nothing is wrong, say PASS and stop.
