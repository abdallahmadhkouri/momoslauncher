# MomosLauncher — regression tests (run locally on the Mac)

> The single how-to for the testing system. A fresh AI session or a human:
> read this file, run the launcher you need. Design background lives in the vault:
> `PRJTS/MomosLauncher/TESTING-SYSTEM-V2-2026-10-10.md`.

## The suites

| suite | where | when | launcher |
|---|---|---|---|
| **desktop** (macOS app) | Mac — invisible window | every change (default) | `tests/run-desktop.sh` |
| **emulator** (Android 34, arm64) | Mac — headless AVD | changes touching **accessibility** or **Java/native** | `tests/run-emulator.sh` |
| **unit** (prayer times) | Mac + GitLab CI | every push | see "Unit tests" below |

The **TV box** is a fourth target, but it lives in CI: nightly install → perf → a11y dump
(never touch it from here, and never during the day — it is Saif's TV).

## Run

```bash
./tests/run-desktop.sh            # build → capture → compare vs baselines
./tests/run-emulator.sh           # build APK → boot AVD → replay → compare
./tests/run-emulator.sh path.apk  # …or replay an existing APK
./tests/dispatch.sh               # run the covering suite(s) for origin/main..HEAD
./tests/dispatch.sh --dry-run     # just print the plan
./tests/run-unit.sh               # prayer-times unit tests (same recipe as CI)
```

Artifacts: `tests/out/<suite>-<timestamp>/` — screenshots, `diff-*.png` (red = changed),
logs (`replay.log`, `capture.log`, `build.log`). Exit code 0 = pass, 1 = fail.

The desktop run **walks the app in capture mode** — home, settings menu, app drawer, widget
editor — one PNG per scene, and waits for each frame to **stabilize** (two identical grabs a
few hundred ms apart) before saving, so async content (app icons, remote images) can never be
recorded half-loaded. A full walk takes ~8–10 s.

## Prerequisites (Mac, one-time — already installed 2026-10-10)

- Qt 6.12 at `/Users/saif/Qt/6.12.0` (kits: `macos`, `android_arm64_v8a`)
- Android SDK at `~/Library/Android/sdk`, **NDK 26.3** pinned
  (Qt 6.12 defaults to `/opt/android/r27c` which does not exist — never let it)
- `python3 -m pip install --user pillow` (used by `tools/imgdiff.py`)
- JDK via `/usr/libexec/java_home` (Java 21)
- an active macOS GUI session for the desktop capture (the window is created but never shown)

## Layout

```
tests/
├── run-desktop.sh          ← launcher: desktop suite
├── run-emulator.sh         ← launcher: emulator suite
├── run-unit.sh             ← unit tests (same recipe as CI)
├── dispatch.sh             ← picks the suites from a diff and runs them
├── emulator/emulator-replay.sh   ← the replay itself (boot, install, launch, shots, a11y, crash check)
├── qml/tst_PrayTimesController.qml
├── tools/imgdiff.py        ← screenshot compare (masks + tolerance)
├── masks.json              ← dynamic regions per screen (clock, weather, status bar) — kept so they don't false-positive
├── baselines/<suite>/      ← committed reference images
└── out/                    ← run artifacts (gitignored)
```

## Baselines — the review workflow

Screenshots are compared against `baselines/<suite>/<screen>.png`.
**When a UI change is intentional:** run the suite, look at the produced `diff-*.png`,
and if the change is what you wanted, copy the new capture over the baseline
**in the same merge request as the change** — then the MR shows exactly what changed visually.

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
**desktop by default**; **+ emulator** when the diff touches accessibility (`Accessible.*`) or
Java/native code; **unit tests** for prayer-times logic. Agents run it per change; it is also a
good pre-push check for a human. The box runs itself nightly in CI — never run anything
against it from here.

Coverage grows over time: explore a flow once, freeze it into a replay, it runs forever.
Every bug becomes a test. Agent-side how-to: skill `momoslauncher-regression-tests`.
