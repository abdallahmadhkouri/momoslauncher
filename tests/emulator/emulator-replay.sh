#!/usr/bin/env bash
# Emulator non-regression WALK — runs on the Mac, never on the box.
#
# One test = one folder (tests/scenes/<id>/): sequence.json says what to press and
# what to capture; expected/ holds the expected images; masks.json and assert.json
# are optional. For every scene the executor relaunches the app (deterministic
# reset), runs the steps in order, waits until the frame is stable before every
# capture, and saves one screenshot + one uiautomator dump per capture. A step can
# restart the app mid-sequence — that is how persistence is tested
# ("change a setting → restart → verify it is still there").
#
# The emulator is kept WARM: if it is not running it is booted (headless), and it
# is left running afterwards. Stop it with:  adb -s emulator-5554 emu kill
#
# usage:  tests/emulator/emulator-replay.sh <apk> <out-dir> [scenes-dir]
# exit:   0 = pass, 1 = fail (details in <out-dir>/replay.log)
#
# Key names → adb keyevents: UP=19 DOWN=20 LEFT=21 RIGHT=22 OK=23 BACK=4
# HOME=3 MENU=82. Any other string is typed as TEXT (rarely needed — e.g. a
# city name; spaces are sent as %s). One token per key; no commas inside a token.
#
# sequence.json shape:
#   { "steps": [
#       {"keys": ["UP", "OK"]},        # remote keys, sent in order
#       {"capture": "settings.png"},   # screenshot + a11y dump in the run dir
#       {"restart": true},             # relaunch the app here
#   ] }
# One action per step is the convention; if combined, the order is restart, keys,
# capture. Captures land as <out-dir>/<scene-id>/<capture name> (+ .xml).
#
# Hard-won notes (do not remove):
#   - Always address the emulator by serial. A real phone on adb must never
#     receive these commands.
#   - The activity name's case is exact: package ...momoslab..., activity ...momosLab...
#     (resolve-activity cannot find it — always use the -n component form.)
#   - Never photograph after a fixed delay: async content (app icons!) can be
#     missing from the frame. Wait until two consecutive grabs are identical.
#     A settle cap hit means something is animating — investigate, do not widen masks.
#   - After a cold boot the platform can EAT the first injected key of a session
#     (verified 2026-10-11: one UP lost, an identical second UP works; a lost UP
#     is followed by an OK on the dock, which LAUNCHES that app — the Camera tile
#     opened, its first-run consent screen scored a 60% pixel diff). The executor
#     absorbs it: two no-op LEFT presses (clamped at dock index 0) are sent right
#     after a scene's launch when the scene has keys. Never remove them; never
#     rely on sleep alone for this.
#   - The warm-up is sent only at SCENE START, never after a mid-scene `restart`
#     step: by then the platform is past its first-key window, and extra presses
#     could move a selection the test cares about.
#   - One scene = one relaunch. Focus state after a cold start is the only
#     deterministic start; never chain scenes without a reset.
set -uo pipefail

APK="${1:?usage: emulator-replay.sh <apk> <out-dir> [scenes-dir]}"
OUT="${2:?usage: emulator-replay.sh <apk> <out-dir> [scenes-dir]}"
SCENES="${3:-}"
PKG="com.momoslab.momosLauncher"
ACT="com.momosLab.momosLauncher.Launcher"
SERIAL="emulator-5554"
AVD="${ANDROID_AVD:-momos_test}"
SDK="${ANDROID_SDK_ROOT:-$HOME/Library/Android/sdk}"
HERE="$(cd "$(dirname "$0")" && pwd)"
[ -n "$SCENES" ] || SCENES="$(cd "$HERE/.." && pwd)/scenes"
export PATH="$SDK/platform-tools:$SDK/emulator:$PATH"

mkdir -p "$OUT"
FAIL=0
log() { echo "[$(date +%H:%M:%S)] $*" | tee -a "$OUT/replay.log"; }

