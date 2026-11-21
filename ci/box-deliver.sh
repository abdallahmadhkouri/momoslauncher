#!/usr/bin/env bash
# Put one exact APK on the TV box and leave the box usable as a home screen.
#
# Why this script exists (all four facts measured on the Mi Box 3, 2026-11-20):
#   1. `adb install` (streamed) dies with `device '…' not found` at roughly 40 % of a 22 MB APK
#      and the install never lands. `adb push` moves the same file in ~11 s and then
#      `pm install` finishes in ~6 s. So: push, verify the bytes, install from the path.
#   2. Replacing the package clears the accessibility grant. The launcher has no privileged
#      home role — it *becomes* the home screen by watching, through its accessibility
#      service, for the Google TV launcher appearing (boot, wake, HOME) and relaunching
#      itself. Without the grant the app is installed and unreachable: HOME goes to Google's
#      launcher and stays there. Two `settings put` calls restore it, and the service binds
#      within a second.
#   3. `cmd package set-home-activity` refuses this package ("cannot be home on user 0") on
#      that firmware, so setting a default home is not the mechanism. Do not build on it.
#   4. A box that is off is a NOTE, not a red pipeline: exit 3, like ci/box-measure.sh.
#
# usage:  ci/box-deliver.sh <addr[:port]> <apk> [--home-check] [--no-launch]
# exit:   0 = delivered and verified, 1 = reachable but the delivery failed, 3 = box unreachable
set -uo pipefail

ADDR="${1:?usage: box-deliver.sh <addr> <apk> [--home-check] [--no-launch]}"
APK="${2:?usage: box-deliver.sh <addr> <apk> [--home-check] [--no-launch]}"
HOME_CHECK=0
LAUNCH=1
shift 2
while [ $# -gt 0 ]; do
  case "$1" in
    --home-check) HOME_CHECK=1; shift ;;
    --no-launch)  LAUNCH=0; shift ;;
    *) echo "box-deliver: unknown option $1" >&2; exit 2 ;;
  esac
done

PKG="com.momoslab.momosLauncher"                                    # lowercase l — the manifest id
HOME_ACT="$PKG/com.momosLab.momosLauncher.Launcher"
A11Y_SVC="$PKG/com.momosLab.keyScan.KeyAccessibilityService"

log() { echo "[box-deliver $(date +%H:%M:%S)] $*"; }
# `ads` is a function, so it can never be wrapped by `timeout` (timeout execs a binary and
# finds no `ads`). The timeout therefore lives INSIDE it; ADS_T overrides it per call.
ads() { timeout "${ADS_T:-60}" adb -s "$ADDR" "$@" </dev/null; }

connect() {
  # A stale entry in the adb server survives a box reboot as `offline`, and `adb connect`
  # then answers "already connected" without retrying — a healthy box looks dead.
  adb disconnect "$ADDR" >/dev/null 2>&1 || true
  timeout 20 adb connect "$ADDR" >/dev/null 2>&1 || true
  # `adb connect` answers before the transport is usable, so poll: one get-state right after
  # it races and reports an idle-but-healthy box as unreachable (seen 2026-11-20).
  # The state is captured, never piped into `grep -q`: with `set -o pipefail`, grep's early
  # exit gives the writer SIGPIPE and the pipeline reports failure on a healthy device.
  # Three rounds, ~2 minutes in total: this box's adb-over-WiFi flaps for a few seconds at a
  # time, and a single 30 s window reported a healthy box as off (measured 2026-11-21 01:50,
  # job 18240010254 — the same box answered two minutes later).
  for round in 1 2 3; do
    [ "$round" = "1" ] || { sleep 10; adb connect "$ADDR" >/dev/null 2>&1 || true; }
    for _ in $(seq 1 15); do
      ST="$(ads get-state 2>/dev/null || true)"
      [ "$ST" = "device" ] && return 0
      sleep 2
    done
    log "connect round $round/3 did not settle — retrying"
  done
  return 1
}

if ! connect; then
  log "box unreachable at $ADDR — it is off or off the LAN; nothing delivered"
  exit 3
fi

LOCAL_MD5="$(md5sum "$APK" 2>/dev/null | awk '{print $1}')"
# A missing or empty APK must say so: md5sum returns nothing, and the earlier version then
# reported "push failed — the link dropped", sending the reader to the box's WiFi for a typo in
# a path (measured 2026-11-21 by calling the wrapper with a path that does not exist).
if [ ! -s "$APK" ] || [ -z "$LOCAL_MD5" ]; then
  log "FATAL: no APK at '$APK' (missing or empty) — nothing to install"
  exit 2
