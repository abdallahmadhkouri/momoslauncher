# AGENTS.md — MomosLauncher

> **Single reference for any AI agent (or new human) working in this repository.**
> Read it first: what the project is, how to build and test it, the rules that have already
> cost time once, and where everything lives.
> Hermes/agent sessions: the vault carries session state — `PRJTS/MomosLauncher/TASKS.md`
> (session handoff), `PRJTS/MomosLauncher/TESTING-STRATEGY-2026-10-11.md` (test plan).

---

## What this is

A Qt 6.12 / QML launcher for Android TV (branded "ATV Launcher"): widgets (digital clock,
weather, prayer times), app management, backgrounds, accessibility. Ships to Google Play.

**Work tracking lives in GitLab** (this project): issues, MRs, board — labels `type::` /
`area::` / `workflow::`, milestones *Verification system* + *Play v0.1*. Session state lives
in the vault, not here.

## Machines

| Machine | Role |
|---|---|
| **MacBook** | ALL Qt work: builds, emulator, tests, GammaRay. Never build Qt anywhere else. |
| **TV box** (Xiaomi Mi Box 3, Android 9 / API 28, armv7) | The performance oracle. **Nights only — it is Saif's daily TV.** `BOX_PAUSED=1` suspends all box work. |
| The VPS / other machines | No Qt toolchain — do not attempt builds there. |

Exact paths, versions and SSH routes: vault docs (`PRJTS/MomosLauncher/`) and the `qt` Hermes
profile's `references/DEVICE-MATRIX.md` / `references/PITFALLS.md`.

## Build

```bash
git submodule update --init --recursive     # widgets (GitLab) + qmlPrayerTimes (GitHub)

# macOS desktop — the dev loop
cmake -G Ninja -DCMAKE_PREFIX_PATH="$HOME/Qt/6.12.0/macos" -DCMAKE_BUILD_TYPE=Debug -B build_macos .
cmake --build build_macos

# Android debug APK (armv7 is what the box runs)
export ANDROID_SDK_ROOT="$HOME/Library/Android/sdk"
export ANDROID_NDK_ROOT="$ANDROID_SDK_ROOT/ndk/26.3.11579264"
qt-cmake . -G Ninja -B build_android && cmake --build build_android --target apk
```

**One Qt version everywhere: 6.12** (Mac, CI image, emulator, box). `version_code` = git
commit count + 1, fixed at CMake configure time — reconfigure to refresh it.

## Tests — every change runs the covering suite, on the Mac

Full how-to: **`tests/README.md`** (the canonical document for this section).

| suite | what it proves | launcher |
|---|---|---|
| **emulator walk** | every screen, remote-key driven — pixels vs expected images + a11y asserts | `tests/run-emulator.sh` |
| **unit** | prayer-times arithmetic | `tests/run-unit.sh` |
| **unit-app** | app QML logic (launcher persistence, …) through the stub harness | `tests/run-unit-app.sh` |
| **dispatcher** | picks the covering suites from a diff — run this by default | `tests/dispatch.sh [--dry-run]` |

