#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

if command -v xcodegen >/dev/null 2>&1; then
  xcodegen generate --spec project.yml
fi

SIM_UDID="${SIM_UDID:-$(xcrun simctl list devices booted -j | /usr/bin/python3 -c 'import json,sys; d=json.load(sys.stdin); print(next((dev["udid"] for devs in d.get("devices",{}).values() for dev in devs if dev.get("state")=="Booted"), ""))')}"

if [[ -n "$SIM_UDID" ]]; then
  DESTINATION="id=$SIM_UDID"
else
  DESTINATION="generic/platform=iOS Simulator"
fi

echo "Building PfadIOS for destination: $DESTINATION"
xcodebuild \
  -project PfadIOS.xcodeproj \
  -scheme PfadIOS \
  -configuration Debug \
  -destination "$DESTINATION" \
  -derivedDataPath "$SCRIPT_DIR/build/DerivedData" \
  CODE_SIGNING_ALLOWED=NO \
  build

APP_PATH="$SCRIPT_DIR/build/DerivedData/Build/Products/Debug-iphonesimulator/Pfad.app"
echo "Built: $APP_PATH"

if [[ "${1:-}" == "--run" && -n "$SIM_UDID" && -d "$APP_PATH" ]]; then
  xcrun simctl install "$SIM_UDID" "$APP_PATH"
  xcrun simctl launch "$SIM_UDID" io.pfad.ios
  echo "Launched io.pfad.ios on simulator $SIM_UDID"
fi
