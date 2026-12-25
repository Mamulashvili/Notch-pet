# Notch Pet

Native macOS 14+ app (Swift, SwiftUI + AppKit, no dependencies): an animated cat or dog around the MacBook notch.
Built as a Swift package; `build.sh` wraps the binary into `Notch Pet.app`. There is no Xcode project file.

## Commands

- Build the app: `./build.sh`
- Restart it: `pkill -x NotchPet; open "Notch Pet.app"`
- Behaviour check (about 15 s, opens real windows, uses throwaway settings): `"Notch Pet.app/Contents/MacOS/NotchPet" --check <existing folder>`
- Picture of every state: `"Notch Pet.app/Contents/MacOS/NotchPet" --render <folder>` writes `states.png` and `icon.png`

After any change, use the `check-app` skill. To add an animal or coat, use `add-pet`.

## Code map (`Sources/NotchPet`)

- `PetModel.swift`: settings (UserDefaults), mood, focus timer, automatic activity, and `layout`, the only place that computes the shape's size and position.
- `PetView.swift`: drawings and animation. Coordinates are a 120 x 100 box, shared with the mockup's SVG.
- `NotchView.swift`: black shape, open panel, and the "Other side" content.
- `SettingsView.swift`: settings window.
- `App.swift`: the panel over the notch, 20 Hz pointer polling, menu bar icon, entry point.
- `SelfCheck.swift`, `Snapshots.swift`: the `--check` and `--render` modes.

## Rules that are easy to break

- The physical notch has no pixels. Never put content in the middle `model.notch.width` of the top `model.notch.height` points.
- The panel is larger than the shape. `poll()` toggles `ignoresMouseEvents` from `model.layout`, so the menu bar stays clickable. Change geometry in `layout` only, so drawing and hit testing agree.
- `panel` is 760 x 220 points. A bigger layout needs a bigger `canvas` in `App.swift`.
- After Nap the panel must stay closed until the pointer leaves (`waitForExit`).
- `svgPath` understands only absolute M, L, C and Z, with spaces between numbers. Paths are cached by string, so do not build strings that change each frame.
- Watch CPU: about 5% of a core while peeking. Keep frame rates in `PetView` low and publish model changes only when a value changes.
- Respect Reduce Motion, and give every icon an accessibility label.
- Keep `UserDefaults` keys and enum raw values stable, or people lose their settings.

## Design

Mockup (private to its owner): https://claude.ai/artifact/CLEZLryo7fJWjnTeHbdSPU
The app differs on purpose: Activity (Auto, Peek, Walk, Sleep) replaces the mockup's Preview.

## Not done yet

Open at login, avoiding overlap with app menus, signing and notarizing for other people.
