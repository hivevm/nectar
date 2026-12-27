# Ticket: Q-2 says what the tests that cite it measure (drafted specification change)

## What to build

Q-2 of `docs/SPECIFICATION.md` reads:

> **Q-2** — Fidelity between outputs: a source means the same thing on the website, in the PDF and
> in the EPUB, so nobody maintains the documentation twice. Measured on the user guide in
> `docs/guide`: every heading, paragraph, table, figure and code block of the website appears in the
> PDF and in the EPUB, or a diagnostic says it does not (G-4).

Five tests cite Q-2. Two build the user guide and decide its measure:
`every_block_of_the_guide_website_is_in_the_pdf_or_reported` and
`every_block_of_the_guide_website_is_in_the_epub_or_reported` in `crates/cli/tests/build.rs`.
Three came since the design revision of 2026-12-25: two with #61, whose review asked for Q-2 in
place of G-4, and one with #62. They build a project in memory, not the guide, and decide that a
footnote's number and an image's size mean the same in each output:

- `the_website_lists_a_footnote_referenced_from_a_footnote` and
  `a_negative_image_size_is_left_out_of_the_website_in_every_unit` in
  `crates/html/tests/build.rs`;
- `footnotes_open_in_the_order_of_their_numbers_as_typst_counts_them` in
  `crates/pdf/src/typeset.rs`.

They serve the first sentence of Q-2, not its measure. The *Enforcement* of
[OPS-nuc-gates-timed-tests-alone](../../adr/OPS-nuc-gates-timed-tests-alone.md) also says that
"the tests that cite Q-2, Q-3 and Q-4 build `docs/guide/`", which these three do not.

Only the human changes the specification
([NUC-documents-are-fixed §2](../../adr/NUC-documents-are-fixed.md)). Two drafts:

- **Draft A: the measure stays, and the markers move.** Q-2 keeps its text. The three tests drop
  their `Verifies: Q-2` marker, or cite a criterion whose text decides what they assert. Accepted
  ADRs it moves: none.
- **Draft B: the measure names both.** Q-2's measure reads:

  > Measured on the user guide in `docs/guide`: every heading, paragraph, table, figure and code
  > block of the website appears in the PDF and in the EPUB, or a diagnostic says it does not
  > (G-4). Measured also on projects the tests build: a footnote has the same number in each
  > output, and an attribute of an image gives the same size in each, or is left out of each.

  Accepted ADRs it moves: OPS-nuc-gates-timed-tests-alone, whose *Enforcement* line on the tests
  of Q-2 then needs a successor. Ticket 03 proposes one successor for this and its own findings.

## Acceptance criteria

- [ ] Given the human's choice of draft A, when the change lands, then no test that builds no
      guide cites Q-2, and `docs/SPECIFICATION.md` is unchanged.
- [ ] Given the human's choice of draft B, when the human lands the change of Q-2, then each test
      that cites Q-2 decides one of its two measures, and ticket 03 carries the successor ADR.
- [ ] Given neither, when the ticket closes, then its deletion names the reason.
- [ ] Given the change, when `nuc gate` runs, then it passes.

## Read first

- Touches: `docs/SPECIFICATION.md` (the human's), `crates/html/tests/build.rs`,
  `crates/pdf/src/typeset.rs`
- `docs/SPECIFICATION.md`, Q-2 and G-4.
- [NUC-decisions-cite-tests §2](../../adr/NUC-decisions-cite-tests.md) and
  [NUC-decisions-cite-tests §5](../../adr/NUC-decisions-cite-tests.md).
- docs/plan/revision-2026-12-27/03-toolchain-adr-successor.md.

## Blocked by

- None (can start immediately)

## Mode

with the human: only the human changes the specification
([NUC-documents-are-fixed §2](../../adr/NUC-documents-are-fixed.md)).
