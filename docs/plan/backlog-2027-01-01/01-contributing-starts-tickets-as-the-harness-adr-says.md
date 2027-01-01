# Ticket: CONTRIBUTING.md starts ticket sessions as the harness ADR says

## What to build

`CONTRIBUTING.md:191-194` came with the template take-up of v0.7.0. It says a dispatching session
claims each ticket in a worktree of its own and starts a fresh session there "with the
non-interactive command of whichever agent the project's harness ADR names".
DEV-one-session-starts-fresh-ones grants no non-interactive start. The maintainer's session may
start a ticket's session through the agent's subagent mechanism; one it starts and waits for is
attended; and `claude -p` waits for a later ADR. Two more clauses of the same sentence conflict
with it: "without any one vendor's mechanism", and "Agents work tickets in parallel", where the ADR
allows one open ticket, and several only when the maintainer instructs it for that dispatch.

After this ticket, the paragraph describes how a ticket session starts under the harness ADR in
force: through the agent's subagent mechanism, from the maintainer's session, in parallel only when
the maintainer instructs it for a dispatch. It names no start, mechanism or parallelism that ADR
does not grant. It cites the ADR rather than restating it, so
the next harness ADR moves it by `nuc remap`.

`CONTRIBUTING.md` is not among the base's fixed files (`docs/adr/NUC.blobs`), so Nectar may change
it; a later template take-up that carries this paragraph merges it by hand.

From the backlog entry `docs/backlog/contributing-names-a-non-interactive-ticket-start.md`, which
the commit that creates this ticket deletes.

## Acceptance criteria

- [ ] Given the paragraph after the change, when it is read against
      DEV-one-session-starts-fresh-ones, then it describes the ticket start the ADR grants (a fresh
      session through the agent's subagent mechanism, started from the maintainer's session in the
      ticket's worktree), it describes no start, mechanism or parallelism the ADR does not grant,
      and it links the ADR instead of repeating the ADR's bullets.
- [ ] Given the change, when `nuc gate` runs, then it passes.

## Read first

- Touches: `CONTRIBUTING.md`
- [DEV-one-session-starts-fresh-ones](../../adr/DEV-one-session-starts-fresh-ones.md), its
  Decision: the maintainer's session, fresh sessions, attended fresh sessions, open agent work,
  non-interactive start
- `.claude/skills/work-tickets/dispatch.md`, for how the dispatch reads "a session the human sits
  in"

## Blocked by

- None (can start immediately)

## Mode

with the human: the paragraph states how agents are started, which the harness ADR decides and
the maintainer reads.
