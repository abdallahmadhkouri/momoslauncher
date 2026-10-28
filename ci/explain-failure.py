#!/usr/bin/env python3
"""Turn a red pipeline into three sentences.

Runs inside the "Explain the failure (AI)" CI job. It is deliberately NOT a gate: it reads
the failed jobs, asks a model to explain them, and writes the answer out. Any failure here
(a missing key, a dead endpoint, a weird answer) ends the job green, because an explainer
that can break a pipeline is worse than no explainer.

Environment:
  CI_API_V4_URL, CI_PROJECT_ID, CI_PIPELINE_ID, CI_JOB_TOKEN   (provided by GitLab)
  AI_EXPLAIN_KEY      required to do anything; missing -> exit 0 with a note
  AI_EXPLAIN_URL      OpenAI-compatible chat endpoint (default api.openai.com)
  AI_EXPLAIN_MODEL    default gpt-4o-mini
  RELEASE_BOT_TOKEN   optional, api scope: post the answer on the merge request
  CI_MERGE_REQUEST_IID  set on MR pipelines

Writes failure-explanation.md; prints the explanation to the job log.
"""

from __future__ import annotations

import json
import os
import re
import sys
import urllib.error
import urllib.request

TIMEOUT = 120


def auth_header() -> dict:
    """Inside CI the ephemeral job token is enough. By hand, a personal/project token works
    (GITLAB_TOKEN), which is what makes the explainer testable outside a pipeline."""
    if os.environ.get("CI_JOB_TOKEN"):
        return {"JOB-TOKEN": os.environ["CI_JOB_TOKEN"]}
    token = os.environ.get("GITLAB_TOKEN") or os.environ.get("RELEASE_BOT_TOKEN")
    if not token:
        raise RuntimeError("no CI_JOB_TOKEN and no GITLAB_TOKEN")
    return {"PRIVATE-TOKEN": token}


def api_get(path: str) -> list[dict]:
    url = f"{os.environ.get('CI_API_V4_URL', 'https://gitlab.com/api/v4')}{path}"
    req = urllib.request.Request(url, headers=auth_header())
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.load(r)


def failed_jobs() -> list[dict]:
    jobs = api_get(
        f"/projects/{os.environ['CI_PROJECT_ID']}/pipelines/"
        f"{os.environ['CI_PIPELINE_ID']}/jobs?per_page=100"
    )
    return [j for j in jobs if j.get("status") == "failed"]


def api_text(path: str) -> str:
    url = f"{os.environ.get('CI_API_V4_URL', 'https://gitlab.com/api/v4')}{path}"
    req = urllib.request.Request(url, headers=auth_header())
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            return r.read().decode("utf-8", "replace")
    except urllib.error.URLError:
        return ""


PREFIX = re.compile(r"^(\S*?Z \d\d[OE] |\[\d\d:\d\d:\d\d\] )")


def trace_tail(job_id: int, lines: int = 30) -> str:
    """The last meaningful lines of the job log — the only thing that explains a failure."""
    raw = api_text(f"/projects/{os.environ['CI_PROJECT_ID']}/jobs/{job_id}/trace")
    kept = []
    for line in raw.splitlines():
        line = PREFIX.sub("", line).strip()
        if not line or line.startswith(("section_", "$ ")):
            continue
        kept.append(line)
    return "\n".join(kept[-lines:])


def summarise(jobs: list[dict]) -> str:
    lines = [
        f"pipeline {os.environ.get('CI_PIPELINE_ID')} "
        f"on {os.environ.get('CI_COMMIT_REF_NAME', '?')} "
        f"({os.environ.get('CI_PIPELINE_SOURCE', '?')})",
        "failed jobs: " + (", ".join(j["name"] for j in jobs) or "none"),
    ]
    for j in jobs[:3]:
        lines.append(f"\n--- {j['name']} (job {j['id']}, {j.get('failure_reason') or 'no reason'})")
        tail = trace_tail(j["id"])
        lines.append(tail or "no log available")
    return "\n".join(lines)[:8000]


def explain(summary: str) -> str | None:
    payload = {
        "model": os.environ.get("AI_EXPLAIN_MODEL", "gpt-4o-mini"),
        "messages": [
            {
                "role": "system",
                "content": (
                    "You explain CI failures for a Qt 6 / QML Android TV app built on a "
                    "self-hosted Linux runner (GitLab, shell executor, warm Android emulator). "
                    "Given the failed job names and reasons, write at most three short "
                    "sentences: what broke, the most likely cause, the single next check. "
                    "Plain language, no hedging, never invent details absent from the input."
                ),
            },
            {"role": "user", "content": summary},
        ],
    }
    url = os.environ.get("AI_EXPLAIN_URL", "https://api.openai.com/v1/chat/completions")
    req = urllib.request.Request(
        url,
        data=json.dumps(payload).encode(),
        headers={
            "Content-Type": "application/json",
            "Authorization": f"Bearer {os.environ['AI_EXPLAIN_KEY']}",
        },
    )
    try:
        with urllib.request.urlopen(req, timeout=TIMEOUT) as r:
            body = json.load(r)
        return body["choices"][0]["message"]["content"].strip()
    except (urllib.error.URLError, KeyError, IndexError, json.JSONDecodeError) as exc:
        print(f"the model call failed ({exc.__class__.__name__}) - nothing else is affected")
        return None


def post_note(text: str) -> None:
    token = os.environ.get("RELEASE_BOT_TOKEN")
    iid = os.environ.get("CI_MERGE_REQUEST_IID")
    if not token or not iid:
        print("no merge request or no bot token - the explanation stays in this log")
        return
    url = (
        f"{os.environ['CI_API_V4_URL']}/projects/{os.environ['CI_PROJECT_ID']}"
        f"/merge_requests/{iid}/notes"
    )
    body = json.dumps(
        {"body": "**CI explanation (AI, not a gate)**\n\n" + text}
    ).encode()
    req = urllib.request.Request(
        url,
        data=body,
        headers={"PRIVATE-TOKEN": token, "Content-Type": "application/json"},
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            r.read()
        print("posted on the merge request")
    except urllib.error.URLError as exc:
        print(f"could not post the note ({exc.__class__.__name__}) - the explanation is above")


def main() -> int:
    if not os.environ.get("AI_EXPLAIN_KEY"):
        print("AI_EXPLAIN_KEY is not set - nothing to explain, nothing broken")
        return 0
    try:
        jobs = failed_jobs()
    except Exception as exc:  # a broken API must not turn into a red job
        print(f"could not read the pipeline ({exc.__class__.__name__}) - nothing to do")
        return 0
    if not jobs:
        print("no failed job in this pipeline - nothing to explain")
        return 0
    summary = summarise(jobs)
    print(summary)
    text = explain(summary)
    if not text:
        return 0
    with open("failure-explanation.md", "w", encoding="utf-8") as fh:
        fh.write(text + "\n")
    print("\n=== explanation\n" + text)
    post_note(text)
    return 0


if __name__ == "__main__":
    sys.exit(main())
