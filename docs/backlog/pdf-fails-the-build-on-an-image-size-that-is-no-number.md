# The PDF fails the build on an image size that is no finite number

Observed: an image with the attribute `{width=inf}`, `{width=nan}` or `{width=1e400}` failed
`nectar build` with `unknown variable: infpt`, an error of the generated Typst source, although the
image itself is good. Found in the review of the change that made unreadable images warnings.

Where: `image_length` in `crates/pdf/src/typeset.rs`, which accepts whatever parses as an `f64`.
