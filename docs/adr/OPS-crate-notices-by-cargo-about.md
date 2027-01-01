# OPS-crate-notices-by-cargo-about: cargo-about writes the notices of the Rust crates into the NOTICE of each release archive

- **Status:** 🟢 accepted
- **Date:** 2026-12-19
- **Deciders:** Markus Brigl
- **Applies to:** `scripts/release.sh`, `.github/scripts/check-release-workflow.sh`, `.github/workflows/nectar-release.yml`, the configuration of cargo-about and the texts under `release/`, its installation in `.devcontainer/setup.sh` and `.github/workflows/checks.yml`, and every change of the crates the binary compiles in

## Context

A release archive holds the binary, `LICENSE` and a `NOTICE`
([OPS-release-archives-attested](OPS-release-archives-attested.md)). The `NOTICE` names the works
the crates of this repository bundle themselves, with their licence texts. The binary also compiles
in about 360 crates of others. MIT, BSD, ISC and Apache-2.0 ask for their copyright and licence
notice in a binary distribution. Before this decision, the archive carried none of these.

The specification asks that every dependency carries a licence compatible with BSD-3-Clause.
`cargo deny` checks that
([OPS-nuc-gates-merges-on-linux §2](OPS-nuc-gates-merges-on-linux.md)). It writes no
notices.

A trial on 2026-12-19 with cargo-about 0.9.3 and the `Cargo.lock` of that day showed these facts:

- The five release targets need 351 to 355 crates each, without procedural macros. 347 are common
  to all.
- 25 crates ship no licence file in their package, the crates of Typst, krilla and wasmi among them.
- cargo-about runs on Linux for each of the five targets, without network access once the crates are
  fetched. One run takes about 15 seconds.
- For a crate whose licence text it does not find, cargo-about takes the standard text of the
  licence, and `--fail` accepts that. The standard texts of MIT and BSD hold a placeholder such as
  `Copyright (c) <year> <copyright holders>` in place of the notice the licence asks for.
- With MIT before Apache-2.0 in its order of preference, 16 crates get such a text. With Apache-2.0
  first, 5 remain: `comrak`, `libm`, `i_key_sort`, `roughr` and `roman-numerals-rs`. The first two
  ship a file that cargo-about does not recognize. The next two ship none, and their repositories
  hold one. The last offers 0BSD, whose standard text says `YEAR by AUTHOR EMAIL`, or CC0-1.0, whose
  text has no copyright line.
- cargo-about collects no `NOTICE` files. Four crates ship one: `citationberg`, `hayagriva`,
  `subsetter` and `typst-assets`. Typst keeps one in its repository and not in its packages.
  Apache-2.0 asks in section 4(d) for such a file where the work includes it.
- The texts come to about 0.64 MB for a target, the `NOTICE` files included.
- The project publishes cargo-about for Linux, Windows and Apple silicon, with a checksum for each
  archive. It publishes none for Macs with an Intel processor, where one release archive is built.

## Decision

We will have cargo-about write the notices of each target's crates during the release build, and
append them to the `NOTICE` of that target's archive.

1. **The tool.** cargo-about is pinned by version, and where a script of this repository installs
   it, by checksum. The Dev Container and the gate in CI install the same version.
2. **One place.** A job of `nectar-release.yml` on Linux writes the notices of all targets before
   the archives are packed. Each packing job takes the file of its target.
3. **What the notices hold.** For each crate, they name its version, its repository and the licence
   Nectar takes it under. They hold each licence text once. They name where the source of `giallo`
   is.
4. **Order of licences.** Where a crate offers a choice, Nectar takes Apache-2.0 before any other
   licence. The accepted licences are those of `deny.toml`.
5. **No placeholder.** A notice must not hold a placeholder for a copyright line. Where
   cargo-about would write one, the configuration names the licence file of the crate. Where the
   package holds none, the repository carries the text its authors publish, under the version of
   the crate.
6. **NOTICE files.** `scripts/release.sh` appends each `NOTICE` a crate ships. The repository
   carries the `NOTICE` of the Typst version it compiles in, since no package of Typst does.
7. **Refusal.** `scripts/release.sh package` must fail where the notices of its target are missing.

**Out of scope:**

