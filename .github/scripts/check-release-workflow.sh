#!/usr/bin/env bash
#
# Check: the release workflow keeps what the release interface asks of it. Its last job attests
# every archive by actions/attest-build-provenance pinned to a commit, with the two permissions
# that needs, and every Linux target builds on ubuntu-22.04 or ubuntu-22.04-arm, whose glibc is
# 2.35, never on a *-latest runner. scripts/release.sh checks what the release packs.
#
# The gate, the release and the Dev Container install one version of cargo-about, and the release
# has an archive for each target scripts/release.sh writes the notices of. The build job installs a
# current bash before it runs a script, since a macOS runner ships bash 3.2, below the floor of
# .agents/lib/bash.sh.
#
# Verifies: OPS-release-archives-attested, OPS-crate-notices-by-cargo-about
#
#     .github/scripts/check-release-workflow.sh [--root <dir>]
# Exit code 0 when the workflow keeps them, 1 otherwise, and 2 on an argument it does not read.

set -uo pipefail

# shellcheck source-path=SCRIPTDIR source=../../.agents/lib/bash.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../.agents/lib/bash.sh"

# shellcheck source-path=SCRIPTDIR source=../../.agents/lib/root.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../.agents/lib/root.sh"
usage=".github/scripts/check-release-workflow.sh [--root <dir>]"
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
# One version of cargo-about, wherever it is installed.
about() { grep -oE "$1[0-9]+\.[0-9]+\.[0-9]+" "$ROOT/$2" | sed -E 's/.*[^0-9.]//'; }
versions="$(about 'CARGO_ABOUT_VERSION=' .devcontainer/setup.sh
  about 'cargo-about@' .github/workflows/checks.yml
  about 'cargo-about@' .github/workflows/nectar-release.yml)"
if [[ "$(wc -l <<< "$versions")" != 3 || "$(sort -u <<< "$versions" | wc -l)" != 1 ]]; then
  echo "the Dev Container, checks.yml and nectar-release.yml do not install one version of" \
    "cargo-about: ${versions//$'\n'/, }" >&2
  errors=1
fi
# A macOS runner ships bash 3.2, and the scripts stop below 4.4: the build job installs a current
# bash on a step before the first that runs a script.
build="$(awk '/^  build:$/ { found = 1; next } found && /^  [a-z]/ { exit } found' "$workflow")"
brew="$(grep -nE '^ +run: brew install bash$' <<< "$build" | head -n 1 | cut -d: -f1)"
script="$(grep -nE '^ +(run: )?bash (scripts|\.github/scripts)/' <<< "$build" | head -n 1 \
  | cut -d: -f1)"
if grep -q 'os: macos' <<< "$build" && [[ -z "$brew" || (-n "$script" && "$script" -lt "$brew") ]]
then
  echo "the build job of nectar-release.yml runs a script on macOS before it installs a current" \
    "bash by brew install bash" >&2
  errors=1
fi
built="$(sed -nE 's/^ +- target: ([^ ]+)$/\1/p' "$workflow" | sort)"
noticed="$(awk '/^TARGETS=\(/ { list = 1; sub(/^TARGETS=\(/, "") }
  list { end = /\)/; gsub(/\)/, ""); for (i = 1; i <= NF; i++) print $i; if (end) exit }' \
  "$ROOT/scripts/release.sh" | sort)"
if [[ "$built" != "$noticed" ]]; then
  echo "nectar-release.yml builds other targets than scripts/release.sh writes the notices of:" \
    "${built//$'\n'/ } against ${noticed//$'\n'/ }" >&2
  errors=1
fi
((errors == 0)) || { echo "Release workflow check FAILED." >&2; exit 1; }
echo "Release workflow check passed."
