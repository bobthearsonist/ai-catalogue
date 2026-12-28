"""Run with: python -m unittest discover -s tests"""
import contextlib
import io
import json
import pathlib
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

SCRIPTS = pathlib.Path(__file__).resolve().parent.parent / "scripts"
sys.path.insert(0, str(SCRIPTS))
import board  # noqa: E402
import model  # noqa: E402
import page  # noqa: E402
import sources  # noqa: E402

PR, PR2, WI = "ado:pr/1", "ado:pr/2", "ado:wi/9"


def fact(status, **more):
    return {"status": status, "state": status, "title": "t", **more}


def make(**sections):
    return {"title": "Test", **{s: [] for s in model.SECTIONS}, **sections}


class RefStatus(unittest.TestCase):
    def check(self, expected, **facts):
        names = {"pr": PR, "pr2": PR2, "wi": WI}
        got, _ = model.from_refs([names[k] for k in facts], {names[k]: fact(v) for k, v in facts.items() if v})
        self.assertEqual(got, expected, facts)

    def test_combinations(self):
        self.check("done", pr="done")
        self.check("done", pr="done", wi="done")
        self.check("active", pr="done", wi="todo")      # merged, but its ticket was never moved
        self.check("active", pr="done", wi="active")
        self.check("review", pr="done", wi="review")    # merged and awaiting QA isn't done
        self.check("review", pr="review", wi="active")
        self.check("active", pr="active", wi="todo")    # a draft means work has started
        self.check("active", pr="review", pr2="active")
        self.check("todo", wi="todo")
        self.check("todo", pr="dropped")                # abandoned pull request: the work is still undone
        self.check("done", pr="dropped", pr2="done")
        self.check("dropped", wi="dropped")
        self.check("unknown", pr=None)
        self.check("unknown", pr="done", wi=None)       # never call it done on a state nobody read


class Rules(unittest.TestCase):
    def test_status_cannot_be_typed_over_a_ref(self):
        data = make(items=[{"id": "A", "title": "a", "refs": [PR], "status": "done", "why": "trust me"}])
        self.assertIn("read from its refs", model.problems(data)[0])

    def test_blocked_needs_a_reason_and_never_hides_a_merge(self):
        item = {"id": "A", "title": "a", "refs": [PR], "status": "blocked"}
        self.assertIn("needs a why", model.problems(make(items=[item]))[0])
        item["why"] = "vendor"
        data = make(items=[item], read={PR: fact("active")})
        self.assertEqual(model.problems(data), [])
        self.assertEqual(model.compute(data)["status"]["A"], "blocked")
        data["read"][PR] = fact("done")
        self.assertEqual(model.compute(data)["status"]["A"], "done")

    def test_finished_work_whose_ticket_never_moved_shows_as_review_at_most(self):
        item = {"id": "A", "title": "a", "refs": [WI], "status": "review"}
        data = make(items=[item], read={WI: fact("todo")})
        self.assertIn("needs a why", model.problems(data)[0])
        item["why"] = "ran clean on 22 Dec"
        self.assertEqual(model.problems(data), [])
        status = model.compute(data)["status"]
        self.assertEqual(status["A"], "review")
        self.assertEqual(model.lagging(data, status), [("A", "review", WI, "todo")])
        self.assertIn("ran clean on 22 Dec", page.render(data))
        data["read"][WI] = fact("done")
        status = model.compute(data)["status"]
        self.assertEqual((status["A"], model.lagging(data, status)), ("done", []))

    def test_bad_data_is_named(self):
        cases = [
            (make(items=[{"id": "A", "title": "a"}, {"id": "A", "title": "b"}]), "already used"),
            (make(items=[{"id": "A", "title": "a", "needs": ["B"]}]), "doesn't exist"),
            (make(items=[{"id": "A", "title": "a", "piece": "P"}]), "doesn't exist"),
            (make(items=[{"id": "A", "title": "a", "colour": "red"}]), "unknown field"),
            (make(items=[{"id": "A", "title": "a", "status": "finished"}]), "isn't one of"),
            (make(items=[{"id": "A", "title": "a", "refs": ["PR 12"]}]), "isn't a ref"),
            (make(items=[{"id": "A", "title": "a", "needs": "B"}]), "list of strings"),
            (make(items=[{"id": "A", "title": "a", "needs": ["B"]}, {"id": "B", "title": "b", "needs": ["A"]}]), "loop"),
            (make(asks=[{"id": "Q", "question": "q", "links": ["javascript:alert(1)"]}]), "isn't a link"),
        ]
        for data, words in cases:
            with self.subTest(words):
                self.assertIn(words, " ".join(model.problems(data)))

    def test_piece_status_follows_its_items(self):
        def piece(*statuses, **extra):
            data = make(pieces=[{"id": "P", "name": "p", **extra}],
                        items=[{"id": f"I{n}", "title": "i", "piece": "P", "status": s, "why": "x"}
                               for n, s in enumerate(statuses)], read={WI: fact("review")})
            self.assertEqual(model.problems(data), [])
            return model.compute(data)["status"]["P"]

        self.assertEqual(piece("done", "done"), "done")
        self.assertEqual(piece("done", "parked"), "done")
        self.assertEqual(piece("done", "todo"), "active")
        self.assertEqual(piece("todo", "blocked"), "blocked")
        self.assertEqual(piece("active", "blocked"), "active")
        self.assertEqual(piece("done", refs=[WI]), "review")  # every item landed; its own ticket awaits QA
        self.assertEqual(piece(), "todo")


    def test_an_item_with_nothing_of_its_own_follows_its_piece(self):
        data = make(pieces=[{"id": "P", "name": "p", "refs": [PR]}],
                    items=[{"id": "A", "title": "a", "piece": "P"},
                           {"id": "B", "title": "b", "piece": "P", "refs": [PR2]}],
                    read={PR: fact("done"), PR2: fact("active")})
        self.assertEqual(model.compute(data)["status"], {"A": "done", "B": "active", "P": "active"})


