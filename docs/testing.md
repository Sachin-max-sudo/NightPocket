# Test NightPocket on your device

[Home](../README.md) · [Share results](../CONTRIBUTING.md) · [Privacy](privacy.md)

Start with an ordinary, non-sensitive task. Use a one-minute desktop timer, keep your hands on the device and try the exit before a longer session. Stop testing if recovery is unreliable.

## What has been checked

| Platform | Automated checks | Still needs a real device |
| --- | --- | --- |
| Android | SDK 36 resource linking and Java compilation, DEX generation, four JVM suites | HyperOS behaviour, gesture edges, heads-up banners, app playback, sensor changes and brightness |
| macOS | Apple Silicon compilation, local signature verification, session/lid recovery and updater tests | Visible panels, keyboard shortcut conflicts, sleep, Spaces, playback and multiple monitors |
| Windows | x64 cross-build, policy, pointer and updater assertions | WinForms UI, real input, display scaling, monitor changes, lock and playback |

The previous short Mac lid/overlay test was observed on one Apple Silicon device; extended battery and cross-device testing remains necessary. Windows closed-lid mode requires the user to configure its native lid action; no automatic persistent power policy writes. Manual update checks are tested with synthetic release metadata; hardware sign-off does not follow from these tests. These checks cover source behaviour and build output. No battery savings or hardware backlight measurements have been established.

## A short compatibility test

| Check | What to do | What to note |
| --- | --- | --- |
| First exit | Start the shield and immediately use the documented exit. | Whether the cover vanished and normal brightness returned. |
| Progress | Start a familiar player or task, note its position, cover it for 20 seconds and exit. | Time advanced, audio continued, playback paused or the app changed. |
| Accidental input | Tap or click a harmless part of the covered window. | Whether the app underneath reacted. Keep the keyboard idle. |
| Android movement | With the sensor off, lift the phone without touching its screen. If supported, repeat separately with the sensor on. | Whether the display lit up or the session ended. |
| Android edges | Swipe once from each top corner. Test a repeat swipe separately. | Which panel appeared and whether it stayed open. Include the Panel Assist setting. |
| Alerts | Use a non-sensitive test message. Check the banner, sound, vibration and notification list separately. | Whether anything changed during the session or after it ended. Leave critical alarms alone. |
| Desktop recovery | Let the timer expire. In a separate session switch apps on Windows or change Spaces on Mac. | Whether coverage ended and normal display behaviour returned. |
| Sleep | After confirming manual exit, try normal system sleep and wake. | Whether the shield ended and whether the original task paused. |

Mark unknown results as **untested**. LCD panels can still glow under a black image. Avoid inferring electrical power use from appearance.

## Copy a report

- **Android** — Open **Device test**, mark the checks you tried and choose **Copy test report**.
- **Mac** — Open **Test report**, type brief observations and choose **Copy report**.
- **Windows** — Choose **Copy compatibility report** and add the results of your manual checks.

Review the text and remove personal information. Use the [device test form](../CONTRIBUTING.md) for general compatibility or the bug form for a specific reproducible problem.
