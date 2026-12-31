<p align="center"><img src="docs/assets/cover.png" width="100%" alt="KeepMoon · Less light while you listen"></p>

<p align="center">
  <a href="docs/guide-hi.md"><strong>हिन्दी में पढ़ें</strong></a> &nbsp; · &nbsp;
  <a href="https://github.com/Sachin-max-sudo/KeepMoon/releases"><strong>Downloads</strong></a> &nbsp; · &nbsp;
  <a href="#quick-start">Quick start</a> &nbsp; · &nbsp;
  <a href="docs/privacy.md">Privacy</a> &nbsp; · &nbsp;
  <a href="#feedback">Feedback</a>
</p>

**KeepMoon** (formerly NightPocket) puts a dark cover over your display while you listen, watch or work. Reduce glare and stray taps to the covered area; choose when to get the screen back.

**Release candidate** · Core features local/offline · English and हिन्दी · No account required

## Download

| Platform | Current release | Download |
| --- | --- | --- |
| [Android 11+](android/README.md) | KeepMoon 0.7.12-beta | [APK](https://github.com/Sachin-max-sudo/KeepMoon/releases/download/keepmoon-rc.2/KeepMoon-0.7.12-beta.apk) |
| [macOS 13+ · Apple Silicon](macos/README.md) | KeepMoon 0.2.24 RC | [DMG](https://github.com/Sachin-max-sudo/KeepMoon/releases/download/keepmoon-rc.2/KeepMoon-Mac-0.2.24-rc.1.dmg) |
| [Windows 10/11 · x64](windows/README.md) | Previous NightPocket beta, unchanged | [Previous release](https://github.com/Sachin-max-sudo/KeepMoon/releases/tag/beta-2) |

The latest release updates Android and macOS only. Windows remains the existing 0.2.16-beta.1 package and source until its next update. Earlier releases remain available. Legacy NightPocket filenames are byte-identical compatibility aliases; download only one installer for your platform. The official repository URL is now KeepMoon. Patched Android and macOS updaters recognize both official paths. Older apps (including the unchanged Windows beta) may not follow the GitHub rename redirect and should download this release manually.

Android uses the existing beta signing certificate. The macOS RC is development-signed but not Apple-notarized. Keep security protections enabled, and follow macOS prompts. Physical cross-device tests remain pending; this is not a final hardware-verified stable release.

## Quick start

| Platform | Start | Exit |
| --- | --- | --- |
| Android | Choose Fullscreen or Classic, Session timer and Start. Add the Quick Settings tile; short tap toggles, long press opens Quick Controls where supported. | Two fingers held still for 2 seconds; emergency Stop notification or Power. |
| macOS | Choose Black/Dim, target and timer. Keep Mac Awake and optional experimental Closed-Lid Awake are separate controls. The menu-bar Start opens a small confirmation. | Control + Option + Command + N (or chosen shortcut), double-click the shield or reveal Exit. |
| Windows (previous beta) | Select a monitor and use Ctrl + Alt + Shift + N. | Press the shortcut again or hold the left mouse button 2 seconds. |

> [!IMPORTANT]
> A visual shield is not a lock. Use the OS lock for privacy. A black LCD may still have its backlight on, and media playback can depend on the app/OS. Start with a short supervised test and verify emergency exit.

## How it works

- **Android:** a black touch shield and minimum window brightness. Fullscreen requests immersive bars, Classic keeps normal system bars. Optional pocket sensor on compatible devices. Head-up banners and OEM Control Center can still appear; sound, vibration and notification settings stay unchanged. Report & Complaint saves a local draft, never uploads.
- **macOS:** Black/Dim, chosen display scope, timer and optional sleep prevention. The optional Closed-Lid Awake helper needs explicit macOS approval, power/temperature safeguards and tested recovery. Begin with one minute while present and ventilated. Long-duration and hardware-specific closed-lid behavior are not guaranteed.
- **Windows:** prior NightPocket release retained as-is. Its native lid-close setting must be configured manually for experimental use.

Use **Check for Updates** when you choose. Current Android and Mac releases try the new KeepMoon endpoint first and can fall back to the exact legacy NightPocket endpoint only if the new repository is not found. Android rejects redirects; macOS permits only one exact legacy-to-canonical redirect. Older versions may need to download this update manually. No silent download or install. See [platform guides](android/README.md), [testing status](docs/testing.md) and [privacy](docs/privacy.md).

## Feedback

<p align="center">
  <a href="https://github.com/Sachin-max-sudo/KeepMoon/issues/new?template=01-suggestion.yml"><img src="docs/assets/suggest.svg" width="31%" alt="Suggest a feature"></a>
  &nbsp;<a href="https://github.com/Sachin-max-sudo/KeepMoon/issues/new?template=02-bug.yml"><img src="docs/assets/bug.svg" width="31%" alt="Report a bug"></a>
  &nbsp;<a href="https://github.com/Sachin-max-sudo/KeepMoon/issues/new?template=03-device.yml"><img src="docs/assets/device.svg" width="31%" alt="Share a device test"></a>
</p>

English and हिन्दी are welcome. GitHub issues are public; remove private information before posting. [How to send feedback](CONTRIBUTING.md).

## Source

[Android](android/) · [macOS](macos/) · [Windows (legacy)](windows/) · [Testing](docs/testing.md) · [Permissions](docs/privacy.md) · [Third-party notices](windows/src/Notices/)

KeepMoon is shared here for review. No project-wide license has been granted; third-party components retain their own terms.
