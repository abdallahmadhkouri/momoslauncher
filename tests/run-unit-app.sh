#!/usr/bin/env bash
# Unit tests (app QML) — launcher components against a stubbed platform.
# Builds the app's QML modules, then runs tst_*.qml files through the harness
# (tests/qml/harness/) which injects the __platform stub.
#
# usage:  tests/run-unit-app.sh [tst_file ...]     (default: every tests/qml/tst_*.qml
#                                                   except the prayer-times one, which
#                                                   has its own runner)
# exit:   0 = pass, 1 = fail
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$HERE/.." && pwd)"
QT_MACOS="${QT_MACOS:-/Users/saif/Qt/6.12.0/macos}"
APP_BUILD="${APP_BUILD:-$REPO/build-mac}"
HARNESS="$HERE/qml/harness"
HBUILD="$HARNESS/build-mac"
export PATH="/opt/homebrew/bin:$QT_MACOS/bin:$PATH"

# 1. The app's QML modules must exist — the harness resolves `launcher` etc. from here.
if [ ! -f "$APP_BUILD/CMakeCache.txt" ]; then
  echo "run-unit-app: configuring app build at $APP_BUILD"
  cmake -S "$REPO" -B "$APP_BUILD" -DCMAKE_BUILD_TYPE=Debug -DCMAKE_PREFIX_PATH="$QT_MACOS" \
    > /tmp/momos-appunits-app-configure.log 2>&1 \
    || { echo "run-unit-app: app configure FAILED (see /tmp/momos-appunits-app-configure.log)"; exit 1; }
fi
echo "run-unit-app: building app (QML modules)"
cmake --build "$APP_BUILD" --parallel > /tmp/momos-appunits-app-build.log 2>&1 \
  || { echo "run-unit-app: app build FAILED"; tail -15 /tmp/momos-appunits-app-build.log; exit 1; }

# 2. The harness binary.
if [ ! -f "$HBUILD/CMakeCache.txt" ]; then
  cmake -S "$HARNESS" -B "$HBUILD" -DCMAKE_BUILD_TYPE=Debug -DCMAKE_PREFIX_PATH="$QT_MACOS" \
    > /tmp/momos-appunits-harness-configure.log 2>&1 \
    || { echo "run-unit-app: harness configure FAILED (see /tmp/momos-appunits-harness-configure.log)"; exit 1; }
fi
cmake --build "$HBUILD" --parallel > /tmp/momos-appunits-harness-build.log 2>&1 \
  || { echo "run-unit-app: harness build FAILED"; tail -15 /tmp/momos-appunits-harness-build.log; exit 1; }
BIN="$HBUILD/tst_appunits"
[ -x "$BIN" ] || { echo "run-unit-app: harness binary not found"; exit 1; }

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
  QML_IMPORT_PATH="$APP_BUILD" "$BIN" -input "$f" || rc=1
done
if [ "$rc" = 0 ]; then echo "run-unit-app: PASS"; else echo "run-unit-app: FAIL"; fi
exit "$rc"
