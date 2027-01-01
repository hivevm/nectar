# Specification — Nectar

> The **specification** of this project: the problem it solves, where it is going, and what has to
> be true for it to have succeeded, written in the vocabulary of [`GLOSSARY.md`](GLOSSARY.md). It
> is the **constitution**: every Architecture Decision Record in [`adr/`](adr/) derives from it and
> must not contradict it
> ([NUC-decisions-are-proposed-then-accepted §7](adr/NUC-decisions-are-proposed-then-accepted.md)).

## Problem

Projects keep their documentation as Markdown in the repository, next to the code: user manuals,
developer manuals, specifications. HiveVM's projects do, and so do others outside it. They need it
as a website to read and link, as a PDF to hand out, print or archive, and as an EPUB to read on
an e-reader.

The tools that make these outputs each make one. Hugo builds the website with a theme. Hugo is a
Go binary built for one job, a static site: it gives no PDF, and it runs only as a program on a
machine. It cannot be embedded in another tool, and it cannot run in a browser or in a WebAssembly
host to preview or render documentation where it is edited. HiveVM's PDFs came from its own Gradle
plugin `org.hivevm.doc` through Apache FOP, a second tool chain with a Markdown dialect of its own,
tied to the JVM and to Gradle. The two outputs drifted apart in diagrams, highlighting and
includes, and in what raw HTML and a page break mean.

What is missing is one engine, written in Rust, that turns the same Markdown into all these outputs
and runs anywhere: as a command line, as a library, and compiled to WebAssembly. With it, the
documentation no longer has to be maintained twice.

## Mission

Nectar lets a project write its documentation once in Markdown and publish it as a website, a
PDF and an EPUB from the same engine, wherever that engine runs.

## Vision

Nectar replaces Hugo and the former Gradle plugin for HiveVM's projects and becomes a tool other
projects pick for the same reason: one engine, one dialect, everywhere.

## Strategy

A core in Rust that parses the sources into a document model of its own and enriches it in passes,
with renderers for HTML, PDF and EPUB behind one interface. The command line, the local server,
and later a WebAssembly build are thin shells around it. The core owns a port for every effect
that depends on the host, such as the project's files, threads, the host's environment, requests
to the web, programs, serving HTTP and watching files, and stays free of the technology behind
them, so that it compiles to WebAssembly. Code engines that need nothing of the host, such as the
railroad and rough engines, go wherever the core goes. Code engines that not every host can
offer, such as Graphviz, PlantUML or the TextMate highlighter, sit behind a port too and are
chosen per host.

## Goals / Success Criteria

Acceptance criteria a test can decide, where it helps in the form *When <trigger>, the system
shall <response>*. Each starts with a bold `G-n`, which a test cites with `Verifies: G-n`. Until
that test exists the criterion is pending work, and the traceability check lists it
([NUC-decisions-cite-tests §5](adr/NUC-decisions-cite-tests.md)). Identifiers are never reused.
Only a normalization renumbers them
([NUC-decisions-cite-tests §1](adr/NUC-decisions-cite-tests.md)).

1. **G-1** — When `nectar build` runs on a project, the system shall write a website for every
   `[[document]]` to the output directory, and exit non-zero exactly when a diagnostic is an
   error.
2. **G-2** — When a link to a Markdown file stands alone on its line, the system shall include
   that file as a chapter: its headings move below the heading the link follows, and its relative
   links and images resolve against its own directory.
3. **G-3** — When a document is built, the system shall also write a print view and a PDF from the
   same document model as its website, with cover, contents with page numbers, running headers and
   footnotes, and start a new page at every thematic break.
4. **G-4** — When the PDF or the EPUB cannot show an element of the source, such as raw HTML or an
   image it cannot embed, the system shall report it as a warning with file and line instead of
   dropping it silently.
5. **G-5** — When a fenced code block names a language with a TextMate grammar, `railroad`, or
   `rough`, the system shall highlight or draw it in every output. When the engine a block needs,
   built in or a program `nectar.toml` names, is missing on the host or fails, such as a program
   that is not installed, a program that writes no SVG, or a text the engine cannot read, it shall
   keep the block as plain code and report a warning with file and line.
6. **G-6** — When a file below the project root changes while `nectar serve` runs, the system shall
   rebuild and reload every connected browser. Errors appear in a panel on the page, and the server
   keeps running.
7. **G-7** — When a link, include or image points outside the project root, the system shall not
   follow it and shall report it with file and line.
8. **G-8** — When `nectar-core`, the renderers (`nectar-html`, `nectar-pdf`) and the portable code
   engines (`nectar-railroad`, `nectar-rough`) are compiled for `wasm32-unknown-unknown`, they
   shall build and link into one module, and a project given as files in memory shall produce the
   same website as the command line with the same code engines.
