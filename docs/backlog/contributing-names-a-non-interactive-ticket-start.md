# CONTRIBUTING.md describes a non-interactive ticket start the harness ADR does not grant

Observed by the review of the normalization of 2027-01-01 (#92), in which
DEV-one-session-starts-fresh-ones superseded the first form of the harness decision:

- `CONTRIBUTING.md` says a dispatching session claims each ticket in a worktree of its own and
  starts a fresh session there "with the non-interactive command of whichever agent the project's
  harness ADR names".
- DEV-one-session-starts-fresh-ones grants no non-interactive start. The maintainer's session
  starts ticket sessions through the agent's subagent mechanism and waits for their result; a
  session it starts and waits for is attended, and `claude -p` waits for a later ADR.

Where: `CONTRIBUTING.md:191-194`, `docs/adr/DEV-one-session-starts-fresh-ones.md:76-78`. The
paragraph came with the template (v0.7.0) and is not among the base's fixed files.