[ -f "$APK" ] || { echo "RESULT: FAIL — apk not found: $APK"; exit 1; }
[ -d "$SCENES" ] || { echo "RESULT: FAIL — scenes dir not found: $SCENES"; exit 1; }
# The script must never let a child process read its stdin: `adb shell` pumps stdin
# to the device. With a stdin-reading while-loop below, that silently swallows the
# remaining items and the walk "passes" having run one scene. stdin → /dev/null.
exec </dev/null
sha256() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$@"; else shasum -a 256 "$@"; fi; }
APK_SHA="$(sha256 "$APK" | awk '{print $1}')"
log "apk:        $APK"
log "apk sha256: $APK_SHA"
log "scenes:     $SCENES"

keyevent_for() {
  case "$1" in
    UP) echo 19 ;; DOWN) echo 20 ;; LEFT) echo 21 ;; RIGHT) echo 22 ;;
    OK) echo 23 ;; BACK) echo 4 ;; HOME) echo 3 ;; MENU) echo 82 ;;
    *) echo "" ;;
  esac
}

send_step() {
  local step="$1" ke
  ke="$(keyevent_for "$step")"
  if [ -n "$ke" ]; then
    adb -s "$SERIAL" shell input keyevent "$ke" >/dev/null 2>&1
    log "  key: $step"
  else
    local txt="${step// /%s}"
    adb -s "$SERIAL" shell input text "$txt" >/dev/null 2>&1
    log "  text: $step"
  fi
  wait_tree_stable
}

# After a key that opens something (a panel, the keyboard, a grid) the next key is dangerous:
# the overlay is still animating in, the accessibility tree is half-built, and the key lands on
# whatever was there a moment ago. Measured 2026-10-28 as "Tunis" typed into nothing, the colour
# grid never opening, and 0.27 % of a tour page still moving. Wait for the tree to stop
# changing before the next key - the frames can be settled while the tree is not.
wait_tree_stable() {
  local prev="" cur="" i
  for i in $(seq 1 8); do
    adb -s "$SERIAL" shell uiautomator dump /sdcard/step.xml >/dev/null 2>&1
    cur="$(adb -s "$SERIAL" shell cat /sdcard/step.xml 2>/dev/null | sha256 | awk '{print $1}')"
    if [ -n "$prev" ] && [ "$cur" = "$prev" ]; then
      return 0
    fi
    prev="$cur"
    sleep 0.6
  done
  return 0
}

