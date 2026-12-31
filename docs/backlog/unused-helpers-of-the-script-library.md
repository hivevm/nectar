# The script library carries helpers no script of Nectar's calls

Observed by the review of ticket 01 of revision-2026-12-31, after the library moved to
`scripts/lib/`:

- `scripts/lib/selftest.sh` defines `path_without`, `table_case`, `table_holds`, `table_row`,
  `table_hyphens`, `table_datum`, and `output_holds`. No file outside `scripts/lib/` calls them;
  `git grep -w` finds no caller. Nectar's self-tests call only `fixture`, `check`, and `summary`.
- The export of `MSYS=winsymlinks:nativestrict` in `selftest.sh` guards the links of
  `path_without` only, which no self-test runs.
- The header of `scripts/lib/bash.sh` says `BASH_GUARD_VERSION` stands in for the version found,
  "for the self-tests". No self-test of Nectar's sets it.
- The header of `scripts/lib/root.sh` says it is sourced after the bash floor "and the other
  libraries", and that a library is found beside the script; only `bash.sh` comes before it, and
  from `.github/scripts/` the library is not beside the script.

Where: `scripts/lib/selftest.sh`, `scripts/lib/bash.sh`, `scripts/lib/root.sh`. The helpers came
with the template.