- Tests live **with the code** and run locally; CI runs the same suites on every push, and the
  box pass runs nightly (results → GitLab issue #9 via the vault reporter).
- The emulator (warm headless AVD, true 1080p panel) is the **single visual tier**.
- **Baselines update in the same MR** as an intentional UI change — the MR diff then shows
  exactly what changed visually.
- Deterministic tools detect; AI only triages. **GammaRay** (launch mode) is the microscope,
  never a gate — see `tests/README.md`.

## CI / CD (GitLab)

- Everything runs on the project-owned image **`qt-ci:6.12`** (recipe: `ci/qt-android/`;
  rebuilt by a manual kaniko job after recipe changes).
- Every push: Android debug build + *Unit tests (prayer times)* + *Unit tests (app QML)*.
- Tags: armv7 + arm64 release builds → signed → Google Play (fastlane, internal track).
- The box pass: nightly schedule + manual pipelines with `DELIVER_TO_BOX=1`; the job only
  measures and leaves artifacts — a VPS reporter publishes them.
- The runner holds **no credential**; nothing secret belongs in `.gitlab-ci.yml`.

## Rules that have already cost time — do not relearn them

- **Never `adb install` on the TV box by hand.** On HC4 run `~/box-install.sh <apk>`; in CI the
  path is `ci/box-deliver.sh`. A streamed install dies at ~40 % on this box, and every package
  replace wipes the accessibility grant — which is the *only* reason the launcher behaves as the
  home screen. Both scripts push + `pm install`, restore the grant and prove HOME comes back.
  A cron on HC4 (`~/box-a11y-guard.sh`, every 10 min) repairs a wiped grant as a last resort.
- **`Main.qml` keeps `visible: true`.** Deleting it hid the window on Android once.
- **Never scp files into the Mac worktree — sync via git.** A stale HEAD builds an old
  `version_code`; the install then fails with `INSTALL_FAILED_VERSION_DOWNGRADE` (the test
  executor now refuses to walk a stale binary, but don't create the situation).
- **The QML modules are STATIC.** A separate test binary cannot `import launcher` — the test
  harness must be built inside this tree (`MOMOS_BUILD_TEST_HARNESS=ON`, `tests/qml/harness/`).
- **The cold start eats the first injected key** (box and emulator). The walk's no-op warm-up
  absorbs it; never remove that, and keep the scene-count guard — a partial run must never pass.
- **The AVD's 1080p shape lives in `config.ini`** (`hw.lcd.*`); `wm size` overrides silently
  no-op — do not trust them.
- **The debug keystore is committed** (`android/debug.keystore`) and copied to `~/.android/` in
  CI; without it every build gets a fresh signature and wipes the box on update.

## Where everything lives

| What | Where |
|---|---|
| Test system how-to | `tests/README.md` (this repo) |
| Work items (issues, MRs, board) | GitLab, this project |
| Session state / handoff | vault `PRJTS/MomosLauncher/TASKS.md` |
| Testing strategy (phases, targets) | vault `PRJTS/MomosLauncher/TESTING-STRATEGY-2026-10-11.md` |
| Project identity & history | vault `PRJTS/MomosLauncher/MomosLauncher.md`, `PLAN-DEV-PROCESS-2026-10-04.md` |
| Qt engineering system (skills, pitfalls) | Hermes `qt` profile — `gitlab.com/company31/hermes-qt-profile` |

---

# Reference

## Technology Stack

### Core Technologies
- **Framework**: Qt 6.12 with QML (single version everywhere — Mac, CI, emulator, box)
- **Programming Languages**:
  - QML (User Interface)
  - C++ (Backend/Platform Integration)
  - Java (Android-specific functionality)
- **Build System**: CMake
- **Target Platforms**:
  - Android TV (Primary)
  - macOS (dev loop only — not a test tier)

### Key Dependencies
- Qt6::Quick (QML engine)
- Qt6::Widgets (macOS support only)
- Android SDK (min 28 / target 34)
- OpenSSL (Network security)

## Project Structure

```
momoslauncher/
├── android/                    # Android-specific configuration
│   ├── AndroidManifest.xml    # App permissions and activities
│   ├── src/                   # Java source code
│   └── ssl/                   # SSL libraries for Android
├── launcher/                   # Main launcher module
│   ├── Launcher.qml           # Primary launcher interface
│   ├── LauncherDataModel.qml  # App-list persistence (load/save/validate)
│   ├── FavgridDelegate.qml    # Grid view for favorites
│   ├── FavlistDelegate.qml    # List view for favorites
│   └── AddingListDrawer.qml   # App addition interface
├── widgets/                    # Widget system (submodule)
│   ├── digitalClock/          # Clock widget
│   ├── simpleWeather/         # Weather widget
│   └── weekWeather/           # Extended weather widget
├── qmlPrayerTimes/            # Islamic prayer times module (submodule)
├── services/                   # Backend services
│   └── Http.qml               # HTTP communication
├── pages/                      # UI pages/screens
├── controls/                   # Custom UI controls
├── src/                       # C++ source code
│   ├── platform.cpp/.h        # Platform abstraction
│   └── iconprovider.cpp/.h    # Icon handling
├── tests/                     # The test system (see tests/README.md)
├── ci/qt-android/             # The project-owned Qt 6.12 CI image recipe
├── Main.qml                   # Application entry point
├── DataModel.qml              # Data management
└── CMakeLists.txt             # Build configuration
```

## Core Features

### 1. Launcher Interface
- **Customizable Home Screen**: Users can arrange favorite applications
- **Multiple View Modes**: Grid and list views for app organization
- **Focus Management**: TV-friendly navigation using remote controls
- **Inactivity Timer**: Auto-dimming after 60 seconds of inactivity

### 2. Widget System
- **Modular Architecture**: Pluggable widget system
- **Built-in Widgets**: Digital Clock · Weather (current + weekly) · Islamic Prayer Times
- **Layout Management**: 6-position widget layout system
- **Dynamic Loading**: Widgets can be added/removed at runtime

### 3. Location Services
- **Automatic Location Detection**: IP-based geolocation using ipapi.com
- **Manual Location Selection**: Country and city picker
- **Google Places Integration**: City autocomplete
- **Cached Data**: Countries stored locally for offline access

### 4. Background Management
- Solid colors, gradients, custom images; remote image URLs; author attribution

### 5. Settings & Configuration
- **Persistent Settings**: Qt Settings framework integration
- **Country/City Selection**, **Accessibility Options** (home button remapping), **First Launch Tour**

### 6. Android TV Integration
- **Leanback Launcher**, custom **Home Button Handling**, **Accessibility Service**,
  **Package Change Detection** (automatic app list updates)

## Architecture Patterns

- **Modular QML**: each major component is a QML module; widgets are loadable plugins.
- **Centralized Data Model**: `DataModel.qml` + `LauncherDataModel.qml` manage state and
  settings persistence (JSON datastore).
- **Platform Abstraction**: C++ exposes platform services to QML through **context
  properties** (`__platform`, `SDK`, …) — tests stub these (`tests/qml/harness/`).

## Android Deployment

- **Package**: `com.momoslab.momosLauncher` — HOME + LEANBACK_LAUNCHER intents
- **Permissions**: BIND_ACCESSIBILITY_SERVICE, QUERY_ALL_PACKAGES, network
- **SSL**: OpenSSL 3 libraries bundled for Android

## API Integrations

- **Google Places API** — city autocomplete/geocoding
- **ipapi.com** — automatic location detection
- **restcountries.com** — country list/flags
- **openweathermap.org** — weather (in the `widgets` submodule)
- **Custom image CDN** — backgrounds

*API keys should be moved to secure configuration (open item).*

## Future Considerations

- API key security; offline mode; widget SDK for third parties; internationalization;
  further startup-time reduction; cloud settings sync.
- Automated coverage keeps growing: unit suites, scene folders for every screen, a11y
  assertions per scene, and the perf gate on the box (vault strategy doc, phases P2–P5).

---

## Development Guidelines

### Commit Messages
- Keep commit messages short and descriptive; present tense.
- No agent attribution in commit messages.
- Focus on what the change does, not how it was made.
