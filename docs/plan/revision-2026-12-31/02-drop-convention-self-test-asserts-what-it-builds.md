# Ticket: Drop the convention "A self-test asserts what it builds" (proposed drop)

## What to build

The design revision of 2026-12-31 proposes to drop this entry of `docs/CONVENTIONS.md`
([NUC-design-is-revised §7](../../adr/NUC-design-is-revised.md)). The human decides.

Why it prevented nothing since the last revision:

- The entry came with the template's first state (7f74a87, NUC v0.5.0). Its reason is the
  template's: a self-test that read the template's own ADRs, scripts or numbers broke in a derived
  project or after a normalization. Nectar is no template and has no derived project.
- Since template release v0.19.0 the template ships no script and no self-test. Nectar's only
  self-tests are `.github/scripts/test-check-action-refs.sh` and
  `.github/scripts/test-check-release-workflow.sh`. The first writes its fixtures, and the second
  copies the four files its check reads from Nectar's tree. Neither reads an ADR or a number of
  the template.
- Since the design revision of 2026-12-27, one change added cases to a self-test (cf9303e, #80).
  They edit the copied files, as the self-test did before. The review of #80 did not name the
  entry.
- No ADR and no criterion cites the entry.

The design revisions of 2026-12-25 and 2026-12-27 dropped the three other entries that came with
the template's take-ups. If the human keeps this one, the ticket closes with that reason.

## Acceptance criteria

- [ ] Given the human's decision to drop, when the change lands, then `docs/CONVENTIONS.md` holds
      no entry on what a self-test asserts.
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
