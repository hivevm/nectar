# Ticket: A change to the script library takes the risky lane

## What to build

`scripts/release.sh` builds, packs, and sums the release archives, and it sources
`scripts/lib/bash.sh` and `scripts/lib/root.sh`. A change to either file changes what the release
script does. Today such a change takes the normal lane, since `[lanes] risky` of `nuc.toml` names
`scripts/release.sh`, `.github/workflows/nectar-release.yml`,
`.github/scripts/check-release-workflow.sh`, and `release/`, but not the library. The same held
for `.agents/lib/` before the library moved (#87).

After this ticket, `[lanes] risky` names `scripts/lib/`, so a change to the library gets the
review of a design note before its code, as a change to the release script does
([NUC-changes-take-three-lanes §1](../../adr/NUC-changes-take-three-lanes.md)). The comment above
`[lanes]` names the library among the paths a release runs.

From the backlog entry `docs/backlog/script-library-outside-the-risky-lane.md`, which the commit
that creates this ticket deletes.

## Acceptance criteria

- [ ] Given the tree after the change, when `[lanes] risky` of `nuc.toml` is read, then it names
      `scripts/lib/` beside the four release paths it names today.
- [ ] Given nuc.toml after the change, when the comment above `[lanes]` is read, then it names
      `scripts/lib/` as a path the release script sources.
- [ ] Given the change, when `nuc gate` runs, then it passes.

## Read first

- Touches: `nuc.toml`
- [NUC-changes-take-three-lanes](../../adr/NUC-changes-take-three-lanes.md), clauses 1 and 5, and
  *Latitude*, which lets a project add paths to `[lanes]` without an ADR
- `nuc explain branch/ready`: it judges the lane by `[lanes]` at the merge base and at
  `origin/main`, so a branch sees the new lane only once this ticket has landed

## Blocked by

- None (can start immediately)

## Mode

with the human: the human decided the path joins the risky lane; the session shows the change
before its hand-off.
