#!/usr/bin/env bash
#
# Check: the release workflow keeps what the release interface asks of it. Its last job attests
# every archive by actions/attest-build-provenance pinned to a commit, with the two permissions
# that needs, and every Linux target builds on ubuntu-22.04 or ubuntu-22.04-arm, whose glibc is
# 2.35, never on a *-latest runner. scripts/release.sh checks what the release packs.
#
# Verifies: OPS-release-archives-attested
#
#     scripts/host/github/check-release-workflow.sh [--root <dir>]
# Exit code 0 when the workflow keeps both, 1 otherwise, and 2 on an argument it does not read.

set -uo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/bash.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/bash.sh"

# shellcheck source-path=SCRIPTDIR source=../../lib/root.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/root.sh"
usage="scripts/host/github/check-release-workflow.sh [--root <dir>]"
enter_root "${BASH_SOURCE[0]}" "$usage" "$@"
rest_args "${BASH_SOURCE[0]}" "$usage" 0 "${ARGS[@]}"

workflow="$ROOT/.github/workflows/nectar-release.yml"
errors=0
# The job that publishes, the last of the workflow, attests and alone holds what that needs.
job="$(awk '/^  release:$/ { found = 1 } found' "$workflow")"
if ! grep -Eq '^ +- uses: actions/attest-build-provenance@[0-9a-f]{40} ' <<< "$job" \
  || ! grep -Eq '^ +subject-path: "dist/nectar-\*"$' <<< "$job" \
  || ! grep -Eq '^ +id-token: write( |$)' <<< "$job" \
  || ! grep -Eq '^ +attestations: write( |$)' <<< "$job"; then
  echo "the release job of nectar-release.yml does not attest the archives by" \
    "actions/attest-build-provenance pinned to a commit, with id-token and attestations to write" >&2
  errors=1
fi
# Every Linux target is built on a runner with glibc 2.35, never on one that moves.
linux="$(awk '/^ +- target: / { target = $3 }
  /^ +os: / && target ~ /linux/ { print target, $2 }' "$workflow")"
if [[ -z "$linux" ]] || grep -Evq ' ubuntu-22\.04(-arm)?$' <<< "$linux"; then
  echo "nectar-release.yml builds a Linux target on a runner other than ubuntu-22.04 or" \
    "ubuntu-22.04-arm: ${linux:-none}" >&2
  errors=1
fi
((errors == 0)) || { echo "Release workflow check FAILED." >&2; exit 1; }
echo "Release workflow check passed."
