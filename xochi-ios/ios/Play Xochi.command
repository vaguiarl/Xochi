#!/bin/bash
# Open the local iOS build at its normal home-screen entry point.
set -euo pipefail
cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
app="${XOCHI_SIMULATOR_APP:-$PWD/ios/build/SimulatorDerivedData/Build/Products/Debug-iphonesimulator/Xochi.app}"
if [[ ! -f "$app/Xochi.pck" ]]; then
  ./ios/export_simulator.sh
fi
bundle_id=$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$app/Info.plist")
minimum=$(/usr/libexec/PlistBuddy -c 'Print MinimumOSVersion' "$app/Info.plist")
udid=$(xcrun simctl list devices available -j | python3 -c '
import json, re, sys
minimum = tuple(int(part) for part in sys.argv[1].split("."))
devices = []
for runtime, group in json.load(sys.stdin)["devices"].items():
    version = re.search(r"iOS-([0-9-]+)$", runtime)
    if version and tuple(map(int, version[1].split("-"))) >= minimum:
        devices.extend(d for d in group if "iPhone" in d["deviceTypeIdentifier"])
if not devices:
    sys.exit(f"Install an iPhone simulator with iOS {sys.argv[1]} or later in Xcode.")
devices.sort(key=lambda d: (d["state"] != "Booted", "iPhone-12-mini" not in d["deviceTypeIdentifier"]))
print(devices[0]["udid"])
' "$minimum")
xcrun simctl bootstatus "$udid" -b
installed=$(xcrun simctl get_app_container "$udid" "$bundle_id" app 2>/dev/null || true)
if [[ -z "$installed" ]] || ! cmp -s "$app/Xochi.pck" "$installed/Xochi.pck" || ! cmp -s "$app/Xochi" "$installed/Xochi" || ! cmp -s "$app/Info.plist" "$installed/Info.plist"; then
  xcrun simctl install "$udid" "$app"
fi
open -a "$DEVELOPER_DIR/Applications/Simulator.app" --args -CurrentDeviceUDID "$udid"
xcrun simctl launch "$udid" "$bundle_id"
