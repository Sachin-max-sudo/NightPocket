# Privacy and permissions

[Home](../README.md) · [Device checks](testing.md) · [Feedback](../CONTRIBUTING.md)

NightPocket runs locally. The apps have no sign-in, advertising SDK, analytics service or automatic report upload. They do not capture the screen or collect notification contents. Preferences stay on the device.

## Android

| Access | Purpose |
| --- | --- |
| Display over other apps | Place a touch-sensitive black window over the current app in the three overlay modes. Swipe Guard uses system pinning instead. |
| Foreground service and notifications | Keep the overlay session visible to the OS and provide a Stop action where notifications are available. |
| Wake lock | Let the optional Pocket sensor request proximity-based display behaviour on supported phones. |
| Accessibility, optional on Android 12+ | Panel Assist checks the list of system actions during a session. If the shade dismissal action appears, it can request dismissal. The service cannot retrieve window content, filter keys, perform gestures or take screenshots. |
| System credential prompt | Optionally verify selected exits. Android performs verification. NightPocket receives the result and never handles the credential. |
| Notification policy | The manifest retains support for cleaning up a NightPocket rule from older builds. Version 0.7.0-beta does not activate Do Not Disturb. |
| Hide overlay windows | Request that Android hide other non-system overlays during Swipe Guard where supported. |

The Android manifest requests Internet access solely for the manual Check for Updates action. No background checks or telemetry are enabled. The manual checklist stores your selections locally. A copied report can include manufacturer and model, Android version, mode, self-reported panel type and the results you marked.

## Manual update check

On all platforms, pressing Check for Updates makes an HTTPS request to the official public GitHub release list. No login, account token, device identifier, report, screen or media content is sent; GitHub receives the ordinary network request. NightPocket compares only platform-specific release asset versions and offers to open the official GitHub release page. No automatic file download or installation occurs. Core functionality remains offline.

## Desktop

On macOS, preferences are stored in local user defaults. The optional report includes your chosen mode, display scope, sleep preference and the notes you enter. The app uses a single registered exit shortcut and does not require Screen Recording access. On supported Mac configurations, Closed-Lid Awake is optional and uses an explicitly approved signed helper to temporarily manage the sleep override with a bounded timer, battery and thermal checks, and recovery journal. It does not run a lid session merely by launching the app.

On Windows, preferences are stored under `%LOCALAPPDATA%\NightPocketWindowsBeta`. While the shield is active, NightPocket checks the current desktop and foreground window locally to decide when to stop. These checks include identifying common system prompts by process name. The compatibility report includes the OS version, display count, shortcut status and the last stop reason. It omits window titles and process names.

## Sharing feedback

**Copy report** puts text on your clipboard. Clipboard history or sync may retain it. You choose whether to paste or submit it. GitHub issues are public and show your GitHub username. Review every attachment and remove personal information first.

Use the operating system’s lock when privacy matters. Notification banners and system controls may appear above a shield. A dark window cannot secure an unattended device.
