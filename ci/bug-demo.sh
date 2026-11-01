#!/usr/bin/env bash
# Record a short, captioned clip of a suspected bug, so a human can confirm it before anyone
# "fixes" it.
#
# Why this exists: a screenshot proves a state, not a behaviour. "Press UP twice and the remote
# dies" is only obvious when you watch the highlight move and then refuse to move again. And the
# rule it enforces matters more than the tool: **no fix before the owner has seen the clip and
# said yes.** A test quietly changed to match current behaviour is how a suite ends up defending
# bugs - current behaviour is not the reference.
#
# Method: capture frames with `screencap` while pressing the keys, then assemble a captioned GIF.
# `screenrecord` manages ~3.5 fps on this emulator and stops after a few seconds (measured
# 2026-10-30), so it is the wrong tool here.
#
# usage:
#   ci/bug-demo.sh --title "UP, UP - the remote is dead" --keys "UP UP UP"
#   ci/bug-demo.sh --title "city field eats the text" --keys "UP OK DOWN DOWN OK Tunis"
#   ci/bug-demo.sh --title "..." --script /tmp/steps.sh      # arbitrary steps, see below
# options: --serial --out --gap --hold --width --seconds
#
# --script gets two helpers, so a scenario reads like the thing it demonstrates:
#     key UP; key UP; wait_s 3      # stop pressing here: the trap is the point
#
# exit: 0 = a clip was written, 1 = capture failed, 2 = bad usage / no device
set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
SERIAL="${ANDROID_SERIAL:-emulator-5554}"
PKG="com.momoslab.momosLauncher"
ACT="com.momosLab.momosLauncher.Launcher"

TITLE=""; KEYS=""; SCRIPT=""; OUT=""; KEEP_FRAMES=""
GAP=1.2; HOLD=2.0; WIDTH=960; SECONDS_CAP=20
# A clip that does not reproduce is not evidence. With --repeat N the same steps run N times and
# the final screen must hash the same every time; if it does not, this exits 1 instead of handing
# over a clip that will not survive the question "are you sure?".
REPEAT=1

while [ $# -gt 0 ]; do
  case "$1" in
    --title)   TITLE="$2"; shift 2 ;;
    --keys)    KEYS="$2"; shift 2 ;;
    --script)  SCRIPT="$2"; shift 2 ;;
    --serial)  SERIAL="$2"; shift 2 ;;
    --out)     OUT="$2"; shift 2 ;;
    --gap)     GAP="$2"; shift 2 ;;
    --hold)    HOLD="$2"; shift 2 ;;
    --width)   WIDTH="$2"; shift 2 ;;
    --seconds) SECONDS_CAP="$2"; shift 2 ;;
    --repeat)  REPEAT="$2"; shift 2 ;;
    --keep-frames) KEEP_FRAMES="$2"; shift 2 ;;
    *) echo "usage: $0 --title TEXT (--keys \"UP UP\" | --script FILE) [options]" >&2; exit 2 ;;
  esac
done

[ -n "$TITLE" ] || { echo "bug-demo: --title is required" >&2; exit 2; }
[ -n "$KEYS" ] || [ -n "$SCRIPT" ] || { echo "bug-demo: give --keys or --script" >&2; exit 2; }
if [ -z "$OUT" ]; then
  SLUG=$(printf '%s' "$TITLE" | tr '[:upper:]' '[:lower:]' | tr -cs 'a-z0-9' '-' | sed 's/^-//;s/-$//')
  OUT="$(pwd)/bug-$(date +%Y%m%d-%H%M%S)-${SLUG}.gif"
fi

adbs() { adb -s "$SERIAL" "$@" </dev/null; }
log()  { echo "[bug-demo] $*"; }

adbs shell echo ok >/dev/null 2>&1 || { echo "bug-demo: no device at $SERIAL" >&2; exit 2; }
command -v python3 >/dev/null || { echo "bug-demo: python3 missing (frames-to-gif needs it)" >&2; exit 2; }

