#!/usr/bin/env python3
"""Check a uiautomator dump against a scene's assert.json.

usage:  a11ycheck.py --xml <dump.xml> --assert-json <scene>/assert.json

assert.json shape (both keys optional):
  { "min_named_nodes": 10, "must_contain": ["Application version"] }

A node is "named" when its text OR content-desc attribute is non-empty (this is a
superset of the executor's log line, which counts content-desc only — the log keeps
the historical metric, assertions are the stricter one).

exit: 0 = pass, 1 = fail (prints exactly what failed).
"""
import argparse
import json
import sys
import xml.etree.ElementTree as ET


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--xml", required=True)
    ap.add_argument("--assert-json", required=True)
    args = ap.parse_args()

    spec = json.load(open(args.assert_json))
    try:
        root = ET.parse(args.xml).getroot()
    except Exception as e:  # noqa: BLE001 — any parse problem is a failed check
        print(f"a11ycheck: FAIL — cannot parse {args.xml}: {e}")
        return 1

    named = 0
    strings = []
    for node in root.iter("node"):
        t = node.get("text") or ""
        cd = node.get("content-desc") or ""
        if t or cd:
            named += 1
        if t:
            strings.append(t)
        if cd:
            strings.append(cd)
    blob = "\n".join(strings)

    ok = True
    mn = spec.get("min_named_nodes")
    if mn is not None and named < mn:
        print(f"a11ycheck: FAIL — {named} named node(s), expected at least {mn}")
        ok = False
    for s in spec.get("must_contain", []):
        if s not in blob:
            print(f"a11ycheck: FAIL — required text not in the a11y tree: {s!r}")
            ok = False

    if ok:
        print(f"a11ycheck: PASS — {named} named node(s), all required strings found")
        return 0
    return 1


if __name__ == "__main__":
    sys.exit(main())
