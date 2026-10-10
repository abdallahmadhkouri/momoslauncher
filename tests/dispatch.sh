#!/usr/bin/env bash
# Dispatcher — pick and run the covering regression suites for a change range.
#
# The rule (Saif's model, 2026-10-10): every change is covered by the right suite —
#   desktop by default; + emulator when the diff touches accessibility or Java/native;
#   unit tests for prayer-times logic. This script reads the diff, applies the rule,
#   and runs the suite(s) for you.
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

run_desktop=0; run_emulator=0; run_unit=0
why=""

has() { printf '%s\n' "$FILES" | grep -qE "$1"; }

# Code of any kind → desktop (the default every-change suite).
has '\.(qml|js|cpp|h|hpp|cc|java)$|CMakeLists\.txt$|^android/|AndroidManifest' && run_desktop=1
has '^tests/(run-desktop\.sh|masks\.json|tools/|baselines/)' && run_desktop=1
# Java/native, Android assets, or shared test assets → + emulator.
if has '^android/|\.java$|AndroidManifest|^src/|^tests/(run-emulator\.sh|emulator/)|^tests/masks\.json$'; then
  run_emulator=1
  why="java/native or emulator assets in the diff"
fi
# Accessibility hooks in QML can only be verified in the Android node tree.
if git diff "$BASE".."$HEAD" -- '*.qml' 2>/dev/null | grep -q 'Accessible\.'; then
  run_desktop=1; run_emulator=1
  why="accessibility changes in the diff"
fi
# Prayer-times logic (submodule or its QML test) → unit, and the widget renders → desktop.
if has '^qmlPrayerTimes(/|$)|^tests/qml/'; then
  run_unit=1; run_desktop=1
fi

if [ "$run_desktop$run_emulator$run_unit" = "000" ]; then
  echo "dispatch: docs-only change — no suite needed (force one by running its launcher directly)"
  exit 0
fi

planned=""
[ "$run_desktop" = 1 ] && planned="$planned desktop"
[ "$run_emulator" = 1 ] && planned="$planned emulator"
[ "$run_unit" = 1 ] && planned="$planned unit"
echo "dispatch: planned suites:$planned${why:+  [$why]}"

[ "$DRY" = 1 ] && exit 0

FAIL=0
run_one() {
  local name="$1"; shift
  echo; echo "=== $name ==="
  "$@" || FAIL=1
}

[ "$run_desktop" = 1 ] && run_one "desktop suite" "$HERE/run-desktop.sh"
[ "$run_emulator" = 1 ] && run_one "emulator suite" "$HERE/run-emulator.sh"
[ "$run_unit" = 1 ] && run_one "unit tests" "$HERE/run-unit.sh"

echo
if [ "$FAIL" = 0 ]; then
  echo "dispatch: RESULT PASS —$(printf '%s' "$planned")"
else
  echo "dispatch: RESULT FAIL — see suites above and tests/out/"
fi
exit "$FAIL"
