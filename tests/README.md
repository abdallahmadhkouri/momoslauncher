# MomosLauncher — regression tests (run locally on the Mac)

> The single how-to for the testing system. A fresh AI session or a human:
> read this file, run the launcher you need. Design background lives in the vault:
> `PRJTS/MomosLauncher/TESTING-SYSTEM-V2-2026-10-10.md`.

## The suites

| suite | where | when | launcher |
|---|---|---|---|
| **emulator** (Android 34, arm64) | Mac — warm headless AVD | every code change (default) | `tests/run-emulator.sh` |
| **unit** (prayer times) | Mac + GitLab CI | whenever prayer-times code moves | see "Unit tests" below |

The **TV box** is covered in CI: nightly install → perf → a11y dump
(never touch it from here, and never during the day — it is Saif's TV).

## Run

```bash
./tests/run-emulator.sh           # build APK → walk (boots the AVD if needed) → compare
./tests/run-emulator.sh path.apk  # …or walk an existing APK
./tests/dispatch.sh               # run the covering suite(s) for origin/main..HEAD
./tests/dispatch.sh --dry-run     # just print the plan
./tests/run-unit.sh               # prayer-times unit tests (same recipe as CI)
```

Artifacts: `tests/out/<suite>-<timestamp>/` — screenshots, `diff-*.png` (red = changed),
logs (`replay.log`, `build.log`). Exit code 0 = pass, 1 = fail.

## The emulator walk

The emulator suite drives the app like a user with a remote — the scenes and the exact
buttons live in **`tests/walk.json`**:

```json
{ "scenes": [
  { "id": "home",     "keys": [] },
  { "id": "settings", "keys": ["UP", "OK"] }
] }
```

- `keys` — remote buttons, sent in order: `UP DOWN LEFT RIGHT OK BACK HOME MENU`.
  Anything else in the list is typed as **text** (rarely needed — e.g. a city name;
  spaces are sent as `%s`).
- Every scene starts with a **relaunch** (deterministic home + dock focus), then the keys,
  then the executor waits until two consecutive frames are identical before saving the
  screenshot and an a11y dump (`NN-<id>.png` / `.xml`).
- The executor waits for the relaunched window to hold **real input focus** (not just a
  rendered frame) and absorbs a platform quirk: after a cold start the **first injected
  key is eaten** — two harmless `LEFT` presses (clamped at dock index 0) absorb it before
  each scene's keys. `walk.json` never needs to know about this.
- The emulator is **kept warm**: the executor boots it only when it is not running
  (`emulator -avd momos_test -no-window`) and leaves it running afterwards.
  Stop it with `adb -s emulator-5554 emu kill`.
- The AVD is a **1080p TV panel** (1920x1080, 16:9, 320 dpi — the shape a real Android
  TV reports; configured via `hw.lcd.*` in the AVD's `config.ini`). The executor logs
  the display line on every run and warns when the shape is wrong; all baselines are
  captured at that shape.
- **Adding a screen = adding one line** to `walk.json` (+ its baseline in the same MR).
  If a menu moves, check the affected `keys` — a path that no longer arrives is a test
  failure, by design.

## Prerequisites (Mac, one-time — already installed 2026-10-10)

- Qt 6.12 at `/Users/saif/Qt/6.12.0` (kits: `macos`, `android_arm64_v8a`)
- Android SDK at `~/Library/Android/sdk`, **NDK 26.3** pinned
  (Qt 6.12 defaults to `/opt/android/r27c` which does not exist — never let it)
- `python3 -m pip install --user pillow` (used by `tools/imgdiff.py`)
- JDK via `/usr/libexec/java_home` (Java 21)
- the AVD `momos_test` — a true 1080p TV panel (1920x1080, 16:9, 320 dpi via `hw.lcd.*`
  in its `config.ini`); the executor logs the shape on every run and warns when it is wrong

## Layout

```
tests/
├── run-emulator.sh         ← launcher: emulator suite
├── run-unit.sh             ← unit tests (same recipe as CI)
├── dispatch.sh             ← picks the suites from a diff and runs them
├── walk.json               ← the scenes + the remote-key path to each (shared walk definition)
├── emulator/emulator-replay.sh   ← the walk executor (warm AVD, auto-boot, keys, settle, shots, a11y)
├── qml/tst_PrayTimesController.qml
├── tools/imgdiff.py        ← screenshot compare (masks + tolerance)
├── masks.json              ← dynamic regions per scene (clock, weather, status bar, the settings build string) — kept so they don't false-positive
├── baselines/emulator/     ← committed reference images (one per walk scene)
└── out/                    ← run artifacts (gitignored)
```

## Baselines — the review workflow

Screenshots are compared against `baselines/emulator/<scene>.png`.
**When a UI change is intentional:** run the suite, look at the produced `diff-*.png`,
and if the change is what you wanted, copy the new capture over the baseline
**in the same merge request as the change** — then the MR shows exactly what changed visually.

## Triage with GammaRay (microscope — never a gate)

GammaRay 3.4.1 is built from source against Qt 6.12 on the Mac and ready to use:
`~/git/gammaray/build/GammaRay.app`. The normal workflow is **launch mode**:

```bash
~/git/gammaray/build/GammaRay.app/Contents/MacOS/gammaray \
  ~/git/momoslauncher/build_macos/MomosLauncher.app/Contents/MacOS/MomosLauncher
```

- Use it to inspect focus/key-path problems, verify `objectName`s, or watch the scene
  graph while reproducing a walk scene by hand.
- Attaching to an already-running app cannot work over non-interactive SSH on macOS
  (debug permission) — use launch mode.
- The macOS build forces OpenGL (`setGraphicsApi` in `main.cpp`) because GammaRay does
  not support Metal — do not remove that line if you want GammaRay to keep working.
- It is a debugging aid: the emulator walk still decides pass/fail.

## Unit tests (local, same recipe as CI)

```bash
cd qmlPrayerTimes
cmake -B build-mac -DCMAKE_BUILD_TYPE=Debug -DCMAKE_PREFIX_PATH=/Users/saif/Qt/6.12.0/macos
cmake --build build-mac --parallel
QML_IMPORT_PATH=$PWD/build-mac/src/qmlPrayerTimes \
  "$(find build-mac -type f -name tst_qmlPrayerTimes | head -1)" \
  -input ../tests/qml/tst_PrayTimesController.qml
```

## Who runs what (the trigger model)

`tests/dispatch.sh` applies the model: it reads the diff and runs the covering suites —
**emulator for every code change** (it is the app's only visual tier), plus **unit tests**
whenever prayer-times code moves. Agents run it per change; it is also a good pre-push
check for a human. The box runs itself nightly in CI — never run anything against it from here.

Coverage grows over time: explore a flow once, freeze it into a walk scene, it runs forever.
Every bug becomes a test. Agent-side how-to: skill `momoslauncher-regression-tests`.
