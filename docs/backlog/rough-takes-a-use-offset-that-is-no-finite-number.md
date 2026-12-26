# The rough engine takes a <use> offset that is no finite number

Observed: the rough engine parses the `x` and `y` of a `<use>` with `parse::<f64>`, so `x="inf"`,
`x="nan"` or `x="1e400"` passes as an offset of `inf` or `NaN` into the SVG it writes. Whether that
breaks a renderer downstream was not checked. Found in the review of the change that left out an
image size that is no finite number in the PDF.

Where: the closure `length` in `crates/rough/src/prepare.rs`.
