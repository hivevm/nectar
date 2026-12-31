# The script library is no risky path, though the release script sources it

Observed by the review of ticket 01 of revision-2026-12-31:

- `[lanes] risky` of `nuc.toml` names `scripts/release.sh`, `.github/workflows/nectar-release.yml`,
  `.github/scripts/check-release-workflow.sh`, and `release/`.
- `scripts/release.sh` sources `scripts/lib/bash.sh` and `scripts/lib/root.sh`. A change to either
  changes what the release script does, and takes the normal lane.
- The same held for `.agents/lib/` before the move, so the move is no regression.

Where: `nuc.toml`, `[lanes]`; `scripts/lib/`.
