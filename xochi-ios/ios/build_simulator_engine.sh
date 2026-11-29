#!/bin/bash
# Build Salta's 3D simulator slice in a private copy of Godot 4.7-stable.
set -euo pipefail
project=$(cd "$(dirname "$0")/.." && pwd)
# Detect older archives when a simulator patch or build flag changes.
recipe=$(cd "$project" && shasum -a 256 ios/build_simulator_engine.sh ios/patches/simulator-{angle,astc}.patch | shasum -a 256 | cut -d' ' -f1)
if [ "${1:-}" = --fingerprint ]; then
  printf '%s\n' "$recipe"
  exit 0
fi
source "$project/ios/simulator_dependencies.sh"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
cache="$project/ios/build/simulator-gpu"
stage="$cache/engine"
commit=5b4e0cb0fd279832bbdd69fed5354d4e5ad26f88
mkdir -p "$stage"
touch "$project/ios/build/.gdignore"

if [ -n "${GODOT_SOURCE:-}" ]; then
  upstream=$(cd "$GODOT_SOURCE" && pwd)
else
  upstream="$cache/godot-$commit"
  if [ ! -f "$upstream/SConstruct" ]; then
    fetch_simulator_dependency "https://codeload.github.com/godotengine/godot/tar.gz/$commit" \
      "$cache/godot-$commit.tar.gz" b3d705612228c09083d55a89ed3ea7381e6181387ecfdb74fd5cf9733b28eee6
    unpack=$(mktemp -d "$cache/upstream.XXXXXX")
    tar -xzf "$cache/godot-$commit.tar.gz" -C "$unpack"
    mv "$unpack/godot-$commit" "$upstream"
    rmdir "$unpack"
  fi
fi
if [ ! -f "$upstream/SConstruct" ] || [ "$upstream" = "$stage" ]; then
  echo "GODOT_SOURCE must identify an unmodified Godot 4.7-stable checkout." >&2
  exit 1
fi
# A source checkout can have a multi-gigabyte native build. Keep that build and
# its SCons state outside our simulator copy.
rsync -a --exclude '/bin/' --exclude '/.git/' --exclude '.sconsign*' --exclude '__pycache__/' "$upstream/" "$stage/"
rm -f "$stage/platform/ios/xochi_angle_layer.inc"
patch -s -f -p1 -d "$stage" < "$project/ios/patches/simulator-angle.patch"
patch -s -f -p1 -d "$stage" < "$project/ios/patches/simulator-astc.patch"

if [ -z "${SCONS_BIN:-}" ]; then
  SCONS_BIN="$cache/tooling/bin/scons"
  if [ ! -x "$SCONS_BIN" ]; then
    python3 -m venv "$cache/tooling"
    printf '%s\n' 'scons==4.11.1 --hash=sha256:454cef364348053422696e3d2ecb4fa593c96a624f955842eaaea64f95c8d11d' | \
      "$cache/tooling/bin/pip" install --disable-pip-version-check --only-binary=:all: --require-hashes -r /dev/stdin
  fi
fi
cd "$stage"
"$SCONS_BIN" \
  platform=ios target=template_debug arch=arm64 simulator=yes \
  APPLE_TOOLCHAIN_PATH="$DEVELOPER_DIR/Toolchains/XcodeDefault.xctoolchain" \
  APPLE_SDK_PATH="$DEVELOPER_DIR/Platforms/iPhoneSimulator.platform/Developer/SDKs/iPhoneSimulator.sdk" \
  metal=no vulkan=no opengl3=yes sdl=no disable_3d=no \
  debug_symbols=no optimize=none lto=none modules_enabled_by_default=no \
  module_gdscript_enabled=yes module_godot_physics_2d_enabled=yes \
  module_text_server_fb_enabled=yes module_freetype_enabled=yes \
  module_ogg_enabled=yes module_vorbis_enabled=yes module_webp_enabled=yes module_astcenc_enabled=yes \
  -j"${BUILD_JOBS:-6}"
archive="bin/libgodot.ios.template_debug.arm64.simulator.a"
xcrun lipo "$archive" -verify_arch arm64
xcrun ar -t "$archive" | grep -Fx 'camera_3d.ios.template_debug.arm64.simulator.o' >/dev/null
cp "$archive" "$cache/libgodot-angle-arm64.a.new"
mv -f "$cache/libgodot-angle-arm64.a.new" "$cache/libgodot-angle-arm64.a"
printf '%s\n' "$recipe" > "$cache/libgodot-angle-arm64.recipe"
printf 'Simulator engine: %s/libgodot-angle-arm64.a\n' "$cache"
