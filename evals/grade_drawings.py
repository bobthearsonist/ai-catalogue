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
# An answer often wraps its page in an outer fence.
WRAPPED = re.compile(r"\A(?:[^\n]*\n)*?(~{3,}|`{4,})[ \t]*(?:markdown|md)[ \t]*\n(.*?)\n\1", re.DOTALL)


def answer(trace):
    transcript = json.loads(trace.read_text(encoding="utf-8").splitlines()[0])["transcript"]
    text = transcript.get("finalText") or ""
    wrapped = WRAPPED.match(text)
    return wrapped[2] if wrapped else text


def grade(text, render):
    """Return the number of drawings, how many are clean, and the problem codes."""
    with tempfile.TemporaryDirectory() as folder:
        page = Path(folder) / "answer.md"
        page.write_text(text, encoding="utf-8")
        command = [sys.executable, str(CHECKER), str(page), "--host", "github", "--json"]
        if render:
            command += ["--render", folder]
        done = subprocess.run(command, capture_output=True, encoding="utf-8")
        if done.returncode == 2:
            sys.exit(done.stderr)
        report = json.loads(done.stdout)["pages"][0]
    starts = [drawing["line"] for drawing in report["diagrams"]]
    ends = starts[1:] + [float("inf")]
    problems = report["problems"]
    clean = sum(not any(start <= item["line"] < end for item in problems) for start, end in zip(starts, ends))
    return len(starts), clean, {(item["code"], item["line"]) for item in problems}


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
            codes.update(code for code, _ in problems)
        print(f"{arm:8} {total['drawn']} of {total['answers']} answers have a drawing, "
              f"{total['clean']} of {total['drawings']} drawings are clean")
        for code, times in codes.most_common():
            print(f"{'':8} {times:3} {code}")


if __name__ == "__main__":
    main()
