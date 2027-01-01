# Ticket: The script library holds only what Nectar's scripts call

## What to build

`scripts/lib/selftest.sh` came with the template.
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

After this ticket, the library holds only what a script of Nectar's calls. The headers of
`bash.sh`, `root.sh`, and `selftest.sh` name only what holds: the header of `selftest.sh` lists
"the reader of the fixture tables", which goes with the helpers. The two self-tests run the same
cases with the same result.

Whether `BASH_GUARD_VERSION` goes with its comment, or only the comment changes, is the session's
choice, named in the hand-off: the floor's behaviour without the variable stays as it is.

From the backlog entry `docs/backlog/unused-helpers-of-the-script-library.md`, which the commit
that creates this ticket deletes.

## Design note

The note of the risky lane
([NUC-changes-take-three-lanes §3](../../adr/NUC-changes-take-three-lanes.md)).

Invariants:

- Every script behaves as before. The six scripts that source `bash.sh` and `root.sh` call none
  of the seven helpers, and `root.sh` loses no code. What stays of `selftest.sh` keeps its order:
  the floor, `ROOT`, the export of `core.autocrlf`, `work` with its trap, the counters, `fixture`,
  `check`, and `summary`.
- The two self-tests pass the same cases, 11 and 30. They use only `fixture`, `check`, `summary`,
  `work`, the counters, and `ROOT`.
- The floor stops a bash below 4.4 with the same message, and passes 4.4 and later, as before.
- The library keeps what `boundary/core` and `ShellCheck (Nectar)` hold: no code line names `gh`
  or `.github/`, and ShellCheck finds nothing.

Failure cases, and what catches each:

- A helper goes that a caller still uses. A self-test then fails with "command not found", or
  ShellCheck reports an undefined function. A search of the whole tree found no caller outside
  `scripts/lib/`, the Rust tests under `crates/` and the workflows included. The pin of the
  criteria, 11 and 30 cases, shows the self-tests unchanged.
- The `MSYS` export goes while a fixture still makes a link. Then Git Bash copies instead of
  linking. A search catches it: no `ln` stands in the self-tests or in the checks they run, and
  only `path_without` ran `ln -s`. No CI job runs the self-tests on Windows, so no check would.
  The `MSYS` setting that `CONTRIBUTING.md` names for links under `.claude/skills/` is another
  matter and stays.
- `BASH_GUARD_VERSION` goes. A caller that set it to test the floor below 4.4 would lose that
  seam. No file sets it, and no test covers the floor below 4.4 today.
- A header keeps a false claim in other words. The greps of the criteria look for the old
  phrases only, so the review reads the three headers whole.

Approach: in one commit,

- `selftest.sh` loses the seven helpers, with their comments and the `TABLE` and `TABLE_REST`
  they read. It loses the export of `MSYS` and the sentence on `ln -s` above it. Its header drops
  "the reader of the fixture tables";
- `bash.sh` compares `BASH_VERSINFO[0]` and `BASH_VERSINFO[1]` directly and keeps the version
  string only for its message, which stays byte for byte. Its header drops the sentence on
  `BASH_GUARD_VERSION`. Nothing calls the override, and the simplest floor has none
  ([`AGENTS.md` §1](../../../AGENTS.md#1-principles), Simplicity);
- `root.sh` says it is sourced after `scripts/lib/bash.sh`, as the last library, since
  `enter_root` changes the directory and a script finds a library by a path relative to its own.

Alternative: keep `BASH_GUARD_VERSION` and change only its comment, so that a future test can
drive the floor below 4.4 without an old bash. It also lets a person see the floor's message by
hand, as `BASH_GUARD_VERSION=3.2 bash scripts/check-epub.sh`. Not chosen: no such test exists or
is planned, and a seam without a caller is what this ticket removes. A test that needs it later
adds it with the test.

## Acceptance criteria

- [ ] Given the tree after the change, when `git grep -nw <name> -- scripts/lib/` runs for each
      of the seven helpers named above, then it finds nothing.
- [ ] Given the tree after the change, when `grep -n 'MSYS' scripts/lib/selftest.sh` runs, then it
      finds nothing.
- [ ] Given both self-tests under `.github/scripts/`, when they run before and after the change,
      then each passes the same number of cases (a pin: 11 and 30 today).
- [ ] Given the tree after the change, when
      `git grep -n -e 'other libraries' -e 'beside the script' -e 'fixture tables' -- scripts/lib/`
      runs, then it finds nothing.
- [ ] Given the tree after the change, when `git grep -n BASH_GUARD_VERSION -- scripts/lib/` runs,
      then it finds nothing, or, where the variable stays, no comment line that names a self-test.
- [ ] Given the change, when `nuc gate` runs, then it passes, `ShellCheck (Nectar)` included.

## Read first

- Touches: `scripts/lib/selftest.sh`, `scripts/lib/bash.sh`, `scripts/lib/root.sh`
- [NUC-checks-run-by-nuc §6](../../adr/NUC-checks-run-by-nuc.md): the bash floor the library
  carries
- The two self-tests that source the library: `.github/scripts/test-check-action-refs.sh` and
  `.github/scripts/test-check-release-workflow.sh`
- `nuc explain boundary/core`, which reads the files of `scripts/lib/`

## Blocked by

- docs/plan/backlog-2026-12-31/01-script-library-in-the-risky-lane.md

## Mode

with the human: `scripts/lib/` is a risky path, and the human reads the design note first.
