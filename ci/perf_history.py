#!/usr/bin/env python3
"""Turn perf measurements into a history you can look at, without a dashboard or a token.

The nightly box job already writes perf_result.txt; the walk logs launch times. What was
missing is the file where those runs accumulate - so the only way to answer "is it getting
slower?" was to remember. This appends one line per run to a CSV and can print the trend.

Deliberately NOT a server, a database or a bot: the reporter that posts to Telegram stays
paused (issue #9). This runs inside CI, writes an artifact, and can be run by hand.

usage:
  ci/perf_history.py --append perf_result.txt --csv ci/perf-history.csv
  ci/perf_history.py --report --csv ci/perf-history.csv
"""
import argparse
import csv
import os
import sys

FIELDS = ["date", "source", "version", "commit", "median_ms", "min_ms", "apk_size"]


def parse(path, source):
    rows = []
    text = open(path, encoding="utf-8", errors="replace").read()
    import re
    med = re.search(r"Median\s*:\s*(\d+)\s*ms", text)
    mn = re.search(r"Minimum\s*:\s*(\d+)\s*ms", text)
    ver = re.search(r"^\s*([\w.\-+]+)\s*\|", text, re.M)
    com = re.search(r"commit:\s*([0-9a-f]{7,40})", text)
    size = re.search(r"^(\d+) bytes", text, re.M)
    if not (med or mn):
        return rows
    rows.append({
        "date": os.environ.get("CI_PIPELINE_CREATED_AT", "")[:10] or __import__("datetime").date.today().isoformat(),
        "source": source,
        "version": ver.group(1) if ver else "",
        "commit": (com.group(1) if com else os.environ.get("CI_COMMIT_SHORT_SHA", ""))[:12],
        "median_ms": med.group(1) if med else "",
        "min_ms": mn.group(1) if mn else "",
        "apk_size": size.group(1) if size else "",
    })
    return rows


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--append", help="perf_result.txt to append")
    ap.add_argument("--csv", default="ci/perf-history.csv")
    ap.add_argument("--source", default="box")
    ap.add_argument("--report", action="store_true")
    a = ap.parse_args()

    if a.append:
        rows = parse(a.append, a.source)
        if not rows:
            print(f"perf_history: no measurement in {a.append}")
            return 1
        new = not os.path.exists(a.csv)
        with open(a.csv, "a", newline="", encoding="utf-8") as fh:
            w = csv.DictWriter(fh, fieldnames=FIELDS)
            if new:
                w.writeheader()
            w.writerows(rows)
        print(f"perf_history: appended {len(rows)} row(s) to {a.csv}")

    if a.report:
        if not os.path.exists(a.csv):
            print(f"perf_history: {a.csv} does not exist yet")
            return 0
        rows = list(csv.DictReader(open(a.csv, encoding="utf-8")))
        if not rows:
            print("perf_history: no rows")
            return 0
        print("| date | source | version | commit | median ms | min ms |")
        print("|---|---|---|---|---|---|")
        for r in rows[-20:]:
            print(f"| {r['date']} | {r['source']} | {r['version']} | {r['commit']} | {r['median_ms']} | {r['min_ms']} |")
    return 0


if __name__ == "__main__":
    sys.exit(main())
