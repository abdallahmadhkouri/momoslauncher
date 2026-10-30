# MomosLauncher — regression tests

> The single how-to for the testing system. A fresh AI session or a human: read this file, then
> the four documents below. Design background lives in the vault:
> `PRJTS/MomosLauncher/TESTING-STRATEGY-2026-10-28.md` (the four pillars) and
> `TESTING-STRATEGY-2026-10-11.md`.

**Start here — the four documents that decide things:**

| file | answers |
|---|---|
| `CONTRACTS.md` | what the app promises, and where each promise is checked (read before a rewrite) |
| `COVERAGE.md` | what is watched today, and the honest gaps |
| `BUGS.md` | suspects, evidence, and the owner's verdict — **no fix before a verdict** |
| `NEW-FEATURE.md` | the five-minute habit for extending the suite when a feature lands |
| `accepted-behaviour.json` | behaviours the owner has declared correct; the suites read it so a decision made once stays made |

**Current behaviour is not the reference.** This app has known bugs, so a failing test and a wrong
app are different claims. To prove a bug, record it (`ci/bug-demo.sh --repeat 3`), send the clip,
and wait for the verdict.

## The suites

| suite | where | when | launcher |
|---|---|---|---|
| **emulator** (Android TV, API 36, x86_64) | the VM `asus-qt` — resident `momos_tv` AVD | every code change (default) | `tests/run-emulator.sh` |
| **navigation graph** | the same emulator | nightly / when screens change | `tests/nav/explore.py` |
| **resilience** | the same emulator | nightly / before a release | `tests/resilience/run-resilience.sh` |
| **unit** (prayer times) | VM + GitLab CI | whenever prayer-times code moves | `tests/run-unit.sh` |
| **unit-app** (app QML) | VM + GitLab CI | whenever `launcher/` or other tested QML logic moves | `tests/run-unit-app.sh` |

The **TV box** is covered in CI: nightly install → perf → a11y dump, and the perf ratchet compares
it against `ci/perf-baseline.json`.

## Run

```bash
./tests/run-emulator.sh           # build APK → walk (boots the AVD if needed) → compare
./tests/run-emulator.sh path.apk  # …or walk an existing APK
./tests/dispatch.sh               # run the covering suite(s) for origin/main..HEAD
./tests/dispatch.sh --dry-run     # just print the plan
./tests/run-unit.sh               # prayer-times unit tests (same recipe as CI)
./tests/run-unit-app.sh           # app-QML unit tests (launcher persistence, …; same recipe as CI)
```

Artifacts: `tests/out/<suite>-<timestamp>/` — screenshots, `diff-*.png` (red = changed),
logs (`replay.log`, `build.log`). Exit code 0 = pass, 1 = fail.

## The walk — one test = one folder (format v3)

`tests/scenes/<NN-id>/` is a self-contained test. Adding a test = **adding a folder**;
the MR diff then shows its expected images.

```
tests/scenes/02-settings/
├── sequence.json     ← what to press, what to capture (the script)
├── expected/         ← the expected image(s), by capture name
│   └── settings.png
├── masks.json        ← optional: dynamic regions (clock, build string…) as fractions
└── assert.json       ← optional: a11y assertions (min named nodes, required strings)
```

`sequence.json` — steps run in order, from a fresh launch:

```json
{ "description": "The settings menu, opened from the dock.",
  "steps": [
    { "keys": ["UP", "OK"] },        // remote buttons, sent in order
    { "capture": "settings.png" },   // screenshot + a11y dump
    { "restart": true },             // …or relaunch the app mid-test (persistence tests)
    { "capture": "settings-after-restart.png" }
  ] }
```

- `keys` — `UP DOWN LEFT RIGHT OK BACK HOME MENU`; any other token is typed as
  **text** (rarely needed — e.g. a city name; spaces → `%s`).
- One action per step is the convention; a capture name says where the image lands
  (run dir mirrors this layout under `out/…/replay/<scene>/`).
- Every capture: the executor waits until two consecutive frames are identical
  (async content!) and saves screenshot + a11y dump.
- Every scene starts with a **relaunch** (deterministic home + dock focus). The
  executor waits for real input focus and absorbs a platform quirk: after a cold
  start the **first injected key is eaten** — two harmless `LEFT` presses (clamped
  at dock index 0) absorb it before a scene's keys. Never send that warm-up after a
  mid-scene `restart` step.
