# OUT-citation-styles-by-sa: The CSL styles and locales Typst compiles in stay in the binary under CC BY-SA 3.0, as a named exception

- **Status:** 🟢 accepted
- **Date:** 2026-12-19
- **Deciders:** Markus Brigl
- **Applies to:** `crates/pdf/NOTICE`, `scripts/release.sh`, the licence constraint of `docs/SPECIFICATION.md`, and every update of Typst or `hayagriva`

## Context

The specification asks that every dependency and everything bundled carries a licence compatible
with BSD-3-Clause. It names two exceptions: `giallo` under EUPL-1.2, and the citation styles and
locales this ADR decides.

Typst sets bibliographies with the crate `hayagriva`. These facts were read on 2026-12-19 in
`hayagriva` 0.10.1 and Typst 0.15.1:

- The code of `hayagriva` is under MIT or Apache-2.0, and its licence field says only that. So
  `cargo deny` and cargo-about see no other licence.
- Its directory `archive/` holds citation styles and locales. 80 styles and 63 locales of it are
  compiled in, 2.8 MB in all. Its `NOTICE` puts the whole directory under CC BY-SA 3.0.
- 79 of these styles and the 63 locales come from the Citation Style Language project (CSL). Each
  says in its own metadata that it is under CC BY-SA 3.0.
- The style `alphanumeric` is a work of the authors of Typst. Its metadata says MIT or Apache-2.0.
- `hayagriva` converts the works from XML to CBOR. It keeps the licence, and the authors and
  translators a work names. Six of the locales compiled in name no translator.
- Typst uses them without a feature that turns them off. A debug build of `nectar` holds their
  licence line 142 times. No code of Nectar itself names a bibliography.
- A search of all crates compiled in for CC BY-SA, GPL, MPL and EUPL found only `giallo` beside
  these works. The other hits are tests, build scripts and mentions. One is a font in `typst-assets`
  under GPL-3.0 with a font exception, which Nectar does not compile in.

CC BY-SA 3.0 and the CSL project ask for this:

- The works stay under CC BY-SA 3.0. Creative Commons names no licence for software as compatible
  with version 3.0.
- Section 4(a) does not extend the licence to the rest of a collection that holds the works. It asks
  for the licence or its address with every copy.
- Section 3 allows the changes that another format makes technically necessary.
- The CSL project asks software for a clear mention of the project and a link to
  <https://citationstyles.org/>. It asks that the lists of authors and translators stay.

Whether a binary is a collection in the sense of the licence, the licence does not say. Typst asked
the CSL project in 2023 whether it may link the styles into its binary without putting Typst under
CC BY-SA 3.0. A member of the project answered yes. For the case of Typst, the answer reads "share
alike" as met by every licence the OSI approves. Its condition is that nobody puts the styles
themselves under another licence. Nectar is the same case: it is open source, and the OSI approves
BSD-3-Clause.

A release archive carries the `NOTICE` of `hayagriva` since
[OPS-crate-notices-by-cargo-about](OPS-crate-notices-by-cargo-about.md). That file names the licence
and its address, but neither the CSL project nor its link.

## Decision

We will keep the CSL project's styles and locales in the binary, as a second named exception to the
licence constraint of the specification.

1. **Scope.** The exception covers the styles and locales of the CSL project in the directory
   `archive/` of `hayagriva`, and nothing else. Another work under a share-alike licence needs a
   decision of its own.
2. **Specification.** The licence constraint of the specification must name this exception beside
   `giallo`.
3. **Notice.** `crates/pdf/NOTICE` must name these points:
   - the CSL project, with the link <https://citationstyles.org/>;
   - the styles and the locales, with the repositories they come from;
   - CC BY-SA 3.0, with its address;
   - that the works keep this licence, whatever the licence of Nectar.
4. **No change.** Nectar must not change these works and must not remove their metadata.

**Out of scope:**

- whether Nectar offers bibliographies;
- the licences `deny.toml` allows, since the licence field of `hayagriva` stays as it is;
- the website, the EPUB and the PDF a user builds, which hold no style.

## Latitude

None.

## Alternatives considered

- **A fork of Typst or `hayagriva` without the styles** — the binary would hold no work under a
  share-alike licence and lose 2.8 MB. Not chosen: each update of Typst would need the fork brought
  up to date, and `deny.toml` refuses crates from git. The CSL project already allows the use.
- **A request to Typst for a feature that leaves the styles out** — no fork, and a smaller binary.
  Not chosen as the answer, since it depends on others. It stays open beside this decision.
- **Another PDF engine** — Not chosen: it would replace the renderer for a licence its authors read
  as no obstacle.
- **A general permission of CC BY-SA** — no second look at the next such work. Not chosen: the
  answer of the CSL project holds for its own works only.
- **No decision** — the styles stay as they are. Not chosen: each release would break the
  specification as it is written, and leave out the mention the CSL project asks for.

## Sources / Prior art

- `hayagriva` 0.10.1, its `NOTICE`, README and `tests/archiver.rs` —
  <https://github.com/typst/hayagriva/tree/v0.10.1>
- The answer of the CSL project to Typst —
  <https://github.com/citation-style-language/styles/issues/6751>
- The licence of the styles and what the project asks of software —
  <https://github.com/citation-style-language/styles#licensing>
- The licence of the locales — <https://github.com/citation-style-language/locales>
- CC BY-SA 3.0 Unported, sections 1, 3 and 4 —
  <https://creativecommons.org/licenses/by-sa/3.0/legalcode>
- Compatible licences, none for version 3.0 —
  <https://creativecommons.org/share-your-work/licensing-considerations/compatible-licenses/>
- Prior art: Typst ships the same works in its binary under Apache-2.0. Later versions of the
  `NOTICE` of `hayagriva` name the CSL project and its link themselves.

## Consequences

- Positive: the specification says what the binary holds, and every archive from the next release
  on meets what the CSL project asks.
- Positive: Nectar stays under BSD-3-Clause, and no dependency changes.
- Negative / trade-offs: a second exception to a simple rule. Who redistributes Nectar has to keep
  the `NOTICE`.
- Negative / trade-offs: the binary keeps 2.8 MB that Nectar does not use today.
- Negative / trade-offs: the answer of the CSL project is a comment of one member. It is no legal
  advice.
- Follow-ups: whether Typst takes up a feature that leaves the styles out.

## Enforcement

`scripts/release.sh` without a command, which `nuc gate` runs by its `[[check]]` table, cites this
ADR with a `Verifies:` marker. It fails in these cases:

- the `NOTICE` of an archive lacks the link to the CSL project or the address of CC BY-SA 3.0;
- the `NOTICE` of an archive lacks the address of one of the two CSL repositories;
- a style or locale in the package of `hayagriva` other than `alphanumeric` does not name
  CC BY-SA 3.0 in its metadata;
- the `NOTICE` file in the package of `hayagriva` differs from the one read for this decision. That
  file names the works and their licence.

**Not mechanically decidable:** whether another crate brings a work under a licence that its licence
field does not name. No test decides either whether the notice meets the licence in law. The review
of an update of Typst reads the `NOTICE` files the update changes. The review also holds clause 4,
and that the notice says the works keep their licence (clause 3).
