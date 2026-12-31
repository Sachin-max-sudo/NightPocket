# KeepMoon macOS 0.2.24 Release Candidate

KeepMoon (formerly NightPocket) is a native macOS menu-bar visual shield for Apple Silicon (macOS 13+). Black or Dim covers selected displays without claiming physical hardware-off. Media playback is not guaranteed for every application. The dashboard opens in the Dock and can remain menu-bar-only in the background.

## What's new

- Explicit **Check for Updates** in the desktop dashboard and menu. This makes an unauthenticated, bounded HTTPS request to the official public KeepMoon GitHub release listing, with an explicit legacy fallback on HTTP 404 only. It checks the Mac DMG asset version (including prereleases) and shows an update notice only when newer. It rejects drafts, other-platform assets and untrusted release/download URLs. The user can open the official GitHub release page to manually download and review the beta. No background polling, telemetry, silent download, installation, or privileged helper update is performed.
- The existing 0.2.15 Linked and Single Closed-Lid Awake modes, custom timer, emergency shortcut and transient Dock behavior are preserved.
- Ordinary Black Screen and Keep Mac Awake are local features. Network access is used only for the explicit update check and opening an external page.

## Safety and use

Test with a one-minute timer, with someone present at the Mac. Press Control + Option + Command + N (or the selected emergency shortcut), double-click the overlay or reveal the corner Exit control to restore the display. This is not a security lock or privacy guard. System UI, lock, sleep and independent recovery controls remain available.

Closed-Lid Awake is an optional experimental capability that requires a cryptographically signed helper and explicit macOS approval. Linked Mode follows the Black Screen timer, Single Mode does not show Black Screen. The helper has fixed-scope authenticated IPC, a root-owned recovery journal, timer and heartbeat recovery, thermal gating, battery limits, and no arbitrary command or remote control. Battery sessions are capped at 30 minutes (start at 60%+, restore below 40%); AC sessions are capped at 120 minutes. Unsupported or conflicting power settings prevent activation. The real helper is development signed, non-notarized, and hardware-specific compatibility is not established. Do not use this beta as a substitute for Apple's supported clamshell behavior or a device lock. Never disable macOS security protections.

## Build from public source

Apple Silicon Apple Command Line Tools / Xcode SDK required. No third-party dependencies. Use a fresh output directory:

`./build.sh build-local`

The default ad-hoc build omits the privileged helper entirely and Closed-Lid Awake remains disabled. Ordinary shield, Keep Mac Awake and update check are available.

An authorized developer with their own appropriate Apple signing identity and matching team ID may build the helper-enabled experimental variant:

`NIGHTPOCKET_SIGNING_IDENTITY="<your authorized signing identity>" NIGHTPOCKET_SIGNING_TEAM_ID="<your matching 10-character team ID>" ./build.sh build-signed`

This compiles the fixed team pin into a generated file in the fresh build directory and signs/validates both app and helper. No credentials, private keys, signing certificates or personal signing team IDs are supplied in the source package. The pre-built development-signed DMG is **not notarized**; it may encounter Gatekeeper warnings or need macOS background-item approval. Do not disable security controls. Third-party users may need an independently authorized, appropriately signed build for helper use.

## Verify

`build-local/NightPocket.app/Contents/MacOS/NightPocket --self-test`

`swiftc -swift-version 5 -O ClosedLidLease.swift ClosedLidLeaseTests.swift -o /tmp/NightPocket-LeaseTests && /tmp/NightPocket-LeaseTests`

Self-tests cover synthetic update JSON and version validation, offscreen panel creation, prior timer/shortcut/display/rollback tests and immediate assertion release. Lease tests use a memory backend. Physical Mac closed-lid recovery, battery, Gatekeeper and multi-monitor behavior must be confirmed separately; no live lid override is started by these tests.

## Rename and compatibility

KeepMoon preserves the legacy bundle identifier, helper identifiers, executable and bundle basename NightPocket.app, app preferences domain and durable preferences directory. This avoids duplicate app bundles and minimizes helper registration migration. Its display name, window and menus, icon, disk image and public support copy use KeepMoon. Replace the existing NightPocket.app only after quitting it and ending power sessions. Do not keep duplicate app bundles. The updater supports the canonical KeepMoon repository and verified NightPocket fallback only on canonical HTTP 404. It recognizes KeepMoon-Mac and legacy NightPocket-Mac assets. The old client may fail after GitHub renames the slug even with the alias; those clients can update manually from the official KeepMoon release page.

The supplied approved-icon.png is converted into KeepMoon.icns by make_icon.py (Pillow) followed by iconutil -c icns KeepMoon.iconset -o KeepMoon.icns; the generated ICNS is included so normal builds need neither Pillow nor image generation.

0.2.21: fail-safe lease verification on heartbeat/watcher, previous heartbeat age checked before refresh, reason-specific local diagnostics and last result. No automatic re-application of a lost sleep override; existing safety gates remain. The signed helper is updated, so refresh registration after confirming helper inactive; administrator approval may be needed. Use the memory-only lease tests: swiftc -swift-version 5 -O ClosedLidLease.swift LeaseAuditTests.swift -o /tmp/LeaseAuditTests && /tmp/LeaseAuditTests

0.2.24 updater uses exact canonical KeepMoon API first, one exact legacy fallback on HTTP 404, permits only exact old-to-new HTTPS API redirect once and validates matching release/download repository path. No arbitrary redirects, credentials, telemetry, background downloads or silent installs.
Test repository migration without a network connection: swiftc -swift-version 5 -O UpdateCheck.swift UpdateNetworkingTests.swift -o /tmp/KeepMoonUpdateNetworkingTests && /tmp/KeepMoonUpdateNetworkingTests.
