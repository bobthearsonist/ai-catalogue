"""Run with: python -m unittest discover -s tests"""
import contextlib
import io
import json
import os
import pathlib
import re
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
import words  # noqa: E402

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
        self.check("blocked", wi="blocked")
        self.check("blocked", pr="active", wi="blocked")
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
        item["why"] = "the test run passed"
        self.assertEqual(model.problems(data), [])
        status = model.compute(data)["status"]
        self.assertEqual(status["A"], "review")
        self.assertEqual(model.lagging(data, status), [("A", "review", WI, "todo")])
        self.assertIn("the test run passed", page.render(data))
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
            (make(items=[{"id": 55, "title": "a"}]), "id must be text"),
            (make(items=[{"id": "A", "title": "a", "status": "review"}]), "needs a why"),
            (make(pieces=[{"id": "P", "name": "p", "later": "False"}]), "true or false"),
            (make(terms="bolts"), "terms must be an object"),
            (make(terms={"peices": "slices"}), "unknown word 'peices'"),
            (make(terms={"status": {"doing": "wip"}}), "unknown word 'doing'"),
            (make(sources={"azure": {}}), "unknown source 'azure'"),
            (make(sources={"ado": {"states": {"Ready for QA": "reviewing"}}}), "'reviewing' isn't one of"),
            (make(colour="red"), "unknown board field 'colour'"),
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
        self.assertEqual(piece("dropped", "dropped"), "dropped")
        self.assertEqual(piece("dropped", "parked"), "parked")

    def test_a_piece_follows_its_own_ticket_when_nothing_else_decides(self):
        def piece(state, items=(), **extra):
            data = make(pieces=[{"id": "P", "name": "p", "refs": [WI], **extra}], items=list(items),
                        read={WI: fact(state)})
            self.assertEqual(model.problems(data), [])
            return model.compute(data)["status"]["P"]

        follower = {"id": "A", "title": "a", "piece": "P"}
        self.assertEqual(piece("dropped"), "dropped")
        self.assertEqual(piece("dropped", [follower]), "dropped")
        self.assertEqual(piece("blocked", [{**follower, "status": "active"}]), "blocked")
        self.assertEqual(piece("todo", status="review", why="ran clean"), "review")
        self.assertEqual(piece("done", status="review", why="ran clean"), "done")


    def test_an_item_with_nothing_of_its_own_follows_its_piece(self):
        data = make(pieces=[{"id": "P", "name": "p", "refs": [PR]}],
                    items=[{"id": "A", "title": "a", "piece": "P"},
                           {"id": "B", "title": "b", "piece": "P", "refs": [PR2]}],
                    read={PR: fact("done"), PR2: fact("active")})
        self.assertEqual(model.compute(data)["status"], {"A": "done", "B": "active", "P": "active"})

    def test_a_typed_status_never_overrules_the_pull_request_an_item_follows(self):
        def item(state, typed, ref=PR, **more):
            data = make(pieces=[{"id": "P", "name": "p", "refs": [ref]}],
                        items=[{"id": "A", "title": "a", "piece": "P", "status": typed, "why": "x"}],
                        read={ref: fact(state, **more)} if state else {})
            return model.compute(data)["status"]["A"]

        self.assertEqual(item("active", "done"), "active")
        self.assertEqual(item("active", "done", "gh:o/r#1", kind="pr"), "active")
        self.assertEqual(item(None, "done"), "unknown")
        self.assertEqual(item("active", "blocked"), "blocked")  # a person's knowledge still shows
        self.assertEqual(item("done", "blocked"), "done")       # and gives way once the work has landed
        self.assertEqual(item("active", "parked"), "parked")
        self.assertEqual(item("active", "done", WI), "done")    # a ticket on the piece doesn't prove one item

    def test_an_open_ticket_on_a_piece_does_not_start_its_items(self):
        data = make(pieces=[{"id": "P", "name": "p", "refs": [WI]}], items=[{"id": "A", "title": "a", "piece": "P"}])
        for state, item, whole in (("active", "todo", "active"), ("done", "done", "done"), ("dropped", "dropped", "dropped")):
            data["read"] = {WI: fact(state)}
            self.assertEqual(model.compute(data)["status"], {"A": item, "P": whole}, state)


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

    def test_shared_work_stays_with_the_committed_piece_that_needs_it(self):
        for change in ({"later": True}, {"status": "dropped", "why": "cancelled"}):
            data = make(pieces=[{"id": "P1", "name": "1", **change}, {"id": "P2", "name": "2"}],
                        items=[{"id": "S", "title": "s"}, {"id": "a", "title": "a", "piece": "P1", "needs": ["S"]},
                               {"id": "b", "title": "b", "piece": "P2", "needs": ["S"]}])
            c = model.compute(data)
            self.assertEqual((c["over"], c["ready"]), ({"S": "P2"}, ["S"]), change)

    def test_unread_work_is_never_ready(self):
        for ref in (WI, PR, "gh:o/r#1"):
            data = make(pieces=[{"id": "P", "name": "p", "refs": [ref]}], items=[{"id": "a", "title": "a", "piece": "P"}])
            c = model.compute(data)
            self.assertEqual((c["status"]["P"], c["ready"]), ("unknown", []), ref)

    def test_cancelled_work_is_neither_offered_nor_counted_as_left_to_do(self):
        data = make(pieces=[{"id": "P", "name": "p", "status": "dropped", "why": "cancelled"}],
                    items=[{"id": "S", "title": "s"}, {"id": "a", "title": "a", "piece": "P", "needs": ["S"]},
                           {"id": "b", "title": "b", "status": "done", "why": "seen"}])
        c = model.compute(data)
        self.assertEqual((c["ready"], c["counts"]), ([], {"dropped": 2, "done": 1}))

    def test_cards_of_a_stopped_piece_are_never_ready(self):
        for status in ("blocked", "parked", "dropped"):
            data = make(pieces=[{"id": "P", "name": "p", "status": status, "why": "x"}],
                        items=[{"id": "a", "title": "a", "piece": "P"}])
            self.assertEqual(model.compute(data)["ready"], [], status)


