<div align="center">

<img src="docs/images/icon.png" width="112" alt="">

# Lanterna

[![Tests](https://raw.githubusercontent.com/orlifera/lanterna/badges/tests.svg)](https://github.com/orlifera/lanterna/actions/workflows/tests.yml) [![Core coverage](https://raw.githubusercontent.com/orlifera/lanterna/badges/coverage.svg)](#tests) [![Version](https://raw.githubusercontent.com/orlifera/lanterna/badges/version.svg)](https://github.com/orlifera/lanterna/releases/latest)

**Dims everything but the window you're using.**

Native Swift, for macOS 26 and later on Apple silicon. No permissions needed. There is a [version for Windows 11](docs/windows.md) too, in beta.

<img src="docs/images/panel.webp" width="330" alt="The panel: a switch, the dimming level, and a second level for focus sessions">

</div>

*Lanterna* is Italian for *lantern*. It lives in the menu bar.

- **Follows you.** Switch windows and the light moves along. Everything behind stays clickable.
- **Focus sessions.** While the focus timer of [Mensola](https://mensola.netlify.app) runs, the rest gets darker.
- **Exceptions.** *Never dim while I use…* leaves the screen alone for the app you are in.
- **Shortcut.** <kbd>Control</kbd> + <kbd>Option</kbd> + <kbd>L</kbd> switches it on or off.

## Install

    brew install xcodegen
    ./scripts/install.sh         # build, sign with your own certificate if you have one, install

For Windows, see [Lanterna for Windows](docs/windows.md).

## Privacy

No network, no account. Lanterna reads the position, size and order of windows, never their titles or contents. From Mensola's settings file it uses only the focus timer. Its own settings are in `~/Library/Application Support/Lanterna`.

## Work on it

    ./scripts/test.sh
    xcodegen && open Lanterna.xcodeproj

Set `LANTERNA_DATA=/some/folder` to run with other settings than your own, and `LANTERNA_MENSOLA=/some/state.json` to try focus sessions.

`Sources/Core` decides how dark and behind which window, and is covered by `Tests`. `Sources/Services/Dimmer.swift` keeps the sheets in place. The reasons behind it all are in [docs/design.md](docs/design.md).

Push a tag like `v1.0.0` and GitHub builds a release. `scripts/deploy-site.sh` then publishes `site/` with it. A build from `install.sh` contains the name on your certificate, so don't share it.

## Tests

GitHub runs the tests on every push. Core coverage is the share of lines in `Sources/Core`, the app's logic, that they run. Windows and calls to macOS are left out of that number. The run fails if it drops below 100%.

GitHub also draws the main screens with invented data and compares them, pixel by pixel, with the pictures in `Tests/Screens`. After a change you want, let GitHub draw the new ones, take them with `swift -O scripts/screens.swift accept`, look at them and commit them.

## License

[MIT](LICENSE).
