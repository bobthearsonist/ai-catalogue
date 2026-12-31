#!/usr/bin/env python3
"""Draw a cloud architecture picture from a short description of its boxes and arrows.

Usage:
    python draw_cloud.py SPEC.json [--out FILE.svg] [--png] [--check]
    python draw_cloud.py --find-icon WORD [WORD ...]

Writes one SVG that stands alone, next to SPEC.json unless --out says otherwise. --png
also writes a PNG, for hosts that don't show SVG files; it needs Chrome, Edge or
rsvg-convert. --check writes nothing and fails when the SVG no longer matches the spec.
--find-icon lists the Azure and AWS icons whose names hold every word.
references/cloud.md describes the spec.

Exit status: 0 drawn, 1 the drawing has a problem or is out of date, 2 bad usage.
"""

import argparse
import base64
import binascii
import copy
import hashlib
import heapq
import json
import math
import os
import random
import re
import shutil
import signal
import struct
import subprocess
import sys
import tempfile
import time
import unicodedata
import urllib.request
import xml.etree.ElementTree as ElementTree
import zlib
from dataclasses import dataclass, field
from html import escape
from http.client import HTTPException
from itertools import islice
from pathlib import Path, PureWindowsPath

UNIT = 40  # pixels in one grid unit
MARGIN = 20
START = 60  # where the first box begins, which leaves arrows a way around the outside
WIDEST = 24  # grid units a page can show before the text gets too small to read
MOST_BOXES = 15
FONT, LINE, PAD = 13, 18, 12
ICON, ROW_ICON = 28, 22

STEP = 10  # pixels between two spots where an arrow may run or turn
CLEAR = 14  # pixels that keep two parallel lines apart
WIDEST_LABEL = 130  # pixels, when the arrow isn't longer itself
APART = 12  # pixels between a label and any other arrow, so that nobody reads it as that arrow's
WAYS = ((1, 0), (0, 1), (-1, 0), (0, -1))  # right, down, left, up
ARRIVED = len(WAYS)
# What makes an arrow's way worse, measured in steps.
BEND, CROSSING, OVER_A_BORDER, BESIDE_A_BORDER, NEAR_A_BOX, OFF_CENTRE = 10, 15, 10, 3, 0.5, 12
THROUGH_A_STRANGER = 40  # a network or group that neither end is in
NEVER = math.inf
TRIES = 8  # how often to look for a way that has room for the arrow's label
PICTURES = 4  # how many orders and lanes to try before the best picture wins

DRAWIO, AZURE = "c469b6c967fa21b18da2ceb4124e20587dcbdc23", "src/main/webapp/img/lib/azure2"
# Published icon sets, pinned so that a drawing always gets the same ones: each icon's address, and the list.
ICON_SETS = {
    "azure": (f"https://raw.githubusercontent.com/jgraph/drawio/{DRAWIO}/{AZURE}/{{}}.svg",
              f"https://api.github.com/repos/jgraph/drawio/git/trees/{DRAWIO}:{AZURE}?recursive=1"),
    "aws": ("https://cdn.jsdelivr.net/npm/aws-icons@3.3.0/icons/{}.svg",
            "https://data.jsdelivr.com/v1/packages/npm/aws-icons@3.3.0?structure=flat"),
}
ICON_LIMIT, LIST_LIMIT = 200_000, 5_000_000
PNG_END = b"\x00\x00\x00\x00IEND\xaeB`\x82"
PATIENCE = 60  # seconds until a browser that has drawn nothing is given up

BOX_KEYS = ("id", "at", "label", "note", "icon", "items", "ours", "new")
ITEM_KEYS = ("label", "note", "icon")
ARROW_KEYS = ("from", "to", "label", "undecided")

# Arial's advance widths in thousandths of the font size. Liberation Sans, its usual
# stand-in, has the same ones, so text that fits here fits on every system.
WIDTHS = {}
for _characters, _width in (
    ("'", 191), ("ijl", 222), (" !,./:;I\\[]ft|", 278), ("()-`r{}", 333), ('"', 355), ("*", 389),
    ("^", 469), ("Jckksvxyz", 500), ("#$0123456789?L_abdeghnopqu", 556), ("+<=>~", 584),
    ("FTZ", 611), ("&ABEKPSVXY", 667), ("CDHNRUw", 722), ("GOQ", 778), ("Mm", 833), ("%", 889),
    ("W", 944), ("@", 1015),
):
    for _character in _characters:
        WIDTHS[_character] = _width

STYLE = (
    "text{fill:#22272c;font:13px Arial,Helvetica,'Liberation Sans',sans-serif}"
    ".b{font-weight:700}.m{fill:#4a5560}"
    ".box{fill:#fff;stroke:#b8c0c8;stroke-width:1.5}"
    ".ours{fill:#dcebfb;stroke:#1f5fa8;stroke-width:2}.around{fill:#fff}"
    ".new{stroke-dasharray:7 4;stroke-width:2.5}"
    ".line{fill:none;stroke:#22272c;stroke-width:2}.open{stroke-dasharray:6 5}.head{fill:#22272c}"
)


class Unusable(Exception):
    """The spec can't be read at all."""


@dataclass
class Rect:
    x: float
    y: float
    w: float
    h: float

    @property
    def right(self):
        return self.x + self.w

    @property
    def bottom(self):
        return self.y + self.h

    def grown(self, by):
        return Rect(self.x - by, self.y - by, self.w + 2 * by, self.h + 2 * by)

    def holds(self, other):
        return (self.x <= other.x and self.y <= other.y
                and self.right >= other.right and self.bottom >= other.bottom)

    def meets(self, other):
        return (self.x < other.right and other.x < self.right
                and self.y < other.bottom and other.y < self.bottom)


