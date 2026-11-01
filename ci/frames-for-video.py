#!/usr/bin/env python3
"""Emit annotated frames for a video encoder, from a folder of screenshots + timings.

Split out of frames-to-gif.py because a GIF is the wrong deliverable for a bug: Telegram renders
it as a still often enough that the owner gets one picture and cannot see the sequence. The
deliverable is an mp4, and building one needs ffmpeg, which lives on a different machine than the
emulator - so this step only annotates and normalises frames, and the caller encodes them.

What it does: picks the frames the timings allow, draws the caption bar and the key that caused
each frame, then writes a numbered PNG sequence at a fixed rate - duplicating a frame when the
real gap was longer, so the pacing still matches what a person would have seen.

usage:
  ci/frames-for-video.py --dir DIR --title "..." --out DIR_OUT [--fps 6] [--width 960]
                         [--keys-file DIR/keys.txt] [--max-seconds 20] [--hold 1.5]
prints: the output directory and the frame rate, so the caller can run ffmpeg.
"""
import argparse
import json
import os
import shutil
import sys

try:
    from PIL import Image, ImageDraw, ImageFont
except ImportError:
    sys.exit("frames-for-video: Pillow is required (python3 -m pip install --user pillow)")

RESAMPLE = getattr(getattr(Image, "Resampling", Image), "LANCZOS", 1)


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
    ap.add_argument("--fps", type=float, default=6.0)
    ap.add_argument("--keys-file", default=None)
    ap.add_argument("--max-seconds", type=float, default=20.0)
    ap.add_argument("--hold", type=float, default=1.5)
    a = ap.parse_args()

    names = sorted(f for f in os.listdir(a.dir) if f.startswith("frame-") and f.endswith(".png"))
    if not names:
        sys.exit(f"frames-for-video: no frame-*.png in {a.dir}")

    stamps = {}
    timings = os.path.join(a.dir, "timings.json")
    if os.path.exists(timings):
        try:
            stamps = json.load(open(timings))
        except json.JSONDecodeError:
            stamps = {}

    # (frame, how long it stays on screen)
    plan, total = [], 0.0
    for i, name in enumerate(names):
        t0, t1 = stamps.get(name), stamps.get(names[i + 1]) if i + 1 < len(names) else None
        d = (t1 - t0) / 1000.0 if (t0 is not None and t1 is not None and t1 > t0) else 1.0 / a.fps
        d = max(1.0 / a.fps, min(d, 2.0))
        plan.append((name, d))
        total += d
        if total >= a.max_seconds:
            break
    plan[-1] = (plan[-1][0], plan[-1][1] + a.hold)          # hold the end state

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

    if os.path.isdir(a.out):
        shutil.rmtree(a.out)
    os.makedirs(a.out)

    first = Image.open(os.path.join(a.dir, plan[0][0])).convert("RGB")
    scale = a.width / first.width if first.width > a.width else 1.0
    bar = max(44, int(first.height * scale * 0.08))
    font = load_font(int(bar * 0.5))

    # normalise to a fixed frame rate: duplicate a frame when its real gap was longer
    idx = 0
    for name, dur in plan:
        img = Image.open(os.path.join(a.dir, name)).convert("RGB")
        if scale != 1.0:
            img = img.resize((a.width, int(img.height * scale)), RESAMPLE)
        canvas = Image.new("RGB", (img.width, img.height + bar), (10, 10, 10))
        canvas.paste(img, (0, bar))
        draw = ImageDraw.Draw(canvas)
        draw.text((12, int(bar * 0.22)), a.title, font=font, fill=(255, 255, 255))
        k = key_at(stamps.get(name, 0))
        if k:
            label = f"[ {k} ]"
            draw.text((canvas.width - draw.textlength(label, font=font) - 12, int(bar * 0.22)),
                      label, font=font, fill=(120, 230, 150))
        reps = max(1, int(round(dur * a.fps)))
        for _ in range(reps):
            canvas.save(os.path.join(a.out, f"f-{idx:04d}.png"))
            idx += 1

    print(f"frames-for-video: {len(plan)} captures -> {idx} frames at {a.fps} fps -> {a.out}")
    print(f"FPS={a.fps}")
    print(f"SECONDS={idx / a.fps:.1f}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
