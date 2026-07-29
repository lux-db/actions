#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib.sh
source "$SCRIPT_DIR/lib.sh"

require_env LUX_TOKEN
require_env LUX_ACTION_PROJECT
require_env LUX_ACTION_MIGRATIONS_DIR
require_cli_version "${LUX_ACTION_MIN_CLI_VERSION:-0.27.0}"

lux login
lux migrate plan "$LUX_ACTION_PROJECT" --dir "$LUX_ACTION_MIGRATIONS_DIR"
lux migrate run "$LUX_ACTION_PROJECT" --dir "$LUX_ACTION_MIGRATIONS_DIR"
