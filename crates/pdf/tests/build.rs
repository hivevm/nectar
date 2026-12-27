//! Typesets small projects into PDF through the core and the PDF renderer.

use std::path::Path;

use nectar_core::model::{Graphic, HighlightedCode, Token, TokenStyle};
use nectar_core::{CodeEngine, EngineError, EngineOutput, MemoryFiles, Project, Severity};
use nectar_pdf::PdfRenderer;

fn write(root: &MemoryFiles, file: &str, bytes: &[u8]) {
    root.insert(file, bytes);
}

const PNG: &[u8] = include_bytes!("../images/draft.png");

#[test]
fn typesets_every_kind_of_block() {
    let root = &MemoryFiles::new();
    write(
        root,
        "nectar.toml",
        b"title = \"Site\"\n[[document]]\nsource = \"main.md\"\n[document.print]\nsubtitle = \"Version 1\"\nwatermark = \"confidential\"\nchapter_pages = true\nsize = \"A5 landscape\"\nmargin = \"15mm\"\n",
    );
    write(
        root,
        "main.md",
        "# Manual \"quoted\" #not-code [x]\n\nIntro with *em*, **strong**, //mark//, ____under____, ~~strike~~, `code`, @web@ and a note[^n].\n\n\
         [^n]: The *note*.\n\n[Part](part.md)\n"
            .as_bytes(),
    );
    write(
        root,
        "part.md",
        "# Part\n\n## Details {#details}\n\nSee [details](#details), [the web](https://example.org) and [ref][r].\n\n\
         [r]: https://ref.org \"Ref\"\n\n!w Careful.\n\n> Quoted.\n\n1. one\n2. two\n\n- [x] done\n\n\
         | a | b |\n| -- | ---- |\n| 1 | 2 |\n\n```\nplain $code\n```\n\n---\n\n![logo](img/logo.png){width=60 align=center}\n"
            .as_bytes(),
    );
    write(root, "img/logo.png", PNG);

    let build = Project::load(Box::new(root.clone()))
        .unwrap()
        .build(&[&PdfRenderer]);
    assert!(build.diagnostics.is_empty(), "{:?}", build.diagnostics);
    let pdf = &build.files[Path::new("print/main.pdf")];
    assert!(pdf.starts_with(b"%PDF-"), "not a PDF");
    assert!(pdf.len() > 10_000, "fonts are embedded");
}

#[test]
fn pdf_can_be_turned_off_and_reports_bad_settings() {
    let root = &MemoryFiles::new();
    write(root, "main.md", b"# Manual\n");

    write(
        root,
        "nectar.toml",
        b"[[document]]\nsource = \"main.md\"\n[document.print]\npdf = false\n",
    );
    let build = Project::load(Box::new(root.clone()))
        .unwrap()
        .build(&[&PdfRenderer]);
    assert!(build.files.is_empty());

    write(
        root,
        "nectar.toml",
        b"[[document]]\nsource = \"main.md\"\n[document.print]\nsize = \"huge\"\n",
    );
    let build = Project::load(Box::new(root.clone()))
        .unwrap()
        .build(&[&PdfRenderer]);
    assert!(build.has_errors());
    assert!(
        build.diagnostics[0].message.contains("page size"),
        "{:?}",
        build.diagnostics
    );
}

// Verifies: G-4
#[test]
fn embeds_data_uri_images_and_reports_what_is_left_out() {
    let root = &MemoryFiles::new();
    // With html = true raw HTML reaches the renderers, and the PDF reports it (G-4).
    write(
        root,
        "nectar.toml",
        b"html = true\n[[document]]\nsource = \"main.md\"\n",
    );
    let encoded = base64(PNG);
    write(
        root,
        "main.md",
        format!(
            "# Manual\n\n![logo](data:image/png;base64,{encoded})\n\n<div>raw</div>\n\n![web](https://example.org/a.png)\n\nGet [the file](files/data.zip).\n"
        )
        .as_bytes(),
    );
    write(root, "files/data.zip", b"zip");

    let mut project = Project::load(Box::new(root.clone())).unwrap();
    project.set_offline(true);
    let build = project.build(&[&PdfRenderer]);
    let messages: Vec<&str> = build
        .diagnostics
        .iter()
        .map(|d| d.message.as_str())
        .collect();
    assert_eq!(messages.len(), 2, "{messages:?}");
    assert!(
        messages.iter().any(|m| m.contains("raw HTML is left out")),
        "{messages:?}"
    );
    assert!(
        messages
            .iter()
            .any(|m| m.contains("https://example.org/a.png")),
        "{messages:?}"
    );
    assert!(build.diagnostics.iter().all(|d| {
        d.severity == Severity::Warning
            && d.origin
                .as_ref()
                .is_some_and(|o| o.file == Path::new("main.md") && o.line > 0)
    }));
    assert!(build.files[Path::new("print/main.pdf")].starts_with(b"%PDF-"));
}

