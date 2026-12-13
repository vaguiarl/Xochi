#!/bin/bash
# Separate iOS simulator game with its own save. Never changes the TestFlight build.
set -euo pipefail
cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
export XOCHI_SIMULATOR_APP="$PWD/ios/build/JadeFirst.app"
if [[ ! -f "$XOCHI_SIMULATOR_APP/Xochi.pck" ]] || [[ -n "$(find scripts assets ios/preview_jade.py project.godot export_presets.cfg ./*.tscn -newer "$XOCHI_SIMULATOR_APP/Xochi.pck" -print -quit)" ]]; then
  python3 ios/preview_jade.py
fi
exec "./ios/Play Xochi.command"
