#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/lux-actions-smoke.XXXXXX")"
FAKE_BIN="$TEST_ROOT/bin"
FAKE_LOG="$TEST_ROOT/lux.log"
mkdir -p "$FAKE_BIN"

cleanup() {
  rm -rf "$TEST_ROOT"
}
trap cleanup EXIT

cat >"$FAKE_BIN/lux" <<'FAKE'
#!/usr/bin/env bash
set -euo pipefail
{
  printf 'CALL'
  for arg in "$@"; do
    printf '\t%s' "$arg"
  done
  printf '\n'
} >>"$LUX_FAKE_LOG"
if [[ "${1:-}" == "--version" ]]; then
  printf 'lux %s\n' "${LUX_FAKE_VERSION:-0.27.0}"
fi
FAKE
chmod +x "$FAKE_BIN/lux"

export PATH="$FAKE_BIN:$PATH"
export LUX_FAKE_LOG="$FAKE_LOG"
export LUX_TOKEN="lux_test_secret_that_must_not_reach_argv"
export LUX_ACTION_MIN_CLI_VERSION="0.27.0"
export LUX_ACTION_MIGRATIONS_DIR="db/migrations with spaces"
export LUX_ACTION_PROJECT="prod'; touch $TEST_ROOT/injected; #"

assert_log_line() {
  local expected="$1"
  grep -Fqx "$expected" "$FAKE_LOG" || {
    echo "Missing expected fake Lux call: $expected" >&2
    printf '%s\n' "Actual calls:" >&2
    cat "$FAKE_LOG" >&2
    exit 1
  }
}

assert_log_missing() {
  local unexpected="$1"
  if grep -Fq "$unexpected" "$FAKE_LOG"; then
    echo "Unexpected value appeared in fake Lux calls: $unexpected" >&2
    cat "$FAKE_LOG" >&2
    exit 1
  fi
}

: >"$FAKE_LOG"
bash "$REPO_ROOT/scripts/run-migrate.sh"
assert_log_line $'CALL\tlogin'
assert_log_line $'CALL\tmigrate\tplan\t'"$LUX_ACTION_PROJECT"$'\t--dir\t'"$LUX_ACTION_MIGRATIONS_DIR"
assert_log_line $'CALL\tmigrate\trun\t'"$LUX_ACTION_PROJECT"$'\t--dir\t'"$LUX_ACTION_MIGRATIONS_DIR"
[[ ! -e "$TEST_ROOT/injected" ]]
assert_log_missing "$LUX_TOKEN"

: >"$FAKE_LOG"
export LUX_ACTION_CHECK="true"
bash "$REPO_ROOT/scripts/run-migrate-status.sh"
assert_log_line $'CALL\tmigrate\tstatus\t'"$LUX_ACTION_PROJECT"$'\t--dir\t'"$LUX_ACTION_MIGRATIONS_DIR"$'\t--check'

: >"$FAKE_LOG"
bash "$REPO_ROOT/scripts/run-migrate-plan.sh"
assert_log_line $'CALL\tmigrate\tplan\t'"$LUX_ACTION_PROJECT"$'\t--dir\t'"$LUX_ACTION_MIGRATIONS_DIR"

: >"$FAKE_LOG"
export LUX_ACTION_APP_ID="ios production"
bash "$REPO_ROOT/scripts/run-push-status.sh"
assert_log_line $'CALL\tpush\tstatus\t'"$LUX_ACTION_PROJECT"$'\t--app-id\t'"$LUX_ACTION_APP_ID"$'\t--output\tjson\t--check'

: >"$FAKE_LOG"
export LUX_ACTION_CHECK="false"
bash "$REPO_ROOT/scripts/run-push-status.sh"
assert_log_line $'CALL\tpush\tstatus\t'"$LUX_ACTION_PROJECT"$'\t--app-id\t'"$LUX_ACTION_APP_ID"$'\t--output\tjson'
assert_log_missing $'\t--check'

: >"$FAKE_LOG"
export LUX_FAKE_VERSION="0.26.2"
if bash "$REPO_ROOT/scripts/run-migrate-plan.sh"; then
  echo "CLI 0.26.2 unexpectedly passed the 0.27.0 minimum." >&2
  exit 1
fi
assert_log_missing $'CALL\tlogin'

: >"$FAKE_LOG"
export LUX_FAKE_VERSION="0.27.0-beta.1"
if bash "$REPO_ROOT/scripts/run-migrate-plan.sh"; then
  echo "CLI 0.27.0 prerelease unexpectedly satisfied the stable minimum." >&2
  exit 1
fi

unset LUX_FAKE_VERSION
if LUX_ACTION_VERSION="0.27.0'; touch $TEST_ROOT/setup-injected; #" \
  bash "$REPO_ROOT/scripts/run-setup.sh"; then
  echo "Invalid setup version unexpectedly succeeded." >&2
  exit 1
fi
[[ ! -e "$TEST_ROOT/setup-injected" ]]

echo "Lux Actions smoke tests passed"
