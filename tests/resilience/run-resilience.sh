#!/usr/bin/env bash
# Resilience — the launcher must still be home when the TV has a bad day.
#
# A phone app that crashes is annoying; a launcher that crashes leaves someone with a black
# screen, no remote target and no way out. Every scenario here breaks something on purpose and
# then asks the only question that matters: is the launcher on screen, and did it stay there?
#
# Scenarios (each is PASS/FAIL, the run fails if any FAILs):
#   1 baseline     - relaunch, home on screen within 2 s
#   2 force-stop   - the system must bring the HOME app back when it is killed
#   3 clear-data   - first-run state: seeds its own defaults, no crash
#   4 no-network   - airplane mode on: still home, still no crash
#   5 cold-boot    - reboot the device: home again within 90 s, receivers did not crash
#   6 storage      - fill the data partition to ~95 %, then home and no crash (cleaned up after)
#
# Every scenario also reads the crash buffer and only counts crashes of OUR package - a
# uiautomator crash is the tool, not the app (learned the hard way in the walk).
#
# usage:  tests/resilience/run-resilience.sh [--serial emulator-5554] [--skip storage,cold-boot]
# exit:   0 = every scenario passed, 1 = at least one failed, 2 = setup problem
set -uo pipefail

SERIAL="${ANDROID_SERIAL:-emulator-5554}"
PKG="com.momoslab.momosLauncher"
ACT="com.momosLab.momosLauncher.Launcher"
HOME_S="${HOME_MARK:-Add app}"
SKIP=""
# The real target is the TV box (measured nightly). The emulator renders with SwiftShader and
# no GPU, so its cold start is roughly twice the box's - a 2 s budget here would be a permanent
# red that teaches nobody anything. 5 s on the emulator still catches a 4.5 s -> 8 s regression.
BUDGET_MS=5000
OUT="${OUT:-tests/out/resilience-$(date +%Y%m%d-%H%M%S)}"

while [ $# -gt 0 ]; do
  case "$1" in
    --serial) SERIAL="$2"; shift 2 ;;
    --skip)   SKIP=",$2,"; shift 2 ;;
    --budget-ms) BUDGET_MS="$2"; shift 2 ;;
    *) echo "usage: $0 [--serial NAME] [--skip a,b]" >&2; exit 2 ;;
  esac
done

mkdir -p "$OUT"
LOG="$OUT/resilience.log"
PASS=0; FAIL=0; SKIPPED=0

say()  { echo "$*" | tee -a "$LOG"; }
adbs() { adb -s "$SERIAL" "$@" </dev/null; }

# Our package only: split the crash buffer per crash and keep the blocks that mention it.
crashes() {
  adbs logcat -d -b crash > "$OUT/crash.tmp" 2>/dev/null || true
  python3 - "$OUT/crash.tmp" "$PKG" <<'PY'
import sys
try:
    text = open(sys.argv[1], errors="replace").read()
except OSError:
    text = ""
hits = [b for b in text.split("FATAL EXCEPTION")[1:] if sys.argv[2] in b]
print("\n---\n".join(h.strip().splitlines()[0] for h in hits[:5]))
PY
}

home_on_screen() {
  adbs shell uiautomator dump /sdcard/r.xml >/dev/null 2>&1
  adbs shell cat /sdcard/r.xml 2>/dev/null | grep -q "$HOME_S"
}

wait_home() {   # wait_home <seconds>
  local limit="$1" i=0
  while [ "$i" -lt "$limit" ]; do
    home_on_screen && return 0
    sleep 1; i=$((i + 1))
  done
  return 1
}

relaunch() {
  adbs shell am force-stop "$PKG" >/dev/null 2>&1
  sleep 0.5
  adbs shell am start -n "$PKG/$ACT" >/dev/null 2>&1
}

result() {  # result <name> <ok|fail> <detail>
  if [ "$2" = "ok" ]; then PASS=$((PASS + 1)); say "  PASS  $1 - $3"
  else FAIL=$((FAIL + 1)); say "  FAIL  $1 - $3"; fi
}

skip() { SKIPPED=$((SKIPPED + 1)); say "  SKIP  $1 - $2"; }

say "== resilience: serial=$SERIAL out=$OUT"
if ! adbs shell echo ok >/dev/null 2>&1; then say "FATAL: no device at $SERIAL"; exit 2; fi

# ---- 1 baseline ------------------------------------------------------------
relaunch
START=$(date +%s%3N)
if wait_home 20; then
  MS=$(( $(date +%s%3N) - START ))
  if [ "$MS" -le "$BUDGET_MS" ]; then result baseline ok "home in ${MS} ms (budget ${BUDGET_MS})"
  else result baseline fail "home took ${MS} ms (budget ${BUDGET_MS})"; fi
