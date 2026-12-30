# NightPocket for Windows

[Home](../README.md) · [हिन्दी](../docs/guide-hi.md) · [Privacy](../docs/privacy.md) · [Report a problem](../CONTRIBUTING.md)

**0.1.0-beta.1** · Windows 10 or 11 · x64 · C# and WinForms

## Try it for one minute

1. Open NightPocket. Choose one monitor, **35% shade** and a **1 min** timer. Confirm that the shortcut is ready.
2. Bring your player or other app to the front. Press **Ctrl + Alt + Shift + N** to start without returning to the dashboard. You can also use **Start shield** in the dashboard or system tray.
3. Press the same shortcut again or hold the left mouse button still on the shield for **two seconds**. If the tray is accessible, **Stop shield** also works.
4. Confirm that normal display behaviour returned and check playback. Then try **Pure black**, **60% shade**, **85% shade** or multiple monitors. Sessions can run for up to two hours.

## How it works

The windows cover the selected displays without requesting focus. They receive clicks over the covered areas. **Keyboard input can still reach the app underneath.** Lock Windows before leaving your computer unattended.

- If the emergency shortcut is unavailable, the app refuses to start a shield. Resolve the shortcut conflict and relaunch.
- Foreground changes, a session lock, sleep, display changes and an inaccessible desktop can end coverage early. Switching apps with Alt + Tab can therefore remove the shield.
- The optional keep-awake request lasts for the session. The app leaves your brightness controls and power plan unchanged.
- **Notification settings** opens Windows Settings. Windows controls banner visibility, alert sounds and Focus settings.
- **Copy compatibility report** copies a brief local summary for review. [Share a device test](../CONTRIBUTING.md) only after checking the text.

## Build and test

Use the .NET 10 SDK with the Windows desktop targeting and x64 runtime packs. From `windows/` run the following.

```powershell
dotnet run --project tests/NightPocket.Tests.csproj -c Release
dotnet publish src/NightPocket.Windows.csproj -c Release -r win-x64 --self-contained true -o publish
```

The portable output is `publish/NightPocket-Windows.exe`. It is unsigned. Keep Windows security protections enabled. The self-contained build includes the .NET runtime. Keep the [runtime notices](src/Notices/) with any permitted distribution and match them to the runtime version used.

The test project checks session state and pointer holds. A successful cross-build does not verify input, notifications or playback on a Windows PC. See the [manual checks](../docs/testing.md).
