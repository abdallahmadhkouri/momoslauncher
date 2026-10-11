#!/usr/bin/env bash
# Dispatcher — pick and run the covering regression suites for a change range.
#
# The model (2026-10-11): the emulator walk is THE visual non-regression suite.
#   every code change → emulator (the walk + baselines)
#   prayer times      → unit + emulator (the logic is tested, the widget renders)
#   tests/ changes    → emulator (exercise the walk itself)
#   docs-only         → nothing
#
# usage:  tests/dispatch.sh [--dry-run] [base] [head]     (default: origin/main..HEAD)
# exit:   0 = all selected suites passed; 1 = a suite failed; 2 = usage error
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$HERE/.." && pwd)"
cd "$REPO" || exit 2

DRY=0
if [ "${1:-}" = "--dry-run" ]; then DRY=1; shift; fi
BASE="${1:-origin/main}"; HEAD="${2:-HEAD}"

git rev-parse --verify --quiet "$BASE" >/dev/null || { echo "dispatch: bad base '$BASE' (git fetch first?)"; exit 2; }
git rev-parse --verify --quiet "$HEAD" >/dev/null || { echo "dispatch: bad head '$HEAD'"; exit 2; }

FILES="$(git diff --name-only "$BASE".."$HEAD")"
COUNT="$(printf '%s\n' "$FILES" | grep -c . || true)"
[ "$COUNT" -gt 0 ] || { echo "dispatch: no changes in $BASE..$HEAD"; exit 0; }
echo "dispatch: $COUNT file(s) changed ($BASE..$HEAD)"

run_emulator=0; run_unit=0; run_unit_app=0
why=""

has() { printf '%s\n' "$FILES" | grep -qE "$1"; }

# Code of any kind → the emulator walk (the app's only visual tier).
has '\.(qml|js|cpp|h|hpp|cc|java)$|CMakeLists\.txt$|^android/|AndroidManifest' && run_emulator=1
# The test system itself → run the walk (it is the thing being changed).
has '^tests/' && run_emulator=1
# The rendering submodules → the walk (both draw in the app) …
has '^qmlPrayerTimes(/|$)|^widgets(/|$)' && run_emulator=1
# … and prayer-times logic → unit as well.
if has '^qmlPrayerTimes(/|$)|^tests/qml/'; then
  run_unit=1
  why="prayer-times logic in the diff"
fi
# App-side QML logic (launcher persistence etc.) → the app unit suites.
if has '^launcher/|^tests/qml/harness/|^tests/qml/tst_|^tests/run-unit-app'; then
  run_unit_app=1
  why="${why:+$why; }app QML logic in the diff"
fi

if [ "$run_emulator$run_unit$run_unit_app" = "000" ]; then
  echo "dispatch: docs-only change — no suite needed (force one by running its launcher directly)"
  exit 0
fi

planned=""
[ "$run_emulator" = 1 ] && planned="$planned emulator"
[ "$run_unit" = 1 ] && planned="$planned unit"
[ "$run_unit_app" = 1 ] && planned="$planned unit-app"
echo "dispatch: planned suites:$planned${why:+  [$why]}"

[ "$DRY" = 1 ] && exit 0

FAIL=0
run_one() {
  local name="$1"; shift
  echo; echo "=== $name ==="
  "$@" || FAIL=1
}

[ "$run_emulator" = 1 ] && run_one "emulator suite" "$HERE/run-emulator.sh"
[ "$run_unit" = 1 ] && run_one "unit tests" "$HERE/run-unit.sh"
[ "$run_unit_app" = 1 ] && run_one "app unit tests" "$HERE/run-unit-app.sh"

echo
if [ "$FAIL" = 0 ]; then
  echo "dispatch: RESULT PASS —$(printf '%s' "$planned")"
else
  echo "dispatch: RESULT FAIL — see suites above and tests/out/"
fi
exit "$FAIL"
