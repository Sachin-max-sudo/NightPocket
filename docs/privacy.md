# KeepMoon privacy and permissions

[Home](../README.md) · [Testing](testing.md) · [Feedback](../CONTRIBUTING.md)

KeepMoon runs locally for its core features. No sign-in, advertisements, analytics or automatic report upload. It does not capture screen contents or collect notification events. Preferences and drafts stay on the device.

## Android

| Access | Purpose |
| --- | --- |
| Display over other apps | Place the touch-sensitive black overlay in Fullscreen or Classic. |
| Foreground service and notifications | Display an ongoing-shield notification/Stop when available. |
| Wake lock | Optional proximity sensor display behavior on supported phones. |
| Accessibility, optional on Android 12+ | Panel Assist can request shade dismissal while Fullscreen runs. It cannot retrieve window contents, filter keys, perform gestures or take screenshots. |
| System credential prompt | Android handles optional exit verification; no credentials handled by KeepMoon. |
| Notification policy | Legacy cleanup of an app-owned NightPocket DND rule only; current sessions do not activate DND. |
| Hide overlay windows | Retained legacy manifest declaration; retired Android pinning mode cannot be started from current UI. |

Quick Controls is an exported system tile preferences activity protected by Android's BIND_QUICK_SETTINGS_TILE permission; the app does not ask you to grant that permission. It refuses edits while locked or active. No black screen starts merely by opening it.

**Report & Complaint** stores checklist selections and optional complaint (up to 2,000 characters) locally. Save draft saves the current snapshot only on the phone. Copy report explicitly places app version, manufacturer/model, Android/API, chosen display type, mode, manual outcomes and complaint on the clipboard. No unique device identifier or automatic upload. Avoid personal information. Clipboard history may retain copied text.

## Manual update check

Internet access is used only for the explicit Check for Updates request to the existing official GitHub release listing, with ordinary connection metadata. No device/account identifier, report content, private media, credentials or telemetry sent. The current updater attempts the official KeepMoon endpoint, with explicit fallback only on 404 to the exact previous official NightPocket endpoint. Android rejects redirects; macOS permits only one exact verified legacy-to-canonical redirect. Untrusted URLs are rejected. Older apps may require a manual download. You decide whether to open the release page and install.

## Desktop

macOS preferences stay in local user defaults. KeepMoon does not require Screen Recording access. Closed-Lid Awake requires the optional signed helper with explicit approval, authenticated scope, bounded timer/heartbeat/recovery, and battery and thermal safety checks. The development-signed RC is not notarized. No power session activates merely by opening the dashboard.

The previous Windows NightPocket release remains unchanged. Its settings are under `%LOCALAPPDATA%\NightPocketWindowsBeta`; see the [legacy Windows guide](../windows/README.md).

## Sharing feedback

Public GitHub issues show your GitHub username and attachments. Review copied text and remove private data. No Report draft submission service is connected. Use OS lock for private tasks.
