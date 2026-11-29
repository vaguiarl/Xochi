#!/bin/bash
# Build Salta's 3D simulator slice in a private copy of Godot 4.7-stable.
set -euo pipefail
project=$(cd "$(dirname "$0")/.." && pwd)
# Detect older archives when a simulator patch or build flag changes.
recipe=$(cd "$project" && shasum -a 256 ios/build_simulator_engine.sh ios/engine_dependencies.sh ios/patches/simulator-{angle,astc}.patch ios/patches/{physics-shape-registration,stream-texture-mips}.patch | shasum -a 256 | cut -d' ' -f1)
if [ "${1:-}" = --fingerprint ]; then
  printf '%s\n' "$recipe"
  exit 0
fi
source "$project/ios/engine_dependencies.sh"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
cache="$project/ios/build/simulator-gpu"
stage="$cache/engine"
mkdir -p "$stage"
touch "$project/ios/build/.gdignore"

prepare_godot_source "$cache" "$stage"
rm -f "$stage/platform/ios/xochi_angle_layer.inc"
patch -s -f -p1 -d "$stage" < "$project/ios/patches/simulator-angle.patch"
patch -s -f -p1 -d "$stage" < "$project/ios/patches/simulator-astc.patch"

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
