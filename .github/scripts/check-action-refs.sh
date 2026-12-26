#!/usr/bin/env bash
#
# Check: the workflows reference every action by its full commit SHA, as the project decided. It is
# nuc's port of the action references sensor run with '--require sha', which fails on a reference
# on a tag; nuc's own tests hold its forms. Before it, the check fails where .github/dependabot.yml
# holds no update of the ecosystem github-actions, since without one the pins age unseen; nuc's
# sensor does not read that file under '--require sha'. A failure there stops the check before nuc
# runs, so a reference on a tag shows on the next run. .github/scripts/test-check-action-refs.sh
# holds both.
#
# Verifies: SEC-actions-pinned-by-sha
#
#     .github/scripts/check-action-refs.sh [--root <dir>]
# Needs nuc on PATH.
# Exit code 0 when every reference is a full commit SHA and Dependabot updates the actions, 1
# otherwise, and 2 on an argument it does not read.

set -uo pipefail

# shellcheck source-path=SCRIPTDIR source=../../.agents/lib/bash.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../.agents/lib/bash.sh"

# shellcheck source-path=SCRIPTDIR source=../../.agents/lib/root.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../.agents/lib/root.sh"
usage=".github/scripts/check-action-refs.sh [--root <dir>]"
enter_root "${BASH_SOURCE[0]}" "$usage" "$@"
rest_args "${BASH_SOURCE[0]}" "$usage" 0 "${ARGS[@]}"

# An update of the actions is a line 'package-ecosystem: github-actions', the value quoted or not;
# a line commented out is none.
dependabot=".github/dependabot.yml"
if [[ ! -f "$dependabot" ]]; then
  echo "Action references check: $dependabot is missing, so no update raises a pinned action." >&2
  exit 1
fi
if ! grep -qE "^[[:space:]]*(-[[:space:]]+)?package-ecosystem:[[:space:]]*[\"']?github-actions[\"']?[[:space:]]*(#.*)?\$" \
  "$dependabot"; then
  echo "Action references check: $dependabot holds no update of the ecosystem github-actions," \
    "so no update raises a pinned action." >&2
  exit 1
fi

exec nuc sense action-refs --repo "$ROOT" --require sha
