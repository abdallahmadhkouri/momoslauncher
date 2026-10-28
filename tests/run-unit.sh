#!/usr/bin/env bash
# Unit tests (prayer times) — same recipe as CI, run locally on the Mac.
#
# usage:  tests/run-unit.sh
# exit:   0 = pass, 1 = fail
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$HERE/.." && pwd)"
case "$(uname -s)" in
  Darwin) QT_DEFAULT="/Users/saif/Qt/6.12.0/macos" ;;
  *)      QT_DEFAULT="/srv/qt/6.12.0/gcc_64" ;;
esac
QT_DESKTOP="${QT_DESKTOP:-${QT_MACOS:-$QT_DEFAULT}}"
SUB="$REPO/qmlPrayerTimes"
BUILD="$SUB/build-units"
export PATH="$QT_DESKTOP/bin:$PATH"

[ -f "$SUB/CMakeLists.txt" ] || { echo "run-unit: submodule qmlPrayerTimes not checked out — run: git submodule update --init --recursive"; exit 1; }

if [ ! -d "$BUILD" ]; then
  cmake -S "$SUB" -B "$BUILD" -DCMAKE_BUILD_TYPE=Debug -DCMAKE_PREFIX_PATH="$QT_DESKTOP" > /tmp/momos-unit-configure.log 2>&1 \
    || { echo "run-unit: configure FAILED (see /tmp/momos-unit-configure.log)"; exit 1; }
fi
cmake --build "$BUILD" --parallel > /tmp/momos-unit-build.log 2>&1 \
  || { echo "run-unit: build FAILED"; tail -15 /tmp/momos-unit-build.log; exit 1; }

TEST_BIN="$(find "$BUILD" -type f -name 'tst_qmlPrayerTimes' | head -1)"
[ -n "$TEST_BIN" ] || { echo "run-unit: test binary not found"; exit 1; }

QML_IMPORT_PATH="$BUILD/src/qmlPrayerTimes" "$TEST_BIN" -input "$REPO/tests/qml/tst_PrayTimesController.qml"
rc=$?
if [ "$rc" = 0 ]; then echo "run-unit: PASS"; else echo "run-unit: FAIL (rc=$rc)"; fi
exit "$rc"
