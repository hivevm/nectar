# DEV-one-session-starts-fresh-ones: One coding agent works with the maintainer from one session that starts fresh sessions for tickets and reviews; the maintainer reviews every change, nothing runs unattended

- **Status:** 🟢 accepted
- **Date:** 2027-01-01
- **Deciders:** Markus Brigl
- **Applies to:** every change, every agent session and every worktree it starts, the specification, the ADR record, and the release workflows under `.github/workflows/`
- **Role:** harness

## Context

Nectar has one maintainer, who works with one coding agent
([specification](../SPECIFICATION.md#constraints)). The harness ADR answers who decides, which
agents work, how much agent work may be open at once, and which parts are kept with the human
([`AGENTS.md` §4](../../AGENTS.md#4-working-style),
[NUC-large-work-is-planned §10](NUC-large-work-is-planned.md),
[NUC-base-is-fixed §3](NUC-base-is-fixed.md)).

The first form of this decision allowed one session at a time, no parallel sessions and no
worktrees. The work outgrew that wording, not its intent:

- [`AGENTS.md` §4](../../AGENTS.md#4-working-style) and
  [§5](../../AGENTS.md#5-quality-bar--definition-of-done) ask that alignment, implementation and
  review each start in a fresh session, and that the session that wrote a change does not review
  it. The `review`, `design-revision` and `normalize` skills run in such fresh sessions, which the
  maintainer's session starts as subagents.
- The tickets under `docs/plan/` are claimed by their branch and worked in a worktree of their own
  by the `work-tickets` skill. The tickets of 2026-12-31 (#87, #90, #91) were each worked that
  way, in a worktree of their own under `.scratch/worktrees/`, and their reviews ran as fresh
  sessions started by the maintainer's session.
- Each of these sessions is started by the session the maintainer works with, and each ends in a
  hand-off the maintainer reads. None ran unattended.

So the practice kept every guarantee of that first form: one maintainer reads every change, nothing
runs without the human, and the parts kept with the human stay with the human. It broke only the
letter of "one session, no worktrees". This ADR states the harness as it is worked.

The harness stays the catalogue's *One agent, the human reviews every change*, which fits a
one-person project that grows the harness when the work does. It takes *Parallel tickets under a
cap* only attended and per dispatch. The catalogue's *Does not fit* stays avoided: no work runs
unattended, and the implementer never reviews its own change.

## Decision

We will have one coding agent work every change from the maintainer's session, and let that
session start fresh sessions for tickets and reviews.

- **The agent and the maintainer.** The agent is Claude Code with Claude Opus 5.5. The maintainer
  is Markus Brigl.
- **The maintainer's session.** The maintainer works with one session at a time. Only that session
  starts tickets and the sessions that work them.
- **Fresh sessions.** The maintainer's session may start a fresh session of the same agent and
  model, through the agent's own subagent mechanism, for each of these:
  - a review, a design revision, or a leg of a normalization, as its skill says;
  - one ticket, in a git worktree of its own on the ticket's branch, as `work-tickets` says;
  - a search or other independent work whose answer is a conclusion, as
    [`AGENTS.md` §4](../../AGENTS.md#4-working-style) allows.

  A session is continued through the agent's `SendMessage` to it.
- **Attended fresh sessions.** A fresh session that the maintainer's session starts and waits for
  is attended. It counts as a session the human sits in, for the dispatch of `work-tickets`.
- **Sessions of a fresh session.** A fresh session may start fresh review or search sessions for
  its own work. Each of them reports back to the session that started it. A fresh session must
  not start a ticket.
- **Open agent work.** At most one ticket may be open at a time. Several tickets may be open at
  once only when the maintainer instructs it for that dispatch. Their number must not exceed the
  number the maintainer names. A review or a search beside a ticket does not count toward that cap.
- **Reviewer.** The same agent and model reviews, in a fresh session that did not write the
  change. The maintainer must then review every change before it lands.
- **Decisions.** The maintainer decides every ADR and every change to the specification.
- **Kept with the human.** The specification, the ADR record, and the release workflows with their
  checksums must stay with the human. This holds also once the harness grows to unattended tickets.
  The release workflows and their checksums hold the integrity of the released binaries.
- **Unattended work.** No agent work may run unattended. A fresh session reports to the session
  that started it. The maintainer reads its result before anything of it leaves the machine or
  lands.
- **Non-interactive start.** None is granted. A fresh session counts as no such start, since the
  maintainer's session starts it and waits for its result. `claude -p` is the command once a later
  ADR allows unattended work.

**Out of scope:**

- the toolchain the agent works with;
- a smaller model for light reviews or searches, which a later ADR takes up when one is wanted;
- a second maintainer and the Code Owners review, which a superseding ADR takes up when one joins.

## Latitude

None.

## Alternatives considered

- **One session at a time, no parallel sessions, no worktrees** — the first form of this
  decision, accepted on 2026-10-25: one coding agent implements every change in a session with
  the maintainer, with no claim, cap or dispatch machinery. The review skill was a second sensor
  before the maintainer's review, which the maintainer could run without a decision, and parallel
  tickets were refused because the work fitted one session. It did not stand: it left no room for
  the fresh-context review and the per-ticket worktrees that `AGENTS.md` and the skills ask for,
  so the work broke its letter while keeping its intent.
- **Implementer and reviewer apart** — a second agent or model reviewing in a fresh context before
  the maintainer reads the change. Not chosen as a rule: with every change read by the maintainer,
  a different reviewer adds a step without adding a guarantee. The fresh session of the same agent
  already keeps the implementer from reviewing its own change.
- **Parallel tickets under a cap, unattended** — several agents working tickets from `docs/plan/`
  without the human. Not chosen: there is one reviewer to outrun. Parallel tickets stay possible
  on the maintainer's instruction per dispatch, attended.

## Sources / Prior art

- Birgitta Böckeler, *Harness engineering* —
  <https://martinfowler.com/articles/harness-engineering.html>: guides that feed forward and
  sensors that feed back, and committing early to what the sensors can hold.
- Addy Osmani, *Agentic autonomy levels* — <https://addyosmani.com/blog/agentic-autonomy-levels/>:
  how quickly a wrong result is noticed, how cleanly it is undone, what would prove it right.
- The catalogue entry [`harness`](../../.agents/skills/propose-adr/concepts/harness.md): its
  *One agent, the human reviews every change* and *Parallel tickets under a cap*.

## Consequences

- Positive: the record matches the work. Reviews, revisions and tickets run in fresh contexts as
  `AGENTS.md` asks, and every change still passes the one person who decides.
- Negative / trade-offs: throughput stays bounded by the maintainer's reading. A change waits while
  the maintainer is away. Worktrees cost disk and a build cache each. The repository's ruleset
  requires no Code Owners review, which the *Repository settings* of `CONTRIBUTING.md` list, and
  `.github/scripts/sensor-repo-settings.sh` reports the difference as expected.
- Follow-ups: unattended tickets, with a cap and the start command, when the work outgrows attended
  sessions; a second maintainer and the Code Owners review when one joins.

## Enforcement

**Not mechanically decidable:** the tree decides none of these:

- who reviews a change;
- who decides an ADR;
- how many tickets are open;
- that no session runs unattended.

What the harness relies on
mechanically is already checked: the git hooks under `.githooks/`, which hold in every worktree,
and the required checks listed under *Repository settings* in `CONTRIBUTING.md`.
