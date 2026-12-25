# Ticket: Drop the convention "A skill points at the gate's sensor line" (proposed drop)

## What to build

The design revision of 2026-12-25 proposes to drop this entry of `docs/CONVENTIONS.md`
([NUC-design-is-revised §7](../../adr/NUC-design-is-revised.md)). The human decides.

Why it prevented nothing since the last revision:

- The entry says how a skill reads a sensor. Every skill under `.agents/skills/` is the
  template's. No commit since 2026-11-07 changed a skill but a take-up of the template. So the
  entry decides nothing Nectar writes.
- Its example, issue hivevm/nuc#104, and the dispatcher it names are the template's.
- No ADR and no criterion cites the entry.

If the human keeps the entry, or Nectar is to write skills of its own, the ticket closes with that
reason. A later take-up of the template may bring the entry back. The draft of a finding about the
template under `.scratch/` names that.

## Acceptance criteria

- [ ] Given the human's decision to drop, when the change lands, then `docs/CONVENTIONS.md` holds
      no entry on how a skill reads a sensor.
- [ ] Given the human's decision to keep, when the ticket closes, then its deletion names the
      reason.
- [ ] Given the change, when `nuc gate` runs, then it passes.

## Read first

- Touches: `docs/CONVENTIONS.md`

## Blocked by

- None (can start immediately)

## Mode

with the human: the human decides each drop
([NUC-design-is-revised §7](../../adr/NUC-design-is-revised.md)).