# Bring OUR window to the front, and keep it there.
#
# Measured 2026-10-28: a "Set up Google TV" system dialog appears over the launcher after a cold
# boot and eats every key - the scene then runs to completion on the wrong screen while every
# accessibility dump looks perfectly valid (13 named nodes, the home tree). A BACK dismisses the
# dialog; if that also dismisses the app, launching again puts it back. This loop is the reason a
# scene can trust its first key.
ensure_foreground() {
  local attempt focus
  for attempt in 1 2 3 4 5; do
    focus="$(adb -s "$SERIAL" shell dumpsys window 2>/dev/null | grep -m1 'mCurrentFocus' || true)"
    case "$focus" in
      *"$PKG"/*) return 0 ;;
    esac
    log "  not in front (${focus##*mCurrentFocus=}) - dismissing and relaunching"
    adb -s "$SERIAL" shell input keyevent BACK >/dev/null 2>&1
    sleep 0.8
    adb -s "$SERIAL" shell am start -n "$PKG/$ACT" >/dev/null 2>&1
    sleep 1.5
  done
  focus="$(adb -s "$SERIAL" shell dumpsys window 2>/dev/null | grep -m1 'mCurrentFocus' || true)"
  case "$focus" in
    *"$PKG"/*) return 0 ;;
  esac
  log "  FAIL: could not bring $PKG to the front (focus: ${focus##*mCurrentFocus=})"
  return 1
}

# A scene's first key only means something once the launcher has DRAWN its header. On a slow
# first frame the app is on screen and the window has focus while the header tiles do not exist
# yet; the first UP is then delivered to whatever is drawn there (a promo row that swallows
# every key) and the scene runs to completion on the wrong screen. Measured 2026-10-28: every
# settings scene stopped on home with 13 named nodes while the app "looked" ready.
wait_home_ready() {
  local i
  for i in $(seq 1 15); do
    adb -s "$SERIAL" shell uiautomator dump /sdcard/ready.xml >/dev/null 2>&1
    if adb -s "$SERIAL" shell cat /sdcard/ready.xml 2>/dev/null | grep -q 'content-desc="Settings"'; then
      return 0
    fi
    sleep 1
  done
  log "  WARNING: the home header did not appear within 15 s — the scene may start on the wrong screen"
  return 1
}

# Wait until THREE consecutive frames are identical, 0.8 s apart (~19 s cap).
# Two frames were not enough: a panel that starts sliding some time after the key press
# produces two identical pre-animation frames, the settle returns, and the capture lands
# mid-slide - measured as a 3 % diff on the accessibility popup whose whole body had moved.
# A 1.6 s window of stillness cannot be satisfied by a frame that is about to move.
wait_stable() {
  local label="$1" a="" b="" cur="" i
  for i in $(seq 1 24); do
    adb -s "$SERIAL" exec-out screencap -p > "$OUT/.frame-b.png" 2>/dev/null
    cur="$(sha256 < "$OUT/.frame-b.png" | awk '{print $1}')"
    if [ -n "$a" ] && [ "$cur" = "$b" ] && [ "$cur" = "$a" ]; then
      log "  settled ($label, ${i} grabs)"
      rm -f "$OUT/.frame-b.png"
      return 0
    fi
    a="$b"; b="$cur"
    sleep 0.8
  done
  log "  settle cap hit ($label) - capturing anyway"
  rm -f "$OUT/.frame-b.png"
  return 0
}

# A stable frame does not mean the WINDOW holds input focus: after a cold boot the
# focus handoff can lag the first render, and a key sent into that gap is lost
# (a lost UP → the following OK lands on the dock and launches an app). Wait for
# the platform to report our window as focused before sending anything.
wait_focus() {
  local i
  for i in $(seq 1 20); do
    if adb -s "$SERIAL" shell dumpsys window 2>/dev/null | grep -q "mCurrentFocus=.*$PKG/"; then
      log "  window focused (${i} checks)"
      sleep 0.5
      return 0
    fi
    sleep 0.5
  done
  log "  WARNING: window focus not confirmed within 10s — continuing"
  return 1
}

# --- emulator: warm, boot only if missing -------------------------------------
if ! adb devices | grep -q "^$SERIAL[[:space:]]*device"; then
  log "emulator not running — booting $AVD headless (it stays warm after this run)"
  nohup emulator -avd "$AVD" -no-window -no-audio -no-boot-anim -no-snapshot > "$OUT/emulator.log" 2>&1 &
  BOOTED=0
  for i in $(seq 1 90); do
    B="$(adb -s "$SERIAL" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')"
    [ "$B" = "1" ] && { BOOTED=1; log "booted after ~$((i * 2))s"; break; }
    sleep 2
  done
  [ "$BOOTED" = "1" ] || { log "RESULT: FAIL — emulator did not boot in 180s"; exit 1; }
else
  log "emulator already running (warm) — reusing it"
fi

# TV shape: 1080p (1920x1080, 16:9) at xhdpi — the shape a real Android TV reports.
# The AVD's panel itself is configured for this (hw.lcd.* in its config.ini); the
# checks below make a wrongly-shaped emulator VISIBLE in the log instead of
# silently changing every screenshot. Note (observed 2026-10-11): on this image
# `wm size` can silently refuse to change a stale override — a warning here means
# check the AVD panel (config.ini), not the override.
SZ="$(adb -s "$SERIAL" shell wm size 2>/dev/null | tr -d '\r' | tr '\n' ' ')"
log "display: ${SZ:-unknown}"
case "$SZ" in
  *1920x1080*) : ;;
  *)
    log "WARNING: display is not 1920x1080 — screenshots will not match the expected images"
    adb -s "$SERIAL" shell wm size 1920x1080 >/dev/null 2>&1
    ;;
esac
DN="$(adb -s "$SERIAL" shell wm density 2>/dev/null | tr -d '\r' | tr '\n' ' ')"
case "$DN" in
  *320*) : ;;
  *) adb -s "$SERIAL" shell wm density 320 >/dev/null 2>&1 ;;
esac

# One walk at a time, per DEVICE - not per runner.
# Two walks on one emulator photograph each other's key presses (measured 2026-11-27: a local
# baseline run and a CI job overlapped on the Asus and both produced screenshots of a bouncing
# screen). A lock on the runner cannot stop a walk started from another machine, so the lock
# lives on the device. A stale lock (killed run) expires after 45 minutes.
DEV_LOCK=/data/local/tmp/momos-walk.lock
LOCK_TTL=2700
if adb -s "$SERIAL" shell "mkdir $DEV_LOCK" >/dev/null 2>&1; then
  adb -s "$SERIAL" shell "date +%s > $DEV_LOCK/started" >/dev/null 2>&1
else
  STARTED="$(adb -s "$SERIAL" shell "cat $DEV_LOCK/started 2>/dev/null" | tr -d '\r')"
  NOW="$(adb -s "$SERIAL" shell "date +%s" | tr -d '\r')"
  AGE=$(( ${NOW:-0} - ${STARTED:-0} ))
  if [ -n "${STARTED:-}" ] && [ "$AGE" -lt "$LOCK_TTL" ] && [ "$AGE" -ge 0 ]; then
    log "RESULT: FAIL — another walk holds the device (${AGE}s old). Two walks on one emulator photograph each other's key presses."
    exit 1
  fi
  log "  stale device lock (${AGE}s) - reclaiming"
  adb -s "$SERIAL" shell "rm -rf $DEV_LOCK; mkdir $DEV_LOCK; date +%s > $DEV_LOCK/started" >/dev/null 2>&1
fi
trap 'adb -s "$SERIAL" shell rm -rf $DEV_LOCK >/dev/null 2>&1' EXIT INT TERM

log "installing in place…"
# -d allows a lower versionCode on purpose. version_code is the git commit count, and branches
# diverge: a branch cut before a merge legitimately carries a lower code than what the warm
# emulator already holds, so a plain `adb install -r` dies with
# INSTALL_FAILED_VERSION_DOWNGRADE and the walk never reaches its first scene (measured
# 2026-11-20: three scenes then reported "no dump", which read like an a11y bug and was not).
# The "never walk a stale binary" guarantee is kept by the APK identity check below, which is
# exact: it compares the bytes on the device with the bytes just built.
INSTALL_OUT="$(adb -s "$SERIAL" install -r -d -t "$APK" 2>&1)"
echo "$INSTALL_OUT" | tee -a "$OUT/replay.log" | tail -2
case "$INSTALL_OUT" in
  *Success*) : ;;
  *INSTALL_FAILED_UPDATE_INCOMPATIBLE*)
    # A different debug keystore signed what is already on the device — the default
    # debug keystore lives in $HOME/.android, so a new HOME (a clean CI container, a
    # new user) silently produces a new key. Keeping the old APK means the walk tests
    # the wrong build, so uninstall and install once more; anything still failing after
    # that is a real failure.
    log "signature mismatch on the device — uninstalling $PKG, then installing"
    adb -s "$SERIAL" uninstall "$PKG" >/dev/null 2>&1
    INSTALL_OUT="$(adb -s "$SERIAL" install -r -d -t "$APK" 2>&1)"
    echo "$INSTALL_OUT" | tee -a "$OUT/replay.log" | tail -2
    case "$INSTALL_OUT" in
      *Success*) : ;;
      *)
        log "RESULT: FAIL — apk install failed after uninstall"
        exit 1
        ;;
    esac
    ;;
  *)
    # Seen 2026-10-11: a version-downgrade APK fails here ("Performing Streamed
    # Install" with no Success, e.g. INSTALL_FAILED_VERSION_DOWNGRADE) and the
    # walk then tested the PREVIOUSLY INSTALLED build. Never again: refuse.
    log "RESULT: FAIL — apk install failed (the walk would test a stale build)"
    exit 1
    ;;
esac
# Identity, not version numbers: prove the bytes on the device are the bytes just built.
# `pm path` points at the installed base.apk, and the installer copies the file verbatim —
# so its md5 must equal the local APK's. This is the guard the versionCode used to be, and it
# cannot misfire on divergent branches.
DEV_APK="$(adb -s "$SERIAL" shell pm path "$PKG" 2>/dev/null | head -1 | sed -e 's/^package://' -e 's/\r//')"
if [ -n "$DEV_APK" ]; then
  DEV_MD5="$(adb -s "$SERIAL" shell md5sum "$DEV_APK" 2>/dev/null | tr -d '\r' | awk '{print $1}')"
  LOC_MD5="$(md5sum "$APK" | awk '{print $1}')"
  if [ "$DEV_MD5" != "$LOC_MD5" ]; then
    log "RESULT: FAIL — the device holds a different build (md5 $DEV_MD5) than the one just built ($LOC_MD5)"
    exit 1
  fi
  log "identity: the device's base.apk md5 matches the built APK ($LOC_MD5)"
else
  log "RESULT: FAIL — $PKG is not resolvable on the device after a successful install"
  exit 1
fi

# Installing the app resets its first-launch state, and the first-launch state is a PHOTO
# background pulled from the network. Seeding before the install therefore seeds nothing: the
# walk then photographs a screen none of the baselines were shot on (measured on the Asus,
# 2026-11-27: backgroundType went back to 1 the moment the APK was reinstalled).
# So the device is seeded AFTER the install, every run, and the seed verifies its own result.
SEED_TOOL="$(cd "$(dirname "$0")/../.." && pwd)/tools/emulator-seed.sh"
if [ "${SEED_AFTER_INSTALL:-1}" = "1" ] && [ -x "$SEED_TOOL" ]; then
  log "seeding the device (colour background, dock, system launcher disabled)"
  if "$SEED_TOOL" --adb adb --serial "$SERIAL" >>"$OUT/replay.log" 2>&1; then
    log "  seed: ok"
  else
    log "  seed: did NOT converge — the capture below cannot be trusted as a baseline"
  fi
fi

# Callers that only need the APK on the device (the navigation and resilience jobs) stop
# here: the install above is already verified, and a partial walk would be a lie.
if [ "${INSTALL_ONLY:-0}" = "1" ]; then
  log "install only: ${APK_SHA} is on the device, not walking"
  exit 0
fi

adb -s "$SERIAL" logcat -c >/dev/null 2>&1

# --- the walk ------------------------------------------------------------------
SDL="$(ls -d "$SCENES"/*/ 2>/dev/null | sed 's:/$::' | sort)"
[ -n "$SDL" ] || { log "RESULT: FAIL — no scene folders in $SCENES"; exit 1; }

