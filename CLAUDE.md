# NotchFriend

Native macOS 14+ app (Swift, SwiftUI + AppKit, no dependencies): an animated cat or dog around the MacBook notch.
Built as a Swift package; `build.sh` wraps the binary into `NotchFriend.app`. There is no Xcode project file.

## Commands

- Build the app: `./build.sh`
- Restart it: `pkill -x NotchFriend; open "NotchFriend.app"`
- Behaviour check (about 15 s, opens real windows, uses throwaway settings): `"NotchFriend.app/Contents/MacOS/NotchFriend" --check <existing folder>`
- Pictures: the app is sandboxed and cannot save them, so use the plain binary. `.build/release/NotchFriend --render <folder>` writes `states.png` and `icon.png`

After any change, use the `check-app` skill. To add an animal or coat, use `add-pet`.

## Code map (`Sources/NotchFriend`)

- `PetModel.swift`: settings (UserDefaults), mood, focus timer, automatic activity, and `layout`, the only place that computes the shape's size and position.
- `PetView.swift`: drawings and animation. Coordinates are a 120 x 100 box, shared with the mockup's SVG.
- `NotchView.swift`: black shape, open panel, and the "Other side" content.
- `SettingsView.swift`: settings window.
- `App.swift`: the panel over the notch, 20 Hz pointer polling, menu bar icon, entry point.
- `SelfCheck.swift`, `Snapshots.swift`, `StoreShots.swift`: the `--check`, `--render` and `--store` modes.

## Rules that are easy to break

- The physical notch has no pixels. Never put content in the middle `model.notch.width` of the top `model.notch.height` points.
- The panel is larger than the shape. `poll()` toggles `ignoresMouseEvents` from `model.layout`, so the menu bar stays clickable. Change geometry in `layout` only, so drawing and hit testing agree.
- `panel` is 760 x 220 points. A bigger layout needs a bigger `canvas` in `App.swift`.
- After Nap the panel must stay closed until the pointer leaves (`waitForExit`).
- `svgPath` understands only absolute M, L, C and Z, with spaces between numbers. Paths are cached by string, so do not build strings that change each frame.
- Eye movement lives in `Gaze`, not `PetModel`, and the settings window is freed when closed. Otherwise the settings window redraws 20 times a second, even closed, and leaks memory (the 1.0 bug).
- Watch CPU: about 5% of a core while peeking. Keep frame rates in `PetView` low and publish model changes only when a value changes.
- Respect Reduce Motion, and give every icon an accessibility label.
- Keep `UserDefaults` keys and enum raw values stable, or people lose their settings.

## Identity and release

- Name NotchFriend, app ID `io.github.mamulashvili.notchfriend`. Never change the ID after the first release.
- Free, for both a notarized GitHub download and the Mac App Store. Same name, ID and version in both.
- Sandboxed through `NotchFriend.entitlements`. Add an entitlement only when a feature needs it.
- `build.sh` signs ad hoc, for this Mac only. `release.sh github|appstore|test` makes the versions for other people in `dist/`, with VERSION and BUILD from the environment. It needs the personal team's certificates.
- Store text is in `store/listing.md`, screenshots in `store/screenshots` (redraw with `.build/release/NotchFriend --store store/screenshots`), public pages in `docs/`. Keep the privacy page true when features change.
- App Store Connect app 6852209658. Never upload, submit or publish without the owner's OK.

## Marketing

- `docs/index.html` is the public web page at https://mamulashvili.github.io/Notch-pet/ (GitHub Pages from `main`, folder `/docs`; a push updates it). Its download links name a version: update both on every release.
- `docs/pet.js` is an SVG copy of the drawings in `PetView.swift`. Change them together.
- `launch/` is git-ignored: posts, video script and pictures. Redraw the pictures and `docs/banner.png` with `launch/make-images.sh`.
- Free channels only, no paid ads. Never post anything without the owner's OK.

## Design

Mockup (private to its owner): https://claude.ai/artifact/CLEZLryo7fJWjnTeHbdSPU
The app differs on purpose: Activity (Auto, Peek, Walk, Sleep) replaces the mockup's Preview.

## Not done yet

Open at login, and avoiding overlap with app menus.

## Release status

1.0 (build 1): GitHub `v1.0` only; its App Store submission was withdrawn. 1.0.1 (build 2): fixes the settings window memory leak, GitHub `v1.0.1`, submitted to the App Store 2026-12-26 as the first version there. The defaults in `build.sh` and `release.sh` hold the current version. Both `release.sh` modes work with the real certificates. The next App Store upload needs a higher BUILD. TestFlight also needs `NotchFriend.provisionprofile`, which has not been made.
