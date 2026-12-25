# Ticket: The release workflow check gets a self-test

## What to build

`.github/scripts/check-release-workflow.sh` holds four rules of the release, and nothing shows it
fails on any of them:

- the last job attests every archive by `actions/attest-build-provenance` pinned to a commit, with
  `id-token` and `attestations` to write;
- every Linux target builds on `ubuntu-22.04` or `ubuntu-22.04-arm`;
- the Dev Container, `checks.yml` and `nectar-release.yml` install one version of cargo-about;
- `nectar-release.yml` builds the targets `scripts/release.sh` writes the notices of.

The review of the take-up of NUC v0.13.3 named the missing self-test (the hand-off 88786d5,
*Unsure*: "check-release-workflow.sh has no self-test, as its logic had none in release.sh"). The
release workflow runs only on a tag, so this check is the one place a broken release shows before
a tag is pushed.

Write `.github/scripts/test-check-release-workflow.sh`. It copies the files the check reads into a
temporary root, breaks one rule per case, and runs the check there with `--root`. Each case expects
the exit code and the rule the message names. The unbroken copy passes. Add the self-test to the
`[[check]]` tables of `nuc.toml` and to the ShellCheck table of Nectar.

## Acceptance criteria

- [ ] Given a copy of the tree with the attestation step unpinned, when the self-test runs the
      check on it, then the check exits 1 and names the release job.
- [ ] Given a copy with a Linux target on `ubuntu-latest`, when the check runs on it, then it exits
      1 and names the runner.
- [ ] Given a copy where one of the three files installs another cargo-about, when the check runs
      on it, then it exits 1 and names the versions.
- [ ] Given a copy where the workflow builds a target `scripts/release.sh` does not list, when the
      check runs on it, then it exits 1 and names both lists.
- [ ] Given the unchanged copy, when the check runs on it, then it exits 0.
- [ ] Given the self-test with any one case's rule removed from the check, when it runs, then it
      fails.
- [ ] Given `nuc gate`, when it runs, then it runs the self-test and ShellCheck reads it.

## Read first

- Touches: `.github/scripts/check-release-workflow.sh`,
  `.github/scripts/test-check-release-workflow.sh`, `nuc.toml`
- OPS-release-archives-attested and OPS-crate-notices-by-cargo-about, *Decision* and *Enforcement*.
- `docs/CONVENTIONS.md`: "A self-test asserts what it builds" and "A check fails where it finds
  nothing to judge".
- The pattern: `.github/scripts/test-sensor-repo-settings.sh` and `.agents/lib/selftest.sh`.

## Blocked by

- None (can start immediately)

## Mode

with the human: [DEV-one-agent-human-reviews](../../adr/DEV-one-agent-human-reviews.md) lets no work
run unattended.