fi
log "apk: $APK ($LOCAL_MD5, $(du -h "$APK" | cut -f1))"

if ! ADS_T=180 ads push "$APK" /data/local/tmp/momos-deliver.apk >/dev/null 2>&1; then
  log "FATAL: push failed — the link dropped; the box is up but unusable over adb"
  exit 1
fi
REMOTE_MD5="$(ads shell md5sum /data/local/tmp/momos-deliver.apk 2>/dev/null | tr -d '\r' | awk '{print $1}')"
if [ "$REMOTE_MD5" != "$LOCAL_MD5" ]; then
  log "FATAL: the box received $REMOTE_MD5, expected $LOCAL_MD5"
  exit 1
fi
log "pushed and verified on the box"

INSTALL_OUT="$(ADS_T=180 ads shell pm install -r -d /data/local/tmp/momos-deliver.apk 2>&1 | tr -d '\r')"
echo "$INSTALL_OUT" | tail -2
case "$INSTALL_OUT" in
  *Success*) : ;;
  *) log "FATAL: pm install did not answer Success"; exit 1 ;;
esac

VERSION="$(ads shell dumpsys package "$PKG" 2>/dev/null | grep -m1 versionName | cut -d= -f2 | tr -d '\r')"
DEV_APK="$(ads shell pm path "$PKG" 2>/dev/null | head -1 | sed -e 's/^package://' -e 's/\r//')"
DEV_MD5="$(ads shell md5sum "$DEV_APK" 2>/dev/null | tr -d '\r' | awk '{print $1}')"
if [ "$DEV_MD5" != "$LOCAL_MD5" ]; then
  log "FATAL: the box runs a different build ($DEV_MD5) than the one delivered ($LOCAL_MD5)"
  exit 1
fi
log "installed: $VERSION — bytes match the APK exactly"

# Restart the app BEFORE the grant: a force-stop of the package tears its accessibility
# service down, and the system then writes the grant away — granted-and-bound at 21:45:36,
# empty again minutes later, because the force-stop came after it.
ads shell am force-stop "$PKG" >/dev/null 2>&1
sleep 2

# The grant that makes it a home screen again. Android clears it on every package replace.
# Written in a loop until the service really is ENABLED (a loose grep over `dumpsys
# accessibility` matches the "installed services" list too, which proves nothing).
GRANTED=""
for attempt in 1 2 3 4 5; do
  ads shell settings put secure enabled_accessibility_services "$A11Y_SVC" >/dev/null 2>&1
  ads shell settings put secure accessibility_enabled 1 >/dev/null 2>&1
  sleep 2
  GRANTED="$(ads shell settings get secure enabled_accessibility_services 2>/dev/null | tr -d '\r')"
  ENABLED="$(ads shell dumpsys accessibility 2>/dev/null | grep -c 'Service\[label=MomosLauncher')"
  if [ "$GRANTED" = "$A11Y_SVC" ] && [ "$ENABLED" != "0" ]; then
    log "accessibility granted and enabled (attempt $attempt) — the box keeps MomosLauncher as its home"
    break
  fi
  log "grant attempt $attempt: setting='$GRANTED' enabled=$ENABLED — retrying"
done
if [ "$GRANTED" != "$A11Y_SVC" ]; then
  log "FATAL: the accessibility grant did not stick (setting='$GRANTED')"
  exit 1
fi

[ "$LAUNCH" = "1" ] || { log "delivered (launch skipped)"; exit 0; }

ads shell am start -n "$HOME_ACT" >/dev/null 2>&1
sleep 5
RESUMED="$(ads shell dumpsys activity activities 2>/dev/null | grep -m1 mResumedActivity | tr -d '\r')"
case "$RESUMED" in
  *momoslab.momosLauncher*) log "the launcher is on screen" ;;
  *) log "WARNING: the launcher did not come to the front: $RESUMED" ;;
esac

if [ "$HOME_CHECK" = "1" ]; then
  # The real acceptance test: HOME must come back to us. Google's launcher appears first and
  # the accessibility service pulls the launcher back on top — that is the designed path.
  ads shell input keyevent KEYCODE_HOME >/dev/null 2>&1
  sleep 6
  AFTER="$(ads shell dumpsys activity activities 2>/dev/null | grep -m1 mResumedActivity | tr -d '\r')"
  case "$AFTER" in
    *momoslab.momosLauncher*) log "HOME returns to the launcher — home binding verified" ;;
    *) log "FATAL: HOME did not come back to the launcher: $AFTER"; exit 1 ;;
  esac
fi

log "done: $VERSION on $ADDR"
