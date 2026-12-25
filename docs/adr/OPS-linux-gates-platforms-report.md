# OPS-linux-gates-platforms-report: Cargo builds, tests and lints Nectar by scripts every push runs; CI gates a merge on Linux and reports on macOS and Windows

- **Status:** ⚪ superseded by OPS-nuc-gates-linux-platforms-report
- **Date:** 2026-12-25
- **Deciders:** Markus Brigl
- **Applies to:** `Cargo.toml`, `deny.toml`, `scripts/check-build.sh`, `scripts/check-timed.sh`, `scripts/check-all.sh`, `.github/workflows/checks.yml`, the workflow that builds on macOS and Windows, the Build, Test & Run section of `README.md`, `docs/guide/`, and the tests that measure Q-2, Q-3 and Q-4
- **Supersedes:** [OPS-cargo-clippy-deny-toolchain](OPS-cargo-clippy-deny-toolchain.md)
- **Role:** toolchain

## Context

The [specification](../SPECIFICATION.md#constraints) fixes Rust, edition 2024, on the latest
stable toolchain, and the command line on Linux, macOS and Windows. Every dependency and
everything bundled must match the BSD-3-Clause licence, with the exceptions it names. One
maintainer works with one coding agent. Q-1 keeps the core and the renderers free of file system,
process, thread and async runtime APIs. G-8 has the crates that must run in WebAssembly build and
link for `wasm32-unknown-unknown`.

[OPS-cargo-clippy-deny-toolchain](OPS-cargo-clippy-deny-toolchain.md) builds Nectar in a job
`build` of `checks.yml` on the three systems, each a required check. The template releases from
v0.13.1 on rule that out: the ADR `NUC-host-is-an-adapter`, which Nectar does not carry yet,
allows one CI job in its clause 4. That job calls `scripts/check-all.sh`, with the toolchain set
up as steps before it, or becomes a matrix. A check of the template fails on every other job that
gates a merge.

A matrix over the three systems would run every check of the template on each. The template's
catalogue keeps the entries of such a matrix on Linux, where bash and ShellCheck are at hand.
Nobody has run the template's self-tests on macOS or Windows here.

The template exempts a workflow that `scripts/check-all.sh` names on a `# Not a gate:` line. It
means a workflow that publishes rather than checks. Its check holds that every script such a
workflow runs is one `scripts/check-all.sh` runs too. A build on macOS and Windows publishes
nothing, so using the line for it stretches what the template meant.

The checks need a project to build, and the quality goals Q-2, Q-3 and Q-4 need one to be measured
on. Nectar's own user guide is what writers read. A second sample next to it drifts apart from it.
The guide can stand in for every feature only if it uses each feature it explains itself.

## Decision

We will gate a merge on `scripts/check-all.sh`, Cargo's build, tests and lints included, in one job
on Linux, and only report macOS and Windows.

1. **The build script.** `scripts/check-build.sh` runs these steps:
   - `cargo fmt --all --check`;
   - `cargo clippy --workspace --all-targets -- -D warnings`;
   - `cargo test --workspace`;
   - a build of the user guide in `docs/guide/`;
   - a build that links the crates that must run in WebAssembly for `wasm32-unknown-unknown`;
   - `cargo deny --all-features check licenses bans sources`.
2. **Dependencies.** `deny.toml` allows only licences compatible with BSD-3-Clause, with the
   exceptions the specification names. It bans the crates Q-1 keeps out of the core and the
   renderers.
3. **The guide.** `docs/guide/` is the project the checks build, and there is no second sample
   project. It holds the guide's `nectar.toml`, its start document `GUIDE.md`, the chapters it
   includes, and the files it embeds. The guide uses each feature it explains at least once:
   - chapters included from files of their own, and front matter;
   - embedded source and grammar files;
   - a raster image with attributes, and diagrams of every engine;
   - alerts, footnotes, symbols, variables, task lists, and tables.
4. **The local gate.** `scripts/check-all.sh` runs `scripts/check-build.sh` with a `run` line. It
   runs `scripts/check-timed.sh` last and alone, after every other check has ended.
5. **The gate in CI.** The one job of `checks.yml` sets up the stable toolchain with the
   WebAssembly target, cargo-deny, strace, and Graphviz on Linux. It then calls
   `scripts/check-all.sh`. It is the one required check.
6. **macOS and Windows.** A workflow of its own runs `scripts/check-build.sh` and then
   `scripts/check-timed.sh` on macOS and Windows.
   - It runs on every pull request, on every push to `main`, and once a week.
   - `scripts/check-all.sh` names it on a `# Not a gate:` line.
   - It is no required check. The maintainer must read its result before merging a pull request,
     and must not merge while it is red.
7. **WebAssembly.** [ENG-textmate-native-only](ENG-textmate-native-only.md) says which crates the
   WebAssembly step links.
8. **Sensors.** `scripts/sensor-tests-kept.sh` reports deleted tests and added `#[ignore]` markers.
   The `dead_code` lint of rustc, denied through Clippy's `-D warnings`, reports code nothing calls.

**Out of scope:**

- cargo-deny's advisories, which would turn the gate red without a change to decide;
- mutation testing, duplication and complexity sensors, which a design revision adds when the
  mistakes call for them;
- the release workflow `nectar-release.yml` and the packaging of `scripts/release.sh`;
- publishing the built guide anywhere.

## Alternatives considered

- **The job `checks` as a matrix over Linux, macOS and Windows** — all three stay required checks.
  Not chosen: every check of the template runs three times, the template advises against entries
  off Linux, and whether its self-tests pass on macOS and Windows is untested.
- **Stay on template v0.13.0, the last release without the rule of one job** — the decision
  before this one stays as it is. Not chosen: every later release raises the question again.
- **Linux only** — no build on the other two systems before a release. Not chosen: the
  specification has the command line run on all three, and a break would show first at a tag.
- **`examples/demo` as the project the checks build** — a demo next to the guide. It did not
  stand: two samples to keep in step, and the one the checks built was not the one readers saw.
- **Build the guide as one page in `docs/`** — not chosen: G-2, embedded files, front matter,
  raster images and the pages of a split document would leave the build the checks run.
- **Keep a small fixture under `crates/cli/tests/`** — not chosen: it is the second sample again,
  only out of sight.
- **The guide's project in `docs/`** — not chosen: `nectar serve` would rebuild on every edit of
  an ADR, and a test that copies the project would copy all of `docs/`.
- **The linter's own rules only** — rustfmt, Clippy and the tests. Not chosen: the licence
  constraint and Q-1 would be held by review alone.
- **One tool per kind** — complexity lints, jscpd, cargo-mutants on a schedule. Not chosen now:
  nothing yet shows the mistakes they would catch.
- **`cargo check` for the WebAssembly step** — not chosen: it never links, so a link error, such
  as a second `getrandom` backend, would reach a WebAssembly host unnoticed.

## Sources / Prior art

- NUC v0.13.1 to v0.13.3 — <https://github.com/hivevm/nuc/releases>: the release notes, the ADR
  `NUC-host-is-an-adapter`, the catalogue entry *Toolchain*, and the header of
  `scripts/host/github/check-github.sh`, read at the tag v0.13.3.
- Rust's own documentation practice, *rustdoc* doctests —
  <https://doc.rust-lang.org/rustdoc/write-documentation/documentation-tests.html>: the examples
  readers see are the ones the tests run. Carried over from the superseded ADR.
- Birgitta Böckeler, *Sensors for coding agents* —
  <https://martinfowler.com/articles/sensors-for-coding-agents.html>. Carried over likewise.
- cargo-deny — <https://github.com/EmbarkStudios/cargo-deny>: the `licenses` and `bans` checks.
- Clippy lints — <https://rust-lang.github.io/rust-clippy/master/>.

## Consequences

- Positive: the pre-push hook and the gate in CI run one list of checks, the EPUB check and the
  timed tests included. Nectar can follow the template's releases.
- Positive: the guide stays the one sample, and a feature that breaks breaks there first.
- Negative: GitHub no longer blocks a merge that breaks macOS or Windows. Only the maintainer's
  reading of the workflow's result does.
- Negative: one job runs the template's checks, the build, the EPUB check, and the timed tests, so
  the gate takes longer than the jobs side by side did.
- Negative: a later template release may hold the `# Not a gate:` line to workflows that publish.
  This decision then has to be taken again.
- Negative: cargo-deny and the WebAssembly target are more to install, and a new dependency with
  an unlisted licence fails until `deny.toml` takes it up, which is the point.
- Follow-ups: whether the template takes up platform workflows that gate nothing, as a finding
  sent to it.

## Enforcement

- The tests of the golden path in `crates/fetch/` cite this ADR with a `Verifies:` marker.
- The test of the guide's project cites it too. It fails when the guide stops using a feature it
  explains (clause 3).
- The tests that cite Q-2, Q-3 and Q-4 build `docs/guide/`.
- The template's check of `checks.yml` fails on a job that does not call `scripts/check-all.sh`. It
  fails where the required checks of `CONTRIBUTING.md` do not name the one job (clause 5).
- The same check fails on a script the macOS and Windows workflow runs and
  `scripts/check-all.sh` does not (clause 6).

**Not mechanically decidable:** that the maintainer reads the result on macOS and Windows before a
merge (clause 6), since no required check holds it.
