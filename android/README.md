# NightPocket for Android

[Home](../README.md) · [हिन्दी](../docs/guide-hi.md) · [Privacy](../docs/privacy.md) · [Report a problem](../CONTRIBUTING.md)

**0.7.1-beta** · Android 11 or later · Java · English and हिन्दी

Use the Quick Settings tile to cover the current app without opening the dashboard first. Setup takes one practice session. No root access, developer options, wireless debugging or companion app is required.

## First session

1. Open NightPocket and leave **Fullscreen** selected. Keep **Pocket sensor**, **Panel Assist** and exit verification off for this test.
2. Tap **Allow access**, select NightPocket in Android settings and enable **Display over other apps**. Return to NightPocket. If Android asks about notifications, allowing them makes the **Stop** action easier to reach.
3. Tap **Start black screen** and read the exit tutorial. Hold **two fingers still in the middle for two seconds** to remove the cover. If needed, use **Stop** in the notification or put the phone to sleep with the power button. Sleep can interrupt playback.
4. Tap **Add to Quick Settings**. If Android does not offer a prompt, edit Quick Settings or Control Center and move NightPocket into the active tiles.
5. Start a podcast, lecture or another task. Tap the NightPocket tile. After a few seconds, exit and check that the task progressed and ordinary brightness returned.

## Pick a mode

| Mode | When to try it | What can change |
| --- | --- | --- |
| **Fullscreen** | Start here for a black cover and fewer visible system bars. | The overlay takes focus. Some apps pause. |
| **Classic** | Try this if your app pauses in Fullscreen. | The overlay avoids focus. Status icons or the gesture bar may remain. |
| **Fullscreen Plus** | Try this when system bars stay visible. | An activity also requests immersive mode. The previous app can pause. |
| **Swipe Guard** | Use Android app pinning with your consent to limit accidental navigation. | The pinning prompt takes focus. The previous app can pause. No Stop notification is available in this mode. |

**Leaving Swipe Guard** — With verification off, try the two-finger hold. With verification on, use Android’s unpin action. Depending on navigation settings, swipe up and hold or press and hold Back and Recents. Unpinning may lock your device. Review your phone’s unpin instructions before testing.

## What happens under the cover

- **Brightness** — NightPocket requests the lowest brightness for its own window. Removal releases that request. Your system slider and adaptive brightness preference stay untouched. Ambient light may change the brightness you see afterwards.
- **Pocket sensor** — On supported phones, covering the sensor can let Android switch off the panel. Uncover the sensor before trying the exit gesture. If slight movements wake the display, test again with this feature off. A black image alone cannot prove the backlight is off.
- **Panel Assist** — On Android 12 or later, this optional accessibility service can ask Android to dismiss a newly opened notification shade while the shield is active. A second opening within five seconds stays available. It cannot prevent every opening animation or reliably dismiss a separate HyperOS Control Center. Leave this setting off if your device restricts it.
- **Notifications** — This version keeps the phone’s audio policy and does not turn on Do Not Disturb. System banners, calls and alarms can appear. On Redmi, look for **Settings → Notifications & status bar → Floating notifications** if available. To hide banners for one app, change only its floating notification switch. Leave sound, vibration, Phone and Clock settings as desired. This manual setting also applies after NightPocket closes.
- **Verification** — The optional gesture or tile exit uses Android’s own credential prompt. Emergency exits and system controls stay available. Use the actual system lock for privacy.

## Check your phone

Open **Device test** after a session. Mark only the behaviours you observed, leave other checks untested and tap **Copy test report**. Review the text before [sharing a device test](../CONTRIBUTING.md). The **True display off** entry explains research status. It does not start a hardware power-off mode.

## Check for Updates

Tap **Check for Updates** on the dashboard. A single unauthenticated HTTPS request reads this project’s public GitHub releases and compares Android APK versions. If newer, you may open the official release page. No background polling, telemetry, silent download or automatic installation. Internet permission is used only for this requested check. VersionCode 8 and the same beta signer allow an in-place update over 0.7.0-beta with the matching certificate; actual installation remains to be tested.

## Build and test

Open this folder in Android Studio with JDK 17, Android SDK 36, Android Gradle Plugin 8.11.1 and Gradle 8.13. The repository contains no Gradle wrapper or signing credentials. With Gradle installed and your SDK configured, run these commands from `android/`.

```sh
gradle :app:assembleDebug
./test.sh
```

The debug APK is written to `app/build/outputs/apk/debug/app-debug.apk`. Android requires matching signatures for an in-place update. A locally built debug APK can have a different signer from an earlier test build.

The four existing Java suites and manual updater parser suite exercise touch timing, pinning, notification rule state and panel dismissal. They run with JDK 17 alone. Repeat the [device checks](../docs/testing.md) on your target phone before relying on the app.
