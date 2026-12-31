# KeepMoon for Android

[Home](../README.md) · [हिन्दी](../docs/guide-hi.md) · [Privacy](../docs/privacy.md) · [Feedback](../CONTRIBUTING.md)

**0.7.12-beta** · Android 11+ · Java · English and हिन्दी · Release candidate

KeepMoon places a black, touch-sensitive visual shield over an app. It requests minimum supported window brightness and keeps the display session awake. It does not physically power off every display or guarantee playback. No root, developer options, Shizuku or companion app are required for ordinary use.

## Quick start

1. In the dashboard, choose **Screen mode**: **Fullscreen** (attempts to hide status/navigation bars) or **Classic** (preserves normal system bars/gestures). Previous Plus/Swipe Guard preferences migrate to Fullscreen.
2. Select **Session timer** immediately below Screen mode. Choose Manual, preset or custom 1–120 minutes. The circular display shows readiness/remaining time.
3. Tap **Start black screen**. Grant Display over other apps only if requested; the Stop notification may need notification permission.
4. Test the exit immediately: hold two fingers still for two seconds, use the available Stop notification, or press the power button to end the session. Power may pause media. Optional verification uses Android's own credential prompt.
5. Add the KeepMoon Quick Settings tile. A short tap toggles start/stop. Long press opens **Quick Controls** on supported Android/OEM builds. Configure mode and timer, then Save; this does not start a session. The same dialog is available from Settings. Android may dismiss the shade before opening it; this is not the system Bluetooth inline panel.

The optional Pocket Sensor may allow supported phones to turn the display off when covered. Your normal brightness slider and auto-brightness preferences remain unchanged.

## Notifications and privacy

KeepMoon never activates Do Not Disturb or changes permanent notification settings. Android/HyperOS can still show heads-up banners and Control Center, even in Fullscreen. Ordinary apps cannot guarantee suppressing all third-party banners only for a session while preserving sound, vibration and the notification list. The optional Android 12+ **Panel Assist** Accessibility service requests dismissal of a newly opened notification shade during Fullscreen; repeat within five seconds to keep it open. It reads no screen contents, private messages or touch events, and cannot reliably dismiss every OEM panel. You explicitly choose whether to enable it in Settings.

The main dashboard **Report** opens a manual 16-check form and optional complaint. **Save draft** saves only on your device and returns to the dashboard. **Copy report** is explicit and includes your app version, model/OS, selected display type, checklist and complaint. Nothing is sent automatically. Review and remove personal details before sharing.

## Updates and compatibility

Use **Settings → Check for Updates**. This checks the official public release list only when tapped, compares compatible versions, and opens the official page only if you choose. No automatic installation, download, account or tracking. In-place upgrades preserve the legacy package identifier and matching beta signer; no uninstall should be needed when the installed signature matches. Download the latest APK from [releases](https://github.com/Sachin-max-sudo/KeepMoon/releases). The updated checker prefers the official KeepMoon endpoint and can fall back to the exact legacy NightPocket endpoint on HTTP 404 only. Redirects and untrusted URLs are rejected. Older apps may need to download this release manually; either APK filename has identical bytes.

## Build and test

Install JDK 17 and Android SDK 36, with a compatible Gradle installation for the configured Android Gradle Plugin. From this directory use `gradle :app:assembleDebug` to build a locally signed development APK; it will not replace the distributed beta unless the signer matches. The source includes the approved icon assets. No signing credentials are included.

Run `./test.sh` for the portable Java tests: exit gesture, pin legacy, quiet state, Panel Assist, release parser, timer, mode migration, Quick Preferences and Report local draft. The distributed beta APK is signed with its existing beta identity, not a Google Play production signing identity. Physical Redmi dashboard, timer picker, Report save/reopen/cleanup and Quick Controls have been observed, but other phones and playback, gestures, notifications, calls, alarms and physical display behavior remain device-dependent.

Never use a black shield as a security lock. Keep a reliable emergency exit and stop testing if recovery fails.
