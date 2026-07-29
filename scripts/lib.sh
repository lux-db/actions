#!/usr/bin/env bash

require_env() {
  local name="$1"
  if [[ -z "${!name:-}" ]]; then
    echo "Required environment variable $name is empty." >&2
    exit 2
  fi
}

version_at_least() {
  local current="${1#v}"
  local minimum="${2#v}"
  local current_pre=""
  local minimum_pre=""

  current="${current%%+*}"
  minimum="${minimum%%+*}"
  if [[ "$current" == *-* ]]; then
    current_pre="${current#*-}"
    current="${current%%-*}"
  fi
  if [[ "$minimum" == *-* ]]; then
    minimum_pre="${minimum#*-}"
    minimum="${minimum%%-*}"
  fi

  local current_major current_minor current_patch
  local minimum_major minimum_minor minimum_patch
  IFS=. read -r current_major current_minor current_patch <<<"$current"
  IFS=. read -r minimum_major minimum_minor minimum_patch <<<"$minimum"
  for part in \
    "$current_major" "$current_minor" "$current_patch" \
    "$minimum_major" "$minimum_minor" "$minimum_patch"; do
    [[ "$part" =~ ^[0-9]+$ ]] || return 1
  done

  if ((current_major != minimum_major)); then
    ((current_major > minimum_major))
    return
  fi
  if ((current_minor != minimum_minor)); then
    ((current_minor > minimum_minor))
    return
  fi
  if ((current_patch != minimum_patch)); then
    ((current_patch > minimum_patch))
    return
  fi

  # A prerelease does not satisfy the same stable minimum.
  if [[ -n "$current_pre" && -z "$minimum_pre" ]]; then
    return 1
  fi
  return 0
}

require_cli_version() {
  local minimum="$1"
  local output
  output="$(lux --version)"
  if [[ ! "$output" =~ ([0-9]+\.[0-9]+\.[0-9]+([+-][0-9A-Za-z.-]+)?) ]]; then
    echo "Could not determine the Lux CLI version from: $output" >&2
    exit 2
  fi
  local installed="${BASH_REMATCH[1]}"
  if ! version_at_least "$installed" "$minimum"; then
    echo "Lux CLI $minimum or newer is required; installed version is $installed." >&2
    exit 2
  fi
}

require_bool() {
  local name="$1"
  local value="${!name:-}"
  if [[ "$value" != "true" && "$value" != "false" ]]; then
    echo "$name must be either true or false; received '$value'." >&2
    exit 2
  fi
}
