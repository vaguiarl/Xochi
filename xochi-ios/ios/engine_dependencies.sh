#!/bin/bash
# Pinned downloads shared by both engine slices and the simulator exporter.
fetch_engine_dependency() (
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

prepare_godot_source() {
  local source_cache="$1" stage="$2" upstream unpack
  local commit=5b4e0cb0fd279832bbdd69fed5354d4e5ad26f88
  mkdir -p "$source_cache" "$stage"
  if [ -n "${GODOT_SOURCE:-}" ]; then
    upstream=$(cd "$GODOT_SOURCE" && pwd)
  else
    upstream="$source_cache/godot-$commit"
    if [ ! -f "$upstream/SConstruct" ]; then
      fetch_engine_dependency "https://codeload.github.com/godotengine/godot/tar.gz/$commit" \
        "$source_cache/godot-$commit.tar.gz" b3d705612228c09083d55a89ed3ea7381e6181387ecfdb74fd5cf9733b28eee6
      unpack=$(mktemp -d "$source_cache/upstream.XXXXXX")
      tar -xzf "$source_cache/godot-$commit.tar.gz" -C "$unpack"
      mv "$unpack/godot-$commit" "$upstream"
      rmdir "$unpack"
    fi
  fi
  if [ ! -f "$upstream/SConstruct" ] || [ "$upstream" = "$stage" ]; then
    echo "GODOT_SOURCE must identify an unmodified Godot 4.7-stable checkout." >&2
    exit 1
  fi
  # A source checkout can have a multi-gigabyte native build. Keep that build and
  # its SCons state outside our build copy.
  rsync -a --exclude '/bin/' --exclude '/.git/' --exclude '.sconsign*' --exclude '__pycache__/' "$upstream/" "$stage/"
  local patch_dir fix
  patch_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/patches" && pwd)
  for fix in physics-shape-registration stream-texture-mips; do
    patch -s -f -p1 -d "$stage" < "$patch_dir/$fix.patch" || return 1
  done
  if [ -z "${SCONS_BIN:-}" ]; then
    SCONS_BIN="$source_cache/tooling/bin/scons"
    if [ ! -x "$SCONS_BIN" ]; then
      python3 -m venv "$source_cache/tooling"
      printf '%s\n' 'scons==4.11.1 --hash=sha256:454cef364348053422696e3d2ecb4fa593c96a624f955842eaaea64f95c8d11d' | \
        "$source_cache/tooling/bin/pip" install --disable-pip-version-check --only-binary=:all: --require-hashes -r /dev/stdin
    fi
  fi
}
