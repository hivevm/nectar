# The website writes a negative image size

Observed: for `{width=-50}`, the HTML writer puts `width:-50;` into the image's style, while the
PDF leaves a negative size out. Browsers ignore a negative width, so the page looks the same, but
the renderers differ. Found in the review of the change that left a negative size out of the PDF.

Where: the image attributes in `crates/html/src/write.rs`.
