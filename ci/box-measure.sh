#!/usr/bin/env bash
# Measure launch time on the real TV box — always from the same starting point.
#
# Why the reboot: the calculator relaunches the app 25 times on a box that may have been up for
# days. RAM pressure, background services and caches drift with uptime, so a number taken today
# and a number taken next week measure the device's mood as much as the app. Rebooting first, then
# settling, makes every run comparable to every other one — which is the only way a perf ratchet
# can mean anything. The uptime is written into the result so a future comparison can refuse two
# numbers that were not taken under the same conditions.
#
# The owner's rule still holds: a box that is switched off is a NOTE, not a red pipeline. In that
# case this exits 3 with a result file that says MEASURED: no, so a gap in the history is visible
# instead of looking like a fast night.
#
# usage:  ci/box-measure.sh <addr[:port]> <version> [--no-reboot] [--settle 60]
# exit:   0 = measured, 1 = reachable but the measurement failed, 3 = box unreachable
set -uo pipefail

ADDR="${1:?usage: box-measure.sh <addr> <version> [--no-reboot] [--settle N]}"
VERSION="${2:?usage: box-measure.sh <addr> <version> [--no-reboot] [--settle N]}"
# The CI variable is a bare IP (`TV_BOX_ADDR=192.168.8.195`). `adb connect` then registers the
# device as "192.168.8.195:5555", so `adb -s 192.168.8.195` matches nothing and a healthy box is
# reported unreachable - which is exactly what happened on the 01:07 nightly, 2026-11-02.
case "$ADDR" in *:*) : ;; *) ADDR="$ADDR:5555" ;; esac
REBOOT=1
SETTLE=60
shift 2
while [ $# -gt 0 ]; do
  case "$1" in
    --no-reboot) REBOOT=0; shift ;;
    --settle)    SETTLE="$2"; shift 2 ;;
    *) echo "box-measure: unknown option $1" >&2; exit 2 ;;
  esac
done

log() { echo "[box-measure $(date +%H:%M:%S)] $*"; }
ads() { adb -s "$ADDR" "$@" </dev/null; }

write_result() {   # write_result <measured: yes|no> <median> <min> <uptime> <note>
  echo "$VERSION | $(ls -l momoslauncher_armv7.apk 2>/dev/null | awk '{print $5}') b | Median : $2 ms | Minimum: $3 ms | commit: ${CI_COMMIT_SHORT_SHA:-local} | measured: $1 | uptime_s: $4 | $5" > perf_result.txt
}

connect() {
  # Drop any stale entry first. The runner's adb server outlives a job, and a device that rebooted
  # stays listed as `offline`: `adb connect` then answers "already connected" without retrying, so
  # a healthy box looks dead (measured 2026-11-01: the interactive session could reach it while
  # the runner could not).
  adb disconnect "$ADDR" >/dev/null 2>&1 || true
  timeout 15 adb connect "$ADDR" >/dev/null 2>&1 || true
  # `timeout` runs a BINARY, not a shell function: `timeout 20 ads get-state` silently failed
  # ("No such file or directory", stderr swallowed) and made every healthy box look dead for
  # three runs on 2026-11-01. Call adb directly here.
  timeout 20 adb -s "$ADDR" get-state 2>/dev/null | grep -q device
}

# A box that is mid-boot answers nothing, exactly like a box that is off. Retry before deciding,
# or every measurement taken shortly after a reboot is thrown away (measured 2026-11-01 23:12).
CONNECTED=0
for _ in $(seq 1 8); do
  if connect; then CONNECTED=1; break; fi
  sleep 5
done
if [ "$CONNECTED" != "1" ]; then
  log "box unreachable at $ADDR - it is off, off the LAN, or still booting; nothing measured this run"
  write_result no "" "" "" "unreachable"
  exit 3
fi

if [ "$REBOOT" = "1" ]; then
  log "rebooting the box so the measurement starts from the same state every time"
  ads reboot >/dev/null 2>&1 || true
  # A TCP adb connection does not survive a reboot; drop it and re-establish until the device is
  # back and finished booting.
  adb disconnect "$ADDR" >/dev/null 2>&1 || true
  # Measured 2026-11-01: this box needs ~4-5 minutes after `reboot` before it answers adb again,
  # so a 3-minute window reports a healthy box as dead. Give it ten.
  sleep 20
  BOOTED=0
  for _ in $(seq 1 120); do
    if connect && [ "$(ads shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ]; then
      BOOTED=1; break
    fi
    sleep 5
  done
  if [ "$BOOTED" != "1" ]; then
    log "FATAL: the box did not come back after the reboot"
    write_result no "" "" "" "no-boot-after-reboot"
    exit 1
  fi
  log "booted; settling ${SETTLE}s (the launcher and the system services need to stop churning)"
  sleep "$SETTLE"
else
  log "--no-reboot: measuring on the current state (uptime will say what that was)"
fi

UPTIME="$(ads shell cat /proc/uptime 2>/dev/null | awk '{print int($1)}')"
log "uptime at measurement: ${UPTIME:-?}s"

chmod +x ./launchTimeCalculator.sh 2>/dev/null || true
# The calculator takes host and port separately and appends `:PORT` itself, so handing it
# "192.168.8.195:5555" produces "192.168.8.195:5555:5555" and it waits for a device that cannot
# exist (measured 2026-11-01 23:27).
HOST_ONLY="${ADDR%%:*}"
PORT_ONLY="${ADDR##*:}"
[ "$PORT_ONLY" = "$ADDR" ] && PORT_ONLY=5555
set -o pipefail
./launchTimeCalculator.sh "$HOST_ONLY" "$PORT_ONLY" 2>&1 | tee -a launchTimeStats.txt
RC=$?

MEDIAN=$(cat median_time.txt 2>/dev/null || true)
MINIMUM=$(cat min_time.txt 2>/dev/null || true)
if [ -z "$MEDIAN" ] || [ -z "$MINIMUM" ]; then
  log "FATAL: the box answered but produced no measurement (calculator rc=$RC) - that is a real failure"
  write_result no "" "" "${UPTIME:-}" "no-numbers"
  exit 1
fi

log "Median is $MEDIAN ms | Minimum is $MINIMUM ms | uptime ${UPTIME}s"
write_result yes "$MEDIAN" "$MINIMUM" "${UPTIME:-}" "ok"
exit 0
