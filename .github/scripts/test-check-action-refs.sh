#!/usr/bin/env bash
#
# Self-test of the action references check, .github/scripts/check-action-refs.sh.
#
# Each case writes a fixture repository with one workflow and a .github/dependabot.yml, runs the
# check on it with --root, and asserts the exit code and a line the reviewer would read. The check
# fails where Dependabot holds no update of the actions, before it asks nuc; a workflow on a tag
# fails by nuc's sensor, which needs nuc on PATH, as nuc gate has it.
#
# Verifies: SEC-actions-pinned-by-sha
# Inputs: .github/scripts/check-action-refs.sh .agents/lib/
#
# Usage:
#     .github/scripts/test-check-action-refs.sh
# Exit code 0 when every case passes, 1 otherwise.

set -uo pipefail

# shellcheck source-path=SCRIPTDIR source=../../.agents/lib/selftest.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../.agents/lib/selftest.sh"
CHECK="$ROOT/.github/scripts/check-action-refs.sh"

PINNED="actions/checkout@08eba0b27e820071cde6df949e0beb9ba4906955 # v4.3.0"

# repo <name> <uses> [<dependabot.yml>] — a fixture repository whose one workflow uses <uses>,
# with the dependabot.yml given, or none where it is left out, and the nuc.toml nuc reads first.
# Printed as its path.
repo() {
  local dir="$work/$1"
  mkdir -p "$dir/.github/workflows"
  printf 'on: push\njobs:\n  a:\n    runs-on: ubuntu-latest\n    steps:\n      - uses: %s\n' \
    "$2" > "$dir/.github/workflows/a.yml"
  (($# < 3)) || printf '%s\n' "$3" > "$dir/.github/dependabot.yml"
  printf 'minimum = "0.13.0"\nrules = []\n' > "$dir/nuc.toml"
  git -C "$dir" init -q && git -C "$dir" add -A
  fixture "$dir"
  echo "$dir"
}

# expect <case> <dir> <code> [<needle>] — the check on <dir> exits <code>, and its output holds
# <needle> where one is given.
expect() {
  local out code
  out="$(bash "$CHECK" --root "$2" 2>&1)"; code=$?
  check "$1: exit $code, wanted $3" test "$code" -eq "$3"
  [[ -z "${4:-}" ]] || check "$1: names '$4'" grep -qF -- "$4" <<< "$out"
}

UPDATES=$'version: 2\nupdates:\n  - package-ecosystem: github-actions\n    directory: /\n    schedule:\n      interval: weekly'

d="$(repo none "$PINNED")"
expect "no dependabot.yml" "$d" 1 ".github/dependabot.yml is missing"

d="$(repo other "$PINNED" $'version: 2\nupdates:\n  - package-ecosystem: devcontainers\n    directory: /')"
expect "updates of another ecosystem only" "$d" 1 "holds no update of the ecosystem github-actions"

d="$(repo commented "$PINNED" $'version: 2\nupdates:\n  # - package-ecosystem: github-actions\n  - package-ecosystem: cargo\n    directory: /')"
expect "the update of the actions commented out" "$d" 1 "holds no update of the ecosystem github-actions"

d="$(repo quoted "$PINNED" $'version: 2\nupdates:\n  - package-ecosystem: "github-actions"  # the pins\n    directory: /')"
expect "the ecosystem quoted, with a comment" "$d" 0

d="$(repo pinned "$PINNED" "$UPDATES")"
expect "every action on a commit SHA, Dependabot updating them" "$d" 0 "every reference is in the decided form"

d="$(repo tagged "actions/checkout@v4" "$UPDATES")"
expect "an action on a major tag" "$d" 1 "'actions/checkout@v4' is on a major tag"

summary "Action references check self-test"
