# NotchFriend

![A cat and a dog beside a MacBook notch, with the words: A cat or dog for your notch](docs/banner.png)

A cat or dog that lives around the MacBook notch. Free. Needs macOS 14 or later.

## Install

1. Download the `.dmg` file from the [latest release](https://github.com/Mamulashvili/Notch-pet/releases/latest).
2. Open it and drag NotchFriend to Applications.
3. Open NotchFriend. The pet appears at the notch, with a menu bar icon for its settings.

The download is signed and notarized by Apple. Help: [support](docs/support.md). Privacy: [no data collected](docs/privacy.md).

## Development

Working with Claude Code: start it in this folder. It reads `CLAUDE.md` and the skills in `.claude/skills` (`/check-app`, `/add-pet`).

- Build: `./build.sh` creates `NotchFriend.app` in this folder.
- Edit: open `Package.swift` in Xcode.
- Check: `"NotchFriend.app/Contents/MacOS/NotchFriend" --check /tmp` runs the app's self-check.

| File | What it holds |
|---|---|
| `PetView.swift` | Pet drawings and animation |
| `PetModel.swift` | Settings, moods, focus timer, sizes and positions |
| `NotchView.swift` | The black notch shape, open panel and other side |
| `SettingsView.swift` | Settings window |
| `App.swift` | Notch window, pointer handling and menu bar icon |
