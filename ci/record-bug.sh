#!/usr/bin/env bash
# Record a bug, encode it as a video, and CHECK IT before calling it evidence.
#
# Why this replaces "here is a GIF": a GIF arrives as a still often enough that the owner sees one
# picture and cannot judge a sequence. And a clip nobody checked is how a demo gets sent that does
# not show what it claims. So this script:
#
#   1. captures frames on the device host (over ssh, `ci/bug-demo.sh --keep-frames`)
#   2. encodes them to H.264 mp4 where ffmpeg lives (this machine)
#   3. verifies the result with ffprobe: a real video, long enough, small enough
#   4. verifies the CONTENT: the frames must differ, or the clip shows nothing at all
#   5. prints the path plus the frames it kept, so a human can look before sending
#
# usage (on the machine with ffmpeg):
#   ci/record-bug.sh --title "UP, OK lands in System Settings" --keys "UP OK" [--repeat 2]
#   ci/record-bug.sh --title "..." --script /tmp/steps.sh
# env: BUG_HOST (ssh target, default saif@100.69.34.119), BUG_REMOTE_DIR (default ~/ml-ci)
set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
HOST="${BUG_HOST:-saif@100.69.34.119}"
REMOTE_DIR="${BUG_REMOTE_DIR:-~/ml-ci}"
FFMPEG="${FFMPEG:-$(command -v ffmpeg || echo /home/ubuntu/.hermes/tools/ffmpeg-9.0.1-linux-x64/bin/ffmpeg)}"
FFPROBE="${FFPROBE:-$(command -v ffprobe || echo /home/ubuntu/.hermes/tools/ffmpeg-9.0.1-linux-x64/bin/ffprobe)}"

TITLE=""; KEYS=""; SCRIPT=""; REPEAT=1; FPS=6; OUT=""
while [ $# -gt 0 ]; do
  case "$1" in
    --title)  TITLE="$2"; shift 2 ;;
    --keys)   KEYS="$2"; shift 2 ;;
    --script) SCRIPT="$2"; shift 2 ;;
    --repeat) REPEAT="$2"; shift 2 ;;
    --fps)    FPS="$2"; shift 2 ;;
    --out)    OUT="$2"; shift 2 ;;
    *) echo "usage: $0 --title TEXT (--keys \"UP OK\" | --script FILE) [--repeat N] [--fps N]" >&2; exit 2 ;;
  esac
done
[ -n "$TITLE" ] || { echo "record-bug: --title is required" >&2; exit 2; }
[ -x "$FFMPEG" ] || { echo "record-bug: ffmpeg not found (set FFMPEG=)" >&2; exit 2; }

STAMP=$(date +%Y%m%d-%H%M%S)
SLUG=$(printf '%s' "$TITLE" | tr '[:upper:]' '[:lower:]' | tr -cs 'a-z0-9' '-' | sed 's/^-//;s/-$//')
OUT="${OUT:-$(pwd)/bug-${STAMP}-${SLUG}.mp4}"
CAP="/tmp/bugcap-$STAMP"

log() { echo "[record-bug] $*"; }

# ---- 1. capture on the device host ---------------------------------------------------------
ARGS="--title $(printf '%q' "$TITLE") --keep-frames $CAP --repeat $REPEAT"
[ -n "$KEYS" ] && ARGS="$ARGS --keys $(printf '%q' "$KEYS")"
[ -n "$SCRIPT" ] && ARGS="$ARGS --script $(printf '%q' "$SCRIPT")"
log "capturing on $HOST"
ssh "$HOST" "chmod +x $REMOTE_DIR/bug-demo.sh; $REMOTE_DIR/bug-demo.sh $ARGS" || {
  echo "record-bug: capture failed (see the output above)" >&2; exit 1; }

log "pulling frames"
rm -rf "$CAP"
scp -q -r "$HOST:$CAP" "$(dirname "$CAP")/" || { echo "record-bug: could not copy frames back" >&2; exit 1; }
[ -d "$CAP" ] || { echo "record-bug: no frames at $CAP" >&2; exit 1; }

# ---- 2. annotate + normalise, then encode ---------------------------------------------------
python3 "$HERE/frames-for-video.py" --dir "$CAP" --title "$TITLE" --out "$CAP/video" \
  --keys-file "$CAP/keys.txt" --fps "$FPS" | tee "$CAP/encode.log" | head -2