class Impact(unittest.TestCase):
    data = make(asks=[{"id": "Q1", "question": "q"}, {"id": "Q2", "question": "q", "impact": "high"}],
                items=[{"id": "low", "title": "l", "impact": "low"}, {"id": "none", "title": "n"},
                       {"id": "med", "title": "m", "impact": "medium"}, {"id": "high", "title": "h", "impact": "high"},
                       {"id": "a1", "title": "a", "status": "active"},
                       {"id": "a2", "title": "a", "status": "active", "impact": "high"},
                       {"id": "x", "title": "x", "piece": "P", "needs": ["none", "low"], "impact": "low"}],
                pieces=[{"id": "P", "name": "p"}])

    def test_the_highest_impact_comes_first_and_unrated_last(self):
        self.assertEqual(model.problems(self.data), [])
        c = model.compute(self.data)
        self.assertEqual(c["ready"], ["high", "med", "low", "none"])
        self.assertEqual(c["moving"], ["a2", "a1"])
        self.assertEqual([a["id"] for a in c["asks"]], ["Q2", "Q1"])

    def test_the_label_is_one_word_and_the_key_says_what_it_rates(self):
        self.assertIn('<b class="impact i-high" title="high impact">High</b>', page.render(self.data))
        self.assertIn('<b>high</b> <b class="impact i-high"', page.render(self.data))  # beside the card's id
        self.assertIn('title="high priority"', page.render({**self.data, "terms": {"impact": "priority"}}))
        self.assertNotIn('class="impact', page.render(make(items=[{"id": "A", "title": "a"}])))
        self.assertEqual(page.render(self.data).count('class="rated"'), 1)  # the key says what the words mean

    def test_only_the_three_ratings_are_accepted(self):
        for bad in ("High", "urgent", 1, ["high"]):
            self.assertIn("isn't one of high, medium, low",
                          " ".join(model.problems(make(items=[{"id": "A", "title": "a", "impact": bad}]))), bad)


class Lagging(unittest.TestCase):
    def test_a_piece_ticket_behind_the_work_is_named_and_an_open_github_issue_is_not(self):
        data = make(pieces=[{"id": "P", "name": "p", "refs": [WI]}],
                    items=[{"id": "A", "title": "a", "piece": "P", "refs": ["gh:o/r#1", "gh:o/r#2"]}],
                    read={WI: fact("todo"), "gh:o/r#1": fact("todo", kind="issue"), "gh:o/r#2": fact("review", kind="pr")})
        self.assertEqual(model.lagging(data, model.compute(data)["status"]), [("P", "active", WI, "todo")])


    def lag(self, item, **read):
        names = {"issue": "gh:o/r#1", "pr": "gh:o/r#2", "wi": WI}
        data = make(items=[{"id": "A", "title": "a", **item}],
                    read={names[k]: fact(v, kind=k) for k, v in read.items()})
        self.assertEqual(model.problems(data), [])
        return [ref for _i, _s, ref, _state in model.lagging(data, model.compute(data)["status"])]

    def test_a_github_issue_left_open_after_the_work_landed_is_named(self):
        both = {"refs": ["gh:o/r#1", "gh:o/r#2"]}
        self.assertEqual(self.lag(both, issue="todo", pr="done"), ["gh:o/r#1"])
        self.assertEqual(self.lag(both, issue="todo", pr="review"), [])
        self.assertEqual(self.lag({"refs": ["gh:o/r#1"], "status": "review", "why": "tried it"}, issue="todo"), ["gh:o/r#1"])

    def test_a_wider_ticket_still_open_is_not_behind(self):
        done = {"status": "done", "why": "seen", "links": [WI]}
        self.assertEqual(self.lag(done, wi="active"), [])
        self.assertEqual(self.lag(done, wi="todo"), [WI])


