# Ticket: Nectar's script library moves to scripts/lib/, where the boundary rule reads it

## What to build

Eight of Nectar's scripts source a library of three files under `.agents/lib/`: `bash.sh`,
`root.sh` and `selftest.sh`. The library came with the template. Since template release v0.19.0
the template ships no script and no library, and Nectar keeps the directory as its own (#85).

The design revision of 2026-12-31 found two faults with that place:

- The rule `boundary/core` of `nuc` reads a project's `scripts/*.sh` and the files of
  `scripts/lib/`. It does not read `.agents/lib/`. So nothing holds Nectar's library to the
  boundary of [NUC-host-is-an-adapter §5](../../adr/NUC-host-is-an-adapter.md). Its *Applies to*
  names `scripts/lib/` as the home of a project's library.
- The headers of the three files still describe the template's skill scripts. Their usage lines
  name `.agents/skills/<name>/<script>.sh`, and no such script exists in Nectar.

Evidence ([NUC-design-is-revised §3](../../adr/NUC-design-is-revised.md)):

- The light review of #85 named both faults. The hand-off of #85 left them under *Unsure*, for a
  change of Nectar's own.
- The take-up of v0.19.0 (#85) had to give the kept directory its lint back by hand, since the
  template's table of `nuc.toml` that linted it was dropped. A library under `.agents/` sits in a
  directory the template writes, so each take-up has to judge it again.

After this ticket, the library lives under `scripts/lib/`, every script sources it from there, and
its headers describe Nectar's scripts. `boundary/core` reads it. No behaviour of a script changes.

The paths that name the library today:

- the scripts `scripts/check-build.sh`, `scripts/check-epub.sh`, `scripts/check-timed.sh`,
  `scripts/release.sh`, `.github/scripts/check-action-refs.sh`,
  `.github/scripts/check-release-workflow.sh`, and the two self-tests under `.github/scripts/`,
  each in its `source` line and its `shellcheck source=` directive;
- `nuc.toml`, in the files of `ShellCheck (Nectar)` and the comment above the checks;
- the comments of `.github/workflows/platforms.yml` and `.github/workflows/nectar-release.yml`;
- `README.md` (the prerequisites), `CONTRIBUTING.md` (the layout), and `docs/ARCHITECTURE.md`.

`scripts/release.sh`, `.github/scripts/check-release-workflow.sh` and
`.github/workflows/nectar-release.yml` are risky paths of `nuc.toml`, so the change takes the risky
lane ([NUC-changes-take-three-lanes §1](../../adr/NUC-changes-take-three-lanes.md)).

## Design note

The note of the risky lane
([NUC-changes-take-three-lanes §3](../../adr/NUC-changes-take-three-lanes.md)).

Invariants:

- No script changes behaviour. Each sources the same files with the same content, past the
  comments, and in the same order. The six scripts source the bash floor first, then `root.sh`;
  the two self-tests source `selftest.sh`, which sources the floor.
- The root stays the repository's. `enter_root` in `root.sh` and `ROOT` in `selftest.sh` take the
  directory two levels above the library. That holds for `scripts/lib/` as it did for
  `.agents/lib/`, so neither line changes.
- `scripts/release.sh` packs, sums and checks as before. It names no path of the library besides
  its two `source` lines. The release workflow and its check name the library in comments only.
  Their logic, such as the step `brew install bash` before the first script on macOS, reads no
  path of the library.
- `ShellCheck (Nectar)` still lints all three files. Its pattern `.agents/lib/*.sh` becomes
  `scripts/lib/*.sh`.
- The files keep the mode 100644. `shell/mode` holds `scripts/*.sh` only, not a file deeper
  below `scripts/`, and no file of the library is run directly.

Failure cases, and what catches each:

- A `source` line or a `shellcheck source=` directive is left at the old path. The script then
  stops at its first line. The gate runs all eight scripts, and ShellCheck follows each directive
  with `-x`, so the gate fails. On macOS and Windows, `platforms.yml` runs `check-build.sh` and
  `check-timed.sh`. `nectar-release.yml` runs `release.sh` only on a tag. Its path is the same as
  in the gate, which runs `release.sh` without a command.
- A file of the library holds a code line that names `gh` or `.github/`. `boundary/core` then
  fails, which is the purpose of the move. Today no code line does. The third criterion shows on
  a scratch copy that the rule reads the moved file.
- A comment or a document still names `.agents/lib/`. The second criterion's search finds it.
- A later take-up of the template writes `.agents/lib/` again. The template ships no library
  since v0.19.0, so a take-up has nothing to write there. Whether `nuc upgrade` would list such a
  write is not verified.

Approach: in one commit, `git mv` the three files, then point each `source` line and directive at
`scripts/lib/`: `../../scripts/lib/` from `.github/scripts/`, as `../../.agents/lib/` is today,
and `lib/` from `scripts/`. Inside the library:

- the directive of `selftest.sh` becomes `source-path=SCRIPTDIR source=bash.sh`;
- the header of `root.sh` and its comment on the root no longer name `.agents/lib/` or
  `.agents/skills/`;
- the headers of all three give usage from `scripts/<name>.sh` and `.github/scripts/<name>.sh`;
- the comment of `bash.sh` on the git variables says that the two self-tests under
  `.github/scripts/` hold the unset, since the scripts of `scripts/` have none;
- the comment of `selftest.sh` on symlinks names the links the library itself makes, by `ln -s`
  in its own helper, instead of a pointer under `.claude/skills/`, which no fixture of Nectar's
  makes. The export of `MSYS` stays.

Then update `nuc.toml`, its files and the comment above its checks; the comments of both
workflows and of `check-release-workflow.sh`; `README.md`; the layout of `CONTRIBUTING.md`; and
`docs/ARCHITECTURE.md`. Two sentences there flip rather than take a new path: `ARCHITECTURE.md`
says the rule `boundary/core` does not read the library, and the comment of `nuc.toml` says Nectar
keeps it under `.agents/`. Both now say it lives under `scripts/lib/`, where `boundary/core` reads
it. The ticket file goes in the same branch.

Alternative: keep `.agents/lib/` and name it in a check of Nectar's own that runs the boundary
grep on it. Not chosen: it writes a second copy of the rule, which `nuc` already carries for
`scripts/lib/`. It also leaves Nectar's files in a directory the template writes, so each take-up
has to judge them again.

## Acceptance criteria

- [ ] Given the tree after the change, when `git ls-files .agents/lib scripts/lib` runs, then it
      lists `scripts/lib/bash.sh`, `scripts/lib/root.sh` and `scripts/lib/selftest.sh` and nothing
      under `.agents/lib/`.
- [ ] Given the tree after the change, when the tree is searched for `.agents/lib`, then no
      tracked file outside `docs/adr/` names it.
- [ ] Given a line that calls `gh` added to `scripts/lib/root.sh` on a scratch copy, when
      `nuc check` runs, then `boundary/core` fails on it.
- [ ] Given the three files under `scripts/lib/`, when
      `grep -n -e 'agents/skills' -e 'of the skills' scripts/lib/*.sh` runs, then it finds nothing.
- [ ] Given the change, when `nuc gate` runs, then it passes, `ShellCheck (Nectar)` and both
      self-tests of `.github/scripts/` included.

## Read first

- Touches: `.agents/lib/`, `scripts/`, `.github/scripts/`, `.github/workflows/platforms.yml`,
  `.github/workflows/nectar-release.yml`, `nuc.toml`, `README.md`, `CONTRIBUTING.md`,
  `docs/ARCHITECTURE.md`
- [NUC-host-is-an-adapter](../../adr/NUC-host-is-an-adapter.md), *Applies to* and clause 5;
  `nuc explain boundary/core`
- [NUC-checks-run-by-nuc §6](../../adr/NUC-checks-run-by-nuc.md): the bash floor the library
  carries, which `nuc sense binding-adrs --path scripts/lib/` lists only among the ADRs whose
  *Applies to* is prose
- The convention "A rule changes everywhere it is stated" of `docs/CONVENTIONS.md`

## Blocked by

- None (can start immediately)

## Mode

with the human: the change touches risky paths, whose design note the human reads first.
