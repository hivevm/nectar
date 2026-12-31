#!/usr/bin/env bash
#
# Self-test of the release workflow check, .github/scripts/check-release-workflow.sh.
#
# Each case copies the four files the check reads into a fixture root, breaks one rule in the copy,
# runs the check there with --root, and asserts the exit code and the line that names the rule. The
# unbroken copy passes, so the cases follow the files as they stand.
#
# Verifies: OPS-release-archives-attested, OPS-crate-notices-by-cargo-about
#
# Usage:
#     .github/scripts/test-check-release-workflow.sh
# Exit code 0 when every case passes, 1 otherwise.

set -uo pipefail

# shellcheck source-path=SCRIPTDIR source=../../scripts/lib/selftest.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../scripts/lib/selftest.sh"
CHECK="$ROOT/.github/scripts/check-release-workflow.sh"
FILES=(.github/workflows/nectar-release.yml .github/workflows/checks.yml .devcontainer/setup.sh
  scripts/release.sh)

# copy <name> [<file> <sed script>] — a fixture root with the files the check reads, <file> edited
# by <sed script> where one is given; the edit must change the file. Printed as its path.
copy() {
  local dir="$work/$1" f
  for f in "${FILES[@]}"; do
    mkdir -p "$dir/$(dirname "$f")"
    cp "$ROOT/$f" "$dir/$f"
  done
  if (($# == 3)); then
    sed -E "$3" "$dir/$2" > "$dir/$2.edited"
    if cmp -s "$dir/$2" "$dir/$2.edited"; then
      echo "copy: '$3' changes nothing in $2" >&2
      exit 1
    fi
    mv "$dir/$2.edited" "$dir/$2"
  fi
  echo "$dir"
}

# expect <case> <dir> <code> <needle> — the check on <dir> exits <code>, and its output holds
# <needle>.
expect() {
  local out code
  out="$(bash "$CHECK" --root "$2" 2>&1)"; code=$?
  check "$1: exit $code, wanted $3" test "$code" -eq "$3"
  check "$1: names '$4'" grep -qF -- "$4" <<< "$out"
}

RELEASE=.github/workflows/nectar-release.yml

expect "the files as they stand" "$(copy kept)" 0 "Release workflow check passed."

expect "the attest step on a tag" \
  "$(copy tag $RELEASE 's/attest-build-provenance@[0-9a-f]{40}/attest-build-provenance@v4/')" 1 \
  "does not attest the archives"
expect "the attest step without id-token to write" \
  "$(copy token $RELEASE '/^ +id-token: write/d')" 1 "does not attest the archives"
expect "the attest step without attestations to write" \
  "$(copy store $RELEASE '/^ +attestations: write/d')" 1 "does not attest the archives"
# shellcheck disable=SC2016  # $a is sed's command to append after the last line, not a variable
expect "the attest step outside the last job" \
  "$(copy last $RELEASE 's/^  release:$/  publish:/; $a\  release:\n    runs-on: ubuntu-22.04')" 1 \
  "does not attest the archives"
expect "the attest step on other archives" \
  "$(copy subject $RELEASE 's|subject-path: "dist/nectar-\*"|subject-path: "dist/*.zip"|')" 1 \
  "does not attest the archives"

expect "a Linux target on ubuntu-latest" \
  "$(copy runner $RELEASE 's/os: ubuntu-22\.04$/os: ubuntu-latest/')" 1 \
  "x86_64-unknown-linux-gnu ubuntu-latest"
expect "the arm Linux target on another release of Ubuntu" \
  "$(copy arm $RELEASE 's/os: ubuntu-22\.04-arm$/os: ubuntu-24.04-arm/')" 1 \
  "aarch64-unknown-linux-gnu ubuntu-24.04-arm"
expect "a Linux target on a larger runner of the same release" \
  "$(copy large $RELEASE 's/os: ubuntu-22\.04$/os: ubuntu-22.04-large/')" 1 \
  "x86_64-unknown-linux-gnu ubuntu-22.04-large"

expect "checks.yml on another cargo-about" \
  "$(copy about .github/workflows/checks.yml 's/cargo-about@[0-9.]+/cargo-about@0.0.1/')" 1 \
  "do not install one version of cargo-about"
expect "nectar-release.yml on another cargo-about" \
  "$(copy release-about $RELEASE 's/cargo-about@[0-9.]+/cargo-about@0.0.1/')" 1 \
  "do not install one version of cargo-about"
expect "the Dev Container without cargo-about" \
  "$(copy setup .devcontainer/setup.sh '/^CARGO_ABOUT_VERSION=/d')" 1 \
  "do not install one version of cargo-about"

expect "the build job without a current bash" \
  "$(copy bash $RELEASE '/^ +run: brew install bash$/d')" 1 \
  "runs a script on macOS before it installs a current bash"
expect "the current bash installed after the script" \
  "$(copy late $RELEASE '/^ +run: brew install bash$/d
    s/^( +run: bash scripts\/release\.sh package .*)$/\1\n      - run: brew install bash/')" 1 \
  "runs a script on macOS before it installs a current bash"

expect "a built target without notices" \
  "$(copy targets scripts/release.sh \
    's/^  aarch64-apple-darwin x86_64-pc-windows-msvc\)/  aarch64-apple-darwin)/')" 1 \
  "builds other targets than scripts/release.sh writes the notices of"

summary "Release workflow check self-test"
