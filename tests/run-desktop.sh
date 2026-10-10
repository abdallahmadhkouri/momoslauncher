#!/usr/bin/env bash
# Desktop (macOS) non-regression launcher — build, capture, compare.
#
# What it does:
#   1. builds the macOS app (incremental; configures build/ first if needed)
#   2. launches it in capture mode (window never shown) and takes the screenshots
#   3. compares each screenshot against tests/baselines/desktop/ (masks ignored)
#
# usage:  tests/run-desktop.sh [build-dir]
# env:    QT_MACOS=/Users/saif/Qt/6.12.0/macos   (default)
# exit:   0 = pass, 1 = fail. Artifacts: tests/out/desktop-<timestamp>/
set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$HERE/.." && pwd)"
BUILD="${1:-$REPO/build}"
QT_MACOS="${QT_MACOS:-/Users/saif/Qt/6.12.0/macos}"
STAMP="$(date +%Y%m%d-%H%M%S)"
OUT="$HERE/out/desktop-$STAMP"
export PATH="/opt/homebrew/bin:$QT_MACOS/bin:$PATH"
mkdir -p "$OUT/shots"

log() { echo "[$(date +%H:%M:%S)] $*"; }

if [ ! -d "$BUILD" ]; then
  log "configuring $BUILD ..."
  cmake -S "$REPO" -B "$BUILD" -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH="$QT_MACOS" > "$OUT/configure.log" 2>&1 \
    || { log "CONFIGURE FAILED"; tail -15 "$OUT/configure.log"; exit 1; }
fi

log "building (incremental)…"
cmake --build "$BUILD" > "$OUT/build.log" 2>&1 \
  || { log "BUILD FAILED"; tail -25 "$OUT/build.log"; exit 1; }

APP="$BUILD/MomosLauncher.app/Contents/MacOS/MomosLauncher"
[ -x "$APP" ] || { log "app binary not found: $APP"; exit 1; }

log "capturing (invisible window)…"
MOMOS_SCREENSHOT_DIR="$OUT/shots" MOMOS_SCREENSHOT_DELAY_MS=3000 QT_SCALE_FACTOR=1 \
  perl -e 'alarm shift @ARGV; exec @ARGV' 40 "$APP" > "$OUT/capture.log" 2>&1
CAP_RC=$?
[ "$CAP_RC" = "0" ] || log "capture exit code: $CAP_RC (continuing if a screenshot exists)"
[ -f "$OUT/shots/home.png" ] && cp "$OUT/shots/home.png" "$OUT/shots/01-home.png"

FAIL=0
for shot in 01-home; do
  B="$HERE/baselines/desktop/$shot.png"
  C="$OUT/shots/$shot.png"
  [ -f "$C" ] || { log "MISSING capture: $C"; FAIL=1; continue; }
  python3 "$HERE/tools/imgdiff.py" --baseline "$B" --candidate "$C" \
    --masks-json "$HERE/masks.json" --target desktop --screen "$shot" \
    --threshold 0.0005 \
    --out "$OUT/diff-$shot.png" || FAIL=1
done

if [ "$FAIL" = "0" ]; then log "RESULT: PASS — artifacts in $OUT"; else log "RESULT: FAIL — artifacts in $OUT"; fi
exit "$FAIL"