- the notices of crates in the website, the PDF and the EPUB, which hold no compiled crate;
- the licences the dependencies may have, which `deny.toml` decides;
- a software bill of materials;
- the notices of the Rust standard library and of the C libraries the binary links.

## Latitude

None.

## Alternatives considered

- **A script of our own over `cargo metadata`** — no further tool, and the `NOTICE` files in the
  same pass. Not chosen: it would have to parse licence expressions, choose among licences and
  recognize texts, which cargo-about does and others maintain.
- **A generated file in the repository** — a change shows in the pull request, and the release needs
  no tool. Not chosen: every update of a crate by Dependabot would have to regenerate a file of
  about 0.64 MB, and one file could not name the crates of each target.
- **cargo-about in each packing job** — no artifact between jobs. Not chosen: it has no published
  binary for Macs with an Intel processor, so that job would compile it.
- **One file for all targets** — one run instead of five. Not chosen: an archive would name crates
  its binary does not hold.
- **MIT before Apache-2.0** — shorter texts. Not chosen: 16 crates would carry a placeholder, and
  each would need an entry of its own.
- **A `licenses/` directory or a second file in the archive** — a shorter `NOTICE`. Not chosen:
  [OPS-release-archives-attested](OPS-release-archives-attested.md) fixes the three entries of an
  archive until a major release.
- **No decision** — the archives stay as they are. Not chosen: each release would leave out notices
  its dependencies ask for.

## Sources / Prior art

- cargo-about, *README*, *generate* and *config* —
  <https://github.com/EmbarkStudios/cargo-about>,
  <https://embarkstudios.github.io/cargo-about/cli/generate/config.html>: the order of `accepted`,
  `clarify`, `--target`, `--offline` and `--fail`.
- cargo-about, *release 0.9.3* of 2026-10-26 —
  <https://github.com/EmbarkStudios/cargo-about/releases/tag/0.9.3>: the archives and checksums.
- The trial the Context describes, on the crates of `Cargo.lock` at 2e02f20.
- Apache License 2.0, section 4 — <https://www.apache.org/licenses/LICENSE-2.0>.
- The MIT License — <https://spdx.org/licenses/MIT.html>: the notice "shall be included in all
  copies or substantial portions of the Software".
- Typst, `NOTICE` at v0.15.1 — <https://github.com/typst/typst/blob/v0.15.1/NOTICE>.

## Consequences

- Positive: an archive carries the notices its crates ask for, and each names the crates of its own
  binary. The layout of the archive does not change, so no installer does.
- Positive: a new crate without a usable licence text shows in the pull request that brings it.
- Negative / trade-offs: one more tool in the Dev Container, in the gate and in the release. The
  gate takes about 15 seconds of many cores more.
- Negative / trade-offs: the `NOTICE` grows by about 0.64 MB. An update of Typst, `i_key_sort` or
  `roughr` has to bring the text the repository carries up to date.
- Negative / trade-offs: cargo-about lists procedural macros too, which no binary holds.
- Follow-ups: none. The citation styles of `hayagriva`, which Typst compiles in, are under
  CC BY-SA 3.0. The licence field of the crate does not say so, and `cargo deny` does not see it.
  [OUT-citation-styles-by-sa](OUT-citation-styles-by-sa.md) decides them. `citationberg` holds
  such works in its tests only.

## Enforcement

`scripts/release.sh` without a command, which `nuc gate` runs by its `[[check]]` table, cites this
ADR with a `Verifies:` marker. It writes the notices for all targets in one run and fails in these
cases:

- cargo-about finds no licence for a crate, or one that is not accepted;
- a text holds a placeholder of a standard text, such as `<year>`, `<owner>` or
  `<copyright holders>`, for a crate that is not of this repository;
- the accepted licences differ from those of `deny.toml`;
- the notices lack the `NOTICE` file of a crate that ships one;
- the repository carries a text for a crate, or for a version of it, that no target compiles in;
- `package` accepts a target without its notices.

`.github/scripts/check-release-workflow.sh`, which `nuc gate` runs likewise, cites this ADR too.
It fails where the version of cargo-about differs between the Dev Container, `checks.yml` and
`nectar-release.yml`.

**Not mechanically decidable:** whether the notices meet each licence in law, which no test reads.
