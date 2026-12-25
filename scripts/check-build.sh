#!/usr/bin/env bash
#
# Builds, tests and lints Nectar (OPS-nuc-gates-linux-platforms-report).
#
# The one script behind the Build, Test & Run section of README.md: nuc gate runs it by its table
# in nuc.toml before a push, in CI too, and .github/workflows/platforms.yml runs it on macOS and
# Windows. Every
# step runs even after an earlier one fails, so a single run reports everything that is wrong.
#
# - rustfmt and Clippy, with every warning denied, rustc's dead_code lint among them;
# - the tests of the workspace, but the timed ones, which scripts/check-timed.sh runs alone;
# - a build of the user guide in docs/guide, which has to succeed where Graphviz and PlantUML
#   are missing: their blocks stay code and are reported as warnings;
# - a build of nectar-wasm-link for wasm32-unknown-unknown, which links the core, the renderers
#   and the railroad and rough engines into one module (Verifies: G-8, ENG-textmate-native-only), so
#   nothing that cannot run in a browser creeps in, nectar-textmate included, which runs on native
#   hosts only, and a link error, such as a second getrandom backend, fails it; the target comes
#   with the toolchain set-up, and the profile wasm-link keeps the build short;
# - cargo-deny against deny.toml: licences compatible with BSD-3-Clause only, the exception
#   deny.toml names aside; the sources of every crate; and none of the technology crates
#   ARCH-core-owns-its-ports keeps out of the core and the renderers. Advisories
#   are not part of the gate.
#
# Needs cargo with the wasm32-unknown-unknown target, and cargo-deny, on PATH. The Dev Container
# installs them (its Rust feature and .devcontainer/setup.sh); elsewhere a missing cargo-deny is
# an error, since no other gate holds the licences.
#
# Usage:
#     scripts/check-build.sh        (or: bash scripts/check-build.sh)
# Exit code 0 when every step passes, 1 otherwise.

set -uo pipefail

# shellcheck source-path=SCRIPTDIR source=../.agents/lib/bash.sh
source "$(dirname "${BASH_SOURCE[0]}")/../.agents/lib/bash.sh"

# shellcheck source-path=SCRIPTDIR source=../.agents/lib/root.sh
source "$(dirname "${BASH_SOURCE[0]}")/../.agents/lib/root.sh"
usage="scripts/check-build.sh [--root <dir>]"
enter_root "${BASH_SOURCE[0]}" "$usage" "$@"
set -- "${ARGS[@]}"
rest_args "${BASH_SOURCE[0]}" "$usage" 0 "$@"

failed=()

# step <label> <command...> — run one step, recording a failure without aborting the run.
step() {
  local label="$1"
  shift
  printf '\n--> %s\n' "$label"
  "$@" || failed+=("$label")
}

# build_guide — the guide, by the nectar the tests use; scripts/check-epub.sh says why.
build_guide() {
  cargo build --quiet --workspace --tests \
    && target/debug/nectar -C docs/guide build --output "$ROOT/target/guide"
}

step "Formatting" cargo fmt --all --check
step "Clippy" cargo clippy --workspace --all-targets -- -D warnings
step "Tests" cargo test --workspace
step "Guide build" build_guide
step "WebAssembly" cargo build --quiet --profile wasm-link --target wasm32-unknown-unknown \
  -p nectar-wasm-link
step "Dependencies" cargo deny --all-features check licenses bans sources

printf '\n'
if ((${#failed[@]})); then
  echo "Build FAILED:" >&2
  printf '  - %s\n' "${failed[@]}" >&2
  exit 1
fi
echo "Build passed."
