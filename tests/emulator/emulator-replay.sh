#!/usr/bin/env bash
# Emulator non-regression WALK — runs on the Mac, never on the box.
#
# Drives the app with the shared walk file (tests/walk.json): for every scene it
# relaunches the app (deterministic reset), sends the scene's remote keys, waits
# until the frame is stable, then saves one screenshot and one uiautomator dump.
#
# The emulator is kept WARM: if it is not running it is booted (headless), and it
# is left running afterwards. Stop it with:  adb -s emulator-5554 emu kill
#
# usage:  tests/emulator/emulator-replay.sh <apk> <out-dir> [walk.json]
# exit:   0 = pass, 1 = fail (details in <out-dir>/replay.log)
#
# Key names → adb keyevents: UP=19 DOWN=20 LEFT=21 RIGHT=22 OK=23 BACK=4
# HOME=3 MENU=82. Any other string is typed as TEXT (rarely needed — e.g. a
# city name; spaces are sent as %s).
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
#     absorbs it: two no-op LEFT presses (clamped at dock index 0) are sent before
#     every scene's keys. Never remove them; never rely on sleep alone for this.
#   - One scene = one relaunch. Focus state after a cold start is the only
#     deterministic start; never chain scenes without a reset.
set -uo pipefail

APK="${1:?usage: emulator-replay.sh <apk> <out-dir> [walk.json]}"
OUT="${2:?usage: emulator-replay.sh <apk> <out-dir> [walk.json]}"
WALK="${3:-}"
PKG="com.momoslab.momosLauncher"
ACT="com.momosLab.momosLauncher.Launcher"
SERIAL="emulator-5554"
AVD="momos_test"
SDK="$HOME/Library/Android/sdk"
HERE="$(cd "$(dirname "$0")" && pwd)"
[ -n "$WALK" ] || WALK="$(cd "$HERE/.." && pwd)/walk.json"
export PATH="$SDK/platform-tools:$SDK/emulator:$PATH"

mkdir -p "$OUT"
FAIL=0
log() { echo "[$(date +%H:%M:%S)] $*" | tee -a "$OUT/replay.log"; }

[ -f "$APK" ] || { echo "RESULT: FAIL — apk not found: $APK"; exit 1; }
[ -f "$WALK" ] || { echo "RESULT: FAIL — walk.json not found: $WALK"; exit 1; }
# The script must never let a child process read its stdin: `adb shell` pumps stdin
# to the device. With a stdin-reading while-loop below, that silently swallows the
# remaining scenes and the walk "passes" having run one scene. stdin → /dev/null.
exec </dev/null
APK_SHA="$(shasum -a 256 "$APK" | awk '{print $1}')"
log "apk:        $APK"
log "apk sha256: $APK_SHA"
log "walk:       $WALK"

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
}

# Wait until two consecutive frames are identical (content settled); cap ~9 s.
wait_stable() {
  local label="$1" prev="" cur="" i
  for i in $(seq 1 15); do
    adb -s "$SERIAL" exec-out screencap -p > "$OUT/.frame-b.png" 2>/dev/null
    cur="$(shasum -a 256 < "$OUT/.frame-b.png" | awk '{print $1}')"
    if [ -n "$prev" ] && [ "$cur" = "$prev" ]; then
      log "  settled ($label, ${i} grabs)"
      rm -f "$OUT/.frame-b.png"
      return 0
    fi
    prev="$cur"
    sleep 0.6
  done
  log "  settle cap hit ($label) — capturing anyway"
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
    log "WARNING: display is not 1920x1080 — screenshots will not match the baselines"
    adb -s "$SERIAL" shell wm size 1920x1080 >/dev/null 2>&1
    ;;
esac
DN="$(adb -s "$SERIAL" shell wm density 2>/dev/null | tr -d '\r' | tr '\n' ' ')"
case "$DN" in
  *320*) : ;;
  *) adb -s "$SERIAL" shell wm density 320 >/dev/null 2>&1 ;;
esac

