#!/usr/bin/env python3
"""Explore the launcher's navigation graph and check the properties a TV remote depends on.

Why: the app is driven by eight keys and the highlight is the only pointer. The bugs that hurt
are structural - a screen you cannot reach, a place the highlight can enter and not leave, a
direction that does not come back - and hand-written key scripts only catch the ones somebody
already thought of. This walks the app instead: every key on every screen, record where it
lands, then check the graph.

Same idea as DroidBot's UI transition graph or ByteDance's Fastbot, specialised to a D-pad (no
taps, no text input) and to this repo's adapter (uiautomator dumps).

Checks (exit 1 on any FAIL):
  determinism - the same (state, key) must land in the same state when replayed
  trap        - a non-home screen where no key leads anywhere new
  stranded    - a screen from which HOME cannot get you back to the launcher's home
  dead key    - a key that changes nothing in any state (probably not wired)
  asymmetry   - A -UP-> B but B -DOWN-> C (warning: some are intentional)

Output: nav-graph.json, nav-graph.mmd (Mermaid), a11y dump per state.

usage:  tests/nav/explore.py [--serial emulator-5554] [--max-states 25] [--depth 6] [--out DIR]
        [--no-checks]     explore only, write the graph, run no invariant checks
"""
import argparse
import hashlib
import json
import os
import random
import re
import shutil
import subprocess
import sys
import time

PKG = "com.momoslab.momosLauncher"
ACT = "com.momosLab.momosLauncher.Launcher"
KEYS = ["UP", "DOWN", "LEFT", "RIGHT", "OK", "BACK"]
INVERSE = {"UP": "DOWN", "DOWN": "UP", "LEFT": "RIGHT", "RIGHT": "LEFT"}
SETTLE = 0.7
HOME_MARK = "Add app"          # the launcher's own tile: always drawn, never installed-app data

# Text that changes on its own and must not take part in a state's identity.
NOISE = [
    re.compile(r"\d{1,2}:\d{2}"),
    re.compile(r"^\d+$"),
    re.compile(r"0\.0\.\d+-dev-[0-9a-f]+-\d+"),
    re.compile(r"^(Monday|Tuesday|Wednesday|Thursday|Friday|Saturday|Sunday)\b.*", re.I),
]


def adb(serial, *args, timeout=60):
    r = subprocess.run(["adb", "-s", serial] + list(args), capture_output=True, timeout=timeout)
    return r.stdout.decode("utf-8", "replace")


def relaunch(serial):
    adb(serial, "shell", "am", "force-stop", PKG)
    time.sleep(0.4)
    adb(serial, "shell", "am", "start", "-n", f"{PKG}/{ACT}")
    for _ in range(20):
        if PKG in adb(serial, "shell", "dumpsys", "window"):
            return True
        time.sleep(0.4)
    return False


def dump_a11y(serial):
    for _ in range(5):
        adb(serial, "shell", "uiautomator", "dump", "/sdcard/nav.xml")
        raw = adb(serial, "shell", "cat", "/sdcard/nav.xml")
        if "<hierarchy" in raw and len(raw) > 200:
            return raw
        time.sleep(1.0)
    return ""


def labels(xml):
    """Human-visible strings, minus clock/date/build stamp. Sorted+unique so XML order is irrelevant.
    Both attributes matter: this Qt app reports its text through content-desc, system chrome uses text."""
    out = []
    for m in re.finditer(r'(?:text|content-desc)="([^"]+)"', xml):
        v = m.group(1).strip()
        if v and not any(p.search(v) for p in NOISE):
            out.append(v)
    return sorted(set(out))


def signature(xml):
    return hashlib.sha1("|".join(labels(xml)).encode("utf-8")).hexdigest()[:12]


def press(serial, key):
    adb(serial, "shell", "input", "keyevent", key)


def goto(serial, path):
    """Reach a place by relaunching and replaying the key path - the only honest way back in a
    model that holds no device state."""
    if not relaunch(serial):
        return False
    for k in path:
        press(serial, k)
        time.sleep(SETTLE)
    time.sleep(SETTLE)
    return True


def explore(serial, max_states, max_depth):
    home_xml = dump_a11y(serial)
    home_sig = signature(home_xml)
    states = {home_sig: {"sig": home_sig, "labels": labels(home_xml), "depth": 0, "path": []}}
    edges, probes = {}, 0
    queue = [home_sig]

    while queue and len(states) < max_states:
        sig = queue.pop(0)
        st = states[sig]
        if st["depth"] >= max_depth:
            continue
        for key in KEYS:
            if len(states) >= max_states:
                break
            if not goto(serial, st["path"]):
                print(f"  ! relaunch failed for {sig}", file=sys.stderr)
                continue
            press(serial, key)
            time.sleep(SETTLE)
            xml = dump_a11y(serial)
            probes += 1
            if not xml:
                continue
            nsig = signature(xml)
            edges[(sig, key)] = nsig
            if nsig not in states:
                states[nsig] = {"sig": nsig, "labels": labels(xml),
                                "depth": st["depth"] + 1, "path": st["path"] + [key]}
                queue.append(nsig)
                print(f"  + {nsig} depth={st['depth']+1} via {'/'.join(st['path']+[key])} "
                      f"({len(states[nsig]['labels'])} labels)", flush=True)
    return states, edges, home_sig, probes


