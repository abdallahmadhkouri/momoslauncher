#!/usr/bin/env bash
# emulator-parity.sh — is this device the one the tests were written for?
# Prints the facts a pixel test depends on and fails when they drift from the manifest.
set -uo pipefail
ADB_BIN="${ADB_BIN:-adb}"
SERIAL="${SERIAL:-emulator-5554}"
MANIFEST="${MANIFEST:-tools/emulator-manifest.json}"
PKG=com.momoslab.momosLauncher
CONF="files/settings/Momos Company/Amazing Application.conf"
adbs() { $ADB_BIN -s "$SERIAL" "$@" </dev/null; }

echo "== $SERIAL"
STATE=$(adbs get-state 2>/dev/null | tr -d '\r')
if [ "$STATE" != "device" ]; then echo "PARITY: NOT RUN (device state=${STATE:-absent})"; exit 2; fi

SDK=$(adbs shell getprop ro.build.version.sdk | tr -d '\r')
ABI=$(adbs shell getprop ro.product.cpu.abi | tr -d '\r')
SIZE=$(adbs shell wm size | tr -d '\r' | tr -d '\n')
DENS=$(adbs shell wm density | tr -d '\r' | tr -d '\n')
IMG=$(adbs shell getprop ro.product.name | tr -d '\r')
BG=$(adbs shell "run-as $PKG grep -E '^backgroundType=' \"$CONF\"" 2>/dev/null | tr -d '\r' | cut -d= -f2)
echo "   sdk=$SDK abi=$ABI image=$IMG $SIZE $DENS backgroundType=${BG:-?}"

if [ -f "$MANIFEST" ]; then
  need() { python3 - "$MANIFEST" "$1" <<'PY'
import json,sys
m=json.load(open(sys.argv[1])); print(m.get(sys.argv[2],""))
PY
  }
  [ "$SDK" = "$(need api)" ]      || { echo "PARITY FAILED: sdk $SDK != $(need api)"; exit 1; }
  [ "$BG"  = "$(need backgroundType)" ] || { echo "PARITY FAILED: background is not seeded (run tools/emulator-seed.sh)"; exit 1; }
  case "$SIZE" in *"$(need resolution)"*) : ;; *) echo "PARITY FAILED: $SIZE != $(need resolution)"; exit 1 ;; esac
fi
echo "PARITY OK"
