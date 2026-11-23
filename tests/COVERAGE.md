# COVERAGE — what the suites actually watch

Updated 2026-10-30. `covered` = a check fails if this breaks. `partial` = something watches it but
not through the whole path. `missing` = nothing would notice. `parked` = deliberately not watched,
with the reason.

## Screens

| Surface | Reaches | Pixels | Text/a11y | State change |
|---|---|---|---|---|
| Home (clock, widgets, dock, header) | — (start state) | **covered** 01-home (2 captures) | **covered** 13 nodes + "Add app" | partial — nothing asserts a *changed* home |
| Settings panel | partial — the path depends on focus (BUGS B-003) | **covered** 02-settings | **covered** 22 nodes + "Application version" | missing — no setting is toggled and re-read |
| → Choose City (field + keyboard) | partial | **covered** 05 (2 captures) | partial — the typed text is not always in the dump (BUGS B-004) | missing — the city is not verified after a restart |
| → How-to tour (5 pages) | partial | partial — page 1 and 2 only (06) | partial — one page's text | missing — pages 3–5 never opened |
| → Default-launcher toggle → a11y popup | partial | **covered** 07 | **covered** 24 nodes + "Open Accessibility Settings" | missing — the toggle is never actually flipped |
| → Background picker (Images / Colors) | **missing** — the documented path opens nothing (BUGS B-005) | partial — 08 matches a wrong screen | partial | missing |
| Widget layout editor | **parked** — draws live widgets, no a11y tree of its own (see scenes-parked/README) | – | – | – |
| Add-app drawer | **parked** — needs a second installed app to be reachable | – | – | – |
| Weather / clock widgets | partial — they paint, nothing asserts their content | missing | missing | – |
| Prayer-times widget (`qmlPrayerTimes/`) | – | – | – | **covered elsewhere** — its own unit suite |
| Every screen's *reachability* | **covered** by `tests/nav/explore.py` (graph, determinism, traps) | – | – | – |

## Interactions

| Interaction | Status |
|---|---|
| Move the highlight with all four directions on the home screen | **covered** — the nav graph presses every key in every discovered state |
| Open a panel and come back | partial — BACK is pressed by the explorer, not asserted per scene |
| Type into the city field | partial — the frame matches, the text is not reliably visible to a11y |
| Toggle the default-launcher switch | missing |
| Change the background and keep it | missing |
| Add / remove a favourite app | missing — and the "plus" tile needs two apps to exist |
| Reorder the dock | missing |
| Reboot and come back to the same state | **covered** — resilience `cold-boot` (reports HOME role) |

## Failure modes

| Failure | Status |
|---|---|
| App killed while home | **covered** — resilience `force-stop` |
| First run (no data) | **covered** — resilience `clear-data`, and 7 unit tests on the store |
| Corrupt / unusable datastore | **covered** — `tst_DatastoreCompat.qml` (found B-002) |
| No network | **covered** — resilience `no-network`, `network-back` |
| Storage pressure | **covered** — resilience `storage` |
| Reboot / boot receivers | partial — `cold-boot` asserts the launcher, not the receivers' side effects |
| A widget or provider throwing | missing — no stub provider yet |
| Channel search / parse of YouTube pages | **covered** — `tst_YouTubeParse.qml` against fixtures cut from real pages |
| A channel tile surviving the app prune | **covered** — `tst_LauncherDataModel.qml` |
| A dead live id being refreshed | partial — the probe/resolve split is unit-tested; the network path is measured on the box only |
| Emulator dying mid-walk | **covered** — the harness fails loudly ("the device stalled") |

## Numbers

| Thing | Status |
|---|---|
| Cold start | **covered** — the box measures it nightly; the ratchet compares it |
| Key-to-focus latency | missing — nothing measures it |
| Memory over time | missing — the leak is known (150 MB/min) but not asserted |
| APK size | measured, not ratcheted |

## The honest gaps, in priority order

1. **No interaction scene at all.** The walk reads screens; it never changes something and checks
   it survived. That is the single biggest hole, and it hides a whole class of bug.
2. **Background picker unreachable with the documented path** (B-005) — a screen nobody can test.
3. **Focus instability** (B-003) makes every key-based scene a coin toss until scenes navigate by
   target instead of by hard-coded steps.
4. **Provider failure** — one throwing widget is all it takes to blank a TV.
5. **Key-to-focus latency** — the number a user feels most, currently unmeasured.