/// A diagnostic: severity, file, line and message.
type Report = (Severity, String, usize, String);

/// Builds `main.md` and returns its PDF and its diagnostics.
fn pdf_of(root: &MemoryFiles, source: &str) -> (Option<Vec<u8>>, Vec<Report>) {
    write(root, "main.md", source.as_bytes());
    let mut build = Project::load(Box::new(root.clone()))
        .unwrap()
        .build(&[&PdfRenderer]);
    let diagnostics = build
        .diagnostics
        .into_iter()
        .map(|d| {
            let origin = d.origin.expect("an origin");
            let file = origin.file.to_string_lossy().into_owned();
            (d.severity, file, origin.line, d.message)
        })
        .collect();
    (build.files.remove(Path::new("print/main.pdf")), diagnostics)
}

// Verifies: G-4
#[test]
fn an_image_the_pdf_cannot_embed_is_a_warning_and_shows_its_text() {
    let root = &MemoryFiles::new();
    write(root, "nectar.toml", b"[[document]]\nsource = \"main.md\"\n");
    write(root, "good.png", PNG);
    write(root, "old.bmp", b"BM");
    write(root, "broken.png", b"\x89PNG\r\n\x1a\n");
    write(root, "broken.svg", b"<svg");
    write(
        root,
        "linking.svg",
        b"<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"9\" height=\"9\"><image href=\"missing.png\" width=\"9\" height=\"9\"/></svg>",
    );

    let (pdf, diagnostics) = pdf_of(
        root,
        "# Manual\n\n![good](good.png)\n\n![one](old.bmp)\n\nA ![two](broken.png) b.\n\n![three](broken.svg)\n\n![four](linking.svg)\n\n![five](old.bmp)\n",
    );
    let expected = [
        (5, "old.bmp"),
        (7, "broken.png"),
        (9, "broken.svg"),
        (11, "linking.svg"),
        (13, "old.bmp"),
    ];
    assert_eq!(diagnostics.len(), expected.len(), "{diagnostics:?}");
    for ((severity, file, line, message), (at, image)) in diagnostics.iter().zip(expected) {
        assert_eq!(
            (*severity, file.as_str(), *line),
            (Severity::Warning, "main.md", at),
            "{message}"
        );
        assert!(message.contains(image), "{message}");
    }

    let (text_only, none) = pdf_of(
        root,
        "# Manual\n\n![good](good.png)\n\none\n\nA two b.\n\nthree\n\nfour\n\nfive\n",
    );
    assert!(none.is_empty(), "{none:?}");
    assert!(
        pdf.expect("a PDF") == text_only.expect("a PDF"),
        "each image gives way to its text, and the good one stays"
    );
}

// Verifies: G-4
#[test]
fn a_warning_names_its_own_line_in_and_after_a_footnote() {
    let root = &MemoryFiles::new();
    write(root, "nectar.toml", b"[[document]]\nsource = \"main.md\"\n");
    write(root, "old.bmp", b"BM");
    let (_, diagnostics) = pdf_of(
        root,
        "# Manual\n\nText[^n] then ![after](old.bmp) and [a [ref]][r].\n\n[r]: <>\n\n[^n]: Note ![in](old.bmp) and [e]().\n\n    - item ![li](old.bmp)\n",
    );
    let mut lines: Vec<usize> = diagnostics.iter().map(|d| d.2).collect();
    lines.sort_unstable();
    lines.dedup();
    assert_eq!(lines, [3, 7, 9], "{diagnostics:?}");
    let after = diagnostics
        .iter()
        .filter(|d| d.2 == 3 && d.3.contains("old.bmp"));
    assert_eq!(after.count(), 1, "{diagnostics:?}");
}

