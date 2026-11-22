#!/usr/bin/env bash
# Unit tests (app QML) — launcher components against a stubbed platform.
# The harness (tests/qml/harness/) is built INSIDE the app tree: the app's QML modules
# are static, so `import launcher` only resolves in a binary that links them.
#
# usage:  tests/run-unit-app.sh [tst_file ...]     (default: every tests/qml/tst_*.qml
#                                                   except the prayer-times one, which
#                                                   has its own runner)
# exit:   0 = pass, 1 = fail
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$HERE/.." && pwd)"
case "$(uname -s)" in
  Darwin) QT_DEFAULT="/Users/saif/Qt/6.12.0/macos" ;;
  *)      QT_DEFAULT="/srv/qt/6.12.0/gcc_64" ;;
esac
QT_DESKTOP="${QT_DESKTOP:-${QT_MACOS:-$QT_DEFAULT}}"
APP_BUILD="${APP_BUILD:-$REPO/build-units-app}"
export PATH="$QT_DESKTOP/bin:$PATH"
# The parser tests read their fixtures from qrc, which Qt's XHR refuses by default.
export QML_XHR_ALLOW_FILE_READ=1

# 1. Configure the app WITH the harness option (incremental after the first run).
cmake -S "$REPO" -B "$APP_BUILD" -DCMAKE_BUILD_TYPE=Debug -DCMAKE_PREFIX_PATH="$QT_DESKTOP" \
  -DMOMOS_BUILD_TEST_HARNESS=ON > /tmp/momos-appunits-configure.log 2>&1 \
  || { echo "run-unit-app: configure FAILED (see /tmp/momos-appunits-configure.log)"; tail -10 /tmp/momos-appunits-configure.log; exit 1; }

# 2. Build only the harness target — pulls the modules it imports, skips the app
#    executable (whose desktop build needs Qt Widgets, linked on macOS only).
echo "run-unit-app: building tst_appunits"
cmake --build "$APP_BUILD" --target tst_appunits --parallel > /tmp/momos-appunits-build.log 2>&1 \
  || { echo "run-unit-app: build FAILED"; tail -15 /tmp/momos-appunits-build.log; exit 1; }

BIN="$(find "$APP_BUILD/tests/qml/harness" -maxdepth 1 -type f -name tst_appunits | head -1)"
[ -n "$BIN" ] && [ -x "$BIN" ] || { echo "run-unit-app: harness binary not found"; exit 1; }

# 3. Which suites?
if [ "$#" -gt 0 ]; then
  FILES="$*"
else
  FILES="$(ls "$HERE"/qml/tst_*.qml 2>/dev/null | grep -v tst_PrayTimesController || true)"
fi
[ -n "$FILES" ] || { echo "run-unit-app: no test files found"; exit 1; }

rc=0
for f in $FILES; do
  echo "=== $(basename "$f") ==="
  "$BIN" -input "$f" -platform offscreen || rc=1
done
if [ "$rc" = 0 ]; then echo "run-unit-app: PASS"; else echo "run-unit-app: FAIL"; fi
exit "$rc"
