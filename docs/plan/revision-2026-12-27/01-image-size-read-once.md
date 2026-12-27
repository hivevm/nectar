# Ticket: An image's width and height are read once, for every output

## What to build

The writer gives an image a width or a height by an attribute, such as `{width=50%}`. Each
renderer reads that text by itself:

- the PDF, in `size`, `is_length` and `image_length` of `crates/pdf/src/typeset.rs`;
- the website, the print view and the EPUB, in three match arms of the image writer in
  `crates/html/src/write.rs`.

Q-2 holds every output to one meaning of the source. The two readings drifted apart, and three
changes since the design revision of 2026-12-25 brought them back one renderer at a time:

- 5ee1030 left a size that is no finite number out of the PDF;
- d5fea6f left a negative size out of the PDF, after the review of 5ee1030 found it;
- 0e5bcd4 left a negative size out of the website, after the review of d5fea6f found it.

The review of 0e5bcd4 found that the website still writes `inf` and `NaN`, which the PDF leaves
out. So the two readings still differ.

After this ticket, one reading decides for every output whether an image's width or height is
kept and in which unit. The core is the place the dialect is read
([ARCH-core-owns-its-ports](../../adr/ARCH-core-owns-its-ports.md)), so the reading may live
there. Each renderer only writes the size in its own syntax. A test gives the same table of
values to every output and asserts that each keeps or leaves out the same ones.

## Acceptance criteria

- [ ] Given an image with one of the values `50`, `50.5`, `0`, `50%`, `30mm`, `10px`, `2em`,
      `-50`, `-50%`, `-5mm`, `inf`, `nan` and `1e400` as its width or height, when the project
      builds to the website, the print view, the EPUB and the PDF, then each output keeps the
      same values and leaves out the same others. Today `50.5`, `10px` and `2em` differ, besides
      `inf` and `nan`.
- [ ] Given a value one output keeps, when the outputs are read, then each gives the same size,
      in pixels, a percentage, or a length.
- [ ] Given the change, when the size is read, then the code that decides whether a value is a
      size stands in one place, and neither renderer parses the number of the attribute itself.
- [ ] Given the existing tests of image sizes in `crates/pdf/src/typeset.rs` and
      `crates/html/tests/build.rs`, when the change lands, then each still passes, or the hand-off
      names why it changed.

## Read first

- Touches: `crates/core/src/model.rs`, `crates/core/src/passes.rs`, `crates/pdf/src/typeset.rs`,
  `crates/html/src/write.rs`, `crates/html/tests/build.rs`
- `docs/SPECIFICATION.md`, Q-2.
- `docs/CONVENTIONS.md`, the entry on a fix that is made in every output.
- The hand-offs of #56, #58 and #62, by `git log --grep='^docs(handoff)' --format=%B`.

## Blocked by

- None (can start immediately)

## Mode

with the human: [DEV-one-agent-human-reviews](../../adr/DEV-one-agent-human-reviews.md) lets no
agent work run unattended.