- `assert.json` — checked against the **last** capture's a11y dump:
  `{"min_named_nodes": 15, "must_contain": ["Application version"]}` (a node counts
  as named when its text or content-desc is non-empty).
- The emulator is **kept warm**: booted only when missing, left running afterwards.
  Stop it with `adb -s emulator-5554 emu kill`.
- The AVD is a **1080p TV panel** (1920x1080, 16:9, 320 dpi; `hw.lcd.*` in the AVD's
  `config.ini`). The executor logs the display line on every run and warns when the
  shape is wrong; all expected images are captured at that shape.

## Prerequisites (Mac, one-time — installed 2026-10-10, Qt updated to 6.12)

- Qt 6.12 at `/Users/saif/Qt/6.12.0` (kits: `macos`, `android_arm64_v8a`)
- Android SDK at `~/Library/Android/sdk`, **NDK 26.3** pinned
  (Qt defaults to `/opt/android/r27c` which does not exist — never let it)
- `python3 -m pip install --user pillow` (used by `tools/imgdiff.py`)
- JDK via `/usr/libexec/java_home` (Java 21)
- the AVD `momos_test` — a true 1080p TV panel (see above)

## Layout

```
tests/
├── run-emulator.sh         ← launcher: emulator suite
├── run-unit.sh             ← unit tests (same recipe as CI)
├── run-unit-app.sh         ← app-QML unit tests (harness lives inside the app tree)
├── dispatch.sh             ← picks the suites from a diff and runs them
├── scenes/                 ← one folder per test (sequence + expected images + masks/asserts)
├── emulator/emulator-replay.sh   ← the walk executor (warm AVD, auto-boot, steps, settle, shots, a11y)
├── qml/tst_PrayTimesController.qml
├── qml/tst_LauncherDataModel.qml
├── qml/harness/            ← Qt Quick Test harness (__platform stub; built in-tree, opt-in flag)
├── tools/imgdiff.py        ← screenshot compare (per-scene masks + tolerance)
├── tools/a11ycheck.py      ← a11y assertions (min named nodes, required strings)
└── out/                    ← run artifacts (gitignored)
```

## Expected images — the review workflow

A capture is compared against `scenes/<id>/expected/<capture>` with that scene's masks.
**When a UI change is intentional:** run the suite, look at the produced `diff-*.png`,
and if the change is what you wanted, copy the new capture over the expected image
**in the same merge request as the change** — then the MR shows exactly what changed visually.
Masks: only truly dynamic regions (clock, weather, status bar, the settings build
string). They were tuned empirically — do not guess: run, look at the `diff-*.png`,
check the bbox, adjust.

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

## App unit tests (the harness)

`tests/qml/tst_*.qml` (except the prayer one) run through `tests/qml/harness/` — a Qt Quick
Test binary that injects a **stubbed `__platform`** (the app's QML talks to C++ through context
properties), so components like `LauncherDataModel` run offscreen: no device, no network, no
wall clock.

The app's QML modules are **static** — a separate binary cannot import them
(`plugin launcherModuleplugin not found`, learned the hard way). So the harness is built
**inside the app tree** behind an opt-in flag, links the module plugins the same way the app
executable does, and the runner builds only the test target:

```bash
./tests/run-unit-app.sh                  # every suite in tests/qml/ except the prayer one
./tests/run-unit-app.sh tests/qml/tst_LauncherDataModel.qml   # one suite
```

Adding a suite = add `tests/qml/tst_*.qml` (import `QtTest` + the module under test). CI runs
them in the *Unit tests (app QML)* job.

## Who runs what (the trigger model)

`tests/dispatch.sh` applies the model: it reads the diff and runs the covering suites —
**emulator for every code change** (it is the app's only visual tier), plus **unit tests**
whenever prayer-times code moves and **app-QML unit tests** when `launcher/` or other tested
QML logic moves. Agents run it per change; it is also a good pre-push
check for a human. The box runs itself nightly in CI — never run anything against it from here.

Coverage grows over time: explore a flow once, freeze it into a scene folder, it runs forever.
Every bug becomes a test. Agent-side how-to: skill `momoslauncher-regression-tests`.
