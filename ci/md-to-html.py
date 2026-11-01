#!/usr/bin/env python3
"""Render a small subset of Markdown to HTML, for pages that must not depend on a toolchain.

Why not pandoc/cmark: the CI machine is the place a missing binary becomes a red pipeline, and
these pages need four constructs (headings, paragraphs, bullets, bold/italic/code/links). This
file is that subset, nothing more, and it is deliberately dumb: no nested lists, no tables.

    python3 ci/md-to-html.py distribution/PRIVACY.md > public/privacy.html
"""

from __future__ import annotations

import html
import re
import sys

INLINE = [
    (re.compile(r"`([^`]+)`"), r"<code>\1</code>"),
    (re.compile(r"\*\*([^*]+)\*\*"), r"<strong>\1</strong>"),
    (re.compile(r"(?<!\*)\*([^*]+)\*(?!\*)"), r"<em>\1</em>"),
    (re.compile(r"\[([^\]]+)\]\(([^)]+)\)"), r'<a href="\2">\1</a>'),
]


def inline(text: str) -> str:
    out = html.escape(text, quote=False)
    for pattern, repl in INLINE:
        out = pattern.sub(repl, out)
    return out


def render(md: str, title: str) -> str:
    body: list[str] = []
    in_list = False
    for raw in md.splitlines():
        line = raw.rstrip()
        if not line:
            if in_list:
                body.append("</ul>")
                in_list = False
            continue
        m = re.match(r"^(#{1,4})\s+(.*)$", line)
        if m:
            if in_list:
                body.append("</ul>")
                in_list = False
            level = len(m.group(1))
            body.append(f"<h{level}>{inline(m.group(2))}</h{level}>")
            continue
        m = re.match(r"^[-*]\s+(.*)$", line)
        if m:
            if not in_list:
                body.append("<ul>")
                in_list = True
            body.append(f"<li>{inline(m.group(1))}</li>")
            continue
        if in_list:
            body.append("</ul>")
            in_list = False
        body.append(f"<p>{inline(line)}</p>")
    if in_list:
        body.append("</ul>")

    return f"""<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{html.escape(title)}</title>
<style>
 body {{ margin:0; background:#0b0f14; color:#e8eef5;
        font:17px/1.6 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif; }}
 main {{ max-width:720px; margin:0 auto; padding:44px 22px 90px; }}
 h1 {{ font-size:1.9rem; letter-spacing:-.02em; }}
 h2 {{ font-size:1.05rem; text-transform:uppercase; letter-spacing:.07em; color:#8b9bb0;
       margin-top:2em; }}
 code {{ font-family:ui-monospace,Menlo,monospace; font-size:.85rem; color:#8b9bb0; }}
 a {{ color:#5ac8fa; }} li {{ margin:.4em 0; }}
 p {{ color:#c8d4e0; }}
</style></head>
<body><main>
{chr(10).join(body)}
</main></body></html>
"""


def main() -> int:
    if len(sys.argv) < 2:
        print(__doc__, file=sys.stderr)
        return 2
    path = sys.argv[1]
    text = open(path, encoding="utf-8").read()
    first = next((ln.lstrip("# ").strip() for ln in text.splitlines() if ln.startswith("#")),
                 "Document")
    sys.stdout.write(render(text, first))
    return 0


if __name__ == "__main__":
    sys.exit(main())
