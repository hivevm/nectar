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