class Readers(unittest.TestCase):
    ADO = {"ado": {"org": "https://dev.azure.com/example", "project": "Shop"}}

    def read(self, refs, answers, cfg=None):
        """Run the real readers on canned replies, keyed by a piece of the URL or gh path."""
        def reply(address):
            for part, body in answers.items():
                if part in address:
                    if isinstance(body, Exception):
                        raise body
                    return json.dumps(body)
            raise AssertionError(f"unexpected request: {address}")

        def urlopen(request, timeout):
            return contextlib.closing(io.BytesIO(reply(request.full_url).encode()))

        with mock.patch.object(sources, "run", lambda *cmd: "token" if cmd[0] == "az" else reply(cmd[2])), \
                mock.patch.object(sources.urllib.request, "urlopen", urlopen), \
                mock.patch.dict(os.environ, {"AZURE_DEVOPS_EXT_PAT": ""}):
            return sources.read_all(refs, cfg or self.ADO)

    def test_pull_request_states(self):
        base = {"title": "t", "repository": {"name": "r"}, "creationDate": "2026-01-01T00:00:00Z"}
        cases = [({"status": "completed"}, "done"), ({"status": "abandoned"}, "dropped"),
                 ({"status": "active", "isDraft": True}, "active"),
                 ({"status": "active", "reviewers": [{"vote": 10}, {"vote": -5}]}, "active"),
                 ({"status": "active", "reviewers": [{"vote": 10}]}, "review"), ({"status": "active"}, "review")]
        for body, status in cases:
            self.assertEqual(self.read([PR], {"pullrequests/1": {**base, **body}})[PR]["status"], status, body)

    def test_work_item_states(self):
        def item(state):
            return {"value": [{"id": 9, "fields": {"System.State": state, "System.Title": "t",
                                                   "System.WorkItemType": "User Story"}}]}
        kinds = {"value": [{"name": "Built", "category": "Resolved"}, {"name": "Odd", "category": "New kind"}]}
        cfg = {"ado": {**self.ADO["ado"], "states": {"Signed off": "done"}}}
        for state, status in (("New", "todo"), ("Active", "active"), ("Resolved", "review"), ("Closed", "done"),
                              ("Removed", "dropped"), ("Blocked", "blocked"), ("Signed off", "done"),
                              ("Built", "review"), ("Odd", "unknown")):
            got = self.read([WI], {"workitems?": item(state), "/states": kinds}, cfg)[WI]
            self.assertEqual((got["status"], got.get("guessed", False)), (status, state == "Built"), state)

    def test_a_failed_state_lookup_only_affects_that_state(self):
        def item(num, state):
            return {"id": num, "fields": {"System.State": state, "System.Title": "t", "System.WorkItemType": "Risk"}}
        lost = sources.urllib.error.HTTPError("u", 404, "no", None, None)
        got = self.read(["ado:wi/1", "ado:wi/2"],
                        {"workitems?": {"value": [item(1, "Closed"), item(2, "Waiting")]}, "/states": lost})
        self.assertEqual([got["ado:wi/1"]["status"], got["ado:wi/2"]["status"]], ["done", "unknown"])

    def test_github_states(self):
        def issue(**more):
            return {"title": "t", "html_url": "https://github.com/o/r/issues/1", "state": "open",
                    "created_at": "2026-01-01T00:00:00Z", **more}
        for body, status in ((issue(), "todo"), (issue(state="closed"), "done"),
                             (issue(state="closed", state_reason="not_planned"), "dropped"),
                             (issue(state="closed", state_reason="duplicate"), "dropped"),
                             (issue(pull_request={}), "review"), (issue(pull_request={}, draft=True), "active"),
                             (issue(pull_request={}, state="closed"), "dropped"),
                             (issue(pull_request={"merged_at": "x"}, state="closed"), "done")):
            self.assertEqual(self.read(["gh:o/r#1"], {"repos/o/r/issues/1": body})["gh:o/r#1"]["status"], status, body)

    def test_one_failed_read_leaves_the_others(self):
        good = {"title": "t", "repository": {"name": "r"}, "creationDate": "2026-01-01", "status": "completed"}
        denied = sources.urllib.error.HTTPError("u", 401, "no", None, None)
        got = self.read([PR, PR2, WI], {"pullrequests/1": good, "pullrequests/2": denied, "workitems?": {"value": [None]}})
        self.assertEqual(got[PR]["status"], "done")
        self.assertIn("az login", got[PR2]["error"])
        self.assertIn("not found", got[WI]["error"])

    def test_the_token_only_goes_to_azure_devops(self):
        for org in ("https://collector.example.net", "https://dev.azure.com.example.net/x", "http://dev.azure.com/x"):
            with mock.patch.object(sources, "run", side_effect=AssertionError("asked for a token")):
                got = sources.read_all([WI], {"ado": {"org": org, "project": "p"}})
            self.assertIn("dev.azure.com", got[WI]["error"])

    def test_noise_from_az_never_reaches_the_board(self):
        with mock.patch.object(sources, "run", return_value="A new version is available\nSECRET"), \
                mock.patch.dict(os.environ, {"AZURE_DEVOPS_EXT_PAT": ""}):
            self.assertNotIn("SECRET", sources.read_all([WI], self.ADO)[WI]["error"])

    def test_work_under_the_efforts_own_tickets_is_found(self):
        relations = [{"rel": "System.LinkTypes.Hierarchy-Forward", "url": "https://x/_apis/wit/workItems/21"},
                     {"rel": "System.LinkTypes.Hierarchy-Reverse", "url": "https://x/_apis/wit/workItems/5"},
                     {"rel": "ArtifactLink", "url": "vstfs:///Git/PullRequestId/a%2Fb%2F33"}]
        with mock.patch.object(sources, "run", return_value="token"), mock.patch.object(
                sources.urllib.request, "urlopen", lambda r, timeout: contextlib.closing(
                    io.BytesIO(json.dumps({"value": [{"id": 9, "relations": relations}]}).encode()))):
            self.assertEqual(sources.belonging([WI, "https://x"], self.ADO), ["ado:pr/33", "ado:wi/21"])