def check_determinism(serial, states, edges, sample=6):
    """Replay a sample of edges and confirm they land where they landed the first time."""
    fails = []
    picks = [k for k in sorted(edges) if k[1] != "BACK"][:sample]
    for (sig, key) in picks:
        if not goto(serial, states[sig]["path"]):
            continue
        press(serial, key)
        time.sleep(SETTLE)
        again = signature(dump_a11y(serial))
        if again != edges[(sig, key)]:
            fails.append(f"non-deterministic: {sig} -{key}-> {edges[(sig,key)]} first, {again} on replay")
    return fails


def check_stranded(serial, states, home_sig, sample=4):
    """From a sample of screens, HOME must put you back on the launcher's home."""
    fails = []
    for sig in [s for s in list(states)[:sample] if s != home_sig]:
        if not goto(serial, states[sig]["path"]):
            continue
        press(serial, "HOME")
        time.sleep(SETTLE + 0.4)
        xml = dump_a11y(serial)
        if HOME_MARK not in xml:
            fails.append(f"stranded: HOME from {sig} did not reach the launcher home")
    return fails


def mermaid(states, edges):
    out = ["stateDiagram-v2"]
    for sig, st in states.items():
        short = re.sub(r'"', "'", st["labels"][0][:20]) if st["labels"] else "?"
        out.append(f'  {sig}: "{short}"')
    out.append(f"  [*] --> {next(iter(states))}")
    for (a, k), b in sorted(edges.items()):
        out.append(f"  {a} --> {b}: {k}")
    return "\n".join(out) + "\n"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--serial", default=os.environ.get("ANDROID_SERIAL", "emulator-5554"))
    ap.add_argument("--max-states", type=int, default=25)
    ap.add_argument("--depth", type=int, default=6)
    ap.add_argument("--out", default=None)
    ap.add_argument("--no-checks", action="store_true")
    ap.add_argument("--accept", default=os.path.join("tests", "accepted-behaviour.json"),
                    help="behaviours the owner has declared correct; entries may carry nav_ignore prefixes")
    a = ap.parse_args()

    if not shutil.which("adb"):
        print("explore: adb not on PATH")
        return 2
    if a.out is None:
        a.out = os.path.join("tests", "out", "nav-" + time.strftime("%Y%m%d-%H%M%S"))
    os.makedirs(a.out, exist_ok=True)

    print(f"explore: serial={a.serial} max_states={a.max_states} depth={a.depth} out={a.out}")
    t0 = time.time()
    states, edges, home_sig, probes = explore(a.serial, a.max_states, a.depth)
    print(f"explore: {len(states)} states / {len(edges)} edges / {probes} probes / {time.time()-t0:.0f}s")

    json.dump({"home": home_sig,
               "states": states,
               "edges": [{"from": s, "key": k, "to": t} for (s, k), t in sorted(edges.items())]},
              open(os.path.join(a.out, "nav-graph.json"), "w"), indent=2)
    open(os.path.join(a.out, "nav-graph.mmd"), "w").write(mermaid(states, edges))
    for sig, st in states.items():
        open(os.path.join(a.out, f"state-{sig}.xml"), "w").write(" ".join(st["labels"]))

    if a.no_checks:
        print("RESULT: SKIPPED - graph written, checks not run")
        return 0

    fails, warns = [], []

    for sig, st in states.items():
        if sig == home_sig:
            continue
        if not ({edges.get((sig, k)) for k in KEYS} - {None, sig}):
            fails.append(f"trap: {sig} ({', '.join(st['labels'][:2])}) - no key leads anywhere new")

    for k in KEYS:
        if all(edges.get((sig, k)) in (None, sig) for sig in states):
            warns.append(f"dead key: {k} never changes the screen in any explored state")

    for (s, k), t in edges.items():
        inv = INVERSE.get(k)
        if inv and (t, inv) in edges and edges[(t, inv)] != s:
            warns.append(f"asymmetry: {s} -{k}-> {t} but {t} -{inv}-> {edges[(t, inv)]}")

    fails += check_determinism(a.serial, states, edges)
    fails += check_stranded(a.serial, states, home_sig)

    # The owner's decisions, applied. An entry in tests/accepted-behaviour.json may carry
    # "nav_ignore": ["asymmetry:", ...] - prefixes of warnings that are correct behaviour. Without
    # this the same argument gets had every session; with it, a decision made once stays made.
    suppressed = []
    try:
        accepted = json.load(open(a.accept))
        patterns = [p for e in accepted.get("entries", [])
                    if e.get("confirmed") for p in e.get("nav_ignore", [])]
        if patterns:
            kept = []
            for w in warns:
                if any(w.startswith(p) for p in patterns):
                    suppressed.append(w)
                else:
                    kept.append(w)
            warns = kept
    except (OSError, json.JSONDecodeError):
        pass

    print("\n== navigation graph")
    print(f"   states : {len(states)}")
    print(f"   edges  : {len(edges)}")
    for w in warns[:10]:
        print(f"   WARN  {w}")
    for f in fails[:10]:
        print(f"   FAIL  {f}")
    if suppressed:
        print(f"   ({len(suppressed)} warning(s) suppressed by tests/accepted-behaviour.json)")
    print(f"   graph  : {a.out}/nav-graph.mmd")

    if fails:
        print(f"RESULT: FAIL - {len(fails)} structural problem(s)")
        return 1
    print(f"RESULT: PASS - {len(warns)} warning(s), no structural problem")
    return 0


if __name__ == "__main__":
    sys.exit(main())
