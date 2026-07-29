#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib.sh
source "$SCRIPT_DIR/lib.sh"

require_env LUX_TOKEN
require_env LUX_ACTION_PROJECT
require_env LUX_ACTION_MIGRATIONS_DIR
require_bool LUX_ACTION_CHECK
require_cli_version "${LUX_ACTION_MIN_CLI_VERSION:-0.27.0}"

lux login
args=(migrate status "$LUX_ACTION_PROJECT" --dir "$LUX_ACTION_MIGRATIONS_DIR")
if [[ "$LUX_ACTION_CHECK" == "true" ]]; then
  args+=(--check)
fi
lux "${args[@]}"
