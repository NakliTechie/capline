<p align="center"><img src="docs/icon.png" width="128" height="128" alt="The Capline icon: a white card hanging by a small cap from a thin line, on an amber tile."></p>

<h1 align="center">Capline</h1>

<p align="center"><b>Capline hangs every screenshot you take on a thin line under the macOS menu bar, so your Desktop stays clear and each capture stays one click away.</b></p>

<p align="center">It runs on macOS 14 or later, in the App Sandbox. It has no account, no network access and no analytics.</p>

<p align="center">
  <img src="https://img.shields.io/badge/license-MIT-b0701c?style=flat-square" alt="License: MIT">
  <img src="https://img.shields.io/badge/network-none-b0701c?style=flat-square" alt="Network access: none">
  <img src="https://img.shields.io/badge/account-none-b0701c?style=flat-square" alt="Account: none">
</p>

## Install

| Where | How |
|:--|:--|
| Mac App Store | Submitted for review; this row gets the store link when it is live. |
| From source | `git clone https://github.com/NakliTechie/capline && cd capline && scripts/build-app.sh release --install` |

Capline lives in the menu bar and has no Dock icon. On first launch it offers to receive new screenshots in its own folder, so they never land on the Desktop. If you decline, it asks for access to the folder where macOS saves your screenshots. Take a screenshot with ⌘⇧3 or ⌘⇧4 and it hangs on the line. Rest the pointer at the top of the screen to bring the line down, or press ⌃⌥T.

## Why

Your Desktop fills with screenshots you needed for ten seconds. Each one waits behind a floating thumbnail before you can use it, and then stays there for weeks.

Capline puts each capture on a line that drops down from the menu bar when you reach for it and hides when you move away. You drag out the ones you want to keep and let the rest go.

## Using the line

| Gesture | What it does |
|:--|:--|
| Click | Copies the image. |
| Press and hold | Opens it in Markup. |
| Double click | Opens it in Preview. |
| Drag into an app | Sends a copy; the card stays on the line. |
| Drag into a folder | Moves the file there; the card leaves the line. |
| Drag to the Trash, or click the cross | Takes the card off the line. |
| Two-finger swipe down or up in the menu bar | Pins the line down, or puts it away. |
| ⌃⌥T | Shows or hides the line. Change it under Shortcut in the menu. |

Screen recordings hang with a play button, and a press and hold opens the trim view. Turn on **Hang copied images** in the menu and images you copy hang too; the card in the menu bar icon fills in while it is on. Capline ignores anything copied together with text or a file, and anything a password manager marks as private.

## Commands

```sh
scripts/build-app.sh release --install   # build, sign, and replace /Applications/Capline.app
scripts/build-app.sh debug               # debug build in ./build
swift test                               # unit tests
scripts/make-dmg.sh                      # disk image for direct download
scripts/make-appstore.sh [--upload]      # App Store package, validated; --upload sends it
swift scripts/make-icon.swift icon.png   # redraw the app icon
```

`build-app.sh` signs with a Developer ID when the keychain has one and signs ad hoc otherwise. `make-appstore.sh` reads the provisioning profile and App Store Connect key from the environment variables named at the top of the script.

## Verify it yourself

```sh
swift build && swift test
codesign -d --entitlements - /Applications/Capline.app
```

The entitlements list shows the App Sandbox, read and write access to folders you pick, and one exception that lets Capline change the screenshot save location. It shows no network entitlement, so the sandbox blocks every connection. The 10 tests cover the full-screen check and how a card follows its file through renames, moves and deletes.

## Credit

Capline is based on [Tendedero](https://github.com/alejandrobujan/tendedero) by Alejandro Buján, released under the MIT licence. The line, its gestures and the translations are his work. Capline adds the App Sandbox, folder access through security-scoped bookmarks, the App Store packaging, and its own name and icon, because the Tendedero licence does not cover its name or icon.

## License

MIT, see [LICENSE](LICENSE). · [Privacy policy](PRIVACY.md)
