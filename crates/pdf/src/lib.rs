//! PDF renderer: typesets every document with Typst, as a library, into one PDF file.
//!
//! The document model becomes Typst source, which Typst compiles with the bundled fonts and the
//! document's images and graphics. The settings of `[document.print]` apply as for the print
//! view.

mod typeset;
mod world;

use std::collections::HashMap;
use std::path::PathBuf;

use nectar_core::model::Document;
use nectar_core::{Diagnostic, Origin, Output, PrintSettings, RenderContext, Renderer, pdf_file};
use typst::WorldExt;
use typst::diag::SourceDiagnostic;
use typst::ecow::EcoVec;
use typst_layout::PagedDocument;
use typst_pdf::PdfOptions;

use crate::typeset::{Page, Typesetter, string, virtual_path};
use crate::world::DocumentWorld;
pub use crate::world::FONT_FILES;

const WATERMARKS: &[(&str, &[u8])] = &[
    ("draft", include_bytes!("../images/draft.png")),
    ("confidential", include_bytes!("../images/confidential.png")),
];

#[derive(Debug, Default)]
pub struct PdfRenderer;

impl Renderer for PdfRenderer {
    fn render(&self, documents: &[Document], ctx: &RenderContext<'_>) -> Output {
        let mut output = Output::default();
        for document in documents {
            let origin = Some(Origin::new("nectar.toml", 0));
            let settings = match PrintSettings::of(document) {
                Ok(settings) => settings,
                Err(e) => {
                    output.diagnostics.push(Diagnostic::error(
                        format!("invalid [document.print]: {e}"),
                        origin,
                    ));
                    continue;
                }
            };
            if !settings.pdf {
                continue;
            }
            let page = match Page::from_settings(&settings) {
                Ok(page) => page,
                Err(e) => {
                    output.diagnostics.push(Diagnostic::error(
                        format!("invalid [document.print]: {e}"),
                        origin,
                    ));
                    continue;
                }
            };
            render_document(document, &settings, &page, ctx, &mut output);
        }
        output
    }
}

fn render_document(
    document: &Document,
    settings: &PrintSettings,
    page: &Page,
    ctx: &RenderContext<'_>,
    output: &mut Output,
) {
    let mut files: HashMap<String, Vec<u8>> = HashMap::new();
    let mut image = |value: Option<&str>, output: &mut Output| -> Option<String> {
        let value = value?;
        if let Some((name, bytes)) = WATERMARKS.iter().find(|(name, _)| *name == value) {
            let path = format!("/_nectar/{name}.png");
            files.insert(path.clone(), bytes.to_vec());
            return Some(path);
        }
        let source = PathBuf::from(value);
        match ctx.files.read(&source) {
            Ok(bytes) => {
                let path = virtual_path(&source);
                files.insert(path.clone(), bytes);
                output.sources.insert(source);
                Some(path)
            }
            Err(e) => {
                output.diagnostics.push(Diagnostic::warning(
                    format!("cannot read {value}: {e}"),
                    Some(Origin::new("nectar.toml", 0)),
                ));
                None
            }
        }
    };
    let cover_image = settings.cover_image.as_deref().filter(|_| settings.cover);
    let cover_image = image(cover_image, output);
    let watermark = image(settings.watermark.as_deref(), output);

    let site_title = if ctx.config.title.is_empty() {
        &document.title
    } else {
        &ctx.config.title
    };
    // Only Typst knows which images and diagrams it can embed. When it refuses the document, each
    // is tried alone, and the document is typeset again without those that failed.
    let mut refused: HashMap<String, String> = HashMap::new();
    loop {
        let embeddable = |path: &&String| !refused.contains_key(*path);
        let mut typesetter = Typesetter::new(document, settings, &refused);
        typesetter.document(
            site_title,
            page,
            cover_image.as_ref().filter(embeddable).map(String::as_str),
            watermark.as_ref().filter(embeddable).map(String::as_str),
        );

        let mut files = files.clone();
        let mut failed: HashMap<String, String> = HashMap::new();
        for (path, source) in &typesetter.wanted {
            let bytes = match document.downloads.get(source) {
                Some(bytes) => Ok(bytes.clone()),
                None => ctx.files.read(source),
            };
            match bytes {
                Ok(bytes) => {
                    files.insert(path.clone(), bytes);
                }
                Err(e) => {
                    failed.insert(path.clone(), e.to_string());
                }
            }
        }
        files.extend(std::mem::take(&mut typesetter.files));
        let images: Vec<String> = files.keys().cloned().collect();

        let world = DocumentWorld::new(std::mem::take(&mut typesetter.out), files);
        let errors = match typeset(&world) {
            Ok(bytes) => {
                output.diagnostics.append(&mut typesetter.diagnostics);
                output
                    .files
                    .insert(PathBuf::from(pdf_file(document)), bytes);
                break;
            }
            Err(errors) => errors,
        };
        for path in images {
            if refused.contains_key(&path) {
                continue;
            }
            let alone = world.with_source(format!("#image({})", string(&path)));
            if let Err(errors) = typeset(&alone) {
                let reason = errors.first().map(|e| e.message.to_string());
                failed.insert(path, reason.unwrap_or_default());
            }
        }
        if failed.is_empty() {
            output.diagnostics.append(&mut typesetter.diagnostics);
            for error in errors.iter().take(5) {
                output.diagnostics.push(Diagnostic::error(
                    format!("PDF: {}", describe(error, &world)),
                    Some(Origin::new(&document.root.source, 0)),
                ));
            }
            break;
        }
        refused.extend(failed);
    }
    for (setting, path) in [("cover image", &cover_image), ("watermark", &watermark)] {
        let Some(path) = path else { continue };
        if let Some(reason) = refused.get(path) {
            output.diagnostics.push(Diagnostic::warning(
                format!(
                    "the {setting} {} is not embedded in the PDF: {reason}",
                    path.trim_start_matches('/')
                ),
                Some(Origin::new("nectar.toml", 0)),
            ));
        }
    }
}

/// The PDF of a world, or what keeps Typst from writing it.
fn typeset(world: &DocumentWorld) -> Result<Vec<u8>, EcoVec<SourceDiagnostic>> {
    let paged = typst::compile::<PagedDocument>(world).output?;
    typst_pdf::pdf(&paged, &PdfOptions::default())
}

/// A Typst error with the line of generated source it points to.
fn describe(error: &SourceDiagnostic, world: &DocumentWorld) -> String {
    let source = world.main_source();
    let line = world
        .range(error.span)
        .and_then(|range| source.lines().byte_to_line(range.start))
        .and_then(|line| source.text().lines().nth(line));
    match line {
        Some(line) => {
            let excerpt: String = line.chars().take(160).collect();
            format!("{} (in: {excerpt})", error.message)
        }
        None => error.message.to_string(),
    }
}