EXPECTED_CAPS="$(python3 - "$SCENES" <<'PY'
import json, os, sys
root = sys.argv[1]
caps = 0
for sid in sorted(os.listdir(root)):
    seq = os.path.join(root, sid, "sequence.json")
    if not os.path.isfile(seq):
        continue
    for st in json.load(open(seq)).get("steps", []):
        if st.get("capture"):
            caps += 1
print(caps)
PY
)"
[ "$EXPECTED_CAPS" -ge 1 ] || { log "RESULT: FAIL — sequences define no captures"; exit 1; }

N=0
TAKEN_CAPS=0
while IFS= read -r SDIR <&3; do
  ID="$(basename "$SDIR")"
  SEQ="$SDIR/sequence.json"
  N=$((N + 1))
  if [ ! -f "$SEQ" ]; then
    log "scene $ID: FAIL — no sequence.json"
    FAIL=1
    continue
  fi
  STEPS="$(python3 - "$SEQ" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
for st in d.get("steps", []):
    if st.get("restart"):
        print("R\t")
    if st.get("keys"):
        print("K\t" + ",".join(st["keys"]))
    if st.get("capture"):
        print("C\t" + st["capture"])
PY
)"
  if [ -z "$STEPS" ]; then
    log "scene $ID: FAIL — sequence.json has no steps"
    FAIL=1
    continue
  fi
  SEXP="$(printf '%s\n' "$STEPS" | grep -c '^C')"
  SHASKEYS="$(printf '%s\n' "$STEPS" | grep -c '^K')"
  log "scene $ID ($SEXP capture(s))"
  mkdir -p "$OUT/$ID"

  # fresh launch — the deterministic start for every scene
  adb -s "$SERIAL" shell am force-stop "$PKG" >/dev/null 2>&1
  sleep 1
  START_RAW="$(adb -s "$SERIAL" shell am start -W -n "$PKG/$ACT" 2>&1)"
  START="$(printf '%s\n' "$START_RAW" | grep TotalTime | awk '{print $2}')"
  if [ -z "$START" ]; then
    # A start that reports nothing means the app did not reach the foreground
    # (seen 2026-10-11: a clobbered $ACT produced "Bad component name" — hidden
    # by 2>/dev/null!). Retry the start once, and whenever it stays silent put
    # the RAW output in the log so the failure names itself. Still run the
    # scene — the artifacts show exactly which scene broke and where.
    log "  WARNING: launch produced no TotalTime — retrying once; first output was:"
    printf '%s\n' "$START_RAW" | sed 's/^/    | /' >> "$OUT/replay.log"
    printf '%s\n' "$START_RAW" | sed 's/^/    | /' | head -6
    adb -s "$SERIAL" shell am force-stop "$PKG" >/dev/null 2>&1
    sleep 1
    START_RAW="$(adb -s "$SERIAL" shell am start -W -n "$PKG/$ACT" 2>&1)"
    START="$(printf '%s\n' "$START_RAW" | grep TotalTime | awk '{print $2}')"
    if [ -z "$START" ]; then
      log "  FAIL: app did not reach the foreground — am start said:"
      printf '%s\n' "$START_RAW" | sed 's/^/    | /' >> "$OUT/replay.log"
      printf '%s\n' "$START_RAW" | sed 's/^/    | /' | head -8
      FAIL=1
    fi
  fi
  sleep 2
  ensure_foreground || FAIL=1
  wait_stable "launch"
  wait_focus
  wait_home_ready || true

  if [ "$SHASKEYS" != "0" ]; then
    # Cold-start dead key: the platform eats the FIRST injected key after a fresh
    # start (one key only — a second identical key always registers). Absorb it
    # with two no-op presses: LEFT at dock index 0 is clamped, so this can never
    # move the scene. See the notes at the top — never remove this warm-up, and
    # never send it after a mid-scene restart.
    adb -s "$SERIAL" shell input keyevent 21 >/dev/null 2>&1
    sleep 1
    adb -s "$SERIAL" shell input keyevent 21 >/dev/null 2>&1
    sleep 1
    log "  input warm-up sent (2x LEFT, absorbs the cold-start dead key)"
  fi

  # read vars are SACT/SARG on purpose: `read ACT ARG` once clobbered the GLOBAL
  # $ACT (the activity name) — at EOF bash assigns "" — so every launch after the
  # first scene ran `am start -n com.momoslab.momosLauncher/` ("Bad component
  # name"), the stock launcher stayed in front, and every later scene failed.
  # Never name read-loop variables after script-level constants.
  while IFS=$'\t' read -r SACT SARG <&4; do
    case "$SACT" in
      K)
        IFS=',' read -r -a KARR <<< "$SARG"
        for K in "${KARR[@]}"; do
          send_step "$K"
          sleep 1
        done
        wait_stable "keys"
        ;;
      C)
        wait_stable "capture:$SARG"
        # `adb exec-out screencap -p` returns a truncated PNG every so often on a busy TV
        # image — measured 2 of 13 captures (05-settings-city in the first TV run), which
        # then fail as "cannot identify image file", i.e. a tool failure reported as a
        # visual regression. Retry until the bytes actually are a PNG.
        CAP_OK=0
        for ATTEMPT in 1 2 3 4 5 6 7 8; do
          adb -s "$SERIAL" exec-out screencap -p > "$OUT/$ID/$SARG" 2>/dev/null
          # A PNG is only usable if it ends with the IEND chunk: `screencap` also returns
          # files that start with the right magic bytes and stop halfway (measured again
          # in CI, 03-drawer), which then fail as "cannot identify image file".
          if [ -s "$OUT/$ID/$SARG" ] \
             && [ "$(head -c 4 "$OUT/$ID/$SARG" | od -An -tx1 | tr -d ' \n')" = "89504e47" ] \
             && [ "$(tail -c 8 "$OUT/$ID/$SARG" | od -An -tx1 | tr -d ' \n')" = "49454e44ae426082" ]; then
            CAP_OK=1; break
          fi
          [ "$ATTEMPT" = 8 ] || { log "  screencap truncated (attempt $ATTEMPT) - retrying"; sleep "$ATTEMPT"; }
        done
        [ "$CAP_OK" = 1 ] || {
          rm -f "$OUT/$ID/$SARG"
          log "  FATAL: 8 attempts, no complete frame - the device stalled, not the UI"
          exit 3
        }
        XML="${SARG%.png}.xml"
        # `uiautomator dump` fails intermittently on a busy TV image and writes a 0-byte
        # file — measured 2 of 13 captures on API 36, both reported as "cannot parse: no
        # element found". That is a flaky tool, not a broken frame, so retry before the
        # comparison ever sees an empty tree.
        DUMP_OK=0
        for ATTEMPT in 1 2 3 4 5 6; do
          adb -s "$SERIAL" shell rm -f /sdcard/a11y.xml >/dev/null 2>&1
          adb -s "$SERIAL" shell uiautomator dump /sdcard/a11y.xml >/dev/null 2>&1
          adb -s "$SERIAL" shell cat /sdcard/a11y.xml > "$OUT/$ID/$XML" 2>/dev/null
          [ -s "$OUT/$ID/$XML" ] && break
          [ "$ATTEMPT" = 3 ] || { log "  a11y dump empty (attempt $ATTEMPT) - retrying"; sleep 2; }
        done
        NAMED=0
        [ -s "$OUT/$ID/$XML" ] && NAMED="$(grep -o 'content-desc="[^"]*"' "$OUT/$ID/$XML" | grep -vc 'content-desc=""')"
        TAKEN_CAPS=$((TAKEN_CAPS + 1))
        log "  captured $ID/$SARG (launch=${START}ms, named_nodes=$NAMED)"
        ;;
      R)
        log "  restarting the app (mid-scene)"
        adb -s "$SERIAL" shell am force-stop "$PKG" >/dev/null 2>&1
        sleep 1
        adb -s "$SERIAL" shell am start -W -n "$PKG/$ACT" >/dev/null 2>&1
        sleep 3
        wait_stable "restart"
        wait_focus
        ;;
      *)
        log "  WARNING: unknown step action '$SACT' — skipped"
        ;;
    esac
  done 4<<< "$STEPS"

  FOCUS="$(adb -s "$SERIAL" shell dumpsys window 2>/dev/null | grep -m1 'mCurrentFocus' | sed -e 's/^[[:space:]]*//')"
  log "  focus: $FOCUS"
