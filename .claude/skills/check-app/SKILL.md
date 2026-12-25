---
name: check-app
description: Build, test and visually check NotchFriend. Use after any code change, or when asked to run, test, verify or screenshot the app.
---

# Check NotchFriend

1. Build with `./build.sh`. Fix every error and new warning.
2. Pick an existing scratch folder outside the project, called OUT below.
3. Run `"NotchFriend.app/Contents/MacOS/NotchFriend" --check OUT`. Every line must say `ok`, and the last must be `All checks passed`. It opens windows for about 15 seconds and never touches the user's settings.
4. The app is sandboxed and cannot save pictures, so run the plain binary for them: `.build/release/NotchFriend --render OUT`, then `.build/release/NotchFriend --check OUT`. Look at `states.png`. Check for clipped pets, content behind the notch, and uneven sides.
5. Look at `open.png` and `settings.png` too. These captures have no window background, so white text on white in dark mode is not a bug.
6. Restart the app: `pkill -x NotchFriend; open "NotchFriend.app"`.
7. If drawing or timing changed, measure CPU with Settings closed: `top -l 3 -s 2 -pid $(pgrep -x NotchFriend) -stats cpu,mem | tail -1`. About 5% while peeking is normal.

For new behaviour, add an `expect(...)` line to `SelfCheck.swift`. For a new look, add an entry to `all` in `Snapshots.swift`.
Say plainly what was not checked: these steps do not show the app on the physical screen.