@dataclass(eq=False)
class Box:
    id: str
    rect: Rect
    label: str
    note: str = ""
    icon: str = ""
    items: list = field(default_factory=list)
    ours: bool = False
    new: bool = False
    around: bool = False  # whether other boxes sit inside it
    header: Rect = None
    texts: list = field(default_factory=list)
    images: list = field(default_factory=list)


@dataclass(eq=False)
class Arrow:
    source: Box
    target: Box
    label: str
    undecided: bool = False
    path: list = field(default_factory=list)
    lines: list = field(default_factory=list)
    place: Rect = None
    ranged: float = 0  # where the lines of the label meet: 0 on their left, 1 on their right

    def __str__(self):
        return f"the arrow from {self.source.id} to {self.target.id}"


def character_width(character):
    return WIDTHS.get(character) or (1000 if unicodedata.east_asian_width(character) in "WF" else 600)


def text_width(text, bold=False):
    width = sum(map(character_width, text)) * FONT / 1000
    return width * 1.08 if bold else width


def wrap(text, width, bold=False):
    lines = []
    for word in text.split():
        longer = f"{lines[-1]} {word}" if lines else word
        if lines and text_width(longer, bold) <= width:
            lines[-1] = longer
        else:
            lines.append(word)
    return lines


def units(pixels):
    """Pixels as grid units, rounded up to the next half."""
    count = math.ceil(pixels / UNIT * 2) / 2
    return f"{count:g} unit{'' if count == 1 else 's'}"


# --- Reading the spec -------------------------------------------------------

def text_of(entry, key):
    value = entry.get(key)
    return "" if value is None else " ".join(str(value).split())


def unknown_keys(entry, known, name):
    return [f'{name}: "{key}" is not a key it can have, only {", ".join(known)}' for key in entry if key not in known]


def flags(entry, keys, name):
    return [f'{name}: "{key}" is either true or false' for key in keys if not isinstance(entry.get(key, False), bool)]


def read_box(entry, number, taken):
    name = entry.get("id") if isinstance(entry, dict) else None
    if not isinstance(name, str) or not name or name in taken:
        raise Unusable(f'box {number} needs an "id" of its own')
    place = entry.get("at")
    if not (isinstance(place, list) and len(place) == 4 and all(isinstance(n, (int, float)) for n in place)
            and place[2] > 0 and place[3] > 0):
        raise Unusable(f'box "{name}" needs "at": [x, y, width, height] in grid units')
    if not isinstance(entry.get("items", []), list):
        raise Unusable(f'the "items" of box "{name}" need to be a list')
    items = [{key: text_of(item, key) for key in item} if isinstance(item, dict) else {"label": str(item)}
             for item in entry.get("items", [])]
    # On the arrows' grid, so that every box can be reached.
    box = Box(name, Rect(*(round(n * UNIT / STEP) * STEP for n in place)), text_of(entry, "label"), text_of(entry, "note"),
              text_of(entry, "icon"), items, bool(entry.get("ours")), bool(entry.get("new")))
    problems = unknown_keys(entry, BOX_KEYS, name) + flags(entry, ("ours", "new"), name)
    for item in items:
        problems += unknown_keys(item, ITEM_KEYS, f"an item of {name}")
    if not box.label:
        problems.append(f"{name} has no label")
    return box, problems


def read_arrow(entry, number, boxes):
    ends = [entry.get(key) if isinstance(entry, dict) else None for key in ("from", "to")]
    for end in ends:
        if not isinstance(end, str) or end not in boxes:
            raise Unusable(f'arrow {number} goes "from" or "to" a box that doesn\'t exist: {end}')
    arrow = Arrow(boxes[ends[0]], boxes[ends[1]], text_of(entry, "label"), bool(entry.get("undecided")))
    problems = unknown_keys(entry, ARROW_KEYS, str(arrow)) + flags(entry, ("undecided",), str(arrow))
    if not arrow.label:
        problems.append(f"{arrow} doesn't say what crosses it")
    if len(wrap(arrow.label, WIDEST_LABEL)) > 3:
        problems.append(f"the label of {arrow} is too long: say what crosses it in a few words")
    if arrow.source.rect.holds(arrow.target.rect) or arrow.target.rect.holds(arrow.source.rect):
        problems.append(f"{arrow} joins a box to the one around it: name the box inside that it reaches")
    return arrow, problems


def read_spec(spec):
    """The boxes and arrows of a spec, and what is wrong with them."""
    if (not isinstance(spec, dict) or not isinstance(spec.get("boxes"), list) or not spec["boxes"]
            or not isinstance(spec.get("arrows", []), list)):
        raise Unusable('the spec needs a "title", a list of "boxes" and a list of "arrows"')
    problems, boxes, arrows = unknown_keys(spec, ("title", "boxes", "arrows"), "the spec"), {}, []
    if not text_of(spec, "title"):
        problems.append('"title" is missing: say in one sentence what the picture shows')
    for number, entry in enumerate(spec["boxes"], 1):
        box, wrong = read_box(entry, number, boxes)
        boxes[box.id] = box
        problems += wrong
    left, top = min(box.rect.x for box in boxes.values()), min(box.rect.y for box in boxes.values())
    for box in boxes.values():
        box.rect = Rect(box.rect.x - left + START, box.rect.y - top + START, box.rect.w, box.rect.h)
    for number, entry in enumerate(spec.get("arrows", []), 1):
        arrow, wrong = read_arrow(entry, number, boxes)
        arrows.append(arrow)
        problems += wrong
    return list(boxes.values()), arrows, problems


