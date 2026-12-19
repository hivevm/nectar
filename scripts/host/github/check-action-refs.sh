#!/usr/bin/env bash
#
# Check: the workflows reference every action by its full commit SHA, as the project decided. It is
# the action references sensor run with '--require sha', whose header says what fails; its
# self-test scripts/host/github/test-sensor-action-refs.sh holds both forms.
#
# Verifies: SEC-actions-pinned-by-sha
#
#     scripts/host/github/check-action-refs.sh [--root <dir>]
# Exit code 0 when every reference is a full commit SHA, 1 otherwise, and 2 on an argument it does
# not read.

set -uo pipefail

# shellcheck source-path=SCRIPTDIR source=../../lib/bash.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/bash.sh"

# shellcheck source-path=SCRIPTDIR source=../../lib/root.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/root.sh"
usage="scripts/host/github/check-action-refs.sh [--root <dir>]"
enter_root "${BASH_SOURCE[0]}" "$usage" "$@"
rest_args "${BASH_SOURCE[0]}" "$usage" 0 "${ARGS[@]}"

exec bash "$(dirname "${BASH_SOURCE[0]}")/sensor-action-refs.sh" --root "$ROOT" --require sha
