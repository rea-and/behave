<div align="center">

<img src="BehaveApp/Behave/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" alt="" width="112">

# Behave

**Gentle, recurring reminders of the habits you want to keep.**

A tiny macOS menu bar app that flashes one short sentence on your screen every few minutes, then gets out of the way.

[![CI](https://github.com/rea-and/behave/actions/workflows/ci.yml/badge.svg)](https://github.com/rea-and/behave/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
![Platform: macOS 14+](https://img.shields.io/badge/macOS-14%2B-lightgrey.svg)
![Swift 5](https://img.shields.io/badge/Swift-5-orange.svg)

<img src="docs/prompt.png" alt="A Behave prompt reading: Check your posture" width="320">

</div>

## Features

- **Brief prompts.** A random sentence appears for a few seconds, then disappears. It never takes focus or blocks a click.
- **Your pace.** Choose an interval from 1 to 60 minutes. The default is 10.
- **Your words.** Edit the ten built-in sentences, add your own, or import a text file.
- **Your look.** Pick the position, the color and how long each prompt stays on screen.
- **Quiet when it should be.** Set quiet hours, pause for an hour, and skip prompts while you're away or your displays are mirrored.
- **Lives in the menu bar.** No Dock icon, and optional launch at login.
- **Private.** No account, no network requests, no analytics. Your settings stay on your Mac.

<p align="center">
  <img src="docs/settings.png" alt="The Behave settings window, showing the interval, quiet hours and launch at login" width="420">
</p>

## Installation

Behave is built from source. You need macOS 14 or later and Xcode 15 or later.

```sh
git clone https://github.com/rea-and/behave.git
cd behave
xcodebuild -project BehaveApp/BehaveApp.xcodeproj -scheme Behave \
  -configuration Release -derivedDataPath /tmp/behave-build build
cp -R /tmp/behave-build/Build/Products/Release/Behave.app /Applications/
open /Applications/Behave.app
```

To work on the code instead, open `BehaveApp/BehaveApp.xcodeproj` in Xcode and press <kbd>⌘R</kbd>.

## Usage

The first prompt appears as soon as Behave starts. After that, click the bell in the menu bar:

| Menu item | What it does |
| --- | --- |
| **Show One Now** | Show a prompt immediately, even while paused or during quiet hours |
| **Pause / Resume** | Stop the prompts, or start them again |
| **Pause for 1 Hour** | Stop the prompts, then resume automatically |
| **Settings…** | Change the interval, appearance, quiet hours and sentences |
| **Quit Behave** | Close the app |

### Import your own sentences

Create a UTF-8 text file with one sentence per line:

```text
Sit up straight
Unclench your jaw
Finish one thing before starting the next
```

Then choose **Settings → Sentences → Import from File** and decide whether to add to the current list or replace it. Blank lines are ignored.

### Screen sharing

**Hide prompts while presenting** skips prompts while your displays are mirrored, and asks macOS to leave them out of screenshots and screen sharing. Some capture apps ignore that request, so pause Behave when it matters.

## Development

```text
BehaveApp/
├── Behave/
│   ├── BehaveApp.swift                App entry point
│   ├── AppDelegate.swift              Menu bar, timers and pausing
│   ├── PromptLogic.swift              File parsing, random choice, quiet hours
│   ├── PromptStyle.swift              Prompt positions and colors
│   ├── PromptWindowController.swift   The floating prompt window
│   ├── SentenceView.swift             The prompt itself
│   ├── SettingsStore.swift            Saved settings
│   ├── SettingsView.swift             The settings window
│   ├── LoginItem.swift                Launch at login
│   └── UserPresence.swift             Idle, lock and mirroring checks
└── BehaveTests/                       Unit tests
```

Behave uses SwiftUI and AppKit, with no third-party dependencies. Run the tests with:

```sh
xcodebuild test -project BehaveApp/BehaveApp.xcodeproj -scheme Behave \
  -destination 'platform=macOS' -derivedDataPath /tmp/behave-build
```

The app icon is drawn by [`scripts/make-icon.swift`](scripts/make-icon.swift).

## Contributing

Bug reports and pull requests are welcome. For larger changes, please [open an issue](https://github.com/rea-and/behave/issues) first.

## License

Released under the [MIT License](LICENSE).
