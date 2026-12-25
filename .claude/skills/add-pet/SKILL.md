---
name: add-pet
description: Add a new animal, coat colour, pose or toy to NotchFriend. Use when asked for another pet (rabbit, fox, hamster and so on) or a new look for an existing one.
---

# Add a pet or coat

## New animal

1. `PetView.swift`: add a case to `PetKind`. Do not rename existing cases, because their raw values are saved in settings.
2. `Coat.all`: it is a cat/dog ternary, so turn it into a `switch`. Give three coats with main, dark and light colours. They sit on pure black, so avoid dark main colours.
3. `Pen`: add a front view and a side view in the 120 x 100 box, and a branch in `curled`.
   - Front: feet at y = 96, eyes near y = 38. Only y 0 to 71 shows when peeking, with `paws()` on the edge.
   - Side: facing right, reuse `body()` and `tail()`.
   - Sleep: only y 30 to 100 shows.
   - Draw eyes through `squashed(blink, at:)` and pupils through `looking()`.
4. Add the animal to the `switch` in `PetView.body`, and to its accessibility label.
5. `PetModel.swift`: default `name`, and the happy line in `moodText`.
6. `NotchView.swift`: a toy in `OtherSideView`.
7. Search for `.cat` and `== .dog` to find leftover two-way choices that would treat the new animal as a dog.
8. Settings cards come from `PetKind.allCases`. With more than two, check they still fit 540 points.

## New coat

Add it to `Coat.all`. With more than three, also change the limit in `PetModel.coat(_:)` and the `0..<3` loop in `SettingsView.swift`. Append only, because the saved value is an index.

## Finish

Add the animal's states to `Snapshots.swift`, then follow the `check-app` skill.