/// Draws every `linked` block as an SVG that links an image, as Graphviz does.
struct Linked;

impl CodeEngine for Linked {
    fn name(&self) -> &str {
        "linked"
    }

    fn supports(&self, language: &str) -> bool {
        language == "linked"
    }

    fn render(&self, language: &str, code: &str) -> Result<EngineOutput, EngineError> {
        Ok(EngineOutput::Graphic(Graphic {
            language: language.to_string(),
            svg: r#"<svg xmlns="http://www.w3.org/2000/svg" width="9" height="9"><image href="good.png" width="9" height="9"/></svg>"#.to_string(),
            alt: String::new(),
            code: code.to_string(),
        }))
    }
}

// Verifies: G-4
#[test]
fn a_diagram_the_pdf_cannot_embed_is_a_warning_and_stays_code() {
    let root = &MemoryFiles::new();
    write(root, "nectar.toml", b"[[document]]\nsource = \"main.md\"\n");
    write(root, "main.md", b"# Manual\n\n```linked\na -> b\n```\n");
    let build = |engine: Option<Linked>| {
        let mut project = Project::load(Box::new(root.clone())).unwrap();
        if let Some(engine) = engine {
            project.add_engine(Box::new(engine));
        }
        project.build(&[&PdfRenderer])
    };
    let drawn = build(Some(Linked));
    let [warning] = drawn.diagnostics.as_slice() else {
        panic!("{:?}", drawn.diagnostics);
    };
    assert_eq!(warning.severity, Severity::Warning);
    assert_eq!(
        warning.origin.as_ref().map(|o| o.line),
        Some(3),
        "{warning:?}"
    );
    assert!(warning.message.contains("linked"), "{warning:?}");

    let pdf = Path::new("print/main.pdf");
    assert!(
        drawn.files[pdf] == build(None).files[pdf],
        "the block is shown as plain code"
    );
}

// Verifies: G-4
#[test]
fn a_cover_image_or_watermark_the_pdf_cannot_embed_is_a_warning() {
    let root = &MemoryFiles::new();
    write(root, "old.bmp", b"BM");
    for setting in ["cover_image", "watermark"] {
        write(
            root,
            "nectar.toml",
            format!(
                "[[document]]\nsource = \"main.md\"\n[document.print]\n{setting} = \"old.bmp\"\n"
            )
            .as_bytes(),
        );
        let (pdf, diagnostics) = pdf_of(root, "# Manual\n");
        assert!(pdf.is_some(), "{diagnostics:?}");
        let [(severity, file, _, message)] = diagnostics.as_slice() else {
            panic!("{diagnostics:?}");
        };
        assert_eq!(
            (*severity, file.as_str()),
            (Severity::Warning, "nectar.toml")
        );
        assert!(message.contains("old.bmp"), "{message}");
    }
}

#[test]
fn a_cover_image_without_a_cover_is_not_reported() {
    let root = &MemoryFiles::new();
    write(root, "old.bmp", b"BM");
    write(
        root,
        "nectar.toml",
        b"[[document]]\nsource = \"main.md\"\n[document.print]\ncover = false\ncover_image = \"old.bmp\"\n",
    );
    // The image in the source makes the PDF try every image it was given.
    let (_, diagnostics) = pdf_of(root, "# Manual\n\n![x](old.bmp)\n");
    let files: Vec<&str> = diagnostics.iter().map(|d| d.1.as_str()).collect();
    assert_eq!(files, ["main.md"], "{diagnostics:?}");
}