FPS_USED=$(grep -oE 'FPS=[0-9.]+' "$CAP/encode.log" | cut -d= -f2)

log "encoding $OUT"
"$FFMPEG" -y -hide_banner -loglevel error -framerate "$FPS_USED" -i "$CAP/video/f-%04d.png" \
  -c:v libx264 -pix_fmt yuv420p -profile:v baseline -level 3.1 -crf 25 \
  -movflags +faststart "$OUT" || { echo "record-bug: ffmpeg failed" >&2; exit 1; }

# ---- 3. is it a real video? -----------------------------------------------------------------
# Query each field separately: ffprobe's -of default prints them in its own order, and pasting
# them into one line silently swaps codec for width (which is exactly how a check lies).
DUR=$("$FFPROBE" -v error -show_entries format=duration -of default=nw=1:nk=1 "$OUT" 2>/dev/null | head -1)
CODEC=$("$FFPROBE" -v error -select_streams v:0 -show_entries stream=codec_name -of default=nw=1:nk=1 "$OUT" 2>/dev/null | head -1)
WIDTH=$("$FFPROBE" -v error -select_streams v:0 -show_entries stream=width -of default=nw=1:nk=1 "$OUT" 2>/dev/null | head -1)
HEIGHT=$("$FFPROBE" -v error -select_streams v:0 -show_entries stream=height -of default=nw=1:nk=1 "$OUT" 2>/dev/null | head -1)
SIZE_MB=$(( $(stat -c%s "$OUT") / 1024 / 1024 ))
log "video: ${CODEC:-none} ${WIDTH}x${HEIGHT} ${DUR}s ${SIZE_MB}MB"

FAIL=0
[ "$CODEC" = "h264" ] || { echo "record-bug: FAIL - not an h264 video (got '${CODEC:-none}')" >&2; FAIL=1; }
awk -v d="${DUR:-0}" 'BEGIN{exit !(d >= 3 && d <= 40)}' \
  || { echo "record-bug: FAIL - duration ${DUR}s is outside 3-40s" >&2; FAIL=1; }
[ "$SIZE_MB" -le 12 ] || { echo "record-bug: FAIL - ${SIZE_MB}MB is too big to send" >&2; FAIL=1; }

# ---- 4. does it SHOW anything? --------------------------------------------------------------
# Distinct frame hashes: a clip where the screen never changes is a screenshot with extra steps,
# and that is exactly the mistake this script exists to prevent.
DISTINCT=$(cd "$CAP/video" && md5sum f-*.png 2>/dev/null | awk '{print $1}' | sort -u | wc -l)
log "distinct frames: $DISTINCT"
if [ "$DISTINCT" -lt 3 ]; then
  echo "record-bug: FAIL - only $DISTINCT distinct frames: the screen never changed, so this clip" >&2
  echo "            proves nothing. Either the key path does nothing (that IS a finding - say so" >&2
  echo "            plainly) or the capture started before the app was ready." >&2
  FAIL=1
fi

# first vs last frame must differ: a "nothing happened" clip has to be claimed as such, in words
FIRST=$(cd "$CAP/video" && md5sum f-0000.png | awk '{print $1}')
LAST=$(cd "$CAP/video" && md5sum "$(ls f-*.png | tail -1)" | awk '{print $1}')
if [ "$FIRST" = "$LAST" ]; then
  echo "record-bug: NOTE - first and last frames are identical: whatever this demonstrates, the" >&2
  echo "            final screen is the same as the first. Describe it that way when sending." >&2
fi

if [ "$FAIL" != "0" ]; then
  echo "record-bug: NOT READY TO SEND. Frames kept at $CAP for inspection." >&2
  exit 1
fi

cat <<EOF
record-bug: READY
  file   : $OUT
  length : ${DUR}s, ${WIDTH}x${HEIGHT}, ${SIZE_MB}MB
  frames : $(ls "$CAP/video"/f-*.png | wc -l) encoded, $DISTINCT distinct
  title  : $TITLE
  keys   : ${KEYS:-<script>}
  look   : the first/middle/last stills are in $CAP/video (f-0000.png, ...). Open them before
           sending: a clip must show what the message claims it shows.
EOF
