#!/bin/bash
# Regenerate the optional icon resource locally, even in a headless build.
set -euo pipefail
cd "$(dirname "$0")"
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
swiftc -module-cache-path "$scratch/cache" Icon.swift -o "$scratch/icon"
"$scratch/icon" "$scratch/original.png"
swiftc -module-cache-path "$scratch/cache" PackIcon.swift -o "$scratch/pack"
"$scratch/pack" "$scratch/original.png" "$scratch/NightPocket.icns"
cp "$scratch/NightPocket.icns" NightPocket.icns
