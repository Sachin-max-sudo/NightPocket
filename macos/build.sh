#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
OUT=${1:-build}
mkdir -p "$OUT"
OUT=$(cd "$OUT" && pwd -P)
APP="$OUT/NightPocket.app"
[ ! -e "$APP" ] || { echo "Choose a fresh output path";exit 2; }
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$OUT/cache"
cp Info.plist "$APP/Contents/"
cp NightPocket.icns "$APP/Contents/Resources/"
SIGN=${NIGHTPOCKET_SIGNING_IDENTITY:--}
TEAM=${NIGHTPOCKET_SIGNING_TEAM_ID:-}
if [[ "$SIGN" == "-" ]]; then
    [ -z "$TEAM" ] || { echo "Ad-hoc build cannot enable the privileged helper"; exit 3; }
    cp ClosedLidIPC.swift "$OUT/ClosedLidIPC.swift"
else
    [[ "$TEAM" =~ ^[A-Z0-9]{10}$ ]] || { echo "Specify a valid signing team identity";exit 3; }
    sed "s/static let teamID = \"UNCONFIGURED\"/static let teamID = \"$TEAM\"/" ClosedLidIPC.swift > "$OUT/ClosedLidIPC.swift"
    mkdir -p "$APP/Contents/Library/LaunchDaemons"
    cp in.nightpocket.macos.beta.closedlid.plist "$APP/Contents/Library/LaunchDaemons/"
    swiftc -swift-version 5 -target arm64-apple-macosx13.0 -module-cache-path "$OUT/cache" -O ClosedLidHelper.swift ClosedLidLease.swift "$OUT/ClosedLidIPC.swift" -framework IOKit -framework SystemConfiguration -o "$APP/Contents/MacOS/NightPocketClosedLidHelper"
    codesign --force --timestamp=none --identifier in.nightpocket.macos.beta.closedlid --sign "$SIGN" "$APP/Contents/MacOS/NightPocketClosedLidHelper"
    codesign -dv --verbose=4 "$APP/Contents/MacOS/NightPocketClosedLidHelper" 2>&1 | grep -Fx "TeamIdentifier=$TEAM" >/dev/null
fi
swiftc -swift-version 5 -target arm64-apple-macosx13.0 -module-cache-path "$OUT/cache" -O Session.swift Native.swift Dashboard.swift SelfTest.swift App.swift "$OUT/ClosedLidIPC.swift" SupervisedLidTrial.swift ClosedLidLease.swift UpdateCheck.swift UpdateCheckTests.swift -framework IOKit -framework Carbon -o "$APP/Contents/MacOS/NightPocket"
codesign --force --timestamp=none --sign "$SIGN" "$APP"
codesign --verify --deep --strict "$APP"
if [[ "$SIGN" != "-" ]]; then
    codesign -dv --verbose=4 "$APP" 2>&1 | grep -Fx "TeamIdentifier=$TEAM" >/dev/null
fi
echo "Built $APP"
