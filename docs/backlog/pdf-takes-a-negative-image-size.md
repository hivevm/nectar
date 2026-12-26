# The PDF takes a negative image size

Observed: `{width=-50}` writes `width: -37.5pt` into the Typst source and `{width=-50%}` writes
`-50%`, while a length with a unit, such as `{width=-5mm}`, is left out. A build with `-50` still
wrote a PDF. Found in the review of the change that left out a size that is no finite number.

Where: `image_length` in `crates/pdf/src/typeset.rs`.
