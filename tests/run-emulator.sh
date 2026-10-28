#!/usr/bin/env bash
# Emulator (Android) non-regression launcher — build APK, replay, compare.
#
# What it does:
#   1. builds the arm64 APK (incremental; configures build-android/ first if needed)
#   2. keeps the AVD warm (boots it only if missing) and runs the walk defined by
#      the scene folders in tests/scenes/: per scene — relaunch, run the steps,
#      save screenshot + a11y dump per capture (tests/emulator/emulator-replay.sh)
#   3. for every scene: compares each capture against its expected image
#      (tests/scenes/<id>/expected/, that scene's masks applied) and runs the
#      scene's a11y assertions (tests/scenes/<id>/assert.json, if present)
#
# usage:  tests/run-emulator.sh [apk]        (no arg → build from this repo)
# env:    BUILD_ANDROID=$REPO/build-android  Qt/NDK paths as below
# exit:   0 = pass, 1 = fail. Artifacts: tests/out/emulator-<timestamp>/
set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$HERE/.." && pwd)"
BUILD_ANDROID="${BUILD_ANDROID:-$REPO/build-android}"
# This harness runs in one place: the Linux VM (asus-qt) that hosts the Android TV
# emulator. The Mac-era defaults are gone on purpose - they built an arm64 APK for a phone
# image, which cannot install on an x86_64 TV system image. Override via the environment.
QT_ANDROID="${QT_ANDROID:-/srv/qt/6.12.0/android_x86_64}"
QT_HOST="${QT_HOST:-/srv/qt/6.12.0/gcc_64}"
NDK="${NDK:-/srv/android/ndk/27.2.12479018}"
ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-/srv/android}"
# The emulator's OWN ABI decides this: the TV AVD (momos_tv) is x86_64, and an ARM APK
# will not install on an x86_64 system image (no native bridge on API 31+), so a mismatch
# fails at `adb install`, not at compare time.
QT_ANDROID_ABIS="${QT_ANDROID_ABIS:-x86_64}"
# The app only ships to Android TV, so the TV emulator's frames are the reference set.
EXPECTED_PROFILE="${EXPECTED_PROFILE:-tv-x86_64}"
STAMP="$(date +%Y%m%d-%H%M%S)"
OUT="$HERE/out/emulator-$STAMP"
export PATH="$ANDROID_SDK_ROOT/platform-tools:$ANDROID_SDK_ROOT/emulator:$PATH"
# macOS resolves the JDK through java_home; Linux leaves JAVA_HOME alone (set by the
# runner's environment or the openjdk-21 package).
if [ -x /usr/libexec/java_home ]; then export JAVA_HOME="$(/usr/libexec/java_home 2>/dev/null || true)"; fi
[ -n "${JAVA_HOME:-}" ] && echo "JAVA_HOME=$JAVA_HOME"
mkdir -p "$OUT"

log() { echo "[$(date +%H:%M:%S)] $*"; }

APK="${1:-}"
# `--install-only` builds (or takes) the APK and puts it on the device, then stops. Used by the
# structure and resilience jobs: they need THIS commit's binary, not the one a previous pipeline
# happened to leave behind.
INSTALL_ONLY=0
if [ "$APK" = "--install-only" ]; then INSTALL_ONLY=1; APK=""; fi
if [ -z "$APK" ]; then
  if [ ! -d "$BUILD_ANDROID" ]; then
    log "configuring $BUILD_ANDROID ..."
    "$QT_ANDROID/bin/qt-cmake" -S "$REPO" -B "$BUILD_ANDROID" \
      -DQT_ANDROID_ABIS="$QT_ANDROID_ABIS" -DQT_HOST_PATH="$QT_HOST" \
      -DANDROID_NDK_ROOT="$NDK" -DANDROID_SDK_ROOT="$ANDROID_SDK_ROOT" \
      -DCMAKE_BUILD_TYPE=Debug > "$OUT/configure.log" 2>&1 \
      || { log "CONFIGURE FAILED"; tail -15 "$OUT/configure.log"; exit 1; }
  fi
  log "building APK…"
  cmake --build "$BUILD_ANDROID" --target apk > "$OUT/build.log" 2>&1 \
    || { log "BUILD FAILED"; tail -25 "$OUT/build.log"; exit 1; }
  APK="$(find "$BUILD_ANDROID" -name '*.apk' -path '*outputs/apk*' | head -1)"
