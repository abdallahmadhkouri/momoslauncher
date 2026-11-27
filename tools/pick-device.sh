#!/usr/bin/env bash
# pick-device.sh — which emulator should this run use?
#
# Order: the Asus (real GPU, always on except a power cut), then the local VM emulator, then
# nothing. Prints the adb endpoint on stdout and the reason on stderr:
#   asus  -> ADB_SERVER_SOCKET=tcp:100.105.138.39:5037
#   vm    -> (local adb server)
# Exit 1 = no usable device: the caller must record NOT RUN, never green.
set -uo pipefail
ASUS_HOST="${ASUS_HOST:-100.105.138.39}"
ASUS_PORT="${ASUS_PORT:-5037}"
SERIAL="${SERIAL:-emulator-5554}"

probe() { # $1 = adb endpoint mode, $2 = human name
  local out
  if [ "$1" = "asus" ]; then
    out=$(ADB_SERVER_SOCKET="tcp:$ASUS_HOST:$ASUS_PORT" timeout 10 adb -s "$SERIAL" get-state 2>/dev/null | tr -d '\r')
  else
    out=$(timeout 10 adb -s "$SERIAL" get-state 2>/dev/null | tr -d '\r')
  fi
  [ "$out" = "device" ]
}

if probe asus; then
  echo "asus"
elif probe vm; then
  echo "vm"
else
  echo "no emulator reachable (asus=$ASUS_HOST:$ASUS_PORT, local $SERIAL)" >&2
  exit 1
fi