def check_places(boxes):
    problems = []
    for index, box in enumerate(boxes):
        for other in boxes[index + 1:]:
            if box.rect.holds(other.rect):
                box.around = True
            elif other.rect.holds(box.rect):
                other.around = True
            elif box.rect.grown(UNIT / 4 - 1).meets(other.rect):
                problems.append(f"{box.id} and {other.id} overlap or touch: put one inside the other, "
                                "or leave at least half a unit between them")
    leaves = [box for box in boxes if not box.around]
    if len(leaves) > MOST_BOXES:
        problems.append(f"{len(leaves)} boxes are too many to take in at once: show at most {MOST_BOXES}")
    width = max(box.rect.right for box in boxes) - START
    if width > WIDEST * UNIT:
        problems.append(f"the picture is {units(width)} wide, and a page can show {WIDEST}")
    return problems


# --- Text and icons in a box ------------------------------------------------

def lay_out(box, icons):
    """Place a box's text and icons, and report what doesn't fit."""
    problems = []
    top, left = box.rect.y + PAD, box.rect.x + PAD
    text_left, icon_bottom = left, top
    if icons.get(box.icon):
        size = ROW_ICON if box.around else ICON
        box.images.append((box.icon, left, top - 3, size))
        text_left, icon_bottom = left + size + 10, top - 3 + size
    width = box.rect.right - PAD - text_left

    def put(text, x, y, style, room):
        for line in wrap(text, room, style == "b"):
            if text_width(line, style == "b") > room + 0.5:
                problems.append(f'{box.id}: "{line}" is wider than its box')
            box.texts.append((line, x, y + FONT - 1, style))
            y += LINE
        return y

    label_width = text_width(box.label, True)
    if box.around:
        beside = box.note and label_width + 12 + text_width(box.note) <= width
        bottom = put(box.label, text_left, top, "b", width)
        if beside:
            put(box.note, text_left + label_width + 12, top, "m", width)
        elif box.note:
            bottom = put(box.note, text_left, bottom, "m", width)
        drawn = max(x + text_width(line, style == "b") for line, x, _, style in box.texts) if box.texts else left
        box.header = Rect(left, top - 4, drawn - left + 4, max(bottom, icon_bottom) - top + 6)
        if box.items:
            problems.append(f"{box.id} has other boxes inside, so make its items boxes too")
        return problems

    beside_icon = text_left != left and not box.note and label_width <= width
    bottom = put(box.label, text_left, top + (4 if beside_icon else 0), "b", width)
    if box.note:
        bottom = put(box.note, text_left, bottom, "m", width)
    bottom = max(bottom, icon_bottom)
    for item in box.items:
        bottom += 8
        item_left, item_top = left, bottom
        if icons.get(item.get("icon")):
            box.images.append((item["icon"], left, bottom - 3, ROW_ICON))
            item_left = left + ROW_ICON + 10
        room = box.rect.right - PAD - item_left
        bottom = put(text_of(item, "label"), item_left, bottom, "", room)
        bottom = put(text_of(item, "note"), item_left, bottom, "m", room)
        if item_left != left:
            bottom = max(bottom, item_top + ROW_ICON)
    if bottom + 4 > box.rect.bottom:
        problems.append(f"{box.id}: the text needs a height of {units(bottom + 4 - box.rect.y)}, "
                        f"and the box has {box.rect.h / UNIT:g}")
    return problems


def check_headers(boxes):
    problems = []
    for outer in (box for box in boxes if box.around):
        for inner in boxes:
            if inner is outer or not outer.rect.holds(inner.rect):
                continue
            if outer.header.meets(inner.rect):
                need = units(outer.header.bottom - outer.rect.y)
                problems.append(f"{inner.id} covers the name of {outer.id}: start it {need} below its top")
            elif min(inner.rect.x - outer.rect.x, inner.rect.y - outer.rect.y,
                     outer.rect.right - inner.rect.right, outer.rect.bottom - inner.rect.bottom) < UNIT / 4:
                problems.append(f"{inner.id} touches the border of {outer.id}: leave half a unit")
    return problems


# --- Finding a way for each arrow -------------------------------------------

def segments(path):
    return list(zip(path, path[1:]))


def is_flat(segment):
    return segment[0][1] == segment[1][1]


def strip(segment, by):
    """The area a line covers, this many pixels to each side."""
    (x1, y1), (x2, y2) = segment
    return Rect(min(x1, x2) - by, min(y1, y2) - by, abs(x1 - x2) + 2 * by, abs(y1 - y2) + 2 * by)


def tip(path):
    """The last bit of an arrow, where its head is and nothing should cross it."""
    (x1, y1), (x, y) = path[-2:]
    return (x - 25 * ((x > x1) - (x < x1)), y - 25 * ((y > y1) - (y < y1))), (x, y)


def borders(rect):
    corners = [(rect.x, rect.y), (rect.right, rect.y), (rect.right, rect.bottom), (rect.x, rect.bottom)]
    return segments(corners + corners[:1])


