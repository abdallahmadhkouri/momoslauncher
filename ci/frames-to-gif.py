#!/usr/bin/env python3
"""Turn a folder of screenshots + timings into a captioned GIF.

Why GIF and not screenrecord: on the TV emulator `screenrecord` manages ~3.5 fps and stops after a
few seconds (measured 2026-10-30), which is the wrong tool for showing a UI bug. Captured frames
are slower per frame but reliable, and the frames are lossless, so this can produce a clean,
correctly-timed loop.

The caption bar is the point: a clip that says "UP, UP - the remote is dead from here" on it needs
no explanation in the chat.

usage:
  ci/frames-to-gif.py --dir DIR --title "UP, UP -> remote dead" --out bug.gif
                      [--width 960] [--max-seconds 20] [--hold 1.5] [--fps 8]
"""
import argparse
import json
import os
import sys

try:
    from PIL import Image, ImageDraw, ImageFont
except ImportError:
    sys.exit("frames-to-gif: Pillow is required (python3 -m pip install --user pillow)")

RESAMPLE = getattr(getattr(Image, "Resampling", Image), "LANCZOS", 1)
ADAPTIVE = getattr(getattr(Image, "Palette", Image), "ADAPTIVE", 1)


def load_font(size):
    for path in (
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
        "/usr/share/fonts/TTF/DejaVuSans-Bold.ttf",
    ):
        if os.path.exists(path):
            try:
                return ImageFont.truetype(path, size)
            except OSError:
                break
    return ImageFont.load_default()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dir", required=True)
    ap.add_argument("--title", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--width", type=int, default=960)
    ap.add_argument("--max-seconds", type=float, default=20.0)
    ap.add_argument("--hold", type=float, default=1.5, help="seconds to hold the final frame")
    ap.add_argument("--fps", type=float, default=8.0, help="playback rate when timings are unusable")
    ap.add_argument("--keys-file", default=None,
                    help="lines of '<epoch_ms> <KEY>' - drawn in the caption bar on the frames they affect")
    a = ap.parse_args()

    names = sorted(f for f in os.listdir(a.dir) if f.startswith("frame-") and f.endswith(".png"))
    if not names:
        sys.exit(f"frames-to-gif: no frame-*.png in {a.dir}")

    stamps = {}
    timings = os.path.join(a.dir, "timings.json")
    if os.path.exists(timings):
        try:
            stamps = json.load(open(timings))
        except json.JSONDecodeError:
            stamps = {}

    durations, picked = [], []
    total = 0.0
    for i, name in enumerate(names):
        t0, t1 = stamps.get(name), stamps.get(names[i + 1]) if i + 1 < len(names) else None
        d = (t1 - t0) / 1000.0 if (t0 is not None and t1 is not None and t1 > t0) else 1.0 / a.fps
        d = max(0.04, min(d, 1.0))
        picked.append(name)
        durations.append(d)
        total += d
        if total >= a.max_seconds:
            break
    durations[-1] += a.hold          # the end state is what the reader must see

    first = Image.open(os.path.join(a.dir, picked[0])).convert("RGB")
    bar = max(46, int(first.height * a.width / first.width * 0.075))
    font = load_font(int(bar * 0.52))

    # key timeline: the last key pressed before a frame is what that frame is "about"
    presses = []
    if a.keys_file and os.path.exists(a.keys_file):
        for line in open(a.keys_file):
            parts = line.split()
            if len(parts) == 2 and parts[0].isdigit():
                presses.append((int(parts[0]), parts[1]))
        presses.sort()

    def key_at(ts):
        last = ""
        for t, k in presses:
            if t <= ts:
                last = k
            else:
                break
        return last

    composed = []
    for name in picked:
        img = Image.open(os.path.join(a.dir, name)).convert("RGB")
        if img.width > a.width:
            img = img.resize((a.width, int(img.height * a.width / img.width)), RESAMPLE)
        canvas = Image.new("RGB", (img.width, img.height + bar), (12, 12, 12))
        canvas.paste(img, (0, bar))
        draw = ImageDraw.Draw(canvas)
        draw.text((14, int(bar * 0.22)), a.title, font=font, fill=(255, 255, 255))
        k = key_at(stamps.get(name, 0))
        if k:
            label = f"[ {k} ]"
            w = draw.textlength(label, font=font)
            draw.text((canvas.width - w - 14, int(bar * 0.22)), label, font=font,
                      fill=(120, 220, 140))
        composed.append(canvas.convert("P", palette=ADAPTIVE, colors=128))

    # optimize=False on purpose: Pillow collapses identical consecutive frames when optimizing,
    # which turns a 39-frame clip into 4 stills that jump without showing the movement
    composed[0].save(a.out, save_all=True, append_images=composed[1:],
                     duration=[int(d * 1000) for d in durations], loop=0, optimize=False)

    size = os.path.getsize(a.out)
    print(f"frames-to-gif: {len(composed)} frames, {sum(durations):.1f}s -> {a.out} ({size/1024:.0f} KB)")
    return 0 if size < 12 * 1024 * 1024 else 1


if __name__ == "__main__":
    sys.exit(main())
