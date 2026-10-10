#!/usr/bin/env bash
# Non-regression replay on the Android emulator — runs on the Mac, never on the box.
#
# What it does, in order:
#   1. boots the AVD headless (no window, no audio) — the TV box is never involved
#   2. sets a TV-shaped screen and installs the APK fresh
#   3. launches the launcher activity and measures the start time
#   4. screenshots: home → after a few DPAD keys → after MENU
#   5. dumps the accessibility node tree (uiautomator) and counts named nodes
#   6. checks logcat for crashes, shuts the emulator down
#
# usage:  tests/emulator/emulator-replay.sh <apk> <out-dir>
# exit:   0 = pass, 1 = fail (details in <out-dir>/replay.log)
#
# Hard-won notes (do not remove):
#   - Always address the emulator by serial. A real phone on adb must never
#     receive these commands.
#   - The activity name's case is exact: package ...momoslab..., activity ...momosLab...
#     (resolve-activity cannot find it — always use the -n component form.)
#   - An abrupt kill can lose a freshly installed APK, so we install every run.
#   - This AVD's screen is 320x480; wm size clamps on it, so expect a non-16:9 frame.
#   - TODO(pixel-diff tier): freeze clock/weather/animations so frames compare 1:1.
set -uo pipefail

APK="${1:?usage: emulator-replay.sh <apk> <out-dir>}"
OUT="${2:?usage: emulator-replay.sh <apk> <out-dir>}"
PKG="com.momoslab.momosLauncher"
ACT="com.momosLab.momosLauncher.Launcher"
SERIAL="emulator-5554"
AVD="momos_test"
SDK="$HOME/Library/Android/sdk"
export PATH="$SDK/platform-tools:$SDK/emulator:$PATH"

mkdir -p "$OUT"
FAIL=0
log() { echo "[$(date +%H:%M:%S)] $*" | tee -a "$OUT/replay.log"; }

[ -f "$APK" ] || { echo "RESULT: FAIL — apk not found: $APK"; exit 1; }
APK_SHA="$(shasum -a 256 "$APK" | awk '{print $1}')"
log "apk:        $APK"
log "apk sha256: $APK_SHA"

# 0. clean slate (emulator only — a phone on adb is none of our business)
adb -s "$SERIAL" emu kill >/dev/null 2>&1
sleep 2
pkill -f "qemu-system" >/dev/null 2>&1
adb start-server >/dev/null 2>&1

# 1. boot
log "booting $AVD headless…"
nohup emulator -avd "$AVD" -no-window -no-audio -no-boot-anim -no-snapshot > "$OUT/emulator.log" 2>&1 &
BOOTED=0
for i in $(seq 1 90); do
  B="$(adb -s "$SERIAL" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')"
  [ "$B" = "1" ] && { BOOTED=1; log "booted after ~$((i * 2))s"; break; }
  sleep 2
done
[ "$BOOTED" = "1" ] || { log "RESULT: FAIL — emulator did not boot in 180s"; exit 1; }

# 2. TV shape + fresh install
adb -s "$SERIAL" shell wm size 1920x1080 >/dev/null 2>&1
adb -s "$SERIAL" shell wm density 320 >/dev/null 2>&1
log "installing fresh…"
adb -s "$SERIAL" install -r -t "$APK" 2>&1 | tail -1 | tee -a "$OUT/replay.log"
adb -s "$SERIAL" logcat -c >/dev/null 2>&1

# 3. launch
START="$(adb -s "$SERIAL" shell am start -W -n "$PKG/$ACT" 2>/dev/null)"
LAUNCH_MS="$(echo "$START" | grep TotalTime | awk '{print $2}')"
if [ -z "$LAUNCH_MS" ]; then
  log "RESULT: FAIL — am start produced no TotalTime:"; log "$START"; exit 1
fi
log "launch TotalTime: ${LAUNCH_MS}ms"

# 4. settle → screenshot the home screen → node dump (labels live in the home state)
sleep 8
adb -s "$SERIAL" exec-out screencap -p > "$OUT/01-home.png"
adb -s "$SERIAL" shell uiautomator dump /sdcard/a11y.xml >/dev/null 2>&1
adb -s "$SERIAL" shell cat /sdcard/a11y.xml > "$OUT/a11y.xml" 2>/dev/null
NAMED=0
if [ -s "$OUT/a11y.xml" ]; then
  NAMED="$(grep -o 'content-desc="[^"]*"' "$OUT/a11y.xml" | grep -vc 'content-desc=""')"
fi
log "named nodes in a11y tree (home): $NAMED"

# 5. remote keys → more screenshots
for K in 20 20 22; do adb -s "$SERIAL" shell input keyevent "$K" >/dev/null 2>&1; sleep 1; done
sleep 1
adb -s "$SERIAL" exec-out screencap -p > "$OUT/02-after-nav.png"
adb -s "$SERIAL" shell input keyevent 82 >/dev/null 2>&1
sleep 3
adb -s "$SERIAL" exec-out screencap -p > "$OUT/03-menu.png"

# 6. crash check
CRASH="$(adb -s "$SERIAL" logcat -d 2>/dev/null | grep -E "FATAL EXCEPTION|Process: $PKG" | head -5)"
if [ -n "$CRASH" ]; then log "crash found:"; echo "$CRASH" | tee -a "$OUT/replay.log"; FAIL=1; fi

# 7. stop
adb -s "$SERIAL" emu kill >/dev/null 2>&1
sleep 2

ls -l "$OUT" | tail -n +2 >> "$OUT/replay.log"
if [ "$FAIL" = "0" ]; then
  log "RESULT: PASS — launch=${LAUNCH_MS}ms named_nodes=$NAMED apk_sha=${APK_SHA}"
  exit 0
else
  log "RESULT: FAIL"
  exit 1
fi