fi
[ -f "$APK" ] || { log "apk not found"; exit 1; }

if [ "$INSTALL_ONLY" = "1" ]; then
  log "install only — no walk"
  INSTALL_ONLY=1 "$HERE/emulator/emulator-replay.sh" "$APK" "$OUT/replay" "$HERE/scenes" > "$OUT/replay-stdout.log" 2>&1
  rc=$?
  tail -3 "$OUT/replay/replay.log" 2>/dev/null
  exit "$rc"
fi

log "walking the emulator…"
"$HERE/emulator/emulator-replay.sh" "$APK" "$OUT/replay" "$HERE/scenes" > "$OUT/replay-stdout.log" 2>&1
REPLAY_RC=$?
tail -12 "$OUT/replay/replay.log" 2>/dev/null

FAIL="$REPLAY_RC"

# every (scene, capture) pair the scene folders define, in folder order
PAIRS="$(python3 - "$HERE/scenes" <<'PY'
import json, os, sys
root = sys.argv[1]
for sid in sorted(os.listdir(root)):
    seq = os.path.join(root, sid, "sequence.json")
    if not os.path.isfile(seq):
        continue
    for st in json.load(open(seq)).get("steps", []):
        if st.get("capture"):
            print(f"{sid}\t{st['capture']}")
PY
)"
[ -n "$PAIRS" ] || { log "no captures defined by any scene — FAIL"; exit 1; }

COMPARED=0
while IFS=$'\t' read -r SID CAP; do
  [ -n "$SID" ] || continue
  # Baselines are per RENDERER, not per app: Metal on Apple silicon and SwiftShader on an
  # x86_64 Linux host anti-alias text differently, so one shared set can never go green on
  # tv-x86_64/ only. A scene without a baseline there is reported as "NO expected image"
  # and fails - it must never silently compare against another platform's picture.
  BASE_DIR="$HERE/scenes/$SID/expected"
  [ -n "${EXPECTED_PROFILE:-}" ] && [ -d "$BASE_DIR/$EXPECTED_PROFILE" ] && BASE_DIR="$BASE_DIR/$EXPECTED_PROFILE"
  B="$BASE_DIR/$CAP"
  C="$OUT/replay/$SID/$CAP"
  [ -f "$C" ] || { log "MISSING capture: $SID/$CAP"; FAIL=1; continue; }
  if [ ! -f "$B" ]; then
    log "NO expected image for $SID/$CAP — review the capture, then commit it as tests/scenes/$SID/expected${EXPECTED_PROFILE:+/$EXPECTED_PROFILE}/$CAP"
    FAIL=1
    continue
  fi
  MOPT=""
  if [ -f "$HERE/scenes/$SID/masks.json" ]; then
    MOPT="--masks-json $HERE/scenes/$SID/masks.json"
  fi
  python3 "$HERE/tools/imgdiff.py" --baseline "$B" --candidate "$C" \
    $MOPT \
    --threshold 0.001 \
    --out "$OUT/diff-$SID-$CAP" || FAIL=1
  COMPARED=$((COMPARED + 1))
done <<< "$PAIRS"

# a11y assertions — checked against the LAST capture of each scene, resolved by the
# sequence itself. (Alphabetical order is NOT sequence order: for 08-background,
# `sort | tail -1` picked background-open over background-grid and checked the wrong dump.)
for A in "$HERE"/scenes/*/assert.json; do
  [ -f "$A" ] || continue
  SID="$(basename "$(dirname "$A")")"
  LASTCAP="$(python3 - "$HERE/scenes/$SID/sequence.json" <<'PY'
import json, sys
caps = [st["capture"] for st in json.load(open(sys.argv[1])).get("steps", []) if st.get("capture")]
print(caps[-1] if caps else "")
PY
)"
  LASTXML="$OUT/replay/$SID/${LASTCAP%.png}.xml"
  if [ ! -f "$LASTXML" ]; then
    log "a11y: no dump for scene $SID ($LASTCAP.xml) — FAIL"
    FAIL=1
    continue
  fi
  python3 "$HERE/tools/a11ycheck.py" --xml "$LASTXML" --assert-json "$A" || FAIL=1
done

if [ "$FAIL" = "0" ]; then log "RESULT: PASS — $COMPARED capture(s) compared, artifacts in $OUT"; else log "RESULT: FAIL — artifacts in $OUT"; fi
exit "$FAIL"
