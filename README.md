<p align="center">
  <img src="docs/assets/cover.png" width="100%" alt="NightPocket · Less light while you listen · Android, macOS and Windows">
</p>

<p align="center">
  <a href="docs/guide-hi.md"><strong>हिन्दी में पढ़ें</strong></a> &nbsp; · &nbsp;
  <a href="https://github.com/Sachin-max-sudo/NightPocket/releases"><strong>Beta downloads</strong></a> &nbsp; · &nbsp;
  <a href="#quick-start">Quick start</a> &nbsp; · &nbsp;
  <a href="#how-it-works">How it works</a> &nbsp; · &nbsp;
  <a href="docs/privacy.md">Privacy</a> &nbsp; · &nbsp;
  <a href="#feedback">Feedback</a>
</p>

**NightPocket** puts a dark cover over your screen while you listen to a lecture, run a task or work on another display. The cover catches stray taps or clicks. You can remove it without closing the app underneath.

**Beta** · Core features work offline · English and हिन्दी · No account required

## Quick start

Look for the **APK** for Android, **DMG** for Apple Silicon or **EXE** for Windows x64 under [Releases](https://github.com/Sachin-max-sudo/NightPocket/releases). The Android beta uses its existing beta signature, the Mac build is development-signed and not Apple-notarized, and the Windows build is unsigned. Keep your OS protections enabled. Closed-Lid Awake is experimental: test for one minute while supervised and ventilated. Windows requires its native lid-close action to be Do nothing for the current power source; NightPocket never modifies that system setting automatically.

Choose a guide below for setup and build instructions. Test the exit first. On desktop, start with **one minute**.

| Platform | Start a session | Get your screen back |
| --- | --- | --- |
| [**Android 11+**](android/README.md) · 0.7.1-beta | Try **Start black screen**, then add the **NightPocket** Quick Settings tile. | In an overlay mode, hold two fingers still for **2 seconds**. In Swipe Guard, use Android’s unpin action. |
| [**macOS 13+**](macos/README.md) · Apple Silicon · 0.2.16 beta | Choose **Dim** or **Black**. Start from the dashboard or moon icon in the menu bar. | Press **Control + Option + Command + N**, double-click the cover or click **Exit NightPocket**. |
| [**Windows 10/11**](windows/README.md) · x64 · 0.2.16-beta.1 | Select a monitor and press **Ctrl + Alt + Shift + N** while your app is in front. | Press the shortcut again or hold the left mouse button still for **2 seconds**. |

> [!IMPORTANT]
> Use your device’s lock to protect private information. System controls and notifications can appear over the cover. On desktop, keyboard input may still reach the app underneath.

## Updates

All three apps include **Check for Updates**. The check runs only when you choose it, reads this repository’s public GitHub releases, and shows matching platform versions. You choose whether to open the official release page. Nothing downloads or installs silently. Beta updates remain opt-in. The Android package continues to use the same application ID and signer; preserve your existing installation.

## What you can do

- **Listen with less glare.** Start a podcast or lecture, then cover the player. If your Android player pauses in Fullscreen, try Classic.
- **Reduce accidental input.** Cover the phone while listening or keep stray clicks away from a covered desktop window.
- **Darken one monitor.** On Mac or Windows, select a secondary display and keep your main display available. Choose a timed session and optional sleep prevention.
- **Check device compatibility.** Test brightness recovery, playback, alerts and exit controls. Copy a report and decide what to share.

## How it works

**Android** places a black window over the current app and requests minimum brightness for that window. Removing it releases the brightness request. The system slider and adaptive brightness preference stay untouched. The Quick Settings tile works without root, Shizuku or USB debugging.

**Mac and Windows** draw dark windows over selected displays without requesting focus. The timer closes them and releases any temporary keep-awake request. Mac and Windows provide custom timers, emergency shortcuts, independent awake and Linked/Single Closed-Lid modes. System lock and actual sleep still end sessions; Windows also fails closed when the foreground changes. The visual shield is not a security feature.

<details>
<summary><strong>Will audio, video and other tasks always keep running?</strong></summary>

Each app decides what to do when it loses focus or gets covered. Try a 20-second session and compare progress before and after. The shield sends no playback commands. Pressing the phone’s power button can put it to sleep and pause media.

</details>

<details>
<summary><strong>Does the panel power off? Will it save battery?</strong></summary>

The standard shield draws black pixels. An LCD backlight can still glow. On supported Android phones, the optional Pocket sensor may let the OS turn the panel off while the sensor is covered. Sleep prevention can increase power use. Battery savings have not been measured.

</details>

<details>
<summary><strong>What about notification banners, calls and Control Center?</strong></summary>

NightPocket leaves sounds, vibration and alarms under system control. Android 0.7 does not enable Do Not Disturb. The optional Panel Assist service can request dismissal of a newly opened notification shade, but HyperOS Control Center can remain visible. See the [Android guide](android/README.md) for banner settings and trade-offs.

</details>

## Feedback

<p align="center">
  <a href="https://github.com/Sachin-max-sudo/NightPocket/issues/new?template=01-suggestion.yml"><img src="docs/assets/suggest.svg" width="31%" alt="Suggest a feature"></a>
  &nbsp;<a href="https://github.com/Sachin-max-sudo/NightPocket/issues/new?template=02-bug.yml"><img src="docs/assets/bug.svg" width="31%" alt="Report a bug"></a>
  &nbsp;<a href="https://github.com/Sachin-max-sudo/NightPocket/issues/new?template=03-device.yml"><img src="docs/assets/device.svg" width="31%" alt="Share a device test"></a>
</p>

Write in **English or हिन्दी**. Include the platform, OS version and shield mode when relevant. GitHub issues are public. Remove personal information before posting. [How to send feedback](CONTRIBUTING.md)

## Project files

| Source | Technology | Development |
| --- | --- | --- |
| [Android](android/) | Java, Android SDK 36 | [Build an APK and run JVM tests](android/README.md#build-and-test) |
| [macOS](macos/) | SwiftUI, AppKit, IOKit | [Build the app and run its self-test](macos/README.md#build-and-test) |
| [Windows](windows/) | C#, WinForms, .NET 10 | [Build a portable EXE and run the tests](windows/README.md#build-and-test) |

[Testing status](docs/testing.md) · [Permissions and data](docs/privacy.md) · [Third-party notices](windows/src/Notices/)

NightPocket is shared here for review. No project-wide license has been granted. Third-party components retain their own terms.