// Verifies: G-4
#[test]
fn a_link_the_pdf_cannot_hold_is_a_warning_and_keeps_its_text() {
    let root = &MemoryFiles::new();
    write(root, "nectar.toml", b"[[document]]\nsource = \"main.md\"\n");
    let long = format!("https://example.org/{}", "a".repeat(8000));
    let (pdf, diagnostics) = pdf_of(
        root,
        &format!("# Manual\n\nAn [empty]() link.\n\nA [long]({long}) link.\n"),
    );
    let places: Vec<_> = diagnostics
        .iter()
        .map(|(severity, file, line, _)| (*severity, file.as_str(), *line))
        .collect();
    assert_eq!(
        places,
        [
            (Severity::Warning, "main.md", 3),
            (Severity::Warning, "main.md", 5)
        ],
        "{diagnostics:?}"
    );

    let (text_only, _) = pdf_of(root, "# Manual\n\nAn empty link.\n\nA long link.\n");
    assert!(
        pdf.expect("a PDF") == text_only.expect("a PDF"),
        "the text stays where the link goes"
    );
}

fn base64(bytes: &[u8]) -> String {
    const ALPHABET: &[u8] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    let mut text = String::new();
    for chunk in bytes.chunks(3) {
        let n = chunk
            .iter()
            .enumerate()
            .fold(0u32, |n, (i, b)| n | (u32::from(*b) << (16 - 8 * i)));
        for i in 0..4 {
            if i <= chunk.len() {
                text.push(ALPHABET[(n >> (18 - 6 * i) & 63) as usize] as char);
            } else {
                text.push('=');
            }
        }
    }
    text
}

/// The pages of a PDF, counted by their page objects.
fn pages(pdf: &[u8]) -> usize {
    let text = String::from_utf8_lossy(pdf).replace("/Type /", "/Type/");
    text.matches("/Type/Page").count() - text.matches("/Type/Pages").count()
}

// Verifies: G-3
#[test]
fn a_thematic_break_starts_a_new_page() {
    let root = &MemoryFiles::new();
    write(
        root,
        "nectar.toml",
        b"[[document]]\nsource = \"main.md\"\ncontents = false\n[document.print]\ncover = false\n",
    );
    write(root, "main.md", b"# Manual\n\nBefore.\n\nAfter.\n");
    let build = Project::load(Box::new(root.clone()))
        .unwrap()
        .build(&[&PdfRenderer]);
    let without = pages(&build.files[Path::new("print/main.pdf")]);

    write(root, "main.md", b"# Manual\n\nBefore.\n\n---\n\nAfter.\n");
    let build = Project::load(Box::new(root.clone()))
        .unwrap()
        .build(&[&PdfRenderer]);
    assert!(build.diagnostics.is_empty(), "{:?}", build.diagnostics);
    assert_eq!(
        pages(&build.files[Path::new("print/main.pdf")]),
        without + 1
    );
}

// Verifies: G-3
#[test]
fn the_pdf_has_a_cover_contents_and_footnotes() {
    let root = &MemoryFiles::new();
    write(
        root,
        "main.md",
        b"# Manual\n\nIntro[^n].\n\n[^n]: The note.\n\n[Part](part.md)\n",
    );
    write(root, "part.md", b"# Part\n\n## Details\n");
    let pdf = |cover: bool| {
        write(
            root,
            "nectar.toml",
            format!("[[document]]\nsource = \"main.md\"\n[document.print]\ncover = {cover}\n")
                .as_bytes(),
        );
        let build = Project::load(Box::new(root.clone()))
            .unwrap()
            .build(&[&PdfRenderer]);
        assert!(build.diagnostics.is_empty(), "{:?}", build.diagnostics);
        build.files[Path::new("print/main.pdf")].clone()
    };

    let with_cover = pdf(true);
    assert_eq!(
        pages(&with_cover),
        pages(&pdf(false)) + 1,
        "the cover is a page"
    );
    // The PDF is tagged: the contents and the footnotes are structure elements of their own.
    let text = String::from_utf8_lossy(&with_cover);
    assert!(text.contains("/S/TOC"), "contents");
    assert!(text.matches("/S/TOCI").count() >= 2, "an entry per chapter");
    assert!(text.contains("/S/Note"), "footnotes");
}

/// Highlights every `rust` block: keywords red, the rest as it is.
struct Colours;