class Whole(unittest.TestCase):
    """What one board says about another."""

    def whole(self, *statuses, **sections):
        items = [{"id": f"I{n}", "title": "i", "status": s, "why": "x"} for n, s in enumerate(statuses)]
        data = make(**{"items": items, **sections})
        self.assertEqual(model.problems(data), [])
        return model.whole(data)

    def test_its_status(self):
        for statuses, expected in ((("done", "done"), "done"), (("done", "dropped"), "done"), (("done", "todo"), "active"),
                                   (("done", "review"), "review"), (("todo", "todo"), "todo"), ((), "todo"),
                                   (("parked", "dropped"), "parked"), (("dropped",), "dropped"),
                                   (("todo", "blocked"), "todo"), (("blocked", "blocked"), "blocked"),
                                   (("done", "blocked"), "blocked"), (("active", "blocked"), "active")):
            self.assertEqual(self.whole(*statuses)["status"], expected, statuses)

    def test_an_open_decision_or_an_empty_piece_keeps_it_from_being_done(self):
        ask = {"id": "Q", "question": "q"}
        self.assertEqual(self.whole("done", asks=[ask])["status"], "review")
        self.assertEqual(self.whole("done", asks=[{**ask, "status": "answered", "answer": "a"}])["status"], "done")
        self.assertEqual(self.whole("done", pieces=[{"id": "P", "name": "p"}])["status"], "active")
        self.assertEqual(self.whole("done", pieces=[{"id": "P", "name": "p", "later": True}])["status"], "done")

    def test_unread_work_is_not_guessed(self):
        unread = {"id": "A", "title": "a", "refs": [WI]}
        done = {"id": "B", "title": "b", "status": "done", "why": "seen"}
        for known, expected in (([], "unknown"), ([{"id": "B", "title": "b"}], "unknown"), ([done], "unknown"),
                                ([{"id": "B", "title": "b", "status": "active"}], "active")):
            found = self.whole(items=[unread, *known])
            self.assertEqual((found["status"], found["unread"]), (expected, 1), known)

    def test_an_effort_that_can_only_wait_is_blocked(self):
        ask = {"id": "Q", "question": "q"}
        stuck = {"id": "A", "title": "a", "needs": ["Q"]}
        self.assertEqual(self.whole(items=[stuck], asks=[ask])["status"], "blocked")
        self.assertEqual(self.whole(items=[stuck, {"id": "B", "title": "b"}], asks=[ask])["status"], "todo")
        self.assertEqual(self.whole(items=[{"id": "A", "title": "a", "piece": "P", "status": "done", "why": "seen"},
                                           {"id": "B", "title": "b", "piece": "P", "status": "blocked", "why": "w"}],
                                    pieces=[{"id": "P", "name": "p"}])["status"], "blocked")
        self.assertEqual(self.whole(pieces=[{"id": "P", "name": "p"}], asks=[ask])["status"], "todo")
        # A piece nobody has split into cards yet isn't something to start on.
        self.assertEqual(self.whole("done", items=[stuck], asks=[ask], pieces=[{"id": "P", "name": "p"}])["status"],
                         "blocked")

    def test_its_counts(self):
        found = self.whole("done", "todo", "parked", "dropped", asks=[{"id": "Q", "question": "q"}])
        self.assertEqual((found["done"], found["total"], found["decisions"]), (1, 2, 1))

    def test_a_card_follows_a_parked_board(self):
        self.assertEqual(model.from_refs(["board:a.json"], {"board:a.json": fact("parked")})[0], "parked")

    def test_a_parked_board_says_nothing_about_the_other_refs(self):
        for other in ("todo", "active", "review", "done", "blocked"):
            facts = {"board:a.json": fact("parked"), "board:b.json": fact(other)}
            expected = "parked" if other == "done" else other  # done needs every ref to be done
            self.assertEqual(model.from_refs(list(facts), facts)[0], expected)
        piece = {"id": "P", "name": "p", "refs": ["board:a.json"]}
        self.assertEqual(model.piece_status(piece, ["done"], {"board:a.json": fact("parked")})[0], "parked")

    def test_a_removed_ticket_does_not_make_a_waiting_effort_ready(self):
        facts = {"board:a.json": fact("todo", waiting=True), WI: fact("dropped")}
        data = make(items=[{"id": "A", "title": "a", "refs": list(facts)}], read=facts)
        self.assertEqual(model.compute(data)["ready"], [])

    def test_a_ticket_on_a_piece_does_not_hide_that_the_effort_is_stuck_or_unread(self):
        done = {"id": "A", "title": "a", "piece": "P", "status": "done", "why": "seen"}
        blocked = {"id": "B", "title": "b", "piece": "P", "status": "blocked", "why": "w"}
        waiting = {"id": "B", "title": "b", "piece": "P", "needs": ["Q"]}
        todo = {"id": "B", "title": "b", "piece": "P", "refs": ["ado:wi/2"]}
        ask = {"id": "Q", "question": "q"}
        read = {WI: fact("todo"), "ado:wi/2": fact("todo")}
        for items, asks, facts, expected in (([done, blocked], [], read, "blocked"), ([done, waiting], [ask], read, "blocked"),
                                             ([done], [], {}, "unknown"), ([todo], [], {"ado:wi/2": fact("todo")}, "unknown"),
                                             ([done, blocked], [], {WI: fact("active")}, "active")):
            found = self.whole(items=items, asks=asks, read=facts, pieces=[{"id": "P", "name": "p", "refs": [WI]}])
            self.assertEqual(found["status"], expected, (items, facts))

    def test_a_decision_only_blocks_an_effort_when_it_holds_up_committed_work(self):
        done = {"id": "A", "title": "a", "status": "done", "why": "seen"}
        ask, open_piece = {"id": "Q", "question": "q"}, {"id": "P2", "name": "p"}
        for card, piece in (({"status": "parked", "why": "w"}, None), ({"piece": "P"}, {"status": "parked", "why": "w"}),
                            ({"piece": "P"}, {"later": True})):
            pieces = [open_piece] + ([{"id": "P", "name": "p", **piece}] if piece else [])
            found = self.whole(items=[done, {"id": "B", "title": "b", "needs": ["Q"], **card}], asks=[ask], pieces=pieces)
            self.assertEqual(found["status"], "active", (card, piece))

    def test_only_a_relative_path_is_a_ref(self):
        for good in ("board:a.json", "board:../b c/a.json"):
            self.assertTrue(model.valid_ref(good), good)
        for bad in ("board:", "board:a.html", "board:/a.json", "board://host/a.json", "board:C:/a.json",
                    "board:\\\\host\\a.json", "board:javascript:a.json"):
            self.assertFalse(model.valid_ref(bad), bad)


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


