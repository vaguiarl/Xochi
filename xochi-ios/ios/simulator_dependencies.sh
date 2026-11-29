#!/bin/bash
# Shared by the arm64 simulator build and exporter. Files stay in ios/build.
fetch_simulator_dependency() (
  set -euo pipefail
  local url="$1" destination="$2" expected="$3" download
  if [ -f "$destination" ] && [ "$(shasum -a 256 "$destination" | cut -c1-64)" = "$expected" ]; then
    return
  fi
  download=$(mktemp "$destination.XXXXXX")
  trap 'rm -f "$download"' EXIT
  curl --fail --silent --show-error --location --retry 2 "$url" -o "$download"
  if [ "$(shasum -a 256 "$download" | cut -c1-64)" != "$expected" ]; then
    echo "Unexpected SHA-256 for $url" >&2
    exit 1
  fi
  mv -f "$download" "$destination"
)
