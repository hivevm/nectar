#!/usr/bin/env bash
#
# Check: the workflows reference every action by its full commit SHA, as the project decided. It is
# nuc's port of the action references sensor run with '--require sha', which fails on a reference
# on a tag; nuc's own tests hold its forms.
#
# Verifies: SEC-actions-pinned-by-sha
#
#     .github/scripts/check-action-refs.sh [--root <dir>]
# Needs nuc on PATH.
# Exit code 0 when every reference is a full commit SHA, 1 otherwise, and 2 on an argument it does
# not read.

set -uo pipefail

# shellcheck source-path=SCRIPTDIR source=../../.agents/lib/bash.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../.agents/lib/bash.sh"

# shellcheck source-path=SCRIPTDIR source=../../.agents/lib/root.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../.agents/lib/root.sh"
usage=".github/scripts/check-action-refs.sh [--root <dir>]"
enter_root "${BASH_SOURCE[0]}" "$usage" "$@"
rest_args "${BASH_SOURCE[0]}" "$usage" 0 "${ARGS[@]}"

exec nuc sense action-refs --repo "$ROOT" --require sha
