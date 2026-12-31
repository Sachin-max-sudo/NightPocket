# KeepMoon device testing

[Home](../README.md) · [Share results](../CONTRIBUTING.md) · [Privacy](privacy.md)

Start with a one-minute session and an ordinary, non-sensitive task. Verify manual and emergency exit first. Keep the Mac ventilated and supervised during experimental closed-lid tests. Stop if recovery is unreliable.

| Platform | Verified | Still needs verification |
| --- | --- | --- |
| Android 0.7.11-beta | Android SDK compile, signed matching package; nine portable JVM suites; physical Redmi in-place launch, four dashboard rows, timer picker/cancel, prior Report save/reopen and Quick Controls UI | Physical timer expiry, media continuity, sensor, notification banners, calls, alarms and OEM edge behavior across devices |
| macOS 0.2.23 RC | Apple Silicon compile, signed bundle, isolated AppKit menu prompt fixture, prior timer/power policy, updater and helper recovery tests | Independent real menu interaction, extended closed-lid battery/AC sessions, 30-minute and cross-device hardware tests, Spaces and multi-monitor behavior |
| Windows previous beta | Existing 0.2.16-beta.1 unchanged | Physical Windows UI/keyboard/display/lid and playback; no new Windows package in this release |

No battery savings or physical LCD backlight measurements are established. The Mac RC is development-signed and not notarized; do not bypass OS protections. A passing automated test does not establish physical compatibility.

## Short checklist

- Confirm two-finger / shortcut / emergency exit before longer tests.
- On Android, try Fullscreen and Classic with a harmless playing app. Record progress, gesture/touch behavior, status/nav bars, banners, sound/vibration, and notification list separately. Check pocket sensor only if supported.
- On Mac, separately verify Black/Dim, timer, menu confirmation and cancel, normal sleep recovery, then short supervised Closed-Lid Awake if supported and authorized.
- Mark unknown results untested. Avoid inferring electrical display power from a black image.
- Android: open **Report**, mark checks, optionally write a complaint, **Save draft** locally or **Copy report**. Mac/Windows: use current compatibility/test report tools. Nothing is uploaded automatically.

Use the [device feedback form](../CONTRIBUTING.md) for relevant results. Remove private details before public posting.
