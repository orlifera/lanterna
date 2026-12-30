# Lanterna for Windows

The Windows version, in beta. It needs Windows 11.

**What has been tested:** GitHub's Windows machine (Windows Server 2025, one display at 100%) builds it on every change, opens two Notepad windows and measures that the one in use stays bright, the other is dimmed by the chosen amount, clicks go through, and a focus session makes it darker.

**What hasn't:** nobody has used it on a real PC. Several displays, scaling above 100%, the glass of the panel, and the Arm build are untested.

## Install

1. Download [x64 or Arm64](https://github.com/orlifera/lanterna/releases), from the newest release named *Lanterna for Windows*, and unzip it where you want to keep it.
2. Open `Lanterna.exe`. It isn't signed, so Windows may warn: **More info**, then **Run anyway**.
3. The lamp is next to the clock, perhaps behind the **^**. Drag it out to keep it in sight.

To remove it, switch off *Open when I sign in*, quit it, and delete its folder and `%APPDATA%\Lanterna`.

## How it differs from the Mac app

| Mac | Windows |
|---|---|
| Control + Option + L | Control + Alt + L |
| One sheet per screen, right behind the window in use | The same. The taskbar stays bright, because Windows keeps it above everything |
| Exceptions by app | Exceptions by program file. A program that runs as administrator can't be recognised, so it can't be an exception |
| Mensola's focus timer | The same, from `%APPDATA%\Mensola\state.json` |

Settings are in `%APPDATA%\Lanterna\state.json`, and problems are written to `log.txt` next to it. No network, no account.

## Build it

Needs the .NET 10 SDK, on Windows, macOS or Linux.

    dotnet test windows/tests/Core.Tests
    scripts/build-windows.sh            # or: scripts/build-windows.sh win-arm64

`windows/src/Core` has the logic, `windows/src/App` the app, and `windows/src/Kit` what it shares with my other apps for Windows. `windows/tests/live/live.ps1` is the test on a real desktop. A tag like `windows-v0.1.0` makes a pre-release.
