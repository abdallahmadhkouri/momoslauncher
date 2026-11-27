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

echo "== system (a test device must not be able to hijack the screen)"
# A fresh google-tv image keeps the "Set up Google TV" card in the system launcher
# (com.google.android.apps.tv.launcherx). Every time the app under test is reinstalled, the
# system launcher takes the screen back and the next capture is a photograph of that card.
# Disabling it leaves nothing to steal focus; the tests always start the app explicitly.
adbs shell "settings put global device_provisioned 1; settings put secure user_setup_complete 1" >/dev/null 2>&1
if adbs shell "pm list packages" 2>/dev/null | tr -d '\r' | grep -q "com.google.android.apps.tv.launcherx"; then
  adbs shell "pm disable-user --user 0 com.google.android.apps.tv.launcherx" 2>&1 | tr -d '\r' | sed 's/^/   /'
fi
adbs shell "settings put global window_animation_scale 0; settings put global transition_animation_scale 0; settings put global animator_duration_scale 0" >/dev/null 2>&1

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

echo "== background -> colour"
# The picker's key path has changed between builds, so try the known variants until the app's
# own settings file says the background is a colour. Reading the state back is the only proof.
try_variant() {
  # One adb call for the whole sequence: over Tailscale each call costs ~2 s, and a nine-key
  # path sent one key at a time took three minutes in CI. `input keyevent` accepts several
  # keycodes in a single invocation.
  $ADB_BIN -s "$SERIAL" shell "input keyevent KEYCODE_BACK" >/dev/null 2>&1
  sleep 1
  local args=""
  for k in "$@"; do args="$args KEYCODE_$k"; done
  $ADB_BIN -s "$SERIAL" shell "input keyevent$args" >/dev/null 2>&1
  sleep 4
  [ "$($ADB_BIN -s "$SERIAL" shell "run-as $PKG grep -E '^backgroundType=' \"$CONF\"" 2>/dev/null | tr -d '\r' | cut -d= -f2)" = "0" ]
}

VARIANTS=(
  "DPAD_UP DPAD_LEFT DPAD_LEFT DPAD_CENTER DPAD_RIGHT DPAD_DOWN DPAD_CENTER DPAD_BACK"
  "DPAD_UP DPAD_LEFT DPAD_LEFT DPAD_CENTER DPAD_RIGHT DPAD_RIGHT DPAD_RIGHT DPAD_CENTER DPAD_BACK"
  "DPAD_UP DPAD_LEFT DPAD_LEFT DPAD_CENTER DPAD_DOWN DPAD_CENTER DPAD_BACK"
  "DPAD_UP DPAD_LEFT DPAD_LEFT DPAD_CENTER DPAD_RIGHT DPAD_DOWN DPAD_DOWN DPAD_CENTER DPAD_BACK"
)
SEEDED=0
for v in "${VARIANTS[@]}"; do
  echo "   trying: $v"
  if try_variant $v; then SEEDED=1; echo "   converged"; break; fi
done
[ "$SEEDED" = "1" ] || fail "no key variant produced a colour background; the picker path may have changed again"

echo "== verify"
BG=$(adbs shell "run-as $PKG grep -E '^backgroundType=' \"$CONF\"" 2>/dev/null | tr -d '\r' | cut -d= -f2)
if [ "${BG:-}" != "0" ]; then
  fail "backgroundType=${BG:-unreadable}, expected 0 (colour). If the app was reinstalled, run again with --reset."
fi
STATE_TEXT=$(adbs shell "run-as $PKG cat \"$CONF\"" 2>/dev/null | tr -d '\r')
HASH=$(printf '%s' "$STATE_TEXT" | sha256sum | cut -c1-16)
echo "   backgroundType=0  dock=$(printf '%s' "$STATE_TEXT" | grep -o 'applicationName' | wc -l) apps  state-hash=$HASH"
echo "SEED OK"
