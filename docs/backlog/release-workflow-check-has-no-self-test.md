# The release workflow check has no self-test

Observed: `.github/scripts/check-release-workflow.sh` holds four rules of the release, and nothing
shows that it fails on any of them:

- the last job attests every archive by `actions/attest-build-provenance` pinned to a commit, with
  `id-token` and `attestations` to write;
- every Linux target builds on `ubuntu-22.04` or `ubuntu-22.04-arm`;
- the Dev Container, `checks.yml` and `nectar-release.yml` install one version of cargo-about;
- `nectar-release.yml` builds the targets `scripts/release.sh` writes the notices of.

The review of the take-up of NUC v0.13.3 named the gap (the hand-off 88786d5, *Unsure*). The
release workflow runs only on a tag, so this check is the one place a broken release shows before
a tag is pushed. No run is known in which the check passed while broken. The design revision of
2026-12-25 filed it as a ticket, and the human moved it here.

Where: `.github/scripts/check-release-workflow.sh`, and the `[[check]]` tables of `nuc.toml`.
