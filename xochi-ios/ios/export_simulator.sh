#!/bin/bash
# Export Salta with the arm64 simulator EGL/Metal layer and its matching GLES library.
set -euo pipefail
cd "$(dirname "$0")/.."
source "$PWD/ios/simulator_dependencies.sh"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
cache="$PWD/ios/build/simulator-gpu"
library="${GODOT_SIMULATOR_ARM64_LIBRARY:-$cache/libgodot-angle-arm64.a}"
mkdir -p "$cache"
touch ios/build/.gdignore
# An older cached ANGLE engine advertises ASTC but cannot upload it.
astc_marker='Xochi simulator: decoding ASTC before ANGLE upload.'
if [ -z "${GODOT_SIMULATOR_ARM64_LIBRARY:-}" ]; then
  if [ ! -f "$library" ] || [ ! -f "$cache/libgodot-angle-arm64.recipe" ] ||
     [ "$(cat "$cache/libgodot-angle-arm64.recipe")" != "$(./ios/build_simulator_engine.sh --fingerprint)" ]; then
    ./ios/build_simulator_engine.sh
  fi
elif [ ! -f "$library" ]; then
  echo "Simulator library not found: $library" >&2
  exit 1
fi
tmp=$(mktemp -d "$cache/export.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
xcrun lipo "$library" -verify_arch arm64
if [ "$(xcrun lipo -archs "$library")" != arm64 ]; then
  xcrun lipo "$library" -thin arm64 -output "$tmp/arm64.a"
  library="$tmp/arm64.a"
fi
if ! xcrun ar -t "$library" | grep -Fx 'camera_3d.ios.template_debug.arm64.simulator.o' >/dev/null; then
  echo 'The simulator archive lacks Camera3D. Run ios/build_simulator_engine.sh.' >&2
  exit 1
fi
if ! xcrun ar -t "$library" | grep -Fx 'image_compress_astcenc.ios.template_debug.arm64.simulator.o' >/dev/null ||
   ! LC_ALL=C grep -aFq "$astc_marker" "$library"; then
  echo 'The simulator archive needs the ASTC decoder and ANGLE upload fix. Run ios/build_simulator_engine.sh.' >&2
  exit 1
fi
xcrun ar -p "$library" display_layer_ios.ios.template_debug.arm64.simulator.o > "$tmp/layer.o"
if ! xcrun nm -u "$tmp/layer.o" | grep -Fx '_eglCreateWindowSurface' >/dev/null; then
  echo 'The simulator archive lacks the ANGLE window layer. Run ios/build_simulator_engine.sh.' >&2
  exit 1
fi

# This package is ANGLE c053bf85793b, built by EdgeFirstAI for Apple Silicon.
# Pin both the download and the source license included with the simulator app.
angle_version=v2.1.28252
angle_zip="$cache/angle-xcframeworks-$angle_version.zip"
fetch_simulator_dependency "https://github.com/EdgeFirstAI/angle-package/releases/download/$angle_version/angle-xcframeworks-$angle_version.zip" \
  "$angle_zip" 59e4b1f68956c92441cde4dca0e9eb1a835bbccd107cefdd1d3d3d60e27410be
fetch_simulator_dependency "https://raw.githubusercontent.com/google/angle/c053bf85793b/LICENSE" \
  "$cache/ANGLE-LICENSE.txt" bf4da21bd20bcfb5b60b7ecc67fa864a79be049e21d6178076887f178dd6c71a
frameworks="$cache/Frameworks"
mkdir -p "$frameworks"
for name in EGL GLESv2; do
  slice="dist/$name.xcframework/ios-arm64-simulator/lib$name.framework"
  unzip -oq "$angle_zip" "$slice/*" -d "$tmp"
  rsync -a --exclude '._*' "$tmp/$slice/" "$frameworks/lib$name.framework/"
done

./ios/export_project.sh debug ios/build/simulator/Xochi
engine=ios/build/simulator/Xochi.xcframework/ios-arm64_x86_64-simulator/libgodot.a
case " $(xcrun lipo -archs "$engine") " in
  " arm64 ") cp "$library" "$tmp/universal.a" ;;
  *" arm64 "*) xcrun lipo "$engine" -replace arm64 "$library" -output "$tmp/universal.a" ;;
  *) xcrun lipo -create "$engine" "$library" -output "$tmp/universal.a" ;;
esac
mv "$tmp/universal.a" "$engine"
export_dir=ios/build/SimulatorDerivedData
# Put ANGLE first so each Godot gl* import binds to its Metal-backed library.
xcodebuild -project ios/build/simulator/Xochi.xcodeproj -scheme Xochi -configuration Debug \
  -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' -derivedDataPath "$export_dir" \
  CODE_SIGNING_ALLOWED=NO ARCHS=arm64 ONLY_ACTIVE_ARCH=YES \
  "OTHER_LDFLAGS=\$(inherited) -F\"$frameworks\" -framework libGLESv2 -framework libEGL" build
app="$export_dir/Build/Products/Debug-iphonesimulator/Xochi.app"
mkdir -p "$app/Frameworks"
for name in EGL GLESv2; do
  rsync -a "$frameworks/lib$name.framework/" "$app/Frameworks/lib$name.framework/"
done
cp "$cache/ANGLE-LICENSE.txt" "$app/"
if ! xcrun nm -m -u "$app/Xochi" | grep -F '_glBindFramebuffer (from libGLESv2)' >/dev/null; then
  echo 'The simulator executable did not bind its framebuffer to ANGLE.' >&2
  exit 1
fi
printf 'Unsigned arm64 simulator app: %s/%s\n' "$PWD" "$app"
