# nuc ports no shell lint beyond ShellCheck

Observed: the template's `scripts/check-shell.sh` of v0.14.5 ran ShellCheck and refused more on
every script under `scripts/`:

- GNU sed's in-place flag, which BSD sed on macOS reads otherwise;
- a pipe into `grep -q` under `pipefail`;
- a script without `enter_root` and the bash floor of its library, `shell/root` and
  `shell/bash-floor`.

Template release v0.15.0 removed the script. nuc 0.15.0 still knows none of these rules; its
`shell/` rules hold only the mode of a script, and from 0.15.0 on that of `.github/scripts/*.sh`
too. The `[[check]]` tables of ShellCheck run ShellCheck alone. So a `sed -i` in
`scripts/check-build.sh` passes `nuc gate` and the gate in CI, and only the workflow on macOS,
which is no gate, fails. The finding belongs upstream in hivevm/nuc-tools.

Where: the rules `shell/*` of hivevm/nuc-tools.

Reported upstream as <https://github.com/hivevm/nuc-tools/issues/218>, filed on 2026-12-25; still
open on 2026-12-27.
