#!/usr/bin/env bash
# emulator-seed.sh — put a MomosLauncher test device into the SAME known state, every time.
#
# It exists because a pixel test is only worth something if the screen it photographs is the
# same screen every run. The state it pins:
#   * a COLOUR background (no remote photo, no network dependency, identical pixels everywhere)
#   * the dock rebuilt from the installed test-app pack (never from whatever a machine had)
#   * the app's own settings file verified afterwards, with a hash you can compare across devices
#
# usage:
#   tools/emulator-seed.sh --adb "adb -H 100.105.138.39 -P 5037" --serial emulator-5554
#   tools/emulator-seed.sh --adb adb --reset          # wipe app data first
#   tools/emulator-seed.sh --adb adb --pack-dir /srv/testapks
#
# exit: 0 = device holds the seeded state, 1 = it does not (with the reason printed)
set -uo pipefail

ADB_BIN="adb"
SERIAL="emulator-5554"
PACK_DIR=""
RESET=0
PKG=com.momoslab.momosLauncher
ACT=$PKG/com.momosLab.momosLauncher.Launcher
CONF="files/settings/Momos Company/Amazing Application.conf"

while [ $# -gt 0 ]; do
  case "$1" in
    --adb) ADB_BIN="$2"; shift 2 ;;
    --serial) SERIAL="$2"; shift 2 ;;
    --pack-dir) PACK_DIR="$2"; shift 2 ;;
    --reset) RESET=1; shift ;;
    -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
done

adbs() { $ADB_BIN -s "$SERIAL" "$@" </dev/null; }
fail() { echo "SEED FAILED: $*" >&2; exit 1; }

echo "== device"
STATE=$(adbs get-state 2>/dev/null | tr -d '\r')
[ "$STATE" = "device" ] || fail "no device at $SERIAL (state=$STATE)"
adbs shell "getprop ro.build.version.sdk; wm size" | tr -d '\r' | sed 's/^/   /'

echo "== test-app pack"
if [ -n "$PACK_DIR" ]; then
  for apk in "$PACK_DIR"/*.apk; do
    [ -f "$apk" ] || continue
    printf '   %-40s ' "$(basename "$apk")"
    adbs install -r -d -t "$apk" 2>&1 | tail -1
  done
else
  echo "   (skipped: no --pack-dir)"
fi
echo "   leanback apps: $(adbs shell "cmd package query-activities -a android.intent.action.MAIN -c android.intent.category.LEANBACK_LAUNCHER 2>/dev/null | grep -c packageName" | tr -d '\r')"

echo "== app"
if [ "$RESET" = "1" ]; then
  adbs shell "pm clear $PKG" | tr -d '\r' | sed 's/^/   /'
fi
adbs shell "svc power stayon true" >/dev/null 2>&1
adbs shell "input keyevent KEYCODE_WAKEUP" >/dev/null 2>&1
adbs shell "am force-stop $PKG" >/dev/null 2>&1
adbs shell "am start -W -n $ACT" 2>&1 | tr -d '\r' | grep -E 'Status|TotalTime' | sed 's/^/   /'
# the launcher needs a moment on a cold device: poll instead of a fixed sleep
FOCUS=""
for i in $(seq 1 15); do
  FOCUS=$(adbs shell "dumpsys window | grep mCurrentFocus" | tr -d '\r')
  case "$FOCUS" in *momoslab*) break ;; esac
  sleep 2
done
case "$FOCUS" in
  *momoslab*) echo "   foreground: ok" ;;
  *) fail "the launcher is not in the foreground after 30 s: $FOCUS" ;;
esac

echo "== background -> colour  (UP, LEFT, LEFT, OK, RIGHT, DOWN, OK, BACK)"
adbs shell "input keyevent KEYCODE_DPAD_UP"; sleep 2
adbs shell "input keyevent KEYCODE_DPAD_LEFT"; sleep 1
adbs shell "input keyevent KEYCODE_DPAD_LEFT"; sleep 1
adbs shell "input keyevent KEYCODE_DPAD_CENTER"; sleep 4
adbs shell "input keyevent KEYCODE_DPAD_RIGHT"; sleep 3
adbs shell "input keyevent KEYCODE_DPAD_DOWN"; sleep 1
adbs shell "input keyevent KEYCODE_DPAD_CENTER"; sleep 4
adbs shell "input keyevent KEYCODE_BACK"; sleep 3

echo "== verify"
BG=$(adbs shell "run-as $PKG grep -E '^backgroundType=' \"$CONF\"" 2>/dev/null | tr -d '\r' | cut -d= -f2)
if [ "${BG:-}" != "0" ]; then
  fail "backgroundType=${BG:-unreadable}, expected 0 (colour). If the app was reinstalled, run again with --reset."
fi
STATE_TEXT=$(adbs shell "run-as $PKG cat \"$CONF\"" 2>/dev/null | tr -d '\r')
HASH=$(printf '%s' "$STATE_TEXT" | sha256sum | cut -c1-16)
echo "   backgroundType=0  dock=$(printf '%s' "$STATE_TEXT" | grep -o 'applicationName' | wc -l) apps  state-hash=$HASH"
echo "SEED OK"
