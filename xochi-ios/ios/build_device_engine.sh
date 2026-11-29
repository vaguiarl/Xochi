#!/bin/bash
# Size-optimized iPhone release engine for the shipped 2D/3D Compatibility game.
set -euo pipefail
project=$(cd "$(dirname "$0")/.." && pwd)
source "$project/ios/engine_dependencies.sh"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
cache="$project/ios/build/device-engine"
stage="$cache/engine"
archive="$stage/bin/libgodot.ios.template_release.arm64.a"
mkdir -p "$cache"
touch "$project/ios/build/.gdignore"
recipe=$(
  cd "$project"
  { shasum -a 256 ios/build_device_engine.sh ios/engine_dependencies.sh ios/patches/{physics-shape-registration,stream-texture-mips}.patch
    xcodebuild -version
    xcrun --sdk iphoneos --show-sdk-build-version
  } | shasum -a 256 | cut -d' ' -f1
)
if [ ! -s "$archive" ] || [ "$(cat "$cache/recipe" 2>/dev/null || true)" != "$recipe" ]; then
  prepare_godot_source "$project/ios/build/simulator-gpu" "$stage"
  (
    cd "$stage"
    "$SCONS_BIN" platform=ios target=template_release arch=arm64 simulator=no \
      APPLE_TOOLCHAIN_PATH="$DEVELOPER_DIR/Toolchains/XcodeDefault.xctoolchain" \
      APPLE_SDK_PATH="$DEVELOPER_DIR/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS.sdk" \
      metal=no vulkan=no opengl3=yes sdl=no disable_3d=no \
      debug_symbols=no optimize=size lto=thin modules_enabled_by_default=no \
      module_gdscript_enabled=yes module_godot_physics_2d_enabled=yes \
      module_text_server_adv_enabled=yes module_text_server_fb_enabled=yes module_freetype_enabled=yes \
      module_ogg_enabled=yes module_vorbis_enabled=yes module_webp_enabled=yes graphite=no \
      -j"${BUILD_JOBS:-6}"
  )
  xcrun lipo "$archive" -verify_arch arm64
  printf '%s\n' "$recipe" > "$cache/recipe.new"
  mv -f "$cache/recipe.new" "$cache/recipe"
fi
if [ "$#" -gt 0 ]; then
  cp "$archive" "$1"
fi
