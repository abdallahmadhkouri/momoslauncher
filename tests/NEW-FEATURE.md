# A new feature landed — what now? (five minutes, every time)

The suite is only as good as the habit of extending it. This is the habit, as a checklist that
takes a few minutes and never needs a meeting.

## 1. Pick the cheapest tier that can see the change

| The change touches… | Cheapest honest check | Where it goes |
|---|---|---|
| data logic (a model, a store, parsing, pruning) | QML unit test, offscreen, no device | `tests/qml/tst_*.qml` |
| a promise to Android or to the user (HOME role, boot, a provider) | a contract row + the check that enforces it | `tests/CONTRACTS.md` |
| which screens exist / what the remote can reach | navigation graph | `tests/nav/explore.py` (it discovers, nothing to write) |
| how a screen looks | a scene with a capture | `tests/scenes/<NN-name>/` |
| speed or memory | the perf ratchet | `ci/perf-baseline.json` (only re-record when the change is deliberate) |
| what happens on a bad day (no network, no space, a crash) | resilience scenario | `tests/resilience/run-resilience.sh` |

If a change touches none of those, say so in the MR — "no test" is allowed, "no thought" is not.

## 2. New screen or new state? Scaffold the scene

```bash
ci/new-scene.sh 09-dialog "the confirm dialog, opened from settings"
```

That creates `tests/scenes/09-dialog/` with `sequence.json`, `assert.json`, `masks.json` and a
README that says what to fill in. Then:

```bash
tests/run-emulator.sh            # the runner reports "NO expected image" and saves the capture
# look at the capture, decide whether what you see is CORRECT (see BUGS.md - current behaviour is
# not the reference), then commit it as tests/scenes/09-dialog/expected/tv-x86_64/<name>.png
tests/run-emulator.sh            # second run must be 0.000 % and every assertion green
```

**One rule that is not negotiable:** if the capture shows something wrong, that is a bug report
(`tests/BUGS.md` + `ci/bug-demo.sh`), not a baseline. A baseline committed from a broken screen is
a test that defends the bug forever.

## 3. Say what the screen must contain, not only how it looks

`assert.json` is what catches a screen that renders empty but still matches a picture:

```json
{ "min_named_nodes": 20, "must_contain": ["Choose City", "Application version"] }
```

Prefer strings that belong to the product over strings that belong to the device (never an
installed app's name, never a clock, never a build number).

## 4. Update the two ledgers in the same MR

- `tests/CONTRACTS.md` — if the feature creates or changes a promise, it gets a row.
- `tests/COVERAGE.md` — flip the surface from "missing" to the tier that now covers it.

## 5. When a check fails and the behaviour is correct

That is not a five-minute fix; it is a decision, and it must be recorded:

1. Add or move a row in `tests/BUGS.md` with state `expected`.
2. Add an entry to `tests/accepted-behaviour.json` naming **the check it silences** (a mask, an
   assertion token, a `nav_ignore` prefix) — nothing blanket.
3. Only then adjust the scene/mask/assert, in the same MR, with the ledger row referenced in the
   commit message.

Without step 2 the same argument comes back next session, and the suite quietly drifts towards
whatever the app happens to do.

## 6. Before opening the MR

- `tests/dispatch.sh --dry-run <base> <head>` says which suites your diff requires.
- Run those suites. Attach the result to the MR (a screenshot of `RESULT: PASS` is enough).
- If you touched the walk: the second run must be identical to the first, otherwise it is not a
  baseline, it is a coincidence.
