#!/usr/bin/env python3
"""Decide whether THIS merge-request pipeline owns the TV box right now.

The box is one physical device and one resource group, but several MRs can be open. The rule
is "the box always holds the newest build of the most recently updated MR", so a pipeline must
stay off the box when a newer MR exists — otherwise an old pipeline that starts late (a retry,
a queued job, a slow runner) overwrites a newer build and the box quietly tests the wrong code.

exit 0  = deliver this build
exit 10 = a newer MR (or a newer commit of this MR) owns the box; skip, and say why
Requires: CI_API_V4_URL, CI_PROJECT_ID, CI_MERGE_REQUEST_IID, CI_COMMIT_SHA and a token with
read_api (RELEASE_BOT_TOKEN). No token => deliver, and say the guard was skipped.
"""
import json
import os
import sys
import urllib.error
import urllib.request

API = os.environ.get("CI_API_V4_URL", "https://gitlab.com/api/v4")
PROJECT = os.environ.get("CI_PROJECT_ID", "")
IID = os.environ.get("CI_MERGE_REQUEST_IID", "")
SHA = os.environ.get("CI_COMMIT_SHA", "")
TOKEN = os.environ.get("RELEASE_BOT_TOKEN") or os.environ.get("GITLAB_TOKEN", "")


def get(path):
    req = urllib.request.Request(f"{API}/projects/{PROJECT}/{path}")
    if TOKEN:
        req.add_header("PRIVATE-TOKEN", TOKEN)
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.load(r)


def skip(msg):
    print(f"skip: {msg}")
    sys.exit(10)


if not (PROJECT and IID and SHA):
    skip("not a merge-request pipeline — the box job only runs on MR pipelines")

if not TOKEN:
    print("warn: no token in RELEASE_BOT_TOKEN — delivering without the newest-MR guard")
    sys.exit(0)

try:
    opened = get("merge_requests?state=opened&order_by=updated_at&sort=desc&per_page=5")
    if not opened:
        skip("no open merge request")
    newest = opened[0]
    if str(newest.get("iid")) != str(IID):
        skip(f"!{newest['iid']} ({newest.get('title', '')[:60]}) is more recent than !{IID}")

    pipelines = get(f"merge_requests/{IID}/pipelines")
    if pipelines:
        head = pipelines[0]
        if head.get("sha") != SHA:
            skip(f"a newer commit on !{IID} already has pipeline #{head.get('iid')} ({head.get('sha', '')[:8]})")
        if head.get("status") == "failed":
            skip(f"the newest pipeline of !{IID} failed (#{head.get('iid')}) — nothing to deliver")
except urllib.error.HTTPError as e:
    # A guard that cannot ask must not block the delivery: say it and go.
    print(f"warn: the API answered {e.code} — delivering without the newest-MR guard")
    sys.exit(0)
except Exception as e:  # network, JSON, whatever
    print(f"warn: guard could not run ({e.__class__.__name__}: {e}) — delivering anyway")
    sys.exit(0)

print(f"deliver: !{IID} is the most recently updated open MR and {SHA[:8]} is its newest commit")
sys.exit(0)
