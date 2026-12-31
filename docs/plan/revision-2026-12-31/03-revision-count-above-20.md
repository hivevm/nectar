# Ticket: The design revision comes due after more than 20 changes (proposed drop)

## What to build

The design revision of 2026-12-31 proposes to give up the project's count of 20 changes on the
`Last design revision` line of `docs/ARCHITECTURE.md`
([NUC-design-is-revised §7](../../adr/NUC-design-is-revised.md)). The number is the project's
to set ([NUC-design-is-revised §4](../../adr/NUC-design-is-revised.md) and
[NUC-template-work-is-paced §4](../../adr/NUC-template-work-is-paced.md)), and it needs no ADR.
The template ships 150. The human decides the number.

Why the count of 20 prevented little since the last revision:

- Revisions ran on 2026-12-25, 2026-12-27 and 2026-12-31, three in six days.
- Of the 24 changes this revision counted, 10 are the work of the last revision's tickets: the 8
  commits of #74 and the 2 of #76, the successor ADR the review of #74 left. Three more are
  take-ups of the template and of nuc (#82, #85), whose causes go to the template.
- This revision files one ticket about the shape and two drops, this one included. The revision
  of 2026-12-27 filed five, which #74 worked.
- A revision is the costliest session of the window: the hand-off of the revision of 2026-12-27
  (#73) carries 583192 + 19807650 cached tokens and two rounds of review, and the work of its
  tickets (#74) 315586 + 14137478 cached and two rounds.
- The *Context* of [NUC-design-is-revised](../../adr/NUC-design-is-revised.md) records the same:
  at 20 changes, each revision read mostly what the last one had filed.

What stays: a spec still closes with a revision of its own
([NUC-design-is-revised §1](../../adr/NUC-design-is-revised.md)), and the human may ask for a
revision at any time.

## Acceptance criteria

- [ ] Given the human's number N, when the change lands, then the `Last design revision` line of
      `docs/ARCHITECTURE.md` reads `due after N changes`, and its date stays as it reads.
- [ ] Given the change, when `nuc sense revision-due` runs, then it reports the count against N.
- [ ] Given the human's decision to keep 20, when the ticket closes, then its deletion names the
      reason.
- [ ] Given the change, when `nuc gate` runs, then it passes.

## Read first

- Touches: `docs/ARCHITECTURE.md`
- [NUC-design-is-revised](../../adr/NUC-design-is-revised.md), clause 4 and *Latitude*

## Blocked by

- None (can start immediately)

## Mode

with the human: the human decides the number and each drop
([NUC-design-is-revised §7](../../adr/NUC-design-is-revised.md)).
