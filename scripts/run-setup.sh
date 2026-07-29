#!/usr/bin/env bash
set -euo pipefail

VERSION="${LUX_ACTION_VERSION:-latest}"
if [[ "$VERSION" == "latest" || -z "$VERSION" ]]; then
  # The official installer resolves the newest cli-v* release.
  install_dir="$(mktemp -d "${RUNNER_TEMP:-/tmp}/lux-cli-install.XXXXXX")"
  trap 'rm -rf "$install_dir"' EXIT
  curl --proto '=https' --tlsv1.2 -fsSL \
    https://luxdb.dev/install.sh \
    -o "$install_dir/install.sh"
  sh "$install_dir/install.sh"
else
  if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+([+-][0-9A-Za-z.-]+)?$ ]]; then
    echo "Invalid Lux CLI version '$VERSION'. Expected a version such as 0.27.0." >&2
    exit 2
  fi
  case "$(uname -s)-$(uname -m)" in
    Linux-x86_64) ARTIFACT=lux-cli-linux-x86_64 ;;
    Linux-aarch64) ARTIFACT=lux-cli-linux-arm64 ;;
    Darwin-arm64) ARTIFACT=lux-cli-macos-arm64 ;;
    *)
      echo "Unsupported runner: $(uname -s)-$(uname -m)" >&2
      exit 1
      ;;
  esac

  install_root="${RUNNER_TEMP:-/tmp}/lux-cli-${VERSION}"
  archive_dir="$(mktemp -d "${RUNNER_TEMP:-/tmp}/lux-cli-archive.XXXXXX")"
  trap 'rm -rf "$archive_dir"' EXIT
  url="https://github.com/lux-db/lux/releases/download/cli-v${VERSION}/${ARTIFACT}.tar.gz"
  echo "Downloading Lux CLI $VERSION"
  curl --proto '=https' --tlsv1.2 -fsSL "$url" -o "$archive_dir/lux.tar.gz"
  tar -xzf "$archive_dir/lux.tar.gz" -C "$archive_dir"
  mkdir -p "$install_root"
  install -m 0755 "$archive_dir/$ARTIFACT" "$install_root/lux"
  echo "$install_root" >>"$GITHUB_PATH"
  export PATH="$install_root:$PATH"
fi

lux --version