class Field:
    """What a step costs an arrow at every spot of the picture, along a row and down a column."""

    def __init__(self, width, height):
        self.columns, self.rows = math.ceil(width / STEP) + 1, math.ceil(height / STEP) + 1
        self.cost = tuple([1.0] * (self.columns * self.rows) for _ in range(2))
        self.no_turn = set()

    def spots(self, area):
        """The spots inside an area, without those on its edge."""
        left, right = max(0, math.floor(area.x / STEP) + 1), min(self.columns, math.ceil(area.right / STEP))
        top, bottom = max(0, math.floor(area.y / STEP) + 1), min(self.rows, math.ceil(area.bottom / STEP))
        for row in range(top, bottom):
            yield from range(row * self.columns + left, row * self.columns + right)

    def add(self, area, along, down):
        for spot in self.spots(area):
            self.cost[0][spot] += along
            self.cost[1][spot] += down

    def add_line(self, line, by, along_it, across_it):
        """Costs for running along a line and for crossing it."""
        self.add(strip(line, by), *((along_it, across_it) if is_flat(line) else (across_it, along_it)))

    def fence(self, area):
        """Keep the arrow inside an area."""
        width, height = self.columns * STEP, self.rows * STEP
        for outside in (Rect(-1, -1, area.x + 2, height + 2), Rect(area.right - 1, -1, width, height + 2),
                        Rect(-1, -1, width + 2, area.y + 2), Rect(-1, area.bottom - 1, width + 2, height)):
            self.add(outside, NEVER, NEVER)

    def point(self, spot):
        return spot % self.columns * STEP, spot // self.columns * STEP

    def step(self, spot, way):
        """The next spot that way, or None at the edge of the picture."""
        column, row = spot % self.columns + WAYS[way][0], spot // self.columns + WAYS[way][1]
        if 0 <= column < self.columns and 0 <= row < self.rows:
            return row * self.columns + column
        return None


def empty_field(arrow, boxes, width, height):
    """What the boxes alone cost this arrow."""
    ends = (arrow.source, arrow.target)
    found = Field(width, height)
    found.fence(Rect(0, 0, width, height))
    for box in boxes:
        if not box.around or box in ends:
            found.add(box.rect.grown(STEP), NEVER, NEVER)
            found.add(box.rect.grown(2 * STEP), NEAR_A_BOX, NEAR_A_BOX)
            continue
        found.add(box.header.grown(6), NEVER, NEVER)
        inside = [box.rect.holds(end.rect) for end in ends]
        if all(inside):
            # Leaving a network or a group and coming back would tell the reader something untrue.
            found.fence(box.rect)
        elif not any(inside):
            found.add(box.rect, THROUGH_A_STRANGER, THROUGH_A_STRANGER)
        for border in borders(box.rect):
            found.add_line(border, CLEAR, BESIDE_A_BORDER, 0)
            found.add_line(border, STEP / 2, NEVER, OVER_A_BORDER)
    return found


def field_with(empty, placed, lanes):
    """The same field with the arrows that are already there. Lanes break ties between equally good ways."""
    found = copy.copy(empty)
    found.cost, found.no_turn = tuple(list(costs) for costs in empty.cost), set()
    for axis, line, extra in lanes:
        spots = (range(line * found.columns, (line + 1) * found.columns) if axis == 0
                 else range(line, len(found.cost[1]), found.columns))
        for spot in spots:
            found.cost[axis][spot] += extra
    for other in placed:
        found.add(other.place.grown(APART), NEVER, NEVER)
        for line in segments(other.path):
            found.add_line(line, CLEAR, NEVER, 0)
            found.add_line(line, 1, 0, CROSSING)
            found.no_turn.update(found.spots(strip(line, CLEAR)))
        found.add_line(tip(other.path), 1, 0, NEVER)
    return found


def doors(rect, found):
    """Where an arrow can meet a box: the point on its side, the spot two steps out, the way out, and its cost."""
    for way, side in enumerate((rect.right, rect.bottom, rect.x, rect.y)):
        sideways = way % 2 == 0
        low, high = (rect.y, rect.bottom) if sideways else (rect.x, rect.right)
        first = math.ceil(side / STEP) + 1 if way < 2 else math.floor(side / STEP) - 1
        for place in range(math.ceil((low + 12) / STEP), math.floor((high - 12) / STEP) + 1):
            spot = place * found.columns + first if sideways else first * found.columns + place
            ahead = found.step(spot, way) if 0 <= spot < len(found.cost[0]) else None
            # An arrow that has to be crossed here would run right in front of this one's head.
            if ahead is not None and max(found.cost[way % 2][spot], found.cost[way % 2][ahead]) < CROSSING:
                point = (side, place * STEP) if sideways else (place * STEP, side)
                off_centre = abs(place * STEP - (low + high) / 2) / (high - low) * 2
                yield point, ahead, way, OFF_CENTRE * off_centre


def corners(points):
    kept = points[:1]
    for before, here, after in zip(points, points[1:], points[2:]):
        if (before[0] == here[0]) != (here[0] == after[0]):
            kept.append(here)
    return kept + points[-1:]


def ways(found, starts, ends, target):
    """Paths from a start to every end that can be reached, the best one first."""
    goals = {(spot, (way + 2) % 4): (point, cost) for point, spot, way, cost in ends}
    first = {(spot, way): point for point, spot, way, _ in starts}

    def entry(cost, spot, way, before):
        """What to look at next goes by the cost so far and the least that the rest can cost."""
        x, y = found.point(spot)
        away = max(target.x - x, 0, x - target.right), max(target.y - y, 0, y - target.bottom)
        least = max(0, sum(away) / STEP - 2) + (BEND if away[1 - way % 2] else 0)
        return cost + least, cost, spot, way, before

    came, queue = {}, [entry(cost, spot, way, ()) for _, spot, way, cost in starts]
    heapq.heapify(queue)
    while queue:
        _, cost, spot, way, before = heapq.heappop(queue)
        if way == ARRIVED:
            state, point = before
            points = [point]
            while state:
                points.append(found.point(state[0]))
                state, last = came[state], state
            yield corners((points + [first[last]])[::-1])
            continue
        if (spot, way) in came:
            continue
        came[spot, way] = before
        for turn in (0,) if spot in found.no_turn else (0, 1, 3):
            heading = (way + turn) % 4
            if (spot, heading) in goals:
                point, more = goals[spot, heading]
                total = cost + more + (BEND if turn else 0)
                heapq.heappush(queue, (total, total, spot, ARRIVED, ((spot, way), point)))
            ahead, total = found.step(spot, heading), cost
            if turn and ahead is not None:
                # Two bends right after each other look like a slip, so go straight for two steps.
                total += BEND + found.cost[heading % 2][ahead]
                ahead = found.step(ahead, heading)
            if ahead is None or (ahead, heading) in came:
                continue
            total += found.cost[heading % 2][ahead]
            if total < NEVER:
                heapq.heappush(queue, entry(total, ahead, heading, (spot, way)))


