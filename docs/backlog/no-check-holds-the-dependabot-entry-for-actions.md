# No check holds the Dependabot entry for the actions

Observed: [SEC-actions-pinned-by-sha](../adr/SEC-actions-pinned-by-sha.md) pins every action by
its full commit SHA and lets Dependabot's `github-actions` updates raise each new version. Its
*Enforcement* said that the check also fails on a missing `github-actions` entry in
`.github/dependabot.yml`. No check does. `nuc sense action-refs --require sha` of nuc 0.13.0 passed
on a scratch repository without a `dependabot.yml`, and the template's sensor checked the entry
only with `--require major-tag`. The entry is there today. Without it, the pins would age unseen.
The normalization of 2026-12-25 states the entry as review only, by the human's choice.

Where: `.github/dependabot.yml`, `.github/scripts/check-action-refs.sh`, and the `[[check]]`
tables of `nuc.toml`.
