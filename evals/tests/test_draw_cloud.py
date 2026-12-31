"""What draw_cloud.py does on the inside: finding ways, fetching icons and drawing PNG files.

draw-cloud.test.mjs runs this. Nothing here touches the network or a browser.
"""

import random
import subprocess
import sys
import tempfile
import time
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "skills/diagrams/scripts"))
import draw_cloud as cloud  # noqa: E402

LABELS = ("HTTPS", "SQL", "reads files", "company sign-in", "upload, each with its own identity", "events")
LAYOUTS = 25
PNG = b"\x89PNG\r\n\x1a\n" + b"pixels" + b"\x00\x00\x00\x00IEND\xaeB`\x82"
# Stand-ins for a browser.
DRAWS_AND_STAYS = f"""
import sys, time
[target] = [part.split("=", 1)[1] for part in sys.argv if part.startswith("--screenshot=")]
open(target, "wb").write({PNG!r})
time.sleep(60)
"""
STAYS_WITHOUT_DRAWING = "import time; time.sleep(60)"
FAILS = "import sys; sys.exit('no space left')"


def layout(seed):
    """One or two networks, each with boxes and maybe a group inside, and arrows between random boxes."""
    pick = random.Random(seed)
    boxes, arrows, top = [], [], 0
    for network in range(pick.choice((1, 2, 2, 3))):
        height, grouped = pick.choice((6, 8.5)), pick.random() < 0.6
        boxes.append({"id": f"network{network}", "at": [0, top, 24, height], "label": "Network", "note": "private"})
        if grouped:
            boxes.append({"id": f"group{network}", "at": [8.5, top + 1.25, 15, height - 1.75], "label": "rg-test"})
        columns = (0.5, 9, 14.5, 19.5) if grouped else (0.5, 6.5, 12.5, 18.5)
        places = [(x, top + y) for x in columns for y in (2.75, 5.25) if y + 1.75 < height - 0.75]
        for number, (x, y) in enumerate(pick.sample(places, pick.randint(2, len(places)))):
            at = [x + pick.choice((0, 0.1, 0.2)), y, pick.choice((3, 3.1, 3.25)), pick.choice((1.6, 1.75))]
            boxes.append({"id": f"box{network}{number}", "at": at, "label": "API", "note": "orders"})
        top += height + pick.choice((1, 2))
    names = [box["id"] for box in boxes if box["id"].startswith("box")]
    pairs = [(a, b) for a in names for b in names if a != b]
    for source, target in pick.sample(pairs, min(len(pairs), pick.randint(1, 9))):
        arrows.append({"from": source, "to": target, "label": pick.choice(LABELS)})
    return {"title": "A test", "boxes": boxes, "arrows": arrows}


def draw(spec):
    boxes, arrows, problems = cloud.read_spec(spec)
    svg, problems, warnings = cloud.draw(boxes, arrows, problems, "A test", {})
    return boxes, arrows, svg, problems, warnings


def broken_rules(boxes, arrows, warnings):
    """Everything in a picture that a reader would trip over."""
    for arrow in arrows:
        lines, ends = cloud.segments(arrow.path), (arrow.source, arrow.target)
        if any(cloud.strip(line, 0).w + cloud.strip(line, 0).h < 15 for line in lines):
            yield f"{arrow} has a kink"
        for box in boxes:
            for border in cloud.borders(box.rect):
                if any(cloud.is_flat(line) == cloud.is_flat(border)
                       and cloud.strip(line, 2).meets(cloud.strip(border, 2)) for line in lines):
                    yield f"{arrow} runs along the border of {box.id}"
            solid = box.header if box.around else box.rect.grown(-1)
            if any(solid.meets(cloud.strip(line, 0.5)) for line in lines):
                yield f"{arrow} runs through {box.id}"
            if (box.header if box.around else box.rect).meets(arrow.place):
                yield f"the label of {arrow} lies on {box.id}"
            if box.around and box not in ends:
                inside = [box.rect.grown(-1).holds(cloud.Rect(x, y, 0, 0)) for x, y in points_on(arrow.path)]
                crossings = sum(before != after for before, after in zip(inside, inside[1:]))
                needed = sum(box.rect.holds(end.rect) for end in ends) % 2
                said = any(str(arrow) in warning and f"border of {box.id}" in warning for warning in warnings)
                if crossings > needed and not said:
                    yield f"{arrow} passes through {box.id}, and nothing says so"
        for other in arrows:
            if any(other.place.meets(cloud.strip(line, 1)) for line in lines):
                yield f"{arrow} runs through the label of {other}"
            if other is arrow:
                continue
            if other.place.meets(arrow.place):
                yield f"the labels of {arrow} and {other} overlap"
            theirs = cloud.segments(other.path)
            if any(cloud.strip(cloud.tip(arrow.path), 1).meets(cloud.strip(line, 1)) for line in theirs):
                yield f"{other} crosses {arrow} right before its head"
            if any(cloud.is_flat(a) == cloud.is_flat(b) and cloud.strip(a, 4).meets(cloud.strip(b, 4))
                   for a in lines for b in theirs):
                yield f"{arrow} and {other} run on top of each other"


