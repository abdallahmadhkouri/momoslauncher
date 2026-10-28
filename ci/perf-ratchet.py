#!/usr/bin/env python3
"""Compare one perf measurement against the committed baseline and say what changed.

Two numbers matter for this app and both are already measured by CI, just never stored:

  box      - "Launch time on the TV box" writes perf_result.txt:
             `VERSION | N b | Median : NNN ms | Minimum: NNN ms | commit: SHA`
  emulator - the walk logs `launched ... launch=NNNms` for every scene; the median of those is
             the emulator's cold-start proxy (it tracks the box within a few percent).

A perf test is only worth having as a ratchet: an absolute threshold is either too loose to
notice anything or so tight that a rainy CI night fails it. So this script stores nothing and
invents nothing - it compares the current run to the last accepted one and returns:

  0  within tolerance
  2  WARN   - slower by more than --warn (default 10 %) but under --fail
  3  FAIL   - slower by more than --fail (default 25 %)
  4  no baseline yet - this run becomes the candidate baseline (see --record)

--record prints the JSON block to paste into ci/perf-baseline.json. It never writes the file:
a baseline that updates itself would ratchet towards whatever the last slow run happened to be.

usage:
  ci/perf-ratchet.py --box --current perf_result.txt [--baseline ci/perf-baseline.json]
  ci/perf-ratchet.py --emulator --walk-log tests/out/emulator-*/replay.log
  ci/perf-ratchet.py --box --current perf_result.txt --record
"""
import argparse
import json
import os
import re
import statistics
import sys

WARN_PCT = 10.0
FAIL_PCT = 25.0


def parse_box(path):
    """perf_result.txt -> {'median_ms': int, 'min_ms': int, 'version': str, 'commit': str}."""
    text = open(path, encoding="utf-8", errors="replace").read()
    out = {}
    m = re.search(r"Median\s*:\s*(\d+)\s*ms", text)
    if m:
        out["median_ms"] = int(m.group(1))
    m = re.search(r"Minimum\s*:\s*(\d+)\s*ms", text)
    if m:
        out["min_ms"] = int(m.group(1))
    m = re.match(r"\s*([\w.\-+]+)\s*\|", text)
    if m:
        out["version"] = m.group(1)
    m = re.search(r"commit:\s*([0-9a-f]{7,40})", text)
    if m:
        out["commit"] = m.group(1)
    return out


def parse_walk(path):
    """replay.log -> median/min of the `launch=NNNms` lines (one per scene relaunch)."""
    vals = [int(v) for v in re.findall(r"launch=(\d+)ms", open(path, encoding="utf-8", errors="replace").read())]
    if not vals:
        return {}
    return {"median_ms": int(statistics.median(vals)), "min_ms": min(vals), "samples": len(vals)}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--box", action="store_true")
    ap.add_argument("--emulator", action="store_true")
    ap.add_argument("--current", help="perf_result.txt (box)")
    ap.add_argument("--walk-log", help="replay.log (emulator)")
    ap.add_argument("--baseline", default="ci/perf-baseline.json")
    ap.add_argument("--warn", type=float, default=WARN_PCT)
    ap.add_argument("--fail", type=float, default=FAIL_PCT)
    ap.add_argument("--record", action="store_true")
    a = ap.parse_args()

    if a.box:
        key = "box"
        cur = parse_box(a.current) if a.current else {}
    elif a.emulator:
        key = "emulator"
        cur = parse_walk(a.walk_log) if a.walk_log else {}
    else:
        ap.error("pick --box or --emulator")

    if not cur.get("median_ms"):
        print(f"perf-ratchet: no measurement found for {key} (nothing to compare)")
        return 4

    if a.record:
        cur["recorded"] = os.environ.get("CI_COMMIT_SHA", "local")[:8]
        print(json.dumps({key: cur}, indent=2))
        return 0

    base = {}
    if os.path.exists(a.baseline):
        try:
            base = (json.load(open(a.baseline, encoding="utf-8")) or {}).get(key) or {}
        except json.JSONDecodeError:
            print(f"perf-ratchet: {a.baseline} is not valid JSON - treating it as empty")

    if not base.get("median_ms"):
        print(f"perf-ratchet: no baseline for '{key}' yet - this run is the candidate.")
        print("  record it with:  ci/perf-ratchet.py --%s ... --record >> ci/perf-baseline.json" % key)
        print(f"  measured median={cur['median_ms']} ms  min={cur.get('min_ms')} ms")
        return 4

    b = float(base["median_ms"])
    c = float(cur["median_ms"])
    delta = (c - b) / b * 100.0

    print(f"perf-ratchet [{key}] baseline {b:.0f} ms  ->  current {c:.0f} ms   {delta:+.1f} %")
    if "min_ms" in base and "min_ms" in cur:
        print(f"                    min      {base['min_ms']:.0f} ms  ->  current {cur['min_ms']:.0f} ms")

    if delta > a.fail:
        print(f"  FAIL: slower by more than {a.fail:.0f} % - treat this as a regression until proven otherwise")
        return 3
    if delta > a.warn:
        print(f"  WARN: slower by more than {a.warn:.0f} % - allowed, but it must not become the new baseline")
        return 2
    if delta < -a.warn:
        print(f"  improvement of {-delta:.1f} % - consider promoting this run to the baseline")
    else:
        print("  OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
