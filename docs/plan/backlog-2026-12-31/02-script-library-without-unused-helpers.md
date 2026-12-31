# Ticket: The script library holds only what Nectar's scripts call

## What to build

`scripts/lib/selftest.sh` came with the template, whose skills' self-tests used all of it.
Nectar's two self-tests under `.github/scripts/` call only `fixture`, `check`, and `summary`.
Seven helpers have no caller outside `scripts/lib/`: `table_hyphens`, `table_row`, `table_holds`,
`table_datum`, `output_holds`, `table_case`, and `path_without`. The export of
`MSYS=winsymlinks:nativestrict` serves the links of `path_without` only. The headers state things
that no longer hold:

- `scripts/lib/bash.sh` says `BASH_GUARD_VERSION` stands in for the version found "for the
  self-tests". No self-test of Nectar's sets it; the code still reads it.
- `scripts/lib/root.sh` says it is sourced after the bash floor "and the other libraries", and
  that a library is found beside the script. Only `bash.sh` comes before it, and from
  `.github/scripts/` the library is not beside the script.

After this ticket, the library holds only what a script of Nectar's calls, and every comment in
it is true of Nectar. The two self-tests run the same cases with the same result.

Whether `BASH_GUARD_VERSION` goes with its comment, or only the comment changes, is the session's
choice, named in the hand-off: the floor's behaviour without the variable stays as it is.

From the backlog entry `docs/backlog/unused-helpers-of-the-script-library.md`, which the commit
that creates this ticket deletes.

## Acceptance criteria

- [ ] Given the tree after the change, when `git grep -nw <name> -- scripts/lib/` runs for each
      of the seven helpers named above, then it finds nothing.
- [ ] Given the tree after the change, when `grep -n 'MSYS' scripts/lib/selftest.sh` runs, then it
      finds nothing.
- [ ] Given both self-tests under `.github/scripts/`, when they run before and after the change,
      then each passes the same number of cases (a pin: 11 and 30 today).
- [ ] Given the headers of `bash.sh` and `root.sh`, when they are read against the scripts that
      source them, then they name no self-test that sets `BASH_GUARD_VERSION`, no "other
      libraries", and no library beside a script of `.github/scripts/`.
- [ ] Given the change, when `nuc gate` runs, then it passes, `ShellCheck (Nectar)` included.

## Read first

- Touches: `scripts/lib/selftest.sh`, `scripts/lib/bash.sh`, `scripts/lib/root.sh`
- [NUC-checks-run-by-nuc §6](../../adr/NUC-checks-run-by-nuc.md): the bash floor the library
  carries
- The two self-tests that source the library: `.github/scripts/test-check-action-refs.sh` and
  `.github/scripts/test-check-release-workflow.sh`

## Blocked by

- None (can start immediately)

## Mode

with the human: `scripts/release.sh` sources the library. Once ticket 01 of backlog-2026-12-31 has
landed, `scripts/lib/` is a risky path, and the human reads the design note first.
