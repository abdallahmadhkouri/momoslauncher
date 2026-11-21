#!/usr/bin/env python3
"""Grade a walk's captures without a human looking at them.

The walk compares pixels, so a screen that renders *nothing* passes as cheaply as a
screen that renders correctly: a black home screen differs from a black baseline by
0.0 %. This script looks at what the capture actually contains and names the failure
mode, so "the gate is green" stops meaning "nobody checked".

usage:
  ci/screenshot-audit.py tests/out/emulator-*/replay
  ci/screenshot-audit.py tests/out/emulator-*/replay --ref /path/to/box/shots
  ci/screenshot-audit.py tests/scenes --expected        # audit the committed baselines
exit: 0 = every capture graded OK, 2 = at least one finding (report-only by design)

Grading rules, each one bought by a real incident:
  SYSTEM_UI     the a11y dump belongs to another package (launcherx, setupwraith,
                permissioncontroller) - the app is not what is on screen.
  EMPTY         nothing coloured is drawn at all (mean luminance < 12, < 0.5 % pixels
                above 0.35 saturation): a blank canvas, not a UI.
  NO_BACKGROUND a home/settings scene with < 2 % coloured pixels - the background or the
                scene content is missing. This is the one that hid a whole feature: the
                branch under test had no LivingScene, so every capture was black and the
                pixel gate said "0.000 % different".
  NO_DUMP       no a11y xml beside the png - assertions cannot have run.
  OK            something is drawn and it is our package.
"""
import argparse
import colorsys
import os
import sys
import xml.etree.ElementTree as ET

try:
    from PIL import Image
except ImportError:
    sys.exit("needs Pillow: pip3 install --user pillow")

OURS = "com.momoslab.momoslauncher"
BACKGROUND_SCENES = ("01-home", "05-settings-city", "06-settings-tour",
                     "08-settings-background")


def image_facts(path):
    im = Image.open(path).convert("RGB")
    w, h = im.size
    # Resize to a coarse grid and read the raw RGB bytes: no per-pixel Python loop, no
    # Pillow getdata() deprecation, and 96x54 is plenty to tell "a UI is drawn" from "black".
    raw = im.resize((96, 54)).tobytes()
    px = list(zip(raw[0::3], raw[1::3], raw[2::3]))
    n = len(px)
    mr = sum(p[0] for p in px) / n
    mg = sum(p[1] for p in px) / n
    mb = sum(p[2] for p in px) / n
    coloured = 0
    hues = {}
    for p in px:
        mx, mn = max(p), min(p)
        s = 0.0 if mx == 0 else (mx - mn) / mx
        if s > 0.35 and mx > 60:
            coloured += 1
            hh, _, _ = colorsys.rgb_to_hls(p[0] / 255, p[1] / 255, p[2] / 255)
            bucket = int(hh * 360) // 30 * 30
            hues[bucket] = hues.get(bucket, 0) + 1
    top = sorted(hues.items(), key=lambda kv: -kv[1])[:3]
    return {
        "size": f"{w}x{h}",
        "mean": (mr, mg, mb),
        "luma": 0.2126 * mr + 0.7152 * mg + 0.0722 * mb,
        "coloured_pct": 100.0 * coloured / n,
        "hues": [(d, 100.0 * c / max(1, coloured)) for d, c in top],
    }


def a11y_facts(path):
    """Package of the dump's root plus how many named nodes it holds."""
    tree = ET.parse(path)
    pkgs, named = set(), 0
    for node in tree.iter("node"):
        p = node.get("package")
        if p:
            pkgs.add(p)
        if node.get("text") or node.get("content-desc"):
            named += 1
    return pkgs, named


def grade(scene, facts, pkgs, named):
    findings = []
    if pkgs and OURS not in {p.lower() for p in pkgs}:
        findings.append(("SYSTEM_UI", "on screen: " + ", ".join(sorted(pkgs))))
    if facts["coloured_pct"] < 0.5 and facts["luma"] < 12:
        findings.append(("EMPTY", "nothing drawn"))
    elif scene in BACKGROUND_SCENES and facts["coloured_pct"] < 2.0:
        findings.append(("NO_BACKGROUND",
                         f"only {facts['coloured_pct']:.2f} % coloured - background/scene missing"))
    if named == 0:
        findings.append(("NO_DUMP", "a11y dump has no named nodes"))
    return findings


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("root", help="a replay/ directory, or a scenes/ directory with --expected")
    ap.add_argument("--ref", help="reference captures (e.g. the Mi Box) to compare means against")
    ap.add_argument("--expected", action="store_true", help="grade <scene>/expected/*/*.png")
    args = ap.parse_args()

    if args.expected:
        pairs = []
        for scene in sorted(os.listdir(args.root)):
            base = os.path.join(args.root, scene, "expected")
            if not os.path.isdir(base):
                continue
            for profile in sorted(os.listdir(base)):
                d = os.path.join(base, profile)
                if os.path.isdir(d):
                    for f in sorted(os.listdir(d)):
                        if f.endswith(".png"):
                            pairs.append((scene, os.path.join(d, f)))
    else:
        pairs = []
        for scene in sorted(os.listdir(args.root)):
            d = os.path.join(args.root, scene)
            if not os.path.isdir(d):
                continue
            for f in sorted(os.listdir(d)):
                if f.endswith(".png"):
                    pairs.append((scene, os.path.join(d, f)))

    rc = 0
    print(f"{'scene / capture':44s} {'size':10s} {'mean RGB':>18s} {'col%':>6s}  verdict")
    for scene, path in pairs:
        facts = image_facts(path)
        dump = path + ".xml"
        pkgs, named = a11y_facts(dump) if os.path.exists(dump) else (set(), -1)
        findings = grade(scene, facts, pkgs, named if named >= 0 else 1)
        mr, mg, mb = facts["mean"]
        verdict = "OK" if not findings else "; ".join(f"{k}: {v}" for k, v in findings)
        if findings:
            rc = 2
        hues = " ".join(f"{d}deg:{p:.0f}%" for d, p in facts["hues"])
        print(f"{scene + '/' + os.path.basename(path):44s} {facts['size']:10s} "
              f"({mr:5.1f},{mg:5.1f},{mb:5.1f}) {facts['coloured_pct']:5.2f}  {verdict}")
        print(f"{'':44s} hues {hues}")
        if args.ref:
            ref = os.path.join(args.ref, os.path.basename(path))
            if os.path.exists(ref):
                rf = image_facts(ref)
                d = sum(abs(a - b) for a, b in zip(facts["mean"], rf["mean"])) / 3
                note = "same" if d < 12 else f"differs by {d:.0f}/255"
                print(f"{'':44s} vs reference: {note}")
    return rc


if __name__ == "__main__":
    sys.exit(main())
