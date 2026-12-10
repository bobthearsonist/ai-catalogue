#!/usr/bin/env python3
"""Inline external CDN <script src="..."> tags into an HTML file.

Downloads remote JS once (caches in ~/.cache/inline-deps/) and replaces the
script tag with an inlined <script>...</script>. Makes HTML self-contained
so it renders inside Obsidian iframes (which block external CDN fetches via CSP).

Usage:
    python inline-deps.py <html-file>
    python inline-deps.py <html-file> --output <other-file>

Idempotent: only inlines <script src="http(s)://..."> tags. Already-inlined
scripts and local <script src="relative/..."> paths are left alone.
"""
from __future__ import annotations

import argparse
import hashlib
import re
import sys
import urllib.request
from pathlib import Path

CACHE_DIR = Path.home() / ".cache" / "inline-deps"
SCRIPT_RE = re.compile(
    r'<script\s+src="(https?://[^"]+)"[^>]*></script>',
    re.IGNORECASE,
)


def fetch(url: str) -> str:
    """Fetch URL content, using a local cache keyed by URL hash."""
    CACHE_DIR.mkdir(parents=True, exist_ok=True)
    key = hashlib.sha256(url.encode()).hexdigest()[:16]
    cached = CACHE_DIR / f"{key}.js"
    if cached.exists():
        return cached.read_text(encoding="utf-8")
    print(f"  fetching {url}", file=sys.stderr)
    with urllib.request.urlopen(url, timeout=30) as resp:
        content = resp.read().decode("utf-8")
    cached.write_text(content, encoding="utf-8")
    return content


def inline(html: str) -> tuple[str, int]:
    """Return (new_html, num_replacements)."""
    count = 0

    def replace(match: re.Match) -> str:
        nonlocal count
        url = match.group(1)
        try:
            content = fetch(url)
        except Exception as e:
            print(f"  WARN: failed to fetch {url}: {e}", file=sys.stderr)
            return match.group(0)
        count += 1
        return f"<script>\n{content}\n</script>"

    return SCRIPT_RE.sub(replace, html), count


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("html", type=Path, help="HTML file to process")
    parser.add_argument("--output", "-o", type=Path, help="output path (default: in-place)")
    args = parser.parse_args()

    if not args.html.exists():
        print(f"ERROR: {args.html} not found", file=sys.stderr)
        return 1

    html = args.html.read_text(encoding="utf-8")
    new_html, count = inline(html)
    out = args.output or args.html
    out.write_text(new_html, encoding="utf-8")
    print(f"inlined {count} script(s) -> {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
