# OPS-nuc-gates-merges-on-linux: nuc gate runs Cargo's checks and gates a merge on Linux, and macOS and Windows report

- **Status:** 🟢 accepted
- **Date:** 2026-12-27
- **Deciders:** Markus Brigl
- **Applies to:** `Cargo.toml`, `deny.toml`, `nuc.toml`, `scripts/check-build.sh`, `scripts/check-timed.sh`, `.github/workflows/checks.yml`, the workflow that builds on macOS and Windows, the Build, Test & Run section of `README.md`, `docs/guide/`, and the tests that measure Q-2, Q-3 and Q-4
- **Role:** toolchain

## Context

The [specification](../SPECIFICATION.md#constraints) fixes Rust, edition 2024, on the latest
stable toolchain, and the command line on Linux, macOS and Windows. Every dependency and
everything bundled must match the BSD-3-Clause licence, with the exceptions it names. One
maintainer works with one coding agent. Q-1 keeps the core and the renderers free of file system,
process, thread and async runtime APIs. G-8 has the crates that must run in WebAssembly build and
link for `wasm32-unknown-unknown`.

The template allows the host's CI one job that gates a merge
([NUC-host-is-an-adapter §4](NUC-host-is-an-adapter.md)). `nuc gate` runs the checks of the
template release as nuc's own ports. A project declares its own checks in `nuc.toml`, and names
there the workflows that are no gate. Nectar's own checks are bash scripts under `scripts/` and
`.github/scripts/`.

The design revision of 2026-12-27 found two things about this decision as it then stood.

- **A successor per release of nuc.** Its Decision named how nuc spells two things: the key
  `alone` of a check, and the one form of a step that nuc's rule reads in a workflow that is no
  gate. Three releases of nuc in three days each changed one such mechanic, and each cost a
  successor (#48, #67, #69). Each successor took two rounds of review, and #67 and #69 each moved
  the citations in 12 files. What the gate must hold did not change.
- **A merge before the result.** Its clause 6 had the maintainer read the result on macOS and
  Windows before a merge. Five pull requests merged while the job on macOS still waited for a
  runner: #58, #63, #65, #66 and #72. For three of them, GitHub cancelled that job after
  15 minutes with no step run, while Windows passed. The clause said nothing of a job that got no
  runner.

The first form of this decision after that revision settled both. Its review found that clause 6
named a job without a runner by "a job that ends before any step ran". A job that fails in its
setup, such as on a pinned action it cannot resolve, ends that way too, and its failure is a result.
GitHub marks a job without a runner by itself: it cancels the job, in the runs read here after 15 to
20 minutes, with the annotation "The job was not acquired by Runner of type hosted even after
multiple attempts". The clause also left open a job that is still queued.

A timed test, such as Q-4's rebuild in under 200 ms, holds its bound only on a machine that runs
nothing beside it. `nuc gate` starts its checks side by side unless `nuc.toml` asks it to run one
alone. The `ps` of Git for Windows names no parent, so a script cannot wait for the others there
by itself.

A matrix over the three systems would run every check of the template on each. The template's
catalogue keeps the entries of such a matrix on Linux. Nobody has run the template's checks on
macOS or Windows here.

The checks need a project to build, and the quality goals Q-2, Q-3 and Q-4 need one to be measured
on. Nectar's own user guide is what writers read. A second sample next to it drifts apart from it.
The guide can stand in for every feature only if it uses each feature it explains itself.

## Decision

We will gate a merge on `nuc gate`, Cargo's build, tests and lints included, in one job on Linux,
and only report macOS and Windows.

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
4. **The local gate.** `nuc.toml` declares `scripts/check-build.sh` and `scripts/check-timed.sh`
   each as a check. `nuc gate` runs both beside the checks of the template release.
   - `nuc.toml` has the gate run the timed tests after every other check, with nothing beside
     them.
   - `scripts/check-timed.sh` must not wait for other checks itself.
   - `scripts/check-timed.sh` must fail where no timed test ran.
5. **The gate in CI.** The one job of `checks.yml` sets up the stable toolchain with the
   WebAssembly target, cargo-deny, strace, Graphviz, and nuc on Linux. It then runs `nuc gate` on
   one step. That job is the one required check.
6. **macOS and Windows.** A workflow of its own runs `scripts/check-build.sh` and then
   `scripts/check-timed.sh` on macOS and Windows.
   - It runs on every pull request, on every push to `main`, and once a week.
   - `nuc.toml` names it as a workflow that is no gate.
   - It must run no script that the gate does not run too.
   - It must start each script in a form that nuc reads, so that nuc holds it to the gate's checks.
   - It is no required check. The maintainer must read its result before merging a pull request,
     and must not merge while a job of it is red.
   - A job that GitHub cancelled because no runner took it is no result. The maintainer may merge
     on the green result of the other system.
   - A job that is still queued has no result yet. The maintainer waits until a runner takes it
     or GitHub cancels it.
   - Where GitHub cancelled the jobs of both systems because no runner took them, the maintainer
     reruns them and does not merge until one is green.
7. **WebAssembly.** [ENG-textmate-native-only](ENG-textmate-native-only.md) says which crates the
   WebAssembly step links.
8. **Sensors.** `nuc sense tests-kept` reports deleted tests and added `#[ignore]` markers. The
   `dead_code` lint of rustc, denied through Clippy's `-D warnings`, reports code nothing calls.

The Decision leaves out how nuc spells what it asks for, such as a key of a check or the form of
a step. `nuc.toml`, the comments of the workflows, and the tests that read them say it.

**Out of scope:**

- cargo-deny's advisories, which would turn the gate red without a change to decide;
- mutation testing, duplication and complexity sensors, which a design revision adds when the
  mistakes call for them;
- the release workflow `nectar-release.yml` and the packaging of `scripts/release.sh`;
- publishing the built guide anywhere;
- a port of Nectar's own scripts from bash to another language.

## Latitude

None.

## Alternatives considered

- **The mechanics of nuc in the Decision** — the key `alone` and the one step form
  `run: bash scripts/<name>.sh` named in clauses 4 and 6. Chosen before the design revision of
  2026-12-27. It did not stand: each release of nuc that changed one of them cost a successor, three
  in three days.
- **Clauses 4 to 6 in an ADR of their own** — a smaller ADR takes the mechanics, and a release of
  nuc supersedes only that one. Not chosen: the churn stays, only in a smaller record.
- **Keep the ADR and accept the cost of a successor per release** — not chosen: each cost two
  rounds of review and moved the citations in 12 files.
- **Rerun a job that got no runner until one takes it, before every merge** — not chosen: on 7
  of 20 merges the job on macOS got no runner, and the other system's result reads the same code.
- **Merge on the gate on Linux alone where neither system got a runner** — not chosen: then no
  run on macOS or Windows reads the change before it reaches `main`.
- **A job that ended before any step ran is no result** — chosen in the first form of this decision
  after the design revision of 2026-12-27. It did not stand: a job that fails in its setup ends so
  too, and GitHub names a job without a runner by its cancellation and annotation.
- **A job still queued is no result once the other system is green** — the maintainer merges
  without waiting for the cancellation. Not chosen: a runner may still take the job, and GitHub
  cancelled each such job read here within 20 minutes.
- **The flag `--ci` named in clause 5** — as before the design revision of 2026-12-27. Not chosen: a
  flag is a mechanic of nuc, which `checks.yml` spells and nuc's rule holds.
- **The template's runner `scripts/check-all.sh` as the gate** — the job on Linux calls the
  runner, which runs `scripts/check-build.sh` by a `run` line and `scripts/check-timed.sh` last and
  alone, and exempts the workflow on macOS and Windows by a `# Not a gate:` line. Chosen with the
  take-up of template v0.13.3 and held to v0.14.5. It did not stand: template v0.15.0 removes the
  runner and every template script under `scripts/`.
- **Stay on template v0.13.0, the last release without the rule of one job** — the job `build`
  stays as it is. Not chosen: every later release raises the question again.
- **Stay on template v0.14.5, the last release with the runner** — the runner stays the gate. Not
  chosen: every later release raises the question again, and the template removes the runner's
  text from its `NUC-` ADRs in a later release.
- **Keep a runner of Nectar's own under `scripts/`** — a copy of `check-all.sh` that calls
  `nuc gate` and the build. Not chosen: `github/check-lists` holds the gate job to the one step
  `nuc gate --ci`, and a second list of checks drifts from `nuc.toml`.
- **A job `build` of `checks.yml` on Linux, macOS and Windows, each a required check** — the
  build beside the template's checks, run by the runner before a push. Chosen until the take-up
  of template v0.13.3. It did not stand: from v0.13.1 the template allows one CI job that gates a
  merge, and a check of the template fails on every other.
- **The job `checks` as a matrix over Linux, macOS and Windows** — all three stay required checks.
  Not chosen: every check of the template runs three times, the template advises against entries
  off Linux, and whether its checks pass on macOS and Windows is untested.
- **`nectar.yml` next to `checks.yml`** — the matrix kept in its own workflow, as Nectar started.
  Not chosen: two places for the same commands, and the pre-push hook would still not run them.
- **The build steps as `[[check]]` tables of their own**, one per Cargo command. Not chosen: the
  workflow on macOS and Windows would repeat each command, and the steps would drift between the
  two.
- **`scripts/check-timed.sh` waits by `ps`** — the script polls `ps` until the gate runs no other
  check, and the table of the timed tests stands last in `nuc.toml`. Chosen in the first two forms
  of this decision, because `nuc gate` up to 0.13.0 knew no wait. It did not stand: from nuc 0.14.0
  on, `alone = true` makes the gate wait, on every system, and the script needs no wait of its own.
- **Both the key and the wait by `ps`** — the script keeps its wait for a gate without the key.
  Not chosen: `minimum` in `nuc.toml` is above 0.14.0, so no `nuc` without the key runs the gate,
  and two waits are two places to keep.
- **A test that runs `nuc gate` on a fixture** — a slow check and the timed check, and the test
  asserts that the timed one starts last. Not chosen: it needs `nuc` on the PATH of `cargo test`,
  and the tests of `nuc-tools` already hold what the key does.
- **The key held by review alone** — no test reads `nuc.toml`. Not chosen: the key could be
  dropped unseen, and a test that reads the table decides it.
- **The guarantee of clause 6 held by review** — the review judges that the workflow on macOS and
  Windows runs no script the gate does not run. Chosen with the take-up of template v0.15.0, while
  nuc 0.13.0 read no script of a workflow that is no gate. It did not stand: from nuc 0.14.0 on, the
  rule `github/check-lists` decides it for the form that clause 6 now requires.
- **The guarantee of clause 6 held by a check of Nectar's own** — a bash script under
  `.github/scripts/` that compares the scripts of the workflow with the declared checks. Not
  chosen: nuc's rule decides it. Before that rule, the workflow ran two scripts, and a review saw a
  third one.
- **No form for the steps of the workflow** — the rule holds what it reads, and the review the
  rest. Not chosen: a step in another form would pass the rule unseen, and no rule would name the
  form the review holds the steps to.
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

- The runs of the workflow Platforms on `main`, read with
  `gh run list --branch main --workflow Platforms` on 2026-12-27: of 20 merges since 2026-12-25,
  the run after 7 was red because GitHub cancelled the job on macOS after 15 minutes with no step
  run.
- Run 52044436714 of the workflow Platforms, read with `gh run view` on 2026-12-27: the job on
  macOS queued from 02:28:35 to 02:43:35, ran no step, and carries the annotation "The job was not
  acquired by Runner of type hosted even after multiple attempts".
- Run 52042202610 of the workflow Platforms, read with `gh run view` on 2026-12-27: the job on
  macOS queued from 02:08:33 to 02:28:34, ran no step, and carries the same annotation.
- NUC v0.15.0 — <https://github.com/hivevm/nuc/releases/tag/v0.15.0>: the release notes, read on
  2026-12-25. The runner and the template scripts leave, `[[check]]` tables take the project's
  own checks, and the CI step becomes `nuc gate --verbose --ci "$INTO" "$BASE" "$HEAD_SHA"`.
- nuc-tools v0.13.0 — <https://github.com/hivevm/nuc-tools/releases/tag/v0.13.0> and the README
  of hivevm/nuc-tools, read on 2026-12-25: the key `not_gates`, the rule `checks/declared`, and
  the form of a `[[check]]` table.
- The ADR of hivevm/nuc-tools that names the workflows that are no gate in `nuc.toml` —
  <https://github.com/hivevm/nuc-tools/tree/v0.13.0/docs/adr>, read on 2026-12-25: its *Out of
  scope* leaves the scripts that a workflow under `not_gates` runs unchecked.
- The ADR of hivevm/nuc-tools on its command line and the keys of a check —
  <https://github.com/hivevm/nuc-tools/tree/v0.15.0/docs/adr>, read on 2026-12-27: the key
  `alone` of a `[[check]]` table, and that a table with it needs `minimum` at 0.14.0 or later.
- nuc-tools v0.14.0 — <https://github.com/hivevm/nuc-tools/releases/tag/v0.14.0>, read on
  2026-12-27: `github/check-lists` holds the scripts of `not_gates`, by a step
  `run: bash scripts/….sh`, with the key `[github/check-lists:unrun]`.
- hivevm/nuc-tools#220 — <https://github.com/hivevm/nuc-tools/issues/220>, closed on 2026-12-26:
  the finding Nectar sent upstream.
- A probe with nuc 0.15.0 on 2026-12-27: a step `run: bash scripts/probe.sh`, with and without
  arguments, in `platforms.yml` failed `nuc check` as `[github/check-lists:unrun]`; the same script
  in a `run: |` block, as `./scripts/probe.sh`, or under `shell: bash` as `scripts/probe.sh`
  passed.
- NUC v0.13.1 to v0.13.3 — <https://github.com/hivevm/nuc/releases>: the rule of one gate job.
- Rust's own documentation practice, *rustdoc* doctests —
  <https://doc.rust-lang.org/rustdoc/write-documentation/documentation-tests.html>: the examples
  readers see are the ones the tests run.
- Birgitta Böckeler, *Sensors for coding agents* —
  <https://martinfowler.com/articles/sensors-for-coding-agents.html>.
- cargo-deny — <https://github.com/EmbarkStudios/cargo-deny>: the `licenses` and `bans` checks.
- Clippy lints — <https://rust-lang.github.io/rust-clippy/master/>.

## Consequences

- Positive: the git hooks and the gate in CI run one list of checks, the one of `nuc gate`, the
  build, the EPUB check and the timed tests included. Nectar can follow the template's releases.
- Positive: a release of nuc that renames a key or a form changes `nuc.toml`, a workflow, and a
  test, but no ADR and no citation.
- Negative: the Decision no longer says how nuc spells what it asks for, so a reader looks it up in
  `nuc.toml` and the workflows.
- Positive: `nuc.toml` names the gate and the workflows that are no gate in one place.
- Positive: the guide stays the one sample, and a feature that breaks breaks there first.
- Negative: GitHub no longer blocks a merge that breaks macOS or Windows. Only the maintainer's
  reading of the workflow's result does.
- Negative: a merge on one system's result can break the other, which the run on `main` then
  shows.
- Positive: the timed tests run alone under `nuc gate` on every system, Git for Windows included.
- Negative: the timed tests add their own time to the gate's, since nothing runs beside them.
- Negative: one job runs the template's checks, the build, the EPUB check, and the timed tests, so
  the gate takes longer than jobs side by side would.
- Negative: cargo-deny, nuc and the WebAssembly target are more to install, and a new dependency
  with an unlisted licence fails until `deny.toml` takes it up, which is the point.
- Follow-ups: whether nuc should read a script in every form of a step, as a finding for
  hivevm/nuc-tools.

## Enforcement

- The tests of the golden path in `crates/fetch/` cite this ADR with a `Verifies:` marker.
- The test of the guide's project cites it too. It fails when the guide stops using a feature it
  explains (clause 3).
- The tests that cite Q-2, Q-3 and Q-4 build `docs/guide/`.
- A test in `crates/cli/tests/scripts.rs` cites it. It reads `nuc.toml` and fails where the check
  that runs `scripts/check-timed.sh` does not run alone (clause 4).
- A test in `crates/cli/tests/scripts.rs` cites it. It fails where `scripts/check-timed.sh` passes
  although no timed test ran (clause 4).
- `nuc check` fails on a job of `checks.yml` that does not run `nuc gate`. It fails where the
  required checks of `CONTRIBUTING.md` do not name the one job (clause 5).
- `nuc check` fails on a check of `nuc.toml` that no step of `checks.yml` stands for (clauses 4
  and 5).
- `nuc check` fails on a script that the workflow on macOS and Windows starts in the form nuc reads
  and no check of `nuc.toml` runs (clause 6).

**Not mechanically decidable:** the review judges these:

- that the workflow on macOS and Windows starts each script in the form nuc reads (clause 6);
- that the maintainer reads its result before a merge, since no required check holds it
  (clause 6);
- that the maintainer merges past a job that got no runner only as clause 6 allows, and waits
  out a job still queued (clause 6);
- that `scripts/check-timed.sh` waits for no other check itself, since no test reads the script for
  a wait (clause 4).