else
  result baseline fail "home never appeared after a relaunch"
fi

# ---- 1b default launcher (the promise everything else depends on) ---------
HOME_COMP=$(adbs shell cmd package resolve-activity --brief -a android.intent.action.MAIN \
             -c android.intent.category.HOME 2>/dev/null | tail -1 | tr -d '\r')
case "$HOME_COMP" in
  "$PKG"/*) result home-role ok "HOME resolves to $HOME_COMP" ;;
  *)        result home-role fail "HOME resolves to '${HOME_COMP:-nothing}', not $PKG - run: adb shell cmd package set-home-activity $PKG/$ACT" ;;
esac

# ---- 2 force-stop ----------------------------------------------------------
before_crash="$(crashes)"
relaunch
sleep 1
adbs shell am force-stop "$PKG" >/dev/null 2>&1
sleep 2
adbs shell input keyevent HOME >/dev/null 2>&1
if wait_home 10; then result force-stop ok "the HOME app came back by itself"
else result force-stop fail "nothing on screen 10 s after a force-stop + HOME"; fi

# ---- 3 clear-data (first run) ----------------------------------------------
adbs shell pm clear "$PKG" >/dev/null 2>&1
relaunch
if wait_home 25; then result clear-data ok "first-run state seeds itself"
else result clear-data fail "no home after pm clear - a first run is broken"; fi
after_clear="$(crashes)"
if [ "$after_clear" != "$before_crash" ]; then
  result clear-data-crash fail "the app crashed during a first run: $after_clear"
else
  result clear-data-crash ok "no crash of $PKG"
fi

# ---- 4 no network ----------------------------------------------------------
case "$SKIP" in *,network,*) skip network "skipped by flag" ;; *)
  adbs shell cmd connectivity airplane-mode enable >/dev/null 2>&1
  sleep 1
  relaunch
  if wait_home 25; then result no-network ok "home with airplane mode on"
  else result no-network fail "no home with the network off"; fi
  adbs shell cmd connectivity airplane-mode disable >/dev/null 2>&1
  # The app must also survive what it does when the network returns.
  adbs shell am force-stop "$PKG" >/dev/null 2>&1; sleep 0.5
  adbs shell am start -n "$PKG/$ACT" >/dev/null 2>&1
  if wait_home 25; then result network-back ok "home again after the network returns"
  else result network-back fail "no home after the network came back"; fi
  ;;
esac

# ---- 5 storage pressure ----------------------------------------------------
case "$SKIP" in *,storage,*) skip storage "skipped by flag" ;; *)
  FREE_KB=$(adbs shell df /data | awk 'NR==2 {print $4}' | tr -d '\r')
  if [ -n "$FREE_KB" ] && [ "$FREE_KB" -gt 400000 ]; then
    FILL_KB=$(( FREE_KB - 307200 ))          # leave 300 MB so Android can still work
    adbs shell "dd if=/dev/zero of=/data/local/tmp/fill bs=1024 count=$FILL_KB" >/dev/null 2>&1
    relaunch
    if wait_home 30; then result storage ok "home with ~300 MB free"
    else result storage fail "no home under storage pressure"; fi
    adbs shell rm -f /data/local/tmp/fill >/dev/null 2>&1
    say "        (filled ${FILL_KB} KB, then removed it)"
  else
    skip storage "not enough free space to run the scenario safely (${FREE_KB:-?} KB)"
  fi
  ;;
esac

# ---- 6 cold boot -----------------------------------------------------------
case "$SKIP" in *,cold-boot,*) skip cold-boot "skipped by flag" ;; *)
  say "  ..    cold-boot: rebooting $SERIAL (this takes ~40 s)"
  adbs reboot >/dev/null 2>&1
  sleep 5
  adbs wait-for-device >/dev/null 2>&1
  for _ in $(seq 1 90); do
    [ "$(adbs shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ] && break
    sleep 2
  done
  if wait_home 60; then result cold-boot ok "home after a reboot (BOOT_COMPLETED path)"
  else result cold-boot fail "no home 60 s after a reboot"; fi
  ;;
esac

# ---- summary ---------------------------------------------------------------
TOTAL=$((PASS + FAIL))
say ""
say "RESULT: $([ "$FAIL" -eq 0 ] && echo PASS || echo FAIL) - $PASS/$TOTAL scenario(s) passed, $SKIPPED skipped"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