class Placement(unittest.TestCase):
    data = make(
        pieces=[{"id": "P1", "name": "one"}, {"id": "P2", "name": "two"}, {"id": "P3", "name": "three", "later": True}],
        items=[{"id": "base", "title": "b"}, {"id": "mid", "title": "m", "needs": ["base"]},
               {"id": "late", "title": "l"}, {"id": "loose", "title": "x"},
               {"id": "one", "title": "1", "piece": "P1"},
               {"id": "two", "title": "2", "piece": "P2", "needs": ["mid", "Q"]},
               {"id": "three", "title": "3", "piece": "P3", "needs": ["late", "base"]}],
        asks=[{"id": "Q", "question": "q"}])

    def test_shared_work_sits_over_the_first_piece_that_needs_it(self):
        c = model.compute(self.data)
        self.assertEqual(c["over"], {"base": "P2", "mid": "P2", "late": "P3"})
        self.assertNotIn("loose", c["over"])

    def test_holds_follow_the_whole_chain(self):
        c = model.compute(self.data)
        self.assertEqual(set(c["holds"]["base"]), {"mid", "two", "three"})
        self.assertEqual(c["holds"]["Q"], ["two"])

    def test_ready_leaves_out_waiting_and_later_work(self):
        self.assertEqual(model.compute(self.data)["ready"], ["base", "loose", "one"])


class PageOutput(unittest.TestCase):
    def test_evidence_for_typed_done_is_visible(self):
        out = page.render(make(items=[{"id": "A", "title": "a", "status": "done", "why": "Sam says so"}]))
        self.assertIn('<div class="why">Sam says so</div>', out)

    def test_text_is_escaped_and_every_item_is_drawn_once(self):
        data = json.loads(json.dumps(Placement.data))
        data["items"][0]["title"] = "<script>alert(1)</script>"
        out = page.render(data)
        self.assertNotIn("<script>alert", out)
        for i in data["items"] + data["pieces"] + data["asks"]:
            self.assertEqual(out.count(f'id="{page.anchor(i["id"])}"'), 1, i["id"])

    def test_labels_come_from_the_data(self):
        data = make(pieces=[{"id": "P", "name": "p"}], items=[{"id": "S", "title": "s"},
                    {"id": "A", "title": "a", "piece": "P", "needs": ["S"]}],
                    terms={"pieces": "bolts", "status": {"todo": "queued"}})
        out = page.render(data)
        self.assertIn("Before the bolts", out)
        self.assertIn("queued", out)
        self.assertNotIn("to do", out)

    def test_items_show_before_any_piece_exists(self):
        self.assertIn('id="i-A"', page.render(make(items=[{"id": "A", "title": "a"}])))

    def test_phases_draw_every_piece_and_one_lane(self):
        data = json.loads(json.dumps(Placement.data))
        data["phases"] = [{"id": "w1", "name": "First"}, {"id": "w2", "name": "Second", "collapsed": True}]
        for p, ph in zip(data["pieces"], ("w1", "w2", "w2")):
            p["phase"] = ph
        self.assertEqual(model.problems(data), [])
        out = page.render(data)
        self.assertEqual(out.count('id="i-loose"'), 1)
        self.assertEqual(out.count("<details class=\"phase\""), 2)


