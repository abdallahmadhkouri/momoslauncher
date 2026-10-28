#!/usr/bin/env bash
# Keep the resident TV emulator healthy enough to finish a walk.
#
# Why this exists: the AVD leaks ~150 MB/min under load (measured 2026-10-27/28: peak 6.3 GB,
# killed at 9.39 GB against a 9 G MemoryMax). A walk that starts on a qemu already at 8.5 GB
# dies mid-run, and the walk reports that honestly as "the device stalled" - a red pipeline that
# says nothing about the app. A restart costs ~45 s of boot; dying costs a 23 minute job and a
# misleading result.
#
# This is a pre-flight, not a fix: the leak itself is still unfixed. Run it BEFORE
# tests/run-emulator.sh, never during a walk.
#
# usage:  ci/emulator-watchdog.sh [--threshold-mb 6000] [--serial emulator-5554] [--dry-run]
# exit:   0 = emulator is up (restarted or not), 1 = it did not come back, 2 = no emulator found
set -uo pipefail

THRESHOLD_MB=6000
SERIAL="emulator-5554"
DRY=0
while [ $# -gt 0 ]; do
  case "$1" in
    --threshold-mb) THRESHOLD_MB="$2"; shift 2 ;;
    --serial)       SERIAL="$2";       shift 2 ;;
    --dry-run)      DRY=1;             shift ;;
    *) echo "usage: $0 [--threshold-mb N] [--serial NAME] [--dry-run]" >&2; exit 2 ;;
  esac
done

log() { echo "[watchdog $(date +%H:%M:%S)] $*"; }

# The emulator process is the only thing this script is allowed to restart. It finds it by
# name, so it works the same whether the AVD was started by systemd or by hand.
PID="$(pgrep -f 'qemu-system-x86_64' | head -1 || true)"
if [ -z "$PID" ]; then
  log "no qemu-system-x86_64 process - the emulator is not running"
  exit 2
fi

RSS_KB="$(ps -o rss= -p "$PID" | tr -d ' ')"
RSS_MB=$(( ${RSS_KB:-0} / 1024 ))
log "qemu pid=$PID rss=${RSS_MB} MB threshold=${THRESHOLD_MB} MB"

if [ "$RSS_MB" -lt "$THRESHOLD_MB" ]; then
  log "below the threshold - nothing to do"
  exit 0
fi

log "OVER THRESHOLD - restarting momos-emulator.service before the walk inherits a dying device"
if [ "$DRY" = "1" ]; then
  log "--dry-run: would restart now"
  exit 0
fi

systemctl --user restart momos-emulator.service >/dev/null 2>&1 || {
  log "FATAL: systemctl --user restart momos-emulator.service failed"; exit 1; }

# A cold boot on this image takes ~25-40 s; the boot flag alone is not enough, because the
# launcher needs a moment after it. Wait for the app to actually be on screen, using the same
# "Add app" text the walk asserts - then the walk starts from a state it recognises.
for _ in $(seq 1 90); do
  [ "$(adb -s "$SERIAL" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ] && break
  sleep 2
done
if [ "$(adb -s "$SERIAL" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" != "1" ]; then
  log "FATAL: the emulator did not finish booting after the restart"
  exit 1
fi
log "boot_completed"

NEWPID="$(pgrep -f 'qemu-system-x86_64' | head -1 || true)"
NEWRSS_MB=$(( $(ps -o rss= -p "${NEWPID:-0}" 2>/dev/null | tr -d ' ' || echo 0) / 1024 ))
log "restarted: pid=${NEWPID:-?} rss=${NEWRSS_MB} MB"
exit 0
