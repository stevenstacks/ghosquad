# Hosts

A host runs the Leader session. Order matters: `gq host` checks the markers from top to bottom.
A child process inherits its parent's env, so the most specific marker comes first.

| host | marker |
|---|---|
| agy | ANTIGRAVITY_AGENT |
| omp | PI_SESSION_ID |
| opencode | OPENCODE |
| claude-code | CLAUDECODE |
