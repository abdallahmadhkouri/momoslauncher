#!/usr/bin/env python3
"""Compare two screenshots, ignoring masked regions.

usage:
  imgdiff.py --baseline B.png --candidate C.png
             [--masks-json MASKS] [--target desktop --screen 01-home]
             [--mask x0,y0,x1,y1 ...] [--threshold 0.002] [--out diff.png]

MASKS is either a plain list of boxes (format v3 — one file per scene under
tests/scenes/<id>/masks.json) or the legacy dict keyed "<target>/<screen>".
Boxes are fractions of width/height (0..1). A pixel counts as changed when its
channel difference exceeds --tolerance (default 16/255) so anti-aliasing noise
does not false-positive.

exit: 0 = pass (changed ratio <= threshold), 1 = fail.
"""
import argparse
import json
import sys

from PIL import Image, ImageChops


def parse_args():
    p = argparse.ArgumentParser()
    p.add_argument("--baseline", required=True)
    p.add_argument("--candidate", required=True)
    p.add_argument("--masks-json")
    p.add_argument("--target")
    p.add_argument("--screen")
    p.add_argument("--mask", action="append", default=[])
    p.add_argument("--threshold", type=float, default=0.002)
    p.add_argument("--tolerance", type=int, default=16)
    p.add_argument("--out")
    return p.parse_args()


def main():
    args = parse_args()
    try:
        a = Image.open(args.baseline).convert("RGB")
        b = Image.open(args.candidate).convert("RGB")
    except OSError as e:
        print(f"imgdiff: ERROR — cannot open image: {e}")
        return 2

    if a.size != b.size:
        print(f"imgdiff: FAIL — size mismatch {a.size} vs {b.size}")
        return 1
    w, h = a.size

    boxes = [tuple(map(float, m.split(","))) for m in args.mask]
    if args.masks_json:
        with open(args.masks_json) as f:
            data = json.load(f)
        if isinstance(data, list):
            # format v3: a plain list of boxes (one file per scene)
            boxes += [tuple(map(float, box)) for box in data]
        elif args.target and args.screen:
            key = f"{args.target}/{args.screen}"
            boxes += [tuple(map(float, box)) for box in data.get(key, [])]

    diff = ImageChops.difference(a, b).convert("L")
    for x0, y0, x1, y1 in boxes:
        diff.paste(0, (int(x0 * w), int(y0 * h), int(x1 * w), int(y1 * h)))

    changed = diff.point(lambda p: 255 if p > args.tolerance else 0)
    nonzero = changed.histogram()[255]
    total = w * h
    ratio = nonzero / total
    bbox = changed.getbbox()
    verdict = "PASS" if ratio <= args.threshold else "FAIL"

    print(
        f"imgdiff: {ratio * 100:.3f}% changed (threshold {args.threshold * 100:.2f}%, "
        f"masks {len(boxes)}) -> {verdict} [changed_px={nonzero}, bbox={bbox}]"
    )

    if args.out:
        if nonzero:
            vis = b.copy()
            vis.paste(Image.new("RGB", vis.size, (255, 0, 0)), (0, 0), changed)
            vis.save(args.out)
        else:
            b.save(args.out)

    return 0 if verdict == "PASS" else 1


if __name__ == "__main__":
    sys.exit(main())