class Commands(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)
        self.path = pathlib.Path(self.dir.name) / "board.json"
        self.run_ok("init", "--title", "T")

    def run_board(self, cmd, *args):
        out = io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(out), \
                mock.patch.object(board.sys.stdout, "reconfigure", create=True), \
                mock.patch.object(board.sys.stderr, "reconfigure", create=True):
            code = board.main([cmd, str(self.path), *args])
        return code, out.getvalue()

    def run_ok(self, cmd, *args):
        code, out = self.run_board(cmd, *args)
        self.assertEqual(code, 0, out)
        return out

    def test_a_refused_change_writes_nothing(self):
        self.run_ok("add", "items", '{"id":"A","title":"a"}')
        before = self.path.read_bytes()
        code, out = self.run_board("set", "A", "needs=[\"ghost\"]")
        self.assertEqual(code, 1)
        self.assertIn("ghost", out)
        self.assertEqual(self.path.read_bytes(), before)

    def test_an_empty_value_clears_the_field(self):
        self.run_ok("add", "items", '{"id":"A","title":"a","note":"old"}')
        self.run_ok("set", "A", "note=", "size=S")
        self.assertEqual(json.loads(self.path.read_text(encoding="utf-8"))["items"],
                         [{"id": "A", "title": "a", "size": "S"}])

    def test_many_changes_at_once_land_together_or_not_at_all(self):
        self.run_ok("add", "items", '[{"id":"A","title":"a","note":"old"},{"id":"B","title":"b"}]')
        with mock.patch("sys.stdin", io.StringIO('{"A": {"size": "S", "note": null}, "B": {"needs": ["A"]}}')):
            self.run_ok("set", "-")
        before = self.path.read_text(encoding="utf-8")
        self.assertEqual(json.loads(before)["items"], [{"id": "A", "title": "a", "size": "S"},
                                                       {"id": "B", "title": "b", "needs": ["A"]}])
        with mock.patch("sys.stdin", io.StringIO('{"A": {"size": "L"}, "ghost": {"size": "L"}}')):
            self.assertEqual(self.run_board("set", "-")[0], 1)
        self.assertEqual(self.path.read_text(encoding="utf-8"), before)

    def test_refresh_keeps_the_last_good_state_when_a_read_fails(self):
        self.run_ok("add", "items", json.dumps([{"id": "A", "title": "a", "refs": [PR]},
                                                {"id": "B", "title": "b", "refs": [PR2]}]))
        with mock.patch.object(sources, "read_all", return_value={PR: fact("done"), PR2: fact("review")}):
            self.assertIn("A: unknown -> done", self.run_ok("refresh"))
        with mock.patch.object(sources, "read_all", return_value={PR: {"error": "HTTP 503"}, PR2: fact("done")}):
            code, out = self.run_board("refresh")
        self.assertEqual(code, 1)
        self.assertIn("HTTP 503", out)
        data = json.loads(self.path.read_text(encoding="utf-8"))
        self.assertEqual(model.compute(data)["status"], {"A": "done", "B": "done"})
        self.assertIn("1 could not be read", self.path.with_suffix(".html").read_text(encoding="utf-8"))

    def test_sessions_writing_at_once_lose_nothing(self):
        jobs = [subprocess.Popen([sys.executable, str(SCRIPTS / "board.py"), "add", str(self.path), "items",
                                  json.dumps({"id": f"I{n}", "title": "x"})],
                                 stdout=subprocess.PIPE, stderr=subprocess.STDOUT) for n in range(12)]
        for job in jobs:
            out, _ = job.communicate(timeout=60)
            self.assertEqual(job.returncode, 0, out)
        ids = {i["id"] for i in json.loads(self.path.read_text(encoding="utf-8"))["items"]}
        self.assertEqual(ids, {f"I{n}" for n in range(12)})
        self.assertEqual({p.name for p in self.path.parent.iterdir()}, {"board.json", "board.html"})


if __name__ == "__main__":
    unittest.main()