def place_label(path, label, boxes, placed):
    """A free place for the label beside the path, as its lines, their area and where they meet, or None."""
    taken = [box.header if box.around else box.rect.grown(3) for box in boxes]
    taken += [strip(border, 2) for box in boxes if box.around for border in borders(box.rect)]
    taken += [other.place for other in placed]
    taken += [strip(line, APART) for other in placed for line in segments(other.path)]
    taken += [strip(line, 3) for line in segments(path)]
    for segment in sorted(segments(path), key=lambda s: -strip(s, 0).w - strip(s, 0).h):
        area = strip(segment, 0)
        for room in (area.w - 12, WIDEST_LABEL) if is_flat(segment) else (150, 90):
            room = max(room, *map(text_width, label.split()))
            lines = wrap(label, room)
            width, height = max(text_width(line) for line in lines), len(lines) * LINE
            if width > room + 0.5 or len(lines) > 3:
                continue
            for part in (0.5, 0.35, 0.65, 0.2, 0.8):
                if is_flat(segment):
                    x = area.x + area.w * part - width / 2
                    places = [(x, area.y - height - 5, 0.5), (x, area.y + 5, 0.5)]
                else:
                    y = area.y + area.h * part - height / 2
                    places = [(area.x + 9, y, 0), (area.x - 9 - width, y, 1)]
                for x, y, ranged in places:
                    place = Rect(x, y, width, height)
                    if x >= 4 and y >= 4 and not any(place.meets(other) for other in taken):
                        return lines, place, ranged
    return None


def price(path, cost):
    """What a path costs at the spots it runs over, with its bends."""
    total = BEND * (len(path) - 2)
    for (x1, y1), (x2, y2) in segments(path):
        steps = max(1, round((abs(x1 - x2) + abs(y1 - y2)) / STEP))
        for number in range(1, steps):
            total += cost(x1 + (x2 - x1) * number / steps, y1 + (y2 - y1) * number / steps, y1 == y2)
    return total


def draw_arrow(arrow, found, boxes, placed):
    """Give the arrow the best way that has room for its label. Return its cost and the cost of the direct way."""
    starts, ends = list(doors(arrow.source.rect, found)), list(doors(arrow.target.rect, found))
    along, down = (list(costs) for costs in found.cost)

    def cost(x, y, flat):
        return (along if flat else down)[round(y / STEP) * found.columns + round(x / STEP)]

    direct, best = NEVER, (NEVER,)
    for _ in range(TRIES):
        first = None
        for path in islice(ways(found, starts, ends, arrow.target.rect), 12):
            first = first or path
            labelled = place_label(path, arrow.label, boxes, placed)
            if labelled:
                best = min(best, (price(path, cost), path, labelled), key=lambda way: way[0])
                break
        if not first:
            break
        direct = min(direct, price(first, cost))
        if best[0] < direct + BEND:
            break
        # The next best paths are mostly twins of these, so make this way dearer and look again.
        for line in segments(first):
            found.add_line(line, 1, 1, 0)
    if best[0] < NEVER:
        _, arrow.path, (arrow.lines, arrow.place, arrow.ranged) = best
    return best[0], direct


def route(arrows, boxes):
    """Draw every arrow. The first ones take the best places, so try several orders and keep the best picture."""
    width, height = max(box.rect.right for box in boxes) + START, max(box.rect.bottom for box in boxes) + START
    empty = {arrow: empty_field(arrow, boxes, width, height) for arrow in arrows}
    alone = {arrow: draw_arrow(arrow, field_with(empty[arrow], [], []), boxes, [])[0] for arrow in arrows}

    def distance(arrow):
        a, b = arrow.source.rect, arrow.target.rect
        return abs(a.x + a.w / 2 - b.x - b.w / 2) + abs(a.y + a.h / 2 - b.y - b.h / 2)

    # The same numbers every time, so that a spec always gives the same picture.
    dice = random.Random(1)
    order, lanes, best = sorted(arrows, key=distance), [], None
    for _ in range(PICTURES):
        placed, costs = [], {}
        for arrow in order:
            costs[arrow] = draw_arrow(arrow, field_with(empty[arrow], placed, lanes), boxes, placed)
            if costs[arrow][0] == NEVER:
                break
            placed.append(arrow)
        missing = len(arrows) - len(placed)
        total = sum(costs[arrow][0] for arrow in placed)
        if best is None or (missing, total) < best[0]:
            best = (missing, total), costs, {arrow: copy.copy(arrow) for arrow in placed}, lanes
        if not missing and total <= sum(alone.values()) + 1:
            break
        # Whoever had to give way the most goes first next time.
        worst = max(costs, key=lambda arrow: costs[arrow][0] - alone[arrow])
        order.remove(worst)
        order.insert(0, worst)
        size = empty[worst].rows, empty[worst].columns
        lanes = [(axis, line, dice.uniform(0, 0.1)) for axis in (0, 1) for line in range(size[axis])]
    (missing, _), costs, drawn, lanes = best
    for arrow, state in drawn.items():
        vars(arrow).update(vars(state))
    if missing:
        failed = next(arrow for arrow in costs if costs[arrow][0] == NEVER)

        def fits(others):
            return draw_arrow(failed, field_with(empty[failed], others, lanes), boxes, others)[0] < NEVER

        return [f"{failed} {why_not(failed, costs[failed][1] < NEVER, boxes, list(drawn), fits)}"], []
    warnings = [f"{arrow} takes a detour, because the direct way has no room for its label: {room_for(arrow)}"
                for arrow in arrows if costs[arrow][0] >= costs[arrow][1] + BEND]
    warnings += [f"{arrow} crosses the border of {box.id} without need, as if it had to pass through: "
                 "leave a way around it, or move a box" for arrow in arrows for box in crossed(arrow, boxes)]
    return [], warnings


