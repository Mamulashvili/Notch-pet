# Notch Pet

A cat or dog that lives around the MacBook notch. Needs macOS 14 or later.

Working with Claude Code: start it in this folder. It reads `CLAUDE.md` and the skills in `.claude/skills` (`/check-app`, `/add-pet`).

- Build: `./build.sh` creates `Notch Pet.app` in this folder.
- Edit: open `Package.swift` in Xcode.
- Check: `"Notch Pet.app/Contents/MacOS/NotchPet" --check /tmp` runs the app's self-check and saves pictures there.

| File | What it holds |
|---|---|
| `PetView.swift` | Pet drawings and animation |
| `PetModel.swift` | Settings, moods, focus timer, sizes and positions |
| `NotchView.swift` | The black notch shape, open panel and other side |
| `SettingsView.swift` | Settings window |
| `App.swift` | Notch window, pointer handling and menu bar icon |
