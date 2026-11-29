#!/bin/bash
# Export a version-matched native Xcode project; signing is configured in Xcode afterwards.
set -euo pipefail
cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
mode="${1:-debug}"
output="${2:-ios/build/Xochi}"
target="$mode"
case "$target" in
  simulator) mode=debug ;;
  debug|release) ;;
  *) echo 'Usage: export_project.sh [debug|release|simulator] [output/project-name]' >&2; exit 2 ;;
esac
mkdir -p ios/build "$(dirname "$output")"
touch ios/build/.gdignore
if ! mkdir ios/build/.export-lock 2>/dev/null; then
  echo 'Another Godot export is active; wait until it finishes.' >&2
  exit 1
fi
backup="$(mktemp ios/build/export-presets.XXXXXX)"
cp export_presets.cfg "$backup"
cleanup() { cp "$backup" export_presets.cfg; unlink "$backup"; rmdir ios/build/.export-lock; }
trap cleanup EXIT
# Godot requires a nonempty team even for an unsigned project; no account is inferred.
python3 - "$target" <<'PY'
import sys
p='export_presets.cfg'
s=open(p).read().replace('application/app_store_team_id=""', 'application/app_store_team_id="UNSIGNED"')
if sys.argv[1] == "simulator":
    s=s.replace('[preset.0]', '[preset.0]\ncustom_features="xochi_simulator"', 1)
open(p,'w').write(s)
PY
"${GODOT_BIN:-/opt/homebrew/bin/godot}" --headless --path . "--export-$mode" iOS "$output.zip"
if [ "$mode" = release ]; then
  ./ios/build_device_engine.sh "$output.xcframework/ios-arm64/libgodot.a"
fi
python3 ios/prepare_xcode.py "$output.xcodeproj" "$output" "$mode"
printf 'Exported %s project: %s.xcodeproj\n' "$mode" "$output"