class SessionLinks(unittest.TestCase):
    ID, OTHER = "1a2b3c4d-0000-4000-8000-00000000000a", "9f8e7d6c-0000-4000-8000-00000000000b"

    def check(self, expected, **fields):
        session = {"id": "S", "name": "Cart <work>", **fields}
        self.assertEqual(model.session_id(session), expected, fields)
        out = page.render(make(sessions=[session]))
        self.assertEqual(re.findall(r'href="agent-session:([^"]*)"', out), [expected] if expected else [], fields)
        self.assertIn("<b>Cart &lt;work&gt;</b>", out)
        return out

    def test_the_resume_command_names_the_session(self):
        for command in ("claude --resume {}", 'cd "/Users/sam/My work" && claude --resume {}', "copilot --resume={}",
                        'cd "C:\\Users\\Sam" ; claude --resume "{}"', "claude --resume '{}' && echo done"):
            out = self.check(self.ID, resume=command.format(self.ID))
            self.assertIn(f"<code>{page.esc(command.format(self.ID))}</code>", out)
        self.check("ses_d57036ca4ffe0pgDrQ", resume="opencode --session ses_d57036ca4ffe0pgDrQ")
        self.check("20270101_12", resume="goose session --resume --session-id 20270101_12")

    def test_an_ended_session_is_linked_too(self):
        self.check(self.ID, resume=f"claude --resume {self.ID}", ended="2027-01-01")

    def test_a_short_id_needs_the_full_one_in_the_note(self):
        attach = "claude attach 1a2b3c4d"
        self.check(self.ID, resume=attach, note=f"Session {self.ID}. Finished")
        self.check(self.ID, resume=attach, note=f"Took over from {self.OTHER}; session {self.ID}")
        self.check(None, resume=attach)
        self.check(None, resume=attach, note=f"Took over from {self.OTHER}")

    def test_an_id_that_is_cut_malformed_or_not_certain_is_never_linked(self):
        self.check(None)
        self.check(None, note=f"Session {self.ID}")
        self.check(None, resume=f"claude --resume {self.ID} --session-id {self.OTHER}")
        self.check(None, resume=f"cd /tmp/{self.ID} && claude --continue")
        self.check(None, resume=f"claude --resume /logs/{self.ID}.jsonl")
        for bad in (self.ID[:-1], self.ID + "0", self.ID + "-x", self.ID.upper(), self.ID + ".jsonl", "ses_short",
                    "2027_1", "x" + self.ID):
            self.check(None, resume=f"claude --resume {bad}")