impl CodeEngine for Colours {
    fn name(&self) -> &str {
        "colours"
    }

    fn supports(&self, language: &str) -> bool {
        language == "rust"
    }

    fn render(&self, language: &str, code: &str) -> Result<EngineOutput, EngineError> {
        let token = |text: &str, color: Option<&str>| Token {
            text: text.to_string(),
            style: TokenStyle {
                color: color.map(str::to_string),
                ..TokenStyle::default()
            },
            dark: None,
        };
        let lines = code
            .lines()
            .map(|line| match line.split_once(' ') {
                Some((keyword, rest)) => vec![
                    token(keyword, Some("#d73a49")),
                    token(&format!(" {rest}"), None),
                ],
                None => vec![token(line, None)],
            })
            .collect();
        Ok(EngineOutput::Highlighted(HighlightedCode {
            language: language.to_string(),
            foreground: None,
            background: None,
            dark_foreground: None,
            dark_background: None,
            lines,
        }))
    }
}

#[test]
fn highlighted_code_blocks_are_code_in_the_pdf() {
    let root = &MemoryFiles::new();
    write(root, "nectar.toml", b"[[document]]\nsource = \"main.md\"\n");
    write(
        root,
        "main.md",
        b"# Manual\n\nCall `main` first.\n\n```rust\nfn main() {}\nlet x = 1;\n```\n",
    );
    let mut project = Project::load(Box::new(root.clone())).unwrap();
    project.add_engine(Box::new(Colours));
    let build = project.build(&[&PdfRenderer]);
    assert!(build.diagnostics.is_empty(), "{:?}", build.diagnostics);

    let pdf = &build.files[Path::new("print/main.pdf")];
    let text = String::from_utf8_lossy(pdf);
    assert_eq!(
        text.matches("/S/Code").count(),
        2,
        "the inline code and the block"
    );
    // #d73a49, the engine's colour of `fn` and `let`, as the fill of the page's text.
    assert!(
        contents(pdf).contains("0.84313726 0.22745098 0.28627452"),
        "the engine's colours reach the page"
    );
}

/// The content streams of a PDF, unpacked, one after the other.
fn contents(pdf: &[u8]) -> String {
    let mut text = String::new();
    let mut rest = pdf;
    while let Some(start) = rest.windows(6).position(|w| w == b"stream") {
        let body = &rest[start + 6..];
        let body = body
            .strip_prefix(b"\r\n")
            .or(body.strip_prefix(b"\n"))
            .unwrap_or(body);
        let end = body.windows(9).position(|w| w == b"endstream").unwrap();
        if let Ok(unpacked) = miniz_oxide::inflate::decompress_to_vec_zlib(&body[..end]) {
            text.push_str(&String::from_utf8_lossy(&unpacked));
        }
        rest = &body[end + 9..];
    }
    text
}

#[test]
fn each_footnote_mark_and_note_of_the_pdf_shows_the_core_number() {
    let root = &MemoryFiles::new();
    write(root, "nectar.toml", b"[[document]]\nsource = \"main.md\"\n");
    write(
        root,
        "main.md",
        b"# Manual\n\nA[^b] and D[^d].\n\n[^b]: Bnote[^c]\n\n[^c]: Cnote\n\n[^d]: Dnote\n",
    );
    let build = Project::load(Box::new(root.clone()))
        .unwrap()
        .build(&[&PdfRenderer]);
    assert!(build.diagnostics.is_empty(), "{:?}", build.diagnostics);
    let pdf = String::from_utf8_lossy(&build.files[Path::new("print/main.pdf")]).into_owned();

    // Typst links each mark to its note and each note back, and names the number in the link.
    let links: Vec<&str> = pdf
        .split("/Contents(")
        .skip(1)
        .filter_map(|rest| rest.split(')').next())
        .collect();
    // The core numbers b 1, c 2 right after the note that references it, and d 3. The text marks
    // b and d, the note of b marks c, and the notes follow.
    assert_eq!(
        links,
        ["Footnote 1", "Footnote 3", "1", "Footnote 2", "2", "3"],
        "{links:?}"
    );
}