def points_on(path):
    for (x1, y1), (x2, y2) in cloud.segments(path):
        steps = int((abs(x1 - x2) + abs(y1 - y2)) / 5)
        yield from ((x1 + (x2 - x1) * n / steps, y1 + (y2 - y1) * n / steps) for n in range(steps + 1))


class Ways(unittest.TestCase):
    def test_no_random_layout_breaks_a_rule(self):
        drawn = 0
        for seed in range(LAYOUTS):
            boxes, arrows, svg, _, warnings = draw(layout(seed))
            if svg:
                drawn += 1
                with self.subTest(layout=seed):
                    self.assertEqual([], list(broken_rules(boxes, arrows, warnings)))
        # A script that refuses every layout breaks no rule either.
        self.assertGreater(drawn, LAYOUTS * 0.8)

    def test_an_arrow_goes_around_a_network_that_neither_end_is_in(self):
        box = {"label": "x", "note": "y"}
        boxes, arrows, svg, problems, warnings = draw({"title": "A test", "arrows": [{"from": "a", "to": "b", "label": "mail"}], "boxes": [
            {"id": "a", "at": [2, 0, 4, 2], **box}, {"id": "closed", "at": [0, 4, 8, 5], "label": "Closed"},
            {"id": "inner", "at": [2, 6, 4, 2], **box}, {"id": "b", "at": [2, 11, 4, 2], **box}]})
        self.assertTrue(svg, problems)
        self.assertEqual([], warnings + list(broken_rules(boxes, arrows, [])))


class Icons(unittest.TestCase):
    LISTS = {"azure": b'{"tree": [{"path": "storage/Storage_Accounts.svg"}, {"path": "web/readme.md"}]}',
             "aws": b'{"files": [{"name": "/icons/architecture-service/AmazonSimpleStorageService.svg"}]}'}

    def fetch(self, url, _limit):
        self.fetched = url
        listing = next((prefix for prefix, (_, address) in cloud.ICON_SETS.items() if address == url), None)
        return self.LISTS[listing] if listing else PNG

    def test_a_search_covers_both_sets_and_wants_every_word(self):
        with mock.patch.object(cloud, "fetch", self.fetch):
            self.assertEqual(["azure:storage/Storage_Accounts", "aws:architecture-service/AmazonSimpleStorageService"],
                             cloud.find_icons(["STORAGE"]))
            self.assertEqual(["azure:storage/Storage_Accounts"], cloud.find_icons(["azure", "storage", "account"]))
            self.assertEqual([], cloud.find_icons(["storage", "queue"]))

    def test_a_published_icon_is_fetched_by_its_name_only(self):
        with mock.patch.object(cloud, "fetch", self.fetch):
            self.assertTrue(cloud.load_icon("aws:resource/AWSLambda", Path(".")).startswith("data:image/png;base64,"))
            self.assertEqual("https://cdn.jsdelivr.net/npm/aws-icons@3.3.0/icons/resource/AWSLambda.svg", self.fetched)
            for name in ("aws:../../other@1.0.0/x", "azure:storage/x?token=1", "azure:"):
                with self.subTest(name), self.assertRaises(ValueError):
                    cloud.load_icon(name, Path("."))


class Pictures(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.svg, self.png = Path(folder.name, "a.svg"), Path(folder.name, "a.png")
        self.svg.write_text('<svg width="10" height="10"/>', encoding="utf-8")
        self.png.write_bytes(b"the old picture")

    def write(self, browser):
        start = subprocess.Popen

        def launch(command, **options):
            return start([sys.executable, "-c", browser, *command[1:]] if command[0] == "chrome" else command, **options)

        with mock.patch.object(cloud, "find_browser", lambda: "chrome"), mock.patch.object(cloud.shutil, "which", lambda _: None), \
                mock.patch.object(cloud.subprocess, "Popen", launch):
            return cloud.write_png(self.svg, self.png)

    def test_a_png_is_taken_as_soon_as_it_is_drawn_and_names_its_svg(self):
        begin = time.monotonic()
        self.assertIsNone(self.write(DRAWS_AND_STAYS))
        self.assertLess(time.monotonic() - begin, 30)
        self.assertEqual(PNG[:-12] + cloud.mark(self.svg.read_text(encoding="utf-8")) + PNG[-12:], self.png.read_bytes())

    def test_a_browser_that_draws_nothing_is_named_and_the_old_png_stays(self):
        self.assertEqual("chrome drew nothing: no space left", self.write(FAILS))
        with mock.patch.object(cloud, "PATIENCE", 1):
            self.assertEqual("chrome drew nothing", self.write(STAYS_WITHOUT_DRAWING))
        self.assertEqual(b"the old picture", self.png.read_bytes())

    def test_wide_characters_get_their_full_width(self):
        self.assertAlmostEqual(4 * cloud.FONT, cloud.text_width("注文履歴"))


if __name__ == "__main__":
    unittest.main()