9. **G-9** — When a source contains raw HTML and `nectar.toml` does not set `html = true`, the
   system shall show it as text and report a warning with file and line; with `html = true` it
   shall pass it to the website, while the PDF and the EPUB still report it (G-4).
10. **G-10** — When `nectar build` is given a Markdown file, the system shall write its PDF next to
    it, or to the file `-o` names, without reading a `nectar.toml`, and shall read nothing outside
    the file's directory.
11. **G-11** — When `nectar render` is given a language and a text, the system shall write the
    output of the code engine that supports the language, in the format `-f` or the extension of
    `-o` names, to the file `-o` names or to standard output. It shall exit non-zero and write
    nothing when no engine supports the language, the output does not allow the format, or the
    engine fails.
12. **G-12** — When a code block or `nectar render` names `rough` and its text is an SVG, the
    system shall return a sketch of it. The sketch shall redraw every shape in its own colours,
    styled by the `data-rough-*` attributes on it or an ancestor, over those of the `<use>` that
    draws it, over the defaults of `[engine.rough]` in the project's `nectar.toml`. It shall redraw
    in those defaults a shape in a marker, in an entity of a DTD, or drawn through a `<use>` the
    engine cannot resolve. It shall draw the SVG's text as outlines, and the same text shall give
    the same graphic. Text that is no SVG, an unknown `data-rough-*` attribute, or a value the
    engine cannot read shall fail as an engine does under G-5 and G-11.
13. **G-13** — When a document sets `enabled = true` under `[document.epub]`, the system shall also
    write an EPUB 3.3 publication from the same document model as its website, with a navigation
    document of its chapters and with its images and graphics inside the container. EPUBCheck shall
    report no error on what the system writes itself. An image or a graphic the project supplies or
    its programs draw shall stay out, with a warning, when its format does not fit its name, or
    when an SVG is not well-formed, holds a script, or refers to anything outside itself; what else
    such a file holds is the project's. A document without that setting shall give no EPUB.

## Quality Goals

The few properties that drive decisions, in priority order. Every ADR weighs its *Consequences*
against them. Each has a measure concrete enough to settle a disagreement and starts with a bold
`Q-n`, cited like a goal. Security goals, what the system must never do, belong here, derived
from the threats below.

- **Q-1** — Portability: the core, the renderers and the portable code engines run wherever Rust
  compiles, WebAssembly included, because that is what Hugo cannot do. Measured by a structural
  test over `nectar-core`, the renderers (`nectar-html`, `nectar-pdf`), the code engines
  `nectar-textmate`, `nectar-railroad` and `nectar-rough`, and `nectar-wasm-link`. It fails on any
  use of the host's environment, file system, network, processes or threads from the standard
  library in their code, and on any dependency or dev-dependency of theirs on an adapter crate
  (`nectar-fetch`, `nectar-native`, `nectar-process`, `nectar-server`) or on a crate that brings
  an async runtime, an HTTP client or server, a file watcher, or files, as the test names them.
- **Q-2** — Fidelity between outputs: a source means the same thing on the website, in the PDF and
  in the EPUB, so nobody maintains the documentation twice. Measured on the user guide in
  `docs/guide`: every heading, paragraph, table, image or graphic, and code block of the website
  appears in the PDF and in the EPUB, or a diagnostic says it does not (G-4).
- **Q-3** — Determinism: the same sources and configuration give byte-identical output, so a build
  can be diffed and cached. Measured by two builds of the user guide in a row with `--offline`, on
  the same machine, giving identical files, the EPUB among them.
- **Q-4** — Responsiveness while writing: an edit shows up in the browser before the writer looks
  over. Measured as the median of nine rebuilds of the user guide in a debug build, each after a
  one-line edit, with the engine cache warm, in under 200 ms, while no other check of the gate
  runs.
- **Q-5** — Confinement: Nectar touches nothing the writer did not point it at. Measured by tests
  that build fixture projects whose links, includes, images and symbolic links point outside the
  root and whose code blocks try shell injection, run with `--offline` and traced on Linux. They
  fail on any file access outside the root, its parent directories, and what the dynamic loader
  and the standard library read of the system, on any process but Nectar's own, and on any use of
  the network.

## Non-Goals

What this project explicitly does not try to do.

- No JVM tool chain. The former Gradle plugin `org.hivevm.doc` has left the repository, and Nectar
  ships no Gradle integration of its own.
- No general static site generator. Nectar renders documentation: no blog, no taxonomies, no
  pagination of lists, no arbitrary content types as in Hugo.
- No other source formats. Markdown in Nectar's dialect only: no AsciiDoc, reStructuredText or Org.
- No Hugo or Pandoc compatibility. Nectar does not read Hugo shortcodes or themes, and does not aim
  at Pandoc's Markdown extensions.
- No editor. Nectar renders and previews; writing happens in the editor of the writer's choice.
- No hosting. `nectar build` writes files; publishing them, to GitHub Pages or elsewhere, is the
  project's business.