log "installing in place…"
adb -s "$SERIAL" install -r -t "$APK" 2>&1 | tail -1 | tee -a "$OUT/replay.log"
adb -s "$SERIAL" logcat -c >/dev/null 2>&1

# --- the walk ------------------------------------------------------------------
SCENES="$(python3 - "$WALK" <<'PY'
import json, sys
with open(sys.argv[1]) as f:
    walk = json.load(f)
for s in walk["scenes"]:
    print(f"{s['id']}\t{','.join(s.get('keys', []))}")
PY
)"
[ -n "$SCENES" ] || { log "RESULT: FAIL — walk.json produced no scenes"; exit 1; }
EXPECTED="$(printf '%s\n' "$SCENES" | grep -c .)"

N=0
while IFS=$'\t' read -r ID KEYS <&3; do
  N=$((N + 1))
  OUTNAME="$(printf '%02d-%s' "$N" "$ID")"
  log "scene $OUTNAME  keys=[${KEYS}]"
  adb -s "$SERIAL" shell am force-stop "$PKG" >/dev/null 2>&1
  sleep 1
  START="$(adb -s "$SERIAL" shell am start -W -n "$PKG/$ACT" 2>/dev/null | grep TotalTime | awk '{print $2}')"
  [ -n "$START" ] || log "  WARNING: launch produced no TotalTime"
  sleep 3
  wait_stable "launch"
  wait_focus
  if [ -n "$KEYS" ]; then
    # Cold-start dead key: the platform eats the FIRST injected key after a fresh
    # start (one key only — a second identical key always registers). Absorb it
    # with two no-op presses: LEFT at dock index 0 is clamped, so this can never
    # move the scene. See the notes at the top — never remove this warm-up.
    adb -s "$SERIAL" shell input keyevent 21 >/dev/null 2>&1
    sleep 1
    adb -s "$SERIAL" shell input keyevent 21 >/dev/null 2>&1
    sleep 1
    log "  input warm-up sent (2x LEFT, absorbs the cold-start dead key)"
    IFS=',' read -r -a KARR <<< "$KEYS"
    for K in "${KARR[@]}"; do
      send_step "$K"
      sleep 1
    done
    wait_stable "keys"
  fi
  FOCUS="$(adb -s "$SERIAL" shell dumpsys window 2>/dev/null | grep -m1 'mCurrentFocus' | sed -e 's/^[[:space:]]*//')"
  log "  focus: $FOCUS"
  adb -s "$SERIAL" exec-out screencap -p > "$OUT/$OUTNAME.png"
  adb -s "$SERIAL" shell uiautomator dump /sdcard/a11y.xml >/dev/null 2>&1
  adb -s "$SERIAL" shell cat /sdcard/a11y.xml > "$OUT/$OUTNAME.xml" 2>/dev/null
  NAMED=0
  [ -s "$OUT/$OUTNAME.xml" ] && NAMED="$(grep -o 'content-desc="[^"]*"' "$OUT/$OUTNAME.xml" | grep -vc 'content-desc=""')"
  log "  captured $OUTNAME.png (launch=${START}ms, named_nodes=$NAMED)"
done 3<<< "$SCENES"

# A partial run must never pass: count what ran against what the walk defines.
if [ "$N" != "$EXPECTED" ]; then
  log "scene count mismatch — ran $N of $EXPECTED"
  FAIL=1
fi

# --- crash check -----------------------------------------------------------------
CRASH="$(adb -s "$SERIAL" logcat -d 2>/dev/null | grep -E "FATAL EXCEPTION|Process: $PKG" | head -5)"
if [ -n "$CRASH" ]; then
  log "crash found:"
  echo "$CRASH" | tee -a "$OUT/replay.log"
  FAIL=1
fi

log "emulator left running (warm) — stop it with: adb -s $SERIAL emu kill"
if [ "$FAIL" = "0" ]; then
  log "RESULT: PASS — scenes=$N apk_sha=${APK_SHA}"
  exit 0
else
  log "RESULT: FAIL"
  exit 1
fi