done 3<<< "$SDL"

# A partial run must never pass: count what was taken against what the sequences define.
if [ "$TAKEN_CAPS" != "$EXPECTED_CAPS" ]; then
  log "capture count mismatch — took $TAKEN_CAPS of $EXPECTED_CAPS"
  FAIL=1
fi

# --- crash check -----------------------------------------------------------------
# Only a crash of OUR package counts. `uiautomator dump` throws
# "UiAutomationService ... already registered!" whenever two dumps overlap, which is a crash of
# the screenshot tool, not of the app - and the old check counted any FATAL EXCEPTION in the
# buffer, so a green walk went red on its own tooling (5 such blocks in one run, all from
# com.android.commands.uiautomator). Split the buffer into per-crash blocks and keep only the
# blocks that mention the app package.
adb -s "$SERIAL" logcat -d -b crash 2>/dev/null > "$OUT/crash.log" || true
CRASH="$(python3 - "$OUT/crash.log" "$PKG" <<'PY'
import sys
try:
    text = open(sys.argv[1], errors="replace").read()
except OSError:
    text = ""
pkg = sys.argv[2]
hits = [b.strip() for b in text.split("FATAL EXCEPTION")[1:] if pkg in b]
print("\n---\n".join("FATAL EXCEPTION" + b for b in hits[:5]))
PY
)"
if [ -n "$CRASH" ]; then
  log "crash found:"
  echo "$CRASH" | tee -a "$OUT/replay.log"
  FAIL=1
fi

log "emulator left running (warm) — stop it with: adb -s $SERIAL emu kill"
if [ "$FAIL" = "0" ]; then
  log "RESULT: PASS — scenes=$N captures=$TAKEN_CAPS apk_sha=${APK_SHA}"
  exit 0
else
  log "RESULT: FAIL"
  exit 1
fi
