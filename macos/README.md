# NightPocket for macOS

[Home](../README.md) · [हिन्दी](../docs/guide-hi.md) · [Privacy](../docs/privacy.md) · [Report a problem](../CONTRIBUTING.md)

**0.1.0 beta** · Apple Silicon · macOS 13 or later · SwiftUI, AppKit and IOKit

<img src="../docs/assets/mac-dashboard.png" width="340" alt="NightPocket for macOS dashboard with display selection, Black or Dim, a one-minute timer and an emergency exit reminder">

## Try it for one minute

1. Launch NightPocket. Select **Dim**, one display and **1 min**. Choose the amount of shading with **Visual dim**. Leave automatic sleep prevention off for the first test.
2. Start the task you want to leave running. Click the moon in the menu bar and choose **Start configured shield**, or click **Start shield** in the app. Review the first-run prompt.
3. Press **Control + Option + Command + N** to exit. You can also double-click an empty part of the shield, click **Exit NightPocket**, or use **Stop shield** in the menu bar.
4. Check your original task. If you are happy with the result, try **Black**, more displays, or a longer timer. The longest session is two hours. Closing the dashboard keeps the menu-bar app running. Use **Quit NightPocket** to quit.

## What stays visible

NightPocket draws a non-activating panel over each selected display’s working area. macOS keeps the menu bar, Dock area, system prompts and notifications available. An exit button stays on the shield. Other apps decide whether to continue playback when covered.

**Prevent automatic display sleep during session** requests a temporary system power assertion. It ends with the session and can increase battery use. Neither shading mode changes monitor brightness. Sleep, a display change or switching Spaces ends the session. Session and lock changes also request cleanup.

If the emergency shortcut is already in use, starting is disabled. Resolve the conflict and choose **Retry shortcut**. The shortcut only stops a session.

## Build and test

Use Apple Command Line Tools with the macOS SDK on an Apple Silicon Mac. From `macos/` run the following in a normal logged-in desktop session.

```sh
./build.sh build-local
build-local/NightPocket.app/Contents/MacOS/NightPocket --self-test
open build-local/NightPocket.app
```

Choose a fresh output directory for each build. The checked-in app icon is ready to use. The build script signs locally and verifies the bundle. Local builds have no Developer ID notarization. Keep macOS security protections enabled.

The self-test runs session checks and constructs AppKit panels offscreen. For a manual report, open **Test report**, enter your observations and choose **Copy report**. Review the text before [sharing it](../CONTRIBUTING.md).
