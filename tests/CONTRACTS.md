# CONTRACTS — what this app promises, and where each promise is tested

A screenshot test breaks the moment the design changes. A test of a *promise* does not. This
file is the short list of promises MomosLauncher makes to Android and to its user, where each
one is checked, and — for anything not checked yet — what would check it. Read it before a
rewrite: these are the tests that must stay green when the screens are rebuilt.

| # | Promise | Why it matters | Tested by |
|---|---|---|---|
| 1 | It is the default HOME app | Without it the TV boots to a stock launcher and the user cannot get back | `tests/resilience/run-resilience.sh` → `home-role`, `force-stop`, `cold-boot` |
| 2 | It survives a reboot before/after unlock | `BOOT_COMPLETED` + `LOCKED_BOOT_COMPLETED` receivers run unattended; a throw there is a boot loop | `tests/resilience/run-resilience.sh` → `cold-boot` |
| 3 | The home screen loads from any datastore it could have written | User data outlives app versions | `tests/qml/tst_DatastoreCompat.qml`, `tst_LauncherDataModel.qml` |
| 4 | The app row reflects installed apps, never a hard-coded list | Apps appear/disappear all the time (`PACKAGE_ADDED/REMOVED`) | `tst_LauncherDataModel.qml` (seeding + pruning); the walk asserts the row by text (`"Add app"`) |
| 5 | Every screen is reachable, and the highlight cannot get stuck | Remote-only UI: a trap is a dead TV | `tests/nav/explore.py` (graph invariants) |
| 6 | Settings and background choices survive a restart | Losing them on every boot is the classic launcher defect | walk scene `01-home` (state after `restart`); interaction scene still missing |
| 7 | It is on screen within ~2 s of being launched | A launcher that hesitates is a TV that feels broken | `ci/perf-ratchet.py --box` (nightly, real hardware), `--emulator` (walk launch times) |
| 8 | It never crashes on a first run, with no network, or under storage pressure | Those are the conditions of a real TV in a real home | `tests/resilience/run-resilience.sh` |
| 9 | A widget/provider failing does not take the home screen down | `qmlPrayerTimes` and `widgets/` are separate submodules with their own release cadence | not yet — needs a stub provider that throws; planned |
| 10 | Its UI strings exist and are labelled for accessibility | Android TV exposes a11y; the walk reads it to assert anything at all | `tests/scenes/*/assert.json` (per-scene `min_named_nodes`, `must_contain`) |
| 11 | A channel tile is never removed by the "app no longer installed" prune | Channel tiles are not packages; before the guard, every reboot deleted them | `tests/qml/tst_LauncherDataModel.qml` → `test_validate_keeps_live_entries`, `test_channel_entries_do_not_disturb_app_pruning` |
| 12 | A channel tile survives a reboot and an app update | The user adds a TV channel once; losing it is the same defect as losing a favourite app | `tst_LauncherDataModel.qml` → `test_channel_entry_survives_a_reload`; `tst_DatastoreCompat.qml` for old stores |
| 13 | One press on a channel tile plays — no "Open with" chooser | Measured: a bare https URL opens the chooser, a pinned intent plays | not automatable in CI; measured on the box 2026-11-22 (MR evidence). The pinning lives in `Launcher.java: openYouTubeUrl` |
| 14 | Nothing in the feature runs at start-up | The launcher's cold start must not pay for a feature the user may never open | `ci/perf-ratchet.py` (cold start unchanged is the expectation); the code only fetches on a press |

## How to add a promise

1. Write the property in one sentence, in terms of what the user can observe.
2. Put the check where it is cheapest to keep: QML unit (data), navigation graph (structure),
   resilience (environment), perf ratchet (speed), visual walk (appearance).
3. Add the row to this table in the same MR — an untracked promise is a promise nobody keeps.

## What is deliberately not promised

- Exact pixels: the walk compares frames, but as a regression net, not as a specification.
- A particular dock layout: the dock is filled from whatever is installed, so it is asserted by
  text, never by picture.
