# Ticket: Drop the convention "A check's cases are a table" (proposed drop)

## What to build

The design revision of 2026-12-25 proposes to drop this entry of `docs/CONVENTIONS.md`
([NUC-design-is-revised §7](../../adr/NUC-design-is-revised.md)). The human decides.

Why it prevented nothing since the last revision:

- The entry came with the take-ups of the template. It speaks of a check whose messages end in a
  rule key, such as `[docs/adr-index:twice]`, "so that rewording a message breaks no port". That
  port was the template's move of its own checks into `nuc`, which v0.15.0 completed.
- No check of Nectar under `scripts/` or `.github/scripts/` ends a message in a rule key. So the
  entry decides nothing Nectar writes.
- The rule `docs/check-tables` of `nuc.toml` already holds every check that does have a key. A
  convention a check decides is the check, not an entry
  ([NUC-documents-are-fixed §6](../../adr/NUC-documents-are-fixed.md)).
- No ADR and no criterion cites the entry.

If the human keeps the entry, the ticket closes with that reason. A later take-up of the template
may bring the entry back. The draft of a finding about the template under `.scratch/` names that.

## Acceptance criteria

- [ ] Given the human's decision to drop, when the change lands, then `docs/CONVENTIONS.md` holds
      no entry on tables of cases, and the rule `docs/check-tables` stays in `nuc.toml`.
- [ ] Given the human's decision to keep, when the ticket closes, then its deletion names the
      reason.
- [ ] Given the change, when `nuc gate` runs, then it passes.

## Read first

- Touches: `docs/CONVENTIONS.md`
- `nuc explain docs/check-tables`.

## Blocked by

- None (can start immediately)

## Mode

with the human: the human decides each drop
([NUC-design-is-revised §7](../../adr/NUC-design-is-revised.md)).
