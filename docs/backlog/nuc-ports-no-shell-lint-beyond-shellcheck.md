# nuc ports no shell lint beyond ShellCheck

Observed: the template's `scripts/check-shell.sh` of v0.14.5 ran ShellCheck and refused more on
every script under `scripts/`:

- GNU sed's in-place flag, which BSD sed on macOS reads otherwise;
- a pipe into `grep -q` under `pipefail`;
- a script without `enter_root` and the bash floor of its library, `shell/root` and
  `shell/bash-floor`.

Template release v0.15.0 removed the script. nuc 0.13.0 knows neither rule. The `[[check]]` table
that the notes of v0.15.0 ask for runs ShellCheck alone. So a `sed -i` in `scripts/check-build.sh`
passes `nuc gate` and the gate in CI, and only the workflow on macOS, which is no gate, fails.
`shell/mode` reads `scripts/*.sh` and the skills' scripts. It no longer reads the adapter's scripts
that moved to `.github/scripts/`. CONTRIBUTING.md, which the template carries, still says that
`scripts/check-shell.sh` fails on a script without `enter_root`. The finding belongs upstream in
hivevm/nuc-tools, and it reaches the template's text in hivevm/nuc.

Where: the rules `shell/*` of hivevm/nuc-tools, and the paragraph on `enter_root` in
CONTRIBUTING.md.

Reported upstream as <https://github.com/hivevm/nuc-tools/issues/218>, filed on 2026-12-25.
