# Ticket: Drop the convention "A self-test decides by what it sees, never by the clock" (proposed drop)

## What to build

The design revision of 2026-12-27 proposes to drop this entry of `docs/CONVENTIONS.md`
([NUC-design-is-revised §7](../../adr/NUC-design-is-revised.md)). The human decides.

Why it prevented nothing since the last revision:

- The entry came with a take-up of the template. The mistake it names is the template's: a case
  timed in seconds broke on a loaded runner in hivevm/nuc#78.
- Since 2026-12-25, Nectar wrote two self-tests, `.github/scripts/test-check-release-workflow.sh`
  and `.github/scripts/test-check-action-refs.sh`. Neither reads the clock, and no review of
  either named one that did.
- None of Nectar's self-tests under `.github/scripts/` reads the clock, nor does
  `crates/cli/tests/scripts.rs`.
- The timed test of Q-4 measures time on purpose. It is no self-test, and
  [OPS-nuc-gates-timed-tests-alone](../../adr/OPS-nuc-gates-timed-tests-alone.md) decides how it
  runs.
- No ADR and no criterion cites the entry.

The design revision of 2026-12-25 dropped the two other entries that came with the same take-ups,
on tables of cases and on how a skill reads a sensor. If the human keeps this one, the ticket
closes with that reason. A later take-up of the template may bring the entry back.

## Acceptance criteria

- [ ] Given the human's decision to drop, when the change lands, then `docs/CONVENTIONS.md` holds
      no entry on the clock in a self-test.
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
