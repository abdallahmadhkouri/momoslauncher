# BUGS — the evidence ledger

Every suspect gets a row here **before** anyone changes code. Current behaviour is not the
reference: this app has known bugs, so "the test fails" and "the app is wrong" are different
claims, and only the owner can settle which one it is.

The rule, in order:

1. **Record** the suspect with the exact steps that show it, as a **video** (`.mp4`) — a still image
   cannot show a sequence, and the owner must see the behaviour, not a frame of it.
2. **Prove it reproduces** — `ci/record-bug.sh --repeat 3` must end on the same *screen* three times
   (labels only: clock and build stamp stripped, or every run would "differ").
3. **Prove the clip has a "before"** — the tool refuses to continue if the screen changed between
   the readiness check and the first frame, and refuses an empty tree (a sleeping emulator looks
   exactly like an app that renders nothing).
4. **Look at it before sending** — open the first, middle and last still and describe exactly what
   is on them. A clip was once sent that started on the Play Store with no "before": it proved
   nothing and cost an hour.
5. **Show it**, say what the expected behaviour is, and ask for a verdict. No fixing before the
   answer.
6. **Record the answer.** `confirmed` → fix it and point the row at the test that now guards it.
   `expected` → the row moves to `ACCEPTED-BEHAVIOUR.md` and the check stops flagging it. That
   second move is the important one: the suite must learn, not just the agent.

States: `awaiting-confirmation` · `confirmed` · `expected` (not a bug) · `fixed` · `stale`

| id | what happens | how to see it | reproduces | state |
|----|--------------|---------------|-----------|-------|
| B-001 | The home app row is filled from whatever is installed (first three launcher apps, `HashMap` order), so the dock — and where `UP` lands — changes with the emulator's app inventory | install/uninstall any launcher app, relaunch, compare the dock | yes (cold boot vs warm) | **fixed in the suite**: row masked, asserted by text. Whether the *app* should seed a stable row is a product decision → B-005 |
| B-002 | A datastore of `[]` or `{"apps": []}` parses into zero rows and the home screen is left with no "plus" tile: the launcher runs, looks fine, and cannot add an app | `pm clear` + write `[]` into the store, relaunch | yes | **fixed** (needs an old build to demo) — `tst_DatastoreCompat.qml` guards it |
| B-003 | **Focus after a fresh launch is not stable.** From home: sometimes `UP` does nothing at all (probed four times, window and focused node unchanged); sometimes `UP, UP` lands on the Play Store sign-in page where no key does anything | `ci/bug-demo.sh --title ... --keys "UP UP UP" --repeat 3` — **it refuses to call it reproducible** | **no** — differs run to run | **awaiting-confirmation** — needs the owner's eye, and probably a different entry point than "press keys and hope" |
| B-004 | The settings tour's text is sometimes absent from the accessibility dump while the frame matches, so the assertion fails on a screen that is visibly correct | run the walk twice, compare `a11y` counts | intermittent | **test fragility, not an app bug** → fix the assertion (assert the frame, not a node the dump may drop) |
| B-005 | The documented path to the background picker (`UP, LEFT, LEFT, OK`) opens nothing at all — every captured frame is identical for 15 s | `ci/bug-demo.sh --title ... --keys "UP LEFT LEFT OK RIGHT RIGHT RIGHT" --repeat 2` | yes (2/2 identical) | **awaiting-confirmation** — either the path is wrong or the feature is unreachable |
| B-006 | The app is not the default HOME on the emulator, so `HOME` does not come back to it and a force-stop leaves a blank screen | `tests/resilience/run-resilience.sh` → `home-role`, `force-stop` | yes | **environment**, not the app — the emulator refuses `set-home-activity`; the suite reports it |
| B-007 | Cold start on the emulator takes ~4.5 s (SwiftShader, no GPU) | `run-resilience.sh` → `baseline` | yes | **expected on the emulator**; the box measures the real number |

## Why half of these say "awaiting-confirmation"

Because the app's navigation is not stable enough to prove a scenario by pressing keys and
looking. Two runs of the same sequence can end on different screens, so a fixed key script is the
wrong instrument — it can "reproduce" a bug and a non-bug equally well. The fix is structural and
is the next piece of work: **scenes should declare a target screen and let the runner find the
path** from the discovered navigation graph (`tests/nav/explore.py`), instead of hard-coding keys.
That is also what makes the suite survive a re-architecture.

Until then: any demo with `reproduces = no` is a lead, not a bug.