def crossed(arrow, boxes):
    """The networks and groups whose border an arrow crosses more often than it has to."""
    ends = (arrow.source, arrow.target)
    for box in boxes:
        if box.around and box not in ends:
            times = sum(is_flat(line) != is_flat(border) and strip(line, 0.1).meets(strip(border, 0.1))
                        for line in segments(arrow.path) for border in borders(box.rect))
            if times > (box.rect.holds(ends[0].rect) != box.rect.holds(ends[1].rect)):
                yield box


def room_for(arrow):
    return (f"leave about {units(min(text_width(arrow.label), WIDEST_LABEL) + 20)} free between the two, "
            "with no border or other arrow in them, or shorten it")


def why_not(failed, has_way, boxes, drawn, fits):
    """What keeps an arrow from being drawn, and what to do about it."""
    if fits([]):
        blocker = next((other for other in drawn if fits([one for one in drawn if one is not other])), "other arrows")
        return f"finds no place, because of {blocker}: make their boxes larger or move them, so that both have room"
    if has_way:
        return f"has no room for its label: {room_for(failed)}"
    shared = [box for box in boxes if box.around and box.rect.holds(failed.source.rect) and box.rect.holds(failed.target.rect)]
    inside = f" inside {min(shared, key=lambda box: box.rect.w * box.rect.h).id}, which it can't leave" if shared else ""
    return f"finds no way{inside}: move what is between the two"


# --- Icons ------------------------------------------------------------------

def fetch(url, limit):
    with urllib.request.urlopen(url, timeout=20) as answer:
        data = answer.read(limit + 1)
    if len(data) > limit:
        raise ValueError("it is too large")
    return data


def find_icons(words):
    def plain(text):
        return re.sub(r"[^a-z0-9]", "", text.lower())

    found = []
    for prefix, (_, listing) in ICON_SETS.items():
        names = re.findall(r'"(?:path|name)": ?"(?:/icons/)?([^"]+)\.svg"', fetch(listing, LIST_LIMIT).decode("utf-8"))
        found += [f"{prefix}:{name}" for name in names if all(plain(word) in plain(prefix + name) for word in words)]
    return sorted(found, key=len)


def check_icon(data):
    """The media type of an icon that is safe to embed; raises ValueError for any other file."""
    if data.startswith(b"\x89PNG"):
        return "image/png"
    if re.search(rb"<!(?:DOCTYPE|ENTITY)", data, re.IGNORECASE):
        raise ValueError("it declares a document type")
    try:
        root = ElementTree.fromstring(data)
    except ElementTree.ParseError:
        raise ValueError("it is neither an SVG nor a PNG") from None
    if not root.tag.endswith("}svg"):
        raise ValueError("it is neither an SVG nor a PNG")
    for element in root.iter():
        tag = str(element.tag).rsplit("}", 1)[-1].lower()
        if tag in ("script", "foreignobject"):
            raise ValueError(f"it holds a <{tag}>")
        for name, value in element.attrib.items():
            name = name.rsplit("}", 1)[-1].lower()
            if name.startswith("on") or name == "href" and not value.startswith(("#", "data:")):
                raise ValueError("it runs code or loads another file")
    return "image/svg+xml"


def load_icon(name, folder):
    prefix, _, rest = name.partition(":")
    if prefix in ICON_SETS:
        if not re.fullmatch(r"[\w-]+(/[\w-]+)*", rest):
            raise ValueError("that is not an icon's name")
        data = fetch(ICON_SETS[prefix][0].format(rest), ICON_LIMIT)
    elif PureWindowsPath(name).anchor or ".." in PureWindowsPath(name).parts:
        # Such a name can point anywhere, on Windows even at another computer.
        raise ValueError("an icon of your own lies beside the spec")
    else:
        data = (folder / name).read_bytes()
    return f"data:{check_icon(data)};base64,{base64.b64encode(data).decode()}"


def icon_names(boxes):
    names = [box.icon for box in boxes] + [item.get("icon") for box in boxes for item in box.items]
    return list(dict.fromkeys(filter(None, names)))


def icons_in(svg):
    """The published icons that a picture already carries, so that drawing it again needs no network."""
    found = {}
    for name, kind, data in re.findall(r'<image data-icon="([^"]*)" href="data:([^;"]*);base64,([^"]*)"', svg):
        try:
            if check_icon(base64.b64decode(data, validate=True)) == kind and name.partition(":")[0] in ICON_SETS:
                found[name] = f"data:{kind};base64,{data}"
        except (ValueError, binascii.Error):
            continue
    return found


