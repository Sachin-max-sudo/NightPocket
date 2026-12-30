#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
OUT=${1:-build}; mkdir -p "$OUT"; OUT=$(cd "$OUT" && pwd -P); APP="$OUT/NightPocket.app"; [ ! -e "$APP" ] || { echo 'Use a fresh build path';exit 2; }; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$OUT/cache"
cp Info.plist "$APP/Contents/"; cp NightPocket.icns "$APP/Contents/Resources/"
swiftc -swift-version 5 -target arm64-apple-macosx13.0 -module-cache-path "$OUT/cache" -O Session.swift Native.swift Dashboard.swift SelfTest.swift App.swift -framework IOKit -framework Carbon -o "$APP/Contents/MacOS/NightPocket"
codesign --force --timestamp=none --sign - "$APP"; codesign --verify --deep --strict "$APP"
echo "Built $APP"
