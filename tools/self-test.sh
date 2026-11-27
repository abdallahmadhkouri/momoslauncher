#!/usr/bin/env bash
# self-test.sh — prove the visual gate can still go red.
#
# A gate nobody has watched fail is not a gate. This builds two synthetic captures that MUST
# be rejected (a blank screen, and a screen cut by a black diagonal) and checks the audit
# rejects them, then checks it accepts a real capture.
set -uo pipefail
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
AUDIT=${AUDIT:-ci/screenshot-audit.py}
REF=${REF:-tests/scenes/01-home/expected/tv-x86_64/home.png}
rc=0

mkdir -p "$TMP/blank/01-home" "$TMP/torn/01-home" "$TMP/ok/01-home"

python3 - "$TMP" <<'PY'
import sys
from PIL import Image, ImageDraw
tmp = sys.argv[1]
# 1) a blank home screen
Image.new("RGB", (1920, 1080), (0, 0, 0)).save(f"{tmp}/blank/01-home/home.png")
# 2) a screen with a black diagonal eating the lower half
im = Image.new("RGB", (1920, 1080), (60, 90, 130))
ImageDraw.Draw(im).polygon([(1920, 0), (1920, 1080), (0, 1080)], fill=(0, 0, 0))
im.save(f"{tmp}/torn/01-home/home.png")
PY

echo "== a blank capture must be rejected"
if python3 "$AUDIT" "$TMP/blank" >/dev/null 2>&1; then
  echo "   FAILED: the audit accepted a blank screen"; rc=1
else
  echo "   ok: rejected"
fi

echo "== a diagonally cut capture must be rejected"
if python3 "$AUDIT" "$TMP/torn" >/dev/null 2>&1; then
  echo "   FAILED: the audit accepted a torn screen"; rc=1
else
  echo "   ok: rejected"
fi

echo "== a real reference capture must be accepted"
if [ -f "$REF" ]; then
  mkdir -p "$TMP/ok/01-home" && cp "$REF" "$TMP/ok/01-home/home.png"
  if python3 "$AUDIT" "$TMP/ok" >/dev/null 2>&1; then
    echo "   ok: accepted"
  else
    echo "   WARN: the reference capture is itself flagged - the baseline may be the problem"
  fi
else
  echo "   (no reference at $REF - skipped)"
fi

[ "$rc" = "0" ] && echo "SELF-TEST OK" || echo "SELF-TEST FAILED"
exit "$rc"