def collect_icons(names, folder, carried, offline):
    """The icons by name, and a warning for each one that is missing."""
    icons, warnings = {}, []
    for name in names:
        try:
            if escape(name) in carried:
                icons[name] = carried[escape(name)]
            elif not offline or name.partition(":")[0] not in ICON_SETS:
                icons[name] = load_icon(name, folder)
        except (OSError, ValueError, HTTPException) as reason:
            warnings.append(f"drawn without the icon {name} ({reason}): --find-icon lists the names")
    return icons, warnings


# --- The picture ------------------------------------------------------------

def number(value):
    return f"{value:.1f}".rstrip("0").rstrip(".")


def svg_box(box, icons):
    style = "box" + " ours" * box.ours + " around" * box.around + " new" * box.new
    rect = box.rect
    yield (f'<rect class="{style}" x="{number(rect.x)}" y="{number(rect.y)}" width="{number(rect.w)}" '
           f'height="{number(rect.h)}" rx="8"/>')
    for name, x, y, size in box.images:
        yield (f'<image data-icon="{escape(name)}" href="{icons[name]}" x="{number(x)}" y="{number(y)}" '
               f'width="{size}" height="{size}"/>')
    for line, x, y, style in box.texts:
        shown = f' class="{style}"' if style else ""
        yield f'<text x="{number(x)}" y="{number(y)}"{shown}>{escape(line)}</text>'


def svg_arrow(arrow):
    (x1, y1), (x, y) = arrow.path[-2:]
    dx, dy = (x > x1) - (x < x1), (y > y1) - (y < y1)
    line = arrow.path[:-1] + [(x - 8 * dx, y - 8 * dy)]
    points = "L".join(f"{number(a)} {number(b)}" for a, b in line)
    yield f'<path class="line{" open" * arrow.undecided}" d="M{points}"/>'
    back = (x - 13 * dx, y - 13 * dy)
    yield (f'<path class="head" d="M{number(x)} {number(y)}L{number(back[0] + 6 * dy)} {number(back[1] + 6 * dx)}'
           f'L{number(back[0] - 6 * dy)} {number(back[1] - 6 * dx)}z"/>')
    for index, words in enumerate(arrow.lines):
        left = arrow.place.x + (arrow.place.w - text_width(words)) * arrow.ranged
        yield (f'<text x="{number(left)}" y="{number(arrow.place.y + FONT - 1 + index * LINE)}" '
               f'class="m">{escape(words)}</text>')


def key_entries(boxes, arrows):
    if any(box.ours for box in boxes):
        yield '<rect class="box ours" x="{x}" y="{y}" width="24" height="14" rx="3"/>', "ours"
    new = [box for box in boxes if box.new]
    if new:
        look = " ours" * all(box.ours for box in new)
        yield f'<rect class="box{look} new" x="{{x}}" y="{{y}}" width="24" height="14" rx="3"/>', "new"
    if any(arrow.undecided for arrow in arrows):
        yield '<path class="line open" d="M{x} {middle}h24"/>', "not decided yet"


def picture(title, boxes, arrows, icons):
    areas = [box.rect for box in boxes] + [arrow.place for arrow in arrows]
    areas += [Rect(x, y, 0, 0) for arrow in arrows for x, y in arrow.path]
    left, top = min(area.x for area in areas) - MARGIN, min(area.y for area in areas) - MARGIN
    right, bottom = max(area.right for area in areas) + MARGIN, max(area.bottom for area in areas) + MARGIN
    out = [line for box in sorted(boxes, key=lambda b: -b.rect.w * b.rect.h) for line in svg_box(box, icons)]
    out += [line for arrow in arrows for line in svg_arrow(arrow)]
    x, y, key = left + MARGIN, bottom - 4, list(key_entries(boxes, arrows))
    for shape, meaning in key:
        out.append(shape.format(x=number(x), y=number(y), middle=number(y + 7)))
        out.append(f'<text x="{number(x + 32)}" y="{number(y + 12)}" class="m">{meaning}</text>')
        x += 32 + text_width(meaning) + 24
        right, bottom = max(right, x - 24 + MARGIN), y + 14 + MARGIN
    width, height = number(right - left), number(bottom - top)
    return "\n".join([
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" '
        f'viewBox="{number(left)} {number(top)} {width} {height}" role="img" aria-labelledby="title">',
        f'<title id="title">{escape(title)}</title>',
        f"<style>{STYLE}</style>",
        f'<rect x="{number(left)}" y="{number(top)}" width="{width}" height="{height}" fill="#f6f8fb"/>',
        *out, "</svg>", ""])


def draw(boxes, arrows, problems, title, icons):
    """The SVG, or an empty one when there are problems, with all the problems and warnings."""
    problems = problems + check_places(boxes)
    for box in boxes:
        problems += lay_out(box, icons)
    problems += check_headers(boxes)
    if problems:
        return "", problems, []
    problems, warnings = route(arrows, boxes)
    return ("" if problems else picture(title, boxes, arrows, icons)), problems, warnings


def mark(svg):
    """What a PNG says about the SVG that it was drawn from, as a chunk of the PNG."""
    chunk = b"tEXtSource\0" + hashlib.sha256(svg.encode("utf-8")).hexdigest().encode()
    return struct.pack(">I", len(chunk) - 4) + chunk + struct.pack(">I", zlib.crc32(chunk))


def find_browser():
    names = ("chrome", "google-chrome", "chromium", "chromium-browser", "msedge", "microsoft-edge")
    installed = [shutil.which(name) for name in names] + [
        "C:/Program Files/Google/Chrome/Application/chrome.exe",
        "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe",
        "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
        "/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge"]
    return next((path for path in installed if path and Path(path).exists()), None)


