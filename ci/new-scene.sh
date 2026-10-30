#!/usr/bin/env bash
# Scaffold a new scene folder, so "add a test for this feature" costs one command, not an hour of
# remembering the format.
#
# It writes sequence.json / assert.json / masks.json / README.md with the shape the runner expects
# and leaves the parts that need a human - the key steps and the expected picture - clearly marked.
# The runner's "NO expected image" message is the next step, not an error.
#
# usage:  ci/new-scene.sh <NN-name> "what the scene shows"
# example: ci/new-scene.sh 09-confirm-dialog "the confirm dialog opened from settings"
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SCENES="$ROOT/tests/scenes"

if [ $# -lt 2 ]; then
  echo "usage: $0 <NN-name> \"what the scene shows\"" >&2
  exit 2
fi

ID="$1"
DESC="$2"
DIR="$SCENES/$ID"

case "$ID" in
  [0-9][0-9]-*) : ;;
  *) echo "new-scene: the id must look like 09-something (scenes run in folder order)" >&2; exit 2 ;;
esac
[ -d "$DIR" ] && { echo "new-scene: $DIR already exists" >&2; exit 2; }
mkdir -p "$DIR/expected/tv-x86_64"

cat > "$DIR/sequence.json" <<JSON
{
  "description": "$DESC",
  "steps": [
    { "keys": ["UP", "OK"] },
    { "capture": "$ID.png" }
  ]
}
JSON

# The two assertions that catch a screen which renders nothing: how many labelled nodes it must
# expose, and which product strings must be in there. Numbers here are a starting point, not a
# guess that should survive review: run the scene and put in what the screen actually offers.
cat > "$DIR/assert.json" <<'JSON'
{
  "min_named_nodes": 15,
  "must_contain": []
}
JSON

# Clock/date (live) and the app row (device data) are accepted behaviour, A-001 and A-003. Start
# from those two masks; add only what the scene itself proves is dynamic.
cat > "$DIR/masks.json" <<'JSON'
[
  [0.0, 0.0, 1.0, 0.215],
  [0.0, 0.8, 1.0, 1.0]
]
JSON

cat > "$DIR/README.md" <<MD
# $ID — $DESC

1. Replace the placeholder keys in \`sequence.json\` with the remote presses that reach this screen.
   Count from the home screen; the runner relaunches the app before every scene.
2. Run \`tests/run-emulator.sh\`. It reports \`NO expected image for $ID/…\` and keeps the capture.
3. Look at the capture. **If what you see is wrong, stop: that is a bug** — write it in
   \`tests/BUGS.md\` and record it with \`ci/bug-demo.sh\`. Do not commit it as a baseline.
4. If it is right, copy it to \`expected/tv-x86_64/\` with the same name and run again: the second
   run must be 0.000 % and every assertion green.
5. Fill in \`assert.json\` with the strings and node count the screen really has, then update
   \`tests/COVERAGE.md\`.
MD

echo "new-scene: created $DIR"
echo "  next: fill in sequence.json, then run tests/run-emulator.sh"