- No document formats beyond the website, the PDF and the EPUB, such as DOCX or man pages.
  `nectar render` writes one graphic or one highlighted text, as G-11 says, not a document.

## Constraints

What the solution has to live with regardless of the better choice: platforms, standards,
systems to interoperate with, limits of time, budget, and team. A constraint not written here is
rediscovered as a rejected alternative in an ADR.

- Rust, edition 2024, on the latest stable toolchain. Nectar is shipped as binaries, not as crates
  for others to build, so it declares no minimum supported Rust version.
- The command line runs on Linux (x86-64, ARM), macOS (x86-64, ARM) and Windows (x86-64);
  WebAssembly means `wasm32-unknown-unknown`, in the browser and in other hosts.
- CommonMark is the base of Nectar's Markdown dialect.
- The PDF is typeset with Typst as a library; the print view is laid out by Paged.js in the
  browser.
- The EPUB conforms to EPUB 3.3, as EPUBCheck judges it, within what G-13 leaves to the project.
- Graphviz and PlantUML are always reached through the code engine port, by an adapter the host
  provides: a local process on the command line, whatever the host offers in WebAssembly. Nectar
  works without them and degrades as G-5 says.
- The licence is BSD-3-Clause; every dependency and everything bundled, themes, fonts, TextMate
  grammars and Paged.js among them, carries a compatible licence. There are two exceptions.
  `giallo`, the highlighter behind the TextMate code engine, is under EUPL-1.2. The citation styles
  and locales of the CSL project that Typst compiles in are under CC BY-SA 3.0. Every release
  archive carries a notice that names both and where their sources are.
- One maintainer works with one coding agent.
- Nectar is distributed as binaries in GitHub releases, with SHA-256 checksums; not on crates.io
  and not on npm. A Dev Container Feature of `hivevm/features` installs these binaries.

## Threats & Forbidden Actions

The assets, the actors who threaten them, and the trust boundaries between the parts. Then what
the system must never do, regardless of what a task asks. A prohibition not written here does not
exist for an agent. One a test can decide is restated as a `Q-n`, so that it is verified.

- **Assets:** the files of the writer's machine outside the project; the browsers of the readers
  of a built site; the integrity of the released binaries; the writer's local network while
  `nectar serve` runs.
- **Actors and trust boundaries:**
  - The project root is a boundary. Sources come from the project's own repository and are trusted
    like its code, but a source from a pull request or a third party may try to reach beyond the
    root, or put markup into the readers' browsers.
  - Hosts of images from the web are untrusted: they may answer slowly, with huge bodies, or with
    something that is not an image.
  - The commands of process engines are named in `nectar.toml` and trusted like a build script;
    the code blocks fed to them are not.
  - Other machines on the network must not reach `nectar serve` unless the writer asks for it.
  - In WebAssembly, the host decides what Nectar sees; Nectar has no access of its own.
- The system shall never read or write a file outside the project root and the output directory,
  except the paths a command names itself: the Markdown file `nectar build` is given and the path
  its `-o` names, and the file `nectar render` reads and the path its `-o` names.
- The system shall never run a program not named in `nectar.toml`, and shall pass code to it only
  on standard input, never as arguments or through a shell.
- The system shall never make a network request with `--offline`, nor any request other than
  fetching an image a source names, within the limits of time and size.
- The system shall never listen on any address but loopback unless `bind` or `--bind` says so.
- The system shall never pass raw HTML from a source into an output unless `html = true` in
  `nectar.toml` allows it; without it, raw HTML is shown as text and reported (G-9).

## Assumptions

What is believed true today and would invalidate the decisions above if it turned out false:
expected scale, the shape of the data, who operates the result, which dependency stays
maintained.

- A document has up to a few hundred pages and a few dozen diagrams, and a project a handful of
  documents; Q-4 and the build in memory rest on that.
- Typst stays maintained, keeps its library usable from Rust, and compiles to WebAssembly, so the
  PDF renderer can follow the core there (G-8, Q-1).
- Paged.js stays usable for the print view, and the readers' browsers run it.
- Reading systems in use support EPUB 3; devices that read only EPUB 2 are not served.
- The sources are written by the project's own people and reviewed like code; raw HTML is the one
  way a source reaches the readers' browsers, and G-9 gates it.
- Writers who come from Hugo accept Nectar's dialect, since there is no compatibility.
- Where diagrams of Graphviz or PlantUML, or highlighted code in WebAssembly, are wanted, the host
  provides an engine for them: on the command line the programs are installed and the TextMate
  engine is built in, in WebAssembly the host offers its own, or the blocks stay code.
- The bundled TextMate grammars and themes keep licences compatible with BSD-3-Clause, and
  `giallo` and the CSL styles and locales keep the licences their named exceptions cover.