def ends_png(file):
    """Whether a PNG is there and complete."""
    try:
        return file.read_bytes().endswith(PNG_END)
    except OSError:
        return False


def run_until_drawn(command, drawn, log):
    """Run a program until it has written the picture. A busy computer may take minutes to end a browser after that."""
    with log.open("wb") as said:
        process = subprocess.Popen(command, stdin=subprocess.DEVNULL, stdout=said, stderr=said,
                                   start_new_session=os.name != "nt")
        late = time.monotonic() + PATIENCE
        while process.poll() is None and not ends_png(drawn) and time.monotonic() < late:
            time.sleep(0.05)
        if process.poll() is None:
            # Ending only the program itself would leave its helpers running.
            if os.name == "nt":
                subprocess.run(["taskkill", "/T", "/F", "/PID", str(process.pid)], capture_output=True, check=False)
            else:
                os.killpg(process.pid, signal.SIGKILL)
            try:
                process.wait(2)
            except subprocess.TimeoutExpired:
                pass


def write_png(source, target):
    """Draw an SVG file as a PNG at twice its size with whatever is installed. Return what went wrong, if anything."""
    svg = source.read_text(encoding="utf-8")
    width, height = (math.ceil(float(size)) for size in re.search(r'width="([\d.]+)" height="([\d.]+)"', svg).groups())
    converter, browser = shutil.which("rsvg-convert"), find_browser()
    if not converter and not browser:
        return "install Chrome, Edge or rsvg-convert"
    folder = Path(tempfile.mkdtemp())
    try:
        drawn, log = (folder / "drawn.png").resolve(), folder / "said.txt"
        command = [converter, "-z", "2", "-o", str(drawn), str(source)] if converter else [
            browser, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--user-data-dir={folder / 'profile'}",
            "--force-device-scale-factor=2", f"--window-size={width},{height}", f"--screenshot={drawn}",
            source.resolve().as_uri()]
        name = Path(command[0]).name
        try:
            run_until_drawn(command, drawn, log)
        except OSError as reason:
            return f"{name} did not start: {reason}"
        if not ends_png(drawn):
            said = log.read_text(encoding="utf-8", errors="replace").strip().splitlines()
            return f"{name} drew nothing" + (f": {said[-1][:200]}" if said else "")
        data = drawn.read_bytes()
    finally:
        # A browser that is still ending may hold on to a file of its profile.
        shutil.rmtree(folder, ignore_errors=True)
    target.write_bytes(data[:-len(PNG_END)] + mark(svg) + PNG_END)
    return None


# --- Command ----------------------------------------------------------------

def parse_arguments():
    parser = argparse.ArgumentParser(description="Draw a cloud architecture picture from a JSON description.")
    parser.add_argument("spec", type=Path, nargs="?", metavar="SPEC.json")
    parser.add_argument("--out", type=Path, metavar="FILE.svg", help="where to write it (default: beside the spec)")
    parser.add_argument("--png", action="store_true", help="also write a PNG beside the SVG")
    parser.add_argument("--check", action="store_true", help="only report whether the SVG still matches the spec")
    parser.add_argument("--find-icon", nargs="+", metavar="WORD", help="list the icons whose names hold every word")
    args = parser.parse_args()
    if bool(args.spec) == bool(args.find_icon):
        parser.error("give either a spec or --find-icon")
    if args.out and args.out.suffix.lower() != ".svg":
        parser.error("--out names the SVG file; --png writes a PNG beside it")
    return args


def main():
    # A Windows console or pipe may default to cp1252.
    for stream in (sys.stdout, sys.stderr):
        stream.reconfigure(encoding="utf-8", errors="backslashreplace")
    args = parse_arguments()
    if args.find_icon:
        try:
            names = find_icons(args.find_icon)
        except (OSError, ValueError, HTTPException) as reason:
            print(f"error: the icon lists can't be read: {reason}", file=sys.stderr)
            return 2
        print("\n".join(names[:20]) or "no icon has all of these words in its name: try fewer, and write abbreviations out")
        if len(names) > 20:
            print(f"and {len(names) - 20} more: add a word")
        return 0
    target = args.out or args.spec.with_suffix(".svg")
    try:
        spec = json.loads(args.spec.read_text(encoding="utf-8-sig"))
        before = target.read_text(encoding="utf-8") if target.exists() else ""
        boxes, arrows, problems = read_spec(spec)
    except (OSError, ValueError, Unusable) as reason:
        print(f"error: {args.spec}: {reason}", file=sys.stderr)
        return 2
    # A check fetches nothing: an icon that the picture doesn't have yet makes it out of date anyway.
    names, png = icon_names(boxes), target.with_suffix(".png")
    icons, warnings = collect_icons(names, args.spec.parent, icons_in(before), args.check)
    svg, problems, more = draw(boxes, arrows, problems, text_of(spec, "title"), icons)
    for warning in warnings + more:
        print(f"warning: {warning}")
    for item in problems:
        print(f"error: {item}")
    if problems:
        return 1
    if args.check:
        stale = [target] if svg != before or len(icons) < len(names) else []
        if png.exists() and mark(svg) not in png.read_bytes():
            stale.append(png)
        for file in stale or [target]:
            print(f"{file}: {'is out of date, draw it again' if stale else 'matches its spec'}")
        return 1 if stale else 0
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_bytes(svg.encode("utf-8"))
    print(f"drew {target}")
    # A PNG that is there already would show the old picture.
    if args.png or png.exists():
        failure = write_png(target, png)
        if failure:
            print(f"error: {png} was not drawn: {failure}")
            return 1
        print(f"drew {png}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
