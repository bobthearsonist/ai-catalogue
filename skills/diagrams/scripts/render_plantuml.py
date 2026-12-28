#!/usr/bin/env python3
"""Render PlantUML diagrams to SVG with the local PlantUML CLI, or kroki.io on request.

Usage:
    python render_plantuml.py [--allow-online] <input.puml> [output.svg]

If output path is omitted, writes to <input_basename>.svg in the same directory.
--allow-online permits sending the diagram source to kroki.io, a third party,
when the local PlantUML CLI is missing or fails.
"""

import base64
import json
import os
import shutil
import subprocess
import sys
import tempfile
import zlib
from pathlib import Path
from urllib.request import Request, urlopen
from urllib.error import URLError


def render_via_cli(input_path: Path, output_path: Path) -> bool:
    """Try rendering with local PlantUML CLI."""
    plantuml_cmd = shutil.which("plantuml")
    if not plantuml_cmd:
        return False
    # PlantUML names files after the diagram, so render into an empty folder
    # to tell this run's output from files that were already there.
    with tempfile.TemporaryDirectory() as tmp:
        try:
            result = subprocess.run(
                [plantuml_cmd, "-tsvg", "-o", tmp, str(input_path)],
                capture_output=True, text=True, errors="replace", timeout=30
            )
        except subprocess.TimeoutExpired:
            print("PlantUML CLI error: timed out after 30 seconds", file=sys.stderr)
            return False
        rendered = sorted(Path(tmp).glob("*.svg"))
        if result.returncode != 0 or not rendered:
            print(f"PlantUML CLI error: {result.stderr or 'no SVG written'}", file=sys.stderr)
            return False
        output_path.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(rendered[0], output_path)
        for extra in rendered[1:]:
            shutil.copyfile(extra, output_path.parent / extra.name)
    return True


def render_via_kroki(input_path: Path, output_path: Path) -> bool:
    """Render via kroki.io API."""
    source = input_path.read_text(encoding="utf-8")
    payload = json.dumps({
        "diagram_source": source,
        "diagram_type": "plantuml",
        "output_format": "svg"
    }).encode("utf-8")

    req = Request(
        "https://kroki.io/",
        data=payload,
        headers={"Content-Type": "application/json"},
        method="POST"
    )
    try:
        with urlopen(req, timeout=30) as resp:
            svg_content = resp.read()
            output_path.write_bytes(svg_content)
            return True
    except URLError as e:
        print(f"Kroki API error: {e}", file=sys.stderr)
        return False


def analyze_svg(svg_path: Path) -> dict:
    """Extract key information from SVG for AI analysis."""
    content = svg_path.read_text(encoding="utf-8")
    import re

    text_elements = re.findall(r"<text[^>]*>(.*?)</text>", content, re.DOTALL)
    colors = set(re.findall(r'(?:fill|stroke)="(#[0-9a-fA-F]{3,8})"', content))
    has_error = "Syntax Error?" in content or "[From " in content
    rect_count = len(re.findall(r"<rect\b", content))
    path_count = len(re.findall(r"<path\b", content))
    ellipse_count = len(re.findall(r"<ellipse\b", content))
    line_count = len(re.findall(r"<line\b", content))
    polygon_count = len(re.findall(r"<polygon\b", content))

    # Clean text elements
    clean_texts = []
    for t in text_elements:
        cleaned = re.sub(r"<[^>]+>", "", t).strip()
        if cleaned:
            clean_texts.append(cleaned)

    return {
        "file": str(svg_path),
        "size_bytes": svg_path.stat().st_size,
        "has_error": has_error,
        "text_labels": clean_texts,
        "colors_used": sorted(colors),
        "shape_counts": {
            "rectangles": rect_count,
            "paths": path_count,
            "ellipses": ellipse_count,
            "lines": line_count,
            "polygons": polygon_count,
        },
    }


def main():
    args = [arg for arg in sys.argv[1:] if arg != "--allow-online"]
    allow_online = len(args) < len(sys.argv) - 1
    if not args:
        print(f"Usage: {sys.argv[0]} [--allow-online] <input.puml> [output.svg]", file=sys.stderr)
        sys.exit(1)

    input_path = Path(args[0]).resolve()
    if not input_path.exists():
        print(f"Error: {input_path} not found", file=sys.stderr)
        sys.exit(1)

    if len(args) >= 2:
        output_path = Path(args[1]).resolve()
    else:
        output_path = input_path.with_suffix(".svg")

    rendered = render_via_cli(input_path, output_path)
    if not rendered and allow_online:
        rendered = render_via_kroki(input_path, output_path)

    if not rendered:
        if allow_online:
            hint = ""
        elif shutil.which("plantuml"):
            hint = " Fix the PlantUML error above and render again."
        else:
            hint = (
                " No local PlantUML found. Use Mermaid, or pass --allow-online"
                " if the user approved sending the source to kroki.io."
            )
        print(f"Error: Failed to render diagram.{hint}", file=sys.stderr)
        sys.exit(1)

    if not output_path.exists():
        print("Error: Output file was not created", file=sys.stderr)
        sys.exit(1)

    # Analyze and print summary
    analysis = analyze_svg(output_path)
    print(json.dumps(analysis, indent=2))


if __name__ == "__main__":
    main()