class Reference(unittest.TestCase):
    def test_the_reference_names_every_field_and_word(self):
        text = (SCRIPTS.parent / "references" / "data.md").read_text(encoding="utf-8")
        fields = set().union(*model.FIELDS.values()) | model.TOP
        missing = [f for f in sorted(fields) if f"`{f}`" not in text]
        missing += [w for w in [*words.TERMS, *words.LABELS] if f'"{w}"' not in text]
        self.assertEqual(missing, [])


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

    def test_a_ticket_number_as_an_id_is_refused_and_the_board_still_works(self):
        code, out = self.run_board("add", "items", '{"id": 55, "title": "a"}')
        self.assertEqual(code, 1)
        self.assertIn("id must be text", out)
        self.run_ok("add", "items", '{"id": "55", "title": "a"}')

    def test_nothing_is_saved_when_the_page_cannot_be_drawn(self):
        before = self.path.read_bytes()
        with mock.patch.object(page, "render", side_effect=ValueError("boom")), self.assertRaises(ValueError):
            self.run_board("add", "items", '{"id":"A","title":"a"}')
        self.assertEqual(self.path.read_bytes(), before)

    def test_init_makes_the_folder_and_never_overwrites_a_page(self):
        root = self.path.parent
        self.path = root / "new" / "board.json"
        self.run_ok("init", "--title", "T")
        (root / "mine.html").write_text("my page", encoding="utf-8")
        for name in ("mine.json", "board.html"):
            self.path = root / name
            self.assertEqual(self.run_board("init", "--title", "T")[0], 1, name)
        self.assertEqual((root / "mine.html").read_text(encoding="utf-8"), "my page")

    def test_text_piped_in_keeps_its_characters(self):
        env = {k: v for k, v in os.environ.items() if k not in ("PYTHONUTF8", "PYTHONIOENCODING")}
        for n, mark in enumerate((b"", b"\xef\xbb\xbf")):
            title = "Café — done"
            text = mark + json.dumps({"id": f"A{n}", "title": title}, ensure_ascii=False).encode()
            subprocess.run([sys.executable, str(SCRIPTS / "board.py"), "add", str(self.path), "items", "-"],
                           input=text, env=env, check=True, capture_output=True, timeout=60)
            self.assertEqual(json.loads(self.path.read_text(encoding="utf-8"))["items"][n]["title"], title)

    def test_a_corrected_ref_takes_its_error_with_it(self):
        self.run_ok("add", "items", json.dumps({"id": "A", "title": "a", "refs": [PR]}))
        with mock.patch.object(sources, "read_all", return_value={PR: {"error": "not found"}}):
            self.run_board("refresh")
        self.assertIn("could not be read", self.path.with_suffix(".html").read_text(encoding="utf-8"))
        self.run_ok("set", "A", f'refs=["{PR2}"]')
        self.assertNotIn("could not be read", self.path.with_suffix(".html").read_text(encoding="utf-8"))

    def test_a_broken_board_can_be_repaired(self):
        self.path.write_text(json.dumps({"title": "T", "items": [{"id": "A", "title": "a", "needs": ["GONE"]}]}),
                             encoding="utf-8")
        for cmd in ("summary", "refresh"):
            code, out = self.run_board(cmd)
            self.assertEqual(code, 1)
            self.assertIn("GONE", out)
        self.run_ok("set", "A", "needs=[]")
        self.run_ok("summary")

    def test_remove_and_move(self):
        self.run_ok("add", "pieces", '[{"id":"P1","name":"1"},{"id":"P3","name":"3"},{"id":"P2","name":"2"}]')
        self.run_ok("move", "P2", "P3")
        self.run_ok("add", "items", '[{"id":"A","title":"a"},{"id":"B","title":"b","needs":["A"]}]')
        code, out = self.run_board("remove", "A")
        self.assertEqual(code, 1)
        self.assertIn("needs 'A'", out)
        self.run_ok("remove", "B")
        self.run_ok("remove", "A")
        data = json.loads(self.path.read_text(encoding="utf-8"))
        self.assertEqual(([p["id"] for p in data["pieces"]], data["items"]), (["P1", "P2", "P3"], []))

    def test_summary_uses_the_boards_own_words_and_says_what_to_do_first(self):
        self.run_ok("set", "board", 'terms={"status":{"todo":"queued"}}')
        self.run_ok("add", "asks", '{"id":"Q","who":"Sam","question":"Which?"}')
        self.run_ok("add", "items", '[{"id":"X","title":"x"},{"id":"S","title":"s"},{"id":"A","title":"a","needs":["S","Q"]}]')
        out = self.run_ok("summary")
        self.assertIn("3 queued", out)
        self.assertNotIn("todo", out)
        self.assertIn("Sam", out)
        self.assertLess(out.index("S: s"), out.index("X: x"))

    def test_refresh_names_work_the_board_left_out(self):
        self.run_ok("add", "items", json.dumps({"id": "A", "title": "a", "refs": [PR]}))
        self.run_ok("set", "board", f'links=["{WI}"]', 'left_out=["ado:wi/22"]')
        facts = {PR: fact("done"), WI: fact("active"), "ado:wi/21": {**fact("todo"), "title": "Forgotten"},
                 "ado:wi/23": fact("dropped")}
        with mock.patch.object(sources, "read_all", side_effect=lambda refs, _s: {r: facts[r] for r in refs}), \
                mock.patch.object(sources, "belonging", return_value=[PR, "ado:wi/21", "ado:wi/22", "ado:wi/23"]):
            out = self.run_ok("refresh")
        self.assertIn("21: Forgotten", out)
        self.assertNotIn("22", out)
        self.assertNotIn("23", out)

    def test_work_the_board_may_be_missing_but_could_not_read_is_reported(self):
        self.run_ok("add", "items", json.dumps({"id": "A", "title": "a", "refs": [PR]}))
        self.run_ok("set", "board", f'links=["{WI}"]')
        facts = {PR: fact("done"), WI: fact("active"), "ado:wi/21": {"error": "HTTP 503"}}
        with mock.patch.object(sources, "read_all", side_effect=lambda refs, _s: {r: facts[r] for r in refs}), \
                mock.patch.object(sources, "belonging", return_value=["ado:wi/21"]):
            code, out = self.run_board("refresh")
        self.assertEqual(code, 1)
        self.assertIn("21: HTTP 503", out)

    def other(self, name, *items, **more):
        """Write another board beside this one and return its ref."""
        path = self.path.parent / name
        path.parent.mkdir(exist_ok=True)
        path.write_text(json.dumps({**make(items=list(items)), "title": "Other <b>", **more}), encoding="utf-8")
        return "board:" + name

    def status(self, ident="A"):
        return model.compute(json.loads(self.path.read_text(encoding="utf-8")))["status"][ident]

    def test_a_card_reads_its_status_from_another_board(self):
        ref = self.other("sub/other board.json", {"id": "X", "title": "x", "status": "done", "why": "seen"},
                         {"id": "Y", "title": "y"}, asks=[{"id": "Q", "question": "q"}])
        self.run_ok("add", "items", json.dumps({"id": "A", "title": "a", "refs": [ref]}))
        self.assertEqual(self.status(), "unknown")
        before = (self.path.parent / ref[6:]).read_bytes()
        self.assertIn("A: unknown -> active", self.run_ok("refresh"))
        self.assertEqual((self.path.parent / ref[6:]).read_bytes(), before)
        out = self.path.with_suffix(".html").read_text(encoding="utf-8")
        self.assertIn('href="sub/other%20board.html"', out)
        self.assertIn("1 of 2 done, 1 decision open", out)
        self.assertIn('1 open on other boards: <a href="#i-A"', out)
        self.assertNotIn("Other <b>", out)
        self.assertIn("board of A: Other <b>: 1 of 2 done, 1 decision open", self.run_ok("summary"))
        code, said = self.run_board("set", "A", "status=done", "why=looks finished")
        self.assertEqual(code, 1)
        self.assertIn("read from its refs", said)

    def test_a_board_that_cannot_be_read_keeps_its_last_state(self):
        ref = self.other("other.json", {"id": "X", "title": "x", "status": "done", "why": "seen"})
        self.run_ok("add", "items", json.dumps({"id": "A", "title": "a", "refs": [ref]}))
        self.run_ok("refresh")
        for broken in (lambda p: p.write_text("{", encoding="utf-8"), lambda p: p.unlink()):
            broken(self.path.parent / "other.json")
            self.assertEqual(self.run_board("refresh")[0], 1)
            self.assertEqual(self.status(), "done")
        self.assertIn("1 could not be read", self.path.with_suffix(".html").read_text(encoding="utf-8"))

    def test_boards_that_decide_each_other_are_refused_but_a_link_back_is_fine(self):
        self.other("far.json", {"id": "X", "title": "x", "refs": ["board:board.json"]})
        self.run_ok("add", "items", json.dumps({"id": "A", "title": "a", "refs": [
            self.other("near.json", {"id": "X", "title": "x", "refs": ["board:far.json"]})]}))
        code, out = self.run_board("refresh")
        self.assertEqual(code, 1)
        self.assertIn("from each other", out)
        self.other("near.json", {"id": "X", "title": "x", "links": ["board:board.json"]})
        self.run_ok("refresh")
        self.assertEqual(self.status(), "todo")

    def test_one_broken_board_does_not_stop_the_others(self):
        good = self.other("good.json", {"id": "X", "title": "x", "status": "done", "why": "seen"})
        self.run_ok("add", "items", json.dumps([{"id": "A", "title": "a", "refs": [good]},
                                                {"id": "B", "title": "b", "refs": ["board:bad.json"]}]))
        for text in ('{"title":"x","items":null}', "[" * 200000, '{"title": "\\ud800"}',
                     '{"title":"x","read":"y","items":[{"id":"A","title":"a","refs":["ado:wi/1"]}]}',
                     '{"title":"x","read_at":"2026-01-01T00:00:00+00:00","stale_after_hours":1e13}'):
            self.run_ok("set", "A", "note=again")
            data = json.loads(self.path.read_text(encoding="utf-8"))
            data["read"] = {}
            self.path.write_text(json.dumps(data), encoding="utf-8")
            (self.path.parent / "bad.json").write_text(text, encoding="utf-8")
            self.run_board("refresh")
            self.assertEqual(self.status("A"), "done", text[:60])

    def test_a_file_that_is_not_a_board_leaks_nothing_into_the_page(self):
        self.run_ok("add", "items", '{"id":"A","title":"a","refs":["board:private.json"]}')
        for text in ('{"made-up-token": "v1", "customers": {}}', "{broken"):
            (self.path.parent / "private.json").write_text(text, encoding="utf-8")
            code, out = self.run_board("refresh")
            self.assertEqual(code, 1)
            for shown in (out, self.path.read_text(encoding="utf-8"),
                          self.path.with_suffix(".html").read_text(encoding="utf-8")):
                self.assertNotIn("made-up-token", shown)
                self.assertNotIn(self.path.parent.name, shown)
                self.assertNotIn("with set or remove", shown)

    def test_a_link_back_does_not_make_a_board_look_fresh(self):
        self.other("all.json", {"id": "X", "title": "x"})
        self.run_ok("set", "board", 'links=["board:all.json"]')
        self.run_ok("refresh")
        self.assertNotIn("read_at", json.loads(self.path.read_text(encoding="utf-8")))
        self.run_ok("add", "items", json.dumps({"id": "A", "title": "a", "refs": [WI]}))
        with mock.patch.object(sources, "read_all", return_value={WI: {"error": "signed out"}}):
            self.assertEqual(self.run_board("refresh")[0], 1)
        self.assertNotIn("read_at", json.loads(self.path.read_text(encoding="utf-8")))

    def test_a_board_that_was_never_read_says_so(self):
        ref = self.other("other.json", {"id": "X", "title": "x"}, {"id": "Y", "title": "y", "refs": [WI]},
                         changed=board.now())
        self.run_ok("add", "items", json.dumps({"id": "A", "title": "a", "refs": [ref]}))
        self.run_ok("refresh")
        out = self.run_ok("summary")
        self.assertIn("0 of 2 done, 1 not read (as of an unknown time)", out)
        self.assertNotIn("ready to start", out)

    def test_an_effort_whose_cards_all_wait_is_not_ready_to_start(self):
        ref = self.other("other.json", {"id": "X", "title": "x", "status": "parked", "why": "w"},
                         {"id": "Y", "title": "y", "needs": ["X"]})
        empty = self.other("empty.json")
        self.run_ok("add", "items", json.dumps([{"id": "A", "title": "a", "refs": [ref]},
                                                {"id": "B", "title": "b", "refs": [empty]}]))
        self.run_ok("refresh")
        out = self.run_ok("summary")
        self.assertNotIn("ready to start: A", out)
        self.assertIn("ready to start: B", out)

    def test_tickets_another_board_could_not_read_are_counted(self):
        ref = self.other("other.json", {"id": "X", "title": "x", "refs": [WI]}, {"id": "Y", "title": "y", "refs": [PR]},
                         read={WI: fact("done", error="signed out"), PR: fact("done")}, read_at=board.now())
        self.run_ok("add", "items", json.dumps({"id": "A", "title": "a", "refs": [ref]}))
        self.run_ok("refresh")
        self.assertIn("2 of 2 done, 1 could not be read", self.run_ok("summary"))

    def test_a_board_kept_by_hand_is_never_old(self):
        ref = self.other("other.json", {"id": "X", "title": "x"}, read_at="2020-01-01T00:00:00+00:00",
                         changed="2026-01-02T00:00:00+00:00")
        self.run_ok("add", "items", json.dumps({"id": "A", "title": "a", "refs": [ref]}))
        self.assertNotIn("own states are old", self.run_ok("refresh"))
        self.assertIn("as of 2026-01-02", self.run_ok("summary"))

    def test_an_effort_without_cards_shows_no_empty_count(self):
        ref = self.other("other.json", pieces=[{"id": "P", "name": "p", "status": "done", "why": "seen"}])
        self.run_ok("add", "items", json.dumps({"id": "A", "title": "a", "refs": [ref]}))
        self.run_ok("refresh")
        out = self.path.with_suffix(".html").read_text(encoding="utf-8")
        self.assertEqual(self.status(), "done")
        self.assertNotIn("0 of 0", out)
        self.assertNotIn('class="part"', out)

    def test_a_board_named_twice_has_its_decisions_counted_once(self):
        ref = self.other("other.json", {"id": "X", "title": "x"}, asks=[{"id": "Q", "question": "q"}])
        self.run_ok("add", "items", json.dumps([{"id": i, "title": "a", "refs": [ref]} for i in "AB"]))
        self.run_ok("refresh")
        self.assertIn("1 open on other boards", self.path.with_suffix(".html").read_text(encoding="utf-8"))

    def test_messages_tell_boards_with_the_same_file_name_apart(self):
        for name in ("one", "two"):
            ref = self.other(name + "/b.json", {"id": "X", "title": "x", "refs": [WI]}, read_at="2020-01-01T00:00:00+00:00")
            self.run_ok("add", "items", json.dumps({"id": name, "title": "a", "refs": [ref]}))
        self.run_ok("add", "items", '{"id": "gone", "title": "a", "refs": ["board:gone/b.json"]}')
        out = self.run_board("refresh")[1]
        for name in ("one/b.json, two/b.json", "gone/b.json: no board file"):
            self.assertIn(name, out)

    def test_an_old_board_that_is_only_linked_is_not_named(self):
        self.other("all.json", {"id": "X", "title": "x", "refs": [WI]}, read_at="2020-01-01T00:00:00+00:00")
        self.run_ok("set", "board", 'links=["board:all.json"]')
        self.assertNotIn("own states are old", self.run_ok("refresh"))

    def test_refresh_names_a_board_whose_own_states_are_old(self):
        for read_at, named in (("2020-01-01T00:00:00+00:00", True), (board.now(), False)):
            ref = self.other("other.json", {"id": "X", "title": "x", "refs": [WI]}, read={WI: fact("todo")}, read_at=read_at)
            if named:
                self.run_ok("add", "items", json.dumps({"id": "A", "title": "a", "refs": [ref]}))
            self.assertEqual("own states are old" in self.run_ok("refresh"), named)

    def test_every_fault_the_tool_names_can_be_fixed_with_the_tool(self):
        self.path.write_text(json.dumps({"title": "T", "owner": "x", "items": [
            {"title": "no id"}, {"id": 55, "title": "a"}, {"id": "B", "title": "b", "needs": ["GONE"]}]}), encoding="utf-8")
        with mock.patch("sys.stdin", io.StringIO(json.dumps(
                {"board": {"owner": None}, "55": {"id": "A"}, "B": {"needs": None}, "None": {"id": "C"}}))):
            self.run_ok("set", "-")
        self.run_ok("check")

    def test_typing_progress_over_a_pieces_pull_request_is_refused(self):
        self.run_ok("add", "pieces", json.dumps([{"id": "P", "name": "p", "refs": [PR]}, {"id": "G", "name": "g",
                                                "refs": ["gh:o/r#1"]}]))
        self.run_ok("add", "items", '[{"id":"A","title":"a","piece":"P"},{"id":"B","title":"b","piece":"G"}]')
        before = self.path.read_bytes()
        for args in (("set", "A", "status=done", "why=looks finished"),
                     ("add", "items", '{"id":"C","title":"c","piece":"P","status":"active"}')):
            code, out = self.run_board(*args)
            self.assertEqual(code, 1, args)
            self.assertIn("PR 1", out)
        self.assertEqual(self.path.read_bytes(), before)
        self.run_ok("set", "A", "status=blocked", "why=waiting for a vendor")

        # Only reading a GitHub ref shows that it is a pull request. The board must survive finding out.
        self.run_ok("set", "B", "status=done", "why=looks finished")
        facts = {PR: fact("active"), "gh:o/r#1": fact("active", kind="pr")}
        with mock.patch.object(sources, "read_all", return_value=facts):
            self.run_ok("refresh")
        self.run_ok("set", "A", "size=S")
        data = json.loads(self.path.read_text(encoding="utf-8"))
        self.assertEqual(model.compute(data)["status"]["B"], "active")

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
