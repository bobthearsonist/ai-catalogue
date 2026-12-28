#!/usr/bin/env python3
"""Grade the drawings in an eval run's saved answers with the diagrams skill's own checker.

Usage:
    python grade_drawings.py RUN_FOLDER [--render] [--skip CASE ...]

The suites check what an answer says. This checks whether its drawings work: how many
have no error or warning, with the skill and without it. --render also draws each one,
which needs mmdc and is the only way to find every drawing that doesn't render.
"""

import argparse
import collections
import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path

CHECKER = Path(__file__).resolve().parent.parent / "skills/diagrams/scripts/check_diagrams.py"
FENCE = re.compile(r"\s*(`{3,}|~{3,})[ \t]*(\S*)")


def pages(text):
    """The Markdown pages in an answer: what each ```markdown fence holds, and whatever is outside them.

    An outer fence is often no longer than the ```mermaid fences inside it. A fence with a
    language opens one, so a bare fence closes the innermost.
    """
    found, outside, page, outer, inner = [], [], None, "", None
    for line in text.split("\n"):
        fence = FENCE.match(line)
        if page is None:
            if fence and fence[2] in ("markdown", "md"):
                page, outer, inner = [], fence[1], None
            else:
                outside.append(line)
            continue
        if fence and inner is None and not fence[2] and fence[1].startswith(outer):
            found.append("\n".join(page))
            page = None
            continue
        if fence:
            inner = fence[1] if inner is None else None if fence[1].startswith(inner) and not fence[2] else inner
        page.append(line)
    if page is not None:
        found.append("\n".join(page))
    return found + ["\n".join(outside)]


def answer(trace):
    first = trace.read_text(encoding="utf-8").split("\n")[0]
    return json.loads(first)["transcript"].get("finalText") or "" if first else ""


def grade(text, render=False):
    """Return the number of drawings, how many are clean, and the problem codes."""
    with tempfile.TemporaryDirectory() as folder:
        files = []
        for number, page in enumerate(pages(text), 1):
            files.append(Path(folder) / f"page-{number}.md")
            files[-1].write_text(page, encoding="utf-8")
        command = [sys.executable, str(CHECKER), *map(str, files), "--host", "github", "--json"]
        if render:
            command += ["--render", folder]
        done = subprocess.run(command, capture_output=True, encoding="utf-8")
        if done.returncode == 2:
            sys.exit(done.stderr)
        reports = json.loads(done.stdout)["pages"]
    drawings = clean = 0
    codes = []
    for report in reports:
        starts = [drawing["line"] for drawing in report["diagrams"]]
        ends = starts[1:] + [float("inf")]
        problems = report["problems"]
        drawings += len(starts)
        clean += sum(not any(start <= item["line"] < end for item in problems) for start, end in zip(starts, ends))
        codes += [item["code"] for item in problems]
    return drawings, clean, codes


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("run", type=Path)
    parser.add_argument("--render", action="store_true")
    parser.add_argument("--skip", nargs="*", default=[], metavar="CASE")
    args = parser.parse_args()
    traces = sorted(trace for trace in args.run.glob("traces/*/*.jsonl") if trace.parent.name not in args.skip)
    if not traces:
        parser.error(f"no saved answers under {args.run}")
    for arm in ("with", "without"):
        total = collections.Counter()
        codes = collections.Counter()
        for trace in traces:
            if trace.name.rsplit("-", 1)[0] != arm:
                continue
            drawings, clean, problems = grade(answer(trace), args.render)
            total.update(answers=1, drawn=drawings > 0, drawings=drawings, clean=clean)
            codes.update(problems)
        print(f"{arm:8} {total['drawn']} of {total['answers']} answers have a drawing, "
              f"{total['clean']} of {total['drawings']} drawings are clean")
        for code, times in codes.most_common():
            print(f"{'':8} {times:3} {code}")


if __name__ == "__main__":
    main()
