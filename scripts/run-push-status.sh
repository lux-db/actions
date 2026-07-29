#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib.sh
source "$SCRIPT_DIR/lib.sh"

require_env LUX_TOKEN
require_env LUX_ACTION_PROJECT
require_env LUX_ACTION_APP_ID
require_bool LUX_ACTION_CHECK
require_cli_version "${LUX_ACTION_MIN_CLI_VERSION:-0.27.0}"

lux login
args=(
  push status "$LUX_ACTION_PROJECT"
  --app-id "$LUX_ACTION_APP_ID"
  --output json
)
if [[ "$LUX_ACTION_CHECK" == "true" ]]; then
  args+=(--check)
fi
lux "${args[@]}"