# --- bring the app up exactly as the walk does, or the clip shows the wrong thing ------------
front() { adbs shell dumpsys window 2>/dev/null | grep -m1 'mCurrentFocus'; }
# The emulator sleeps. A sleeping device answers a11y with an empty tree and screenshots with
# black, which looks exactly like "the app renders nothing" - measured 2026-11-01.
adbs shell input keyevent KEYCODE_WAKEUP >/dev/null 2>&1
sleep 0.8
adbs shell input keyevent BACK >/dev/null 2>&1
adbs shell am force-stop "$PKG" >/dev/null 2>&1
sleep 0.6
for _ in 1 2 3 4 5; do
  adbs shell am start -n "$PKG/$ACT" >/dev/null 2>&1
  sleep 2
  case "$(front)" in *"$PKG"/*) break ;; esac
  adbs shell input keyevent BACK >/dev/null 2>&1
done
case "$(front)" in
  *"$PKG"/*) : ;;
  *) echo "bug-demo: could not bring $PKG to the front ($(front))" >&2; exit 1 ;;
esac
# the header tiles exist only once the home screen is drawn; pressing earlier records a dead
# remote, which looks exactly like the bug we are trying to show
for _ in $(seq 1 15); do
  adbs shell uiautomator dump /sdcard/bd.xml >/dev/null 2>&1
  adbs shell cat /sdcard/bd.xml 2>/dev/null | grep -q 'content-desc="Settings"' && break
  sleep 1
done

# The platform eats the first injected key after a fresh start (the walk absorbs it with two
# no-op LEFTs on the dock, which are clamped). Without this the clip starts one key late and the
# recording looks like the app ignored the first press.
adbs shell input keyevent LEFT >/dev/null 2>&1
sleep 0.4
adbs shell input keyevent LEFT >/dev/null 2>&1
sleep 0.6

DIR="$(mktemp -d)"
STOP="$DIR/.stop"
log "capturing frames into $DIR"

# What the screen looked like before any key: the clip is only evidence if it starts here and
# ends somewhere else. Dumped with the same noise filter the repeat check uses, because the raw
# XML carries the clock.
home_labels() {
  adbs shell uiautomator dump /sdcard/start.xml >/dev/null 2>&1
  adbs shell cat /sdcard/start.xml 2>/dev/null > "$DIR/start.xml"
  python3 - "$DIR/start.xml" <<'PY'
import hashlib, re, sys
xml = open(sys.argv[1], errors="replace").read()
noise = [re.compile(r"\d{1,2}:\d{2}"), re.compile(r"^\d+$"),
         re.compile(r"0\.0\.\d+-dev-[0-9a-f]+-\d+"),
         re.compile(r"^(Monday|Tuesday|Wednesday|Thursday|Friday|Saturday|Sunday)\b.*", re.I)]
labels = sorted({v.strip() for v in re.findall(r'(?:text|content-desc)="([^"]*)"', xml)
                 if v.strip() and not any(p.search(v) for p in noise)})
print(hashlib.sha256("|".join(labels).encode()).hexdigest()[:12])
PY
}
START_STATE=""
for _ in 1 2 3; do
  START_STATE="$(home_labels)"
  # e3b0c442... is sha256 of the EMPTY string: an empty tree, not a real screen. The header tile
  # must be in it, or the device is asleep / the app is not drawn and there is nothing to record.
  if [ -n "$START_STATE" ] && [ "$START_STATE" != "e3b0c44298fc" ]; then break; fi
  log "empty accessibility tree - waking the device and relaunching"
  adbs shell input keyevent KEYCODE_WAKEUP >/dev/null 2>&1; sleep 1
  adbs shell am start -n "$PKG/$ACT" >/dev/null 2>&1; sleep 2
done
[ -n "$START_STATE" ] && [ "$START_STATE" != "e3b0c44298fc" ] || {
  echo "bug-demo: FAIL - the screen is blank (device asleep or the app is not drawn)." >&2
  echo "            Wake the emulator and try again; do not send a clip of a blank screen." >&2
  exit 1; }
log "starting state: $START_STATE"

(
  i=0
  : > "$DIR/timings.txt"
  while [ ! -f "$STOP" ]; do
    ts=$(date +%s%3N)
    name="frame-$(printf '%03d' "$i").png"
    if adb -s "$SERIAL" exec-out screencap -p > "$DIR/$name" 2>/dev/null; then
      sz=$(stat -c%s "$DIR/$name" 2>/dev/null || echo 0)
      if [ "$sz" -gt 2000 ]; then
        echo "$name $ts" >> "$DIR/timings.txt"
        i=$((i + 1))
      else
        rm -f "$DIR/$name"
      fi
    fi
  done
) &
CAP_PID=$!

sleep 1.0
# The screen must still be the one we recorded a moment ago. If a system dialog or another app
# took over between the check and the first frame, the clip has no "before" and is not evidence -
# this is exactly how a clip ends up starting on the Play Store with nobody noticing.
NOW_STATE="$(home_labels)"
if [ "$NOW_STATE" != "$START_STATE" ]; then
  echo "bug-demo: FAIL - the screen changed before the first key ($START_STATE -> $NOW_STATE)." >&2
  echo "            Something else took the screen; relaunch and try again." >&2
  touch "$STOP"; wait "$CAP_PID" 2>/dev/null || true
  exit 1
fi
# every press is timestamped: the assembler prints the key on the frames it affects, so a clip of
# a screen that never changes still shows that we *did* press something
: > "$DIR/keys.txt"
press_key() {
  # Map friendly names to explicit KEYCODE_* forms: `input keyevent UP` is accepted silently and
  # does nothing on this image (a bogus name behaves the same), so a clip driven by bare names can
  # silently contain no input at all - measured 2026-10-30.
  local k="$1" code
  case "$k" in
    UP) code=KEYCODE_DPAD_UP ;; DOWN) code=KEYCODE_DPAD_DOWN ;;
    LEFT) code=KEYCODE_DPAD_LEFT ;; RIGHT) code=KEYCODE_DPAD_RIGHT ;;
    OK|CENTER) code=KEYCODE_DPAD_CENTER ;; BACK) code=KEYCODE_BACK ;;
    HOME) code=KEYCODE_HOME ;; MENU) code=KEYCODE_MENU ;;
    *) code="$k" ;;
  esac
  adbs shell input keyevent "$code" >/dev/null 2>&1
  echo "$(date +%s%3N) $k" >> "$DIR/keys.txt"
  log "  key: $k ($code)"
  sleep "$GAP"
}
if [ -n "$SCRIPT" ]; then
  key()    { press_key "$1"; }
  wait_s() { sleep "$1"; }
  # shellcheck disable=SC1090
  . "$SCRIPT"
else
  for k in $KEYS; do press_key "$k"; done
fi

sleep "$HOLD"
touch "$STOP"
wait "$CAP_PID" 2>/dev/null || true

python3 - "$DIR" <<'PY'
import json, os, sys
d = sys.argv[1]
out = {}
for line in open(os.path.join(d, "timings.txt")):
    parts = line.split()
    if len(parts) == 2:
        out[parts[0]] = int(parts[1])
json.dump(out, open(os.path.join(d, "timings.json"), "w"))
print(f"bug-demo: {len(out)} frames captured")
PY

if [ -n "$KEEP_FRAMES" ]; then
  # hand the raw material to whatever will encode it (the encoder lives where ffmpeg does)
  rm -rf "$KEEP_FRAMES"
  cp -r "$DIR" "$KEEP_FRAMES"
  echo "bug-demo: frames kept in $KEEP_FRAMES"
else
  python3 "$HERE/frames-to-gif.py" --dir "$DIR" --title "$TITLE" --out "$OUT" --width "$WIDTH" \
    --keys-file "$DIR/keys.txt" --max-seconds "$SECONDS_CAP" || { echo "bug-demo: assembly failed (frames left in $DIR)" >&2; exit 1; }
fi

rm -rf "$DIR"

# --- does it reproduce? ---------------------------------------------------------------------
# Re-run the same steps and compare the final accessibility tree. A demo that only happens once
# is a rumour: this is what stops me handing over a clip and calling it a bug.
if [ "$REPEAT" -gt 1 ]; then
  first=""
  REPDIR="$(mktemp -d)"
  for n in $(seq 1 "$REPEAT"); do
    adbs shell am force-stop "$PKG" >/dev/null 2>&1; sleep 0.6
    adbs shell am start -n "$PKG/$ACT" >/dev/null 2>&1; sleep 3
    adbs shell input keyevent LEFT >/dev/null 2>&1; sleep 0.4
    adbs shell input keyevent LEFT >/dev/null 2>&1; sleep 0.6
    if [ -n "$SCRIPT" ]; then
      . "$SCRIPT"
    else
      for k in $KEYS; do adbs shell input keyevent "$k" >/dev/null 2>&1; sleep "$GAP"; done
    fi
    sleep 1
    adbs shell uiautomator dump /sdcard/rep.xml >/dev/null 2>&1
    adbs shell cat /sdcard/rep.xml 2>/dev/null > "$REPDIR/rep-$n.xml"
    # Compare the *screen*, not the raw XML: the tree carries the clock, the date and the build
    # stamp, so hashing it reports "not reproducible" for two runs that look identical (measured
    # 2026-11-01: three runs of UP,OK all ended on Play Protect, three different XML hashes).
    h=$(python3 - "$REPDIR/rep-$n.xml" <<'PY'
import hashlib, re, sys
xml = open(sys.argv[1], errors="replace").read()
noise = [re.compile(r"\d{1,2}:\d{2}"), re.compile(r"^\d+$"),
         re.compile(r"0\.0\.\d+-dev-[0-9a-f]+-\d+"),
         re.compile(r"^(Monday|Tuesday|Wednesday|Thursday|Friday|Saturday|Sunday)\b.*", re.I)]
labels = sorted({v.strip() for v in re.findall(r'(?:text|content-desc)="([^"]*)"', xml)
                 if v.strip() and not any(p.search(v) for p in noise)})
print(hashlib.sha256("|".join(labels).encode()).hexdigest()[:12])
PY
)
    printf 'bug-demo: run %s ended on %s\n' "$n" "${h:0:12}"
    # An empty hash is not "reproducible", it is "we could not look" - and a check that passes on
    # an empty value is worse than no check.
    [ -n "$h" ] || { echo "bug-demo: FAIL - could not read the screen after run $n" >&2; rm -rf "$REPDIR"; exit 1; }
    [ -z "$first" ] && first="$h"
    if [ "$h" != "$first" ]; then
      echo "bug-demo: NOT REPRODUCIBLE - the final screen differs between runs; do not call this a bug yet" >&2
      exit 1
    fi
  done
  rm -rf "$REPDIR"
  echo "bug-demo: reproduces ($REPEAT/$REPEAT identical final screens)"
fi

echo "bug-demo: $OUT"
echo "bug-demo: title='$TITLE' keys='${KEYS:-<script>}'"
