# Ticket: The PDF shows the number the core gives a footnote

## What to build

The core numbers the footnotes of a document in `number_footnotes` of
`crates/core/src/passes.rs`, and the website, the print view and the EPUB write those numbers.
The PDF writes two kinds of number in `footnote` of `crates/pdf/src/typeset.rs`:

- at the first reference, a `#footnote[…]`, which Typst numbers by its own counter;
- at a later reference, `#super("<n>")`, the core's number.

So the PDF is right only while Typst counts each footnote to the number the core gave it. The
review of #61 found the case where it did not, as a finding that had to be fixed: the core
numbered a footnote referenced from a footnote after every reference in the text, while Typst
counted it at the place it opened. The note in the PDF would have carried another number than the
same note on the website. fab1590 changed the core's order to
Typst's, and the test `footnotes_open_in_the_order_of_their_numbers_as_typst_counts_them` now
holds the two counts in step.

The cause stays: two numberings that only a test keeps in step. A later change of either order
breaks the PDF again. After this ticket, the PDF shows the
core's number at every reference, the first included, so that Typst's counter decides nothing the
reader sees. Where Typst cannot show a given number at a footnote, the session reports that to
the human with the evidence and leaves the code as it is.

## Acceptance criteria

- [ ] Given a document whose footnotes the core numbers 1, 2 and 3, with the second referenced
      from the first, when it builds to the PDF, then the mark at each reference and at each note
      shows the core's number.
- [ ] Given a document model whose footnotes open in another order than their numbers, built by
      the test, when the PDF writer writes it, then each mark shows the core's number, not the
      order in which the footnote opened.
- [ ] Given the existing footnote tests of `crates/pdf/src/typeset.rs` and
      `crates/html/tests/build.rs`, when the change lands, then each still passes, or the hand-off
      names why it changed.

## Read first

- Touches: `crates/pdf/src/typeset.rs`
- `crates/core/src/passes.rs`, `number_footnotes`, which the ticket reads and does not change.
- `docs/SPECIFICATION.md`, Q-2.
- The documentation of Typst's `footnote` and its `numbering`, in the version
  `crates/pdf/Cargo.toml` takes, read from the source and not recalled.
- The hand-off of #61, by `git log --grep='^docs(handoff)' --format=%B`.

## Blocked by

- None (can start immediately)

## Mode

with the human: [DEV-one-agent-human-reviews](../../adr/DEV-one-agent-human-reviews.md) lets no
agent work run unattended.
