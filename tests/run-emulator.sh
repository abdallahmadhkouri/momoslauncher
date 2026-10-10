#!/usr/bin/env bash
# Emulator (Android) non-regression launcher — build APK, replay, compare.
#
# What it does:
#   1. builds the arm64 APK (incremental; configures build-android/ first if needed)
#   2. keeps the AVD warm (boots it only if missing) and runs the walk defined in
#      tests/walk.json: per scene — relaunch, send the remote keys, wait for a stable
#      frame, save screenshot + a11y dump (tests/emulator/emulator-replay.sh)
#   3. compares every walk scene against tests/baselines/emulator/ (masks applied)
#
# usage:  tests/run-emulator.sh [apk]        (no arg → build from this repo)
# env:    BUILD_ANDROID=$REPO/build-android  Qt/NDK paths as below
# exit:   0 = pass, 1 = fail. Artifacts: tests/out/emulator-<timestamp>/
set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$HERE/.." && pwd)"
BUILD_ANDROID="${BUILD_ANDROID:-$REPO/build-android}"
QT_ANDROID="${QT_ANDROID:-/Users/saif/Qt/6.12.0/android_arm64_v8a}"
QT_HOST="${QT_HOST:-/Users/saif/Qt/6.12.0/macos}"
NDK="${NDK:-/Users/saif/Library/Android/sdk/ndk/26.3.11579264}"
STAMP="$(date +%Y%m%d-%H%M%S)"
OUT="$HERE/out/emulator-$STAMP"
export PATH="/opt/homebrew/bin:$HOME/Library/Android/sdk/platform-tools:$HOME/Library/Android/sdk/emulator:$PATH"
export JAVA_HOME="$(/usr/libexec/java_home 2>/dev/null || true)"
mkdir -p "$OUT"

log() { echo "[$(date +%H:%M:%S)] $*"; }

APK="${1:-}"
if [ -z "$APK" ]; then
  if [ ! -d "$BUILD_ANDROID" ]; then
    log "configuring $BUILD_ANDROID ..."
    "$QT_ANDROID/bin/qt-cmake" -S "$REPO" -B "$BUILD_ANDROID" \
      -DQT_ANDROID_ABIS=arm64-v8a -DQT_HOST_PATH="$QT_HOST" \
      -DANDROID_NDK_ROOT="$NDK" -DANDROID_SDK_ROOT="$HOME/Library/Android/sdk" \
      -DCMAKE_BUILD_TYPE=Debug > "$OUT/configure.log" 2>&1 \
      || { log "CONFIGURE FAILED"; tail -15 "$OUT/configure.log"; exit 1; }
  fi
  log "building APK…"
  cmake --build "$BUILD_ANDROID" --target apk > "$OUT/build.log" 2>&1 \
    || { log "BUILD FAILED"; tail -25 "$OUT/build.log"; exit 1; }
  APK="$(find "$BUILD_ANDROID" -name '*.apk' -path '*outputs/apk*' | head -1)"
fi
[ -f "$APK" ] || { log "apk not found"; exit 1; }

log "walking the emulator…"
"$HERE/emulator/emulator-replay.sh" "$APK" "$OUT/replay" "$HERE/walk.json" > "$OUT/replay-stdout.log" 2>&1
REPLAY_RC=$?
tail -12 "$OUT/replay/replay.log" 2>/dev/null

FAIL="$REPLAY_RC"
# compare every scene the walk defines, in walk order
SHOTS="$(python3 - "$HERE/walk.json" <<'PY'
import json, sys
walk = json.load(open(sys.argv[1]))
for i, s in enumerate(walk["scenes"], 1):
    print(f"{i:02d}-{s['id']}")
PY
)"
for shot in $SHOTS; do
  B="$HERE/baselines/emulator/$shot.png"
  C="$OUT/replay/$shot.png"
  [ -f "$C" ] || { log "MISSING capture: $C"; FAIL=1; continue; }
  if [ ! -f "$B" ]; then
    log "NO BASELINE for $shot — review the capture, then commit it as tests/baselines/emulator/$shot.png"
    FAIL=1
    continue
  fi
  python3 "$HERE/tools/imgdiff.py" --baseline "$B" --candidate "$C" \
    --masks-json "$HERE/masks.json" --target emulator --screen "$shot" \
    --threshold 0.001 \
    --out "$OUT/diff-$shot.png" || FAIL=1
done

if [ "$FAIL" = "0" ]; then log "RESULT: PASS — artifacts in $OUT"; else log "RESULT: FAIL — artifacts in $OUT"; fi
exit "$FAIL"
