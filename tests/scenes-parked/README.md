# Parked scenes

Scene folders live in `tests/scenes/` and are walked by `tests/run-emulator.sh`.
A folder here is a scene that **cannot be driven reliably on the emulator as it is** — it is
kept because the scene itself is right, and revived as soon as its precondition can be created
by the test instead of assumed from the device.

## 03-drawer

The app drawer (`launcher/AddingListDrawer.qml`) opens only from the **"Add app" tile inside the
favourite-apps row** (`FavgridDelegate.qml:59`, `FavlistDelegate.qml:67`). With a single app
installed in the emulator the row is `[Play Store][+]`, `DOWN` lands on `Play Store`, `RIGHT`
does not move, and no key sequence reaches the `+` tile:

| sequence | result |
|---|---|
| `DOWN,OK` | launches Play Store |
| `DOWN,DOWN,OK` | launches Play Store |
| `DOWN,RIGHT,OK`, `DOWN,RIGHT,RIGHT,OK`, `DOWN,DOWN,RIGHT,OK` | back to home |
| `DOWN,LEFT,OK` | launches Play Store |

The old assertions (`Files`, `Clock`) also expect apps no Android TV image ships.

**To revive it:** the walk installs a small fixture APK of its own before the run (one more
launcher activity in the row makes `+` reachable, and makes the row's contents deterministic
without depending on anything the image happens to contain). Then re-shoot `expected/tv-x86_64/`
and assert the drawer by its own strings, not by app names.
