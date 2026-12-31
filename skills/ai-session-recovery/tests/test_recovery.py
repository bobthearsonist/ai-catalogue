import datetime
import importlib.machinery
import importlib.util
import json
import os
import tempfile
import unittest
import unittest.mock
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def load_script(name):
    path = ROOT / "scripts" / name
    loader = importlib.machinery.SourceFileLoader(f"recovery_{name}", str(path))
    spec = importlib.util.spec_from_loader(loader.name, loader)
    module = importlib.util.module_from_spec(spec)
    loader.exec_module(module)
    return module


class RecoveryTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.renderer = load_script("all")
        cls.claude = load_script("claude-code")
        cls.copilot = load_script("copilot")
        cls.status = load_script("status")
        cls.opencode = load_script("opencode")

    def test_claude_activity_comes_from_transcript(self):
        with tempfile.TemporaryDirectory() as tmp:
            transcript = Path(tmp) / "session.jsonl"
            stamp = "2026-01-02T03:04:05Z"
            transcript.write_text(
                json.dumps({"type": "user", "timestamp": stamp}) + "\n",
                encoding="utf-8",
            )
            future = 2_000_000_000
            os.utime(transcript, (future, future))

            expected = int(
                datetime.datetime.fromisoformat(
                    stamp.replace("Z", "+00:00")
                ).timestamp()
            )
            self.assertEqual(self.claude.last_activity(str(transcript)), expected)

    def test_summary_state_matches_id_or_fork_alias(self):
        index = {"parent-id", "done-id"}
        state = self.renderer.summary_state
        self.assertEqual(state({"id": "done-id"}, index), "ok")
        self.assertEqual(state({"id": "other"}, index), "none")
        # A collapsed child row still counts its parent's summary note.
        self.assertEqual(state({"id": "child", "aliases": ["parent-id"]}, index), "ok")

    def test_note_index_reads_session_lines(self):
        sid = "11111111-1111-1111-1111-111111111111"
        with tempfile.TemporaryDirectory() as tmp:
            note = Path(tmp) / "summary.md"
            note.write_text(f"**Session:** `{sid}`\n", encoding="utf-8")
            os.utime(note, (10_000, 10_000))
            index = self.renderer.note_index({"t": {"notes": [tmp]}}, ["t"])
        self.assertEqual(index, {sid})

    def test_open_marker_and_filter(self):
        marker, is_open = self.renderer.open_marker, self.renderer.is_open
        self.assertEqual(marker({"open_tasks": 3, "summary": "ok"}), "●3 ✓")
        self.assertEqual(marker({"open_tasks": 0, "summary": "none"}), "○")
        self.assertEqual(marker({"open_tasks": None}), "")
        self.assertTrue(is_open({"open_tasks": 2, "summary": "ok"}))
        self.assertTrue(is_open({"open_tasks": 2, "summary": "ok"}))
        self.assertFalse(is_open({"open_tasks": 0, "summary": "ok"}))
        self.assertFalse(is_open({"open_tasks": None, "summary": None}))

    def test_open_tasks_reads_both_store_layouts(self):
        sid = "abcdef12-0000-0000-0000-000000000000"
        with tempfile.TemporaryDirectory() as tmp:
            self.addCleanup(setattr, self.claude, "TASKS", self.claude.TASKS)
            self.claude.TASKS = tmp
            self.assertIsNone(self.claude.open_tasks(sid))
            current = Path(tmp) / "session-abcdef12"
            current.mkdir()
            self.assertEqual(self.claude.open_tasks(sid), 0)
            for i, status in enumerate(["pending", "in_progress", "completed"]):
                (current / f"{i}.json").write_text(json.dumps({"status": status}))
            legacy = Path(tmp) / sid
            legacy.mkdir()
            (legacy / "1.json").write_text(json.dumps({"status": "pending"}))
            (legacy / ".lock").write_text("")
            self.assertEqual(self.claude.open_tasks(sid), 3)

    def test_unknown_profile_is_an_error(self):
        with self.assertRaisesRegex(ValueError, "unknown profile"):
            self.renderer.note_index({"known": {"notes": []}}, ["missing"])

    def test_contexts_resolve_against_vault_path(self):
        profiles = self.renderer.contexts_to_profiles(
            {
                "vault_path": "/vault",
                "contexts": {
                    "work": {"ai_session_folders": ["0 Work/AI Sessions"]},
                    "personal": {"ai_session_folders": ["0 AI Sessions", "Archive"]},
                    "daily-only": {"daily_folder": "Daily"},
                },
            }
        )
        self.assertEqual(
            profiles,
            {
                "work": {"notes": [os.path.join("/vault", "0 Work/AI Sessions")]},
                "personal": {"notes": [os.path.join("/vault", "0 AI Sessions"), os.path.join("/vault", "Archive")]},
            },
        )

    def test_contexts_resolve_against_named_vaults_under_root(self):
        profiles = self.renderer.contexts_to_profiles(
            {
                "vault_path": "/root",
                "default_vault": "Main",
                "contexts": {
                    "work": {"ai_session_folders": ["0 Work/AI Sessions"]},
                    "cars": {"vault": "Recipes", "ai_session_folders": ["AI"]},
                },
            }
        )
        self.assertEqual(
            profiles,
            {
                "work": {"notes": [os.path.join("/root", "Main", "0 Work/AI Sessions")]},
                "cars": {"notes": [os.path.join("/root", "Recipes", "AI")]},
            },
        )

    def test_missing_machine_config_is_an_error(self):
        with self.assertRaisesRegex(ValueError, "obsidian.vault_path"):
            self.renderer.contexts_to_profiles({})

    def test_copilot_timestamp_is_parsed_as_utc(self):
        expected = int(
            datetime.datetime(
                2026, 10, 6, 16, 45, tzinfo=datetime.timezone.utc
            ).timestamp()
        )
        self.assertEqual(self.copilot._epoch("2026-10-06 16:45:00"), expected)

    def test_lineage_reads_fork_links_and_messages(self):
        with tempfile.TemporaryDirectory() as tmp:
            parent = Path(tmp) / "parent.jsonl"
            parent.write_text(
                "\n".join(json.dumps(r) for r in [
                    {"type": "user", "cwd": "/w", "timestamp": "2026-01-01T00:00:00Z",
                     "message": {"content": 'quoted {"type":"continued-in"} text'}},
                    {"type": "continued-in", "continuedInSessionId": "child"},
                ]) + "\n",
                encoding="utf-8",
            )
            stub = Path(tmp) / "child.jsonl"
            stub.write_text(
                json.dumps({"type": "ai-title", "aiTitle": "T"}) + "\n",
                encoding="utf-8",
            )
            self.assertEqual(
                self.claude.lineage(str(parent)), (True, {"child"}, {"child"})
            )
            self.assertEqual(self.claude.lineage(str(stub)), (False, set(), set()))

    def test_collapse_follows_continuation_over_parent_bookkeeping(self):
        # The resume stamps the parent at fork time, so it can look newer.
        nodes = {
            "parent": {"epoch": 300, "has_messages": True,
                       "linked": {"child"}, "continued": {"child"}},
            "child": {"epoch": 290, "has_messages": True,
                      "linked": {"parent"}, "continued": set()},
        }
        self.assertEqual(
            self.claude.collapse_chains(nodes), {"child": (0, ["child", "parent"])}
        )

    def test_collapse_hides_empty_stub_behind_parent(self):
        nodes = {
            "parent": {"epoch": 100, "has_messages": True, "linked": {"stub"}},
            "stub": {"epoch": 200, "has_messages": False, "linked": set()},
        }
        self.assertEqual(
            self.claude.collapse_chains(nodes), {"parent": (1, ["parent", "stub"])}
        )

    def test_collapse_prefers_newest_real_fork_without_marker(self):
        nodes = {
            "old": {"epoch": 100, "has_messages": True, "linked": {"new"}},
            "new": {"epoch": 200, "has_messages": True, "linked": {"old"}},
            "solo": {"epoch": 50, "has_messages": False, "linked": set()},
        }
        self.assertEqual(
            self.claude.collapse_chains(nodes),
            {"new": (0, ["new", "old"]), "solo": (0, ["solo"])},
        )

    def test_collapse_follows_links_to_sessions_not_on_disk(self):
        nodes = {"a": {"epoch": 1, "has_messages": True, "linked": {"gone"}}}
        self.assertEqual(self.claude.collapse_chains(nodes), {"a": (0, ["a"])})

    def test_opencode_db_counts_open_todos_and_flags_subagents(self):
        import sqlite3

        opencode = load_script("opencode")
        with tempfile.TemporaryDirectory() as tmp:
            db = Path(tmp) / "opencode.db"
            con = sqlite3.connect(db)
            con.executescript(
                "CREATE TABLE session (id TEXT PRIMARY KEY, parent_id TEXT,"
                " directory TEXT, title TEXT, time_updated INTEGER);"
                "CREATE TABLE todo (session_id TEXT, status TEXT);"
                "INSERT INTO session VALUES ('ses_a', NULL, '/w', 'Main', 2000),"
                " ('ses_b', 'ses_a', '/w', 'Helper', 3000),"
                " ('ses_c', NULL, '/w', 'Done', 1000);"
                "INSERT INTO todo VALUES ('ses_a', 'pending'), ('ses_a', 'in_progress'),"
                " ('ses_a', 'completed'), ('ses_c', 'completed');"
            )
            con.commit()
            con.close()
            rows = {r["id"]: r for r in opencode.load_db(str(db))}
        self.assertEqual(rows["ses_a"]["open_tasks"], 2)
        self.assertEqual(rows["ses_c"]["open_tasks"], 0)
        self.assertTrue(rows["ses_b"]["subagent"])
        self.assertFalse(rows["ses_a"]["subagent"])
        self.assertIsNone(opencode.load_db(str(Path(tmp) / "missing.db")))

    def test_copilot_counts_blocked_as_open_and_unknown_without_table(self):
        import sqlite3

        sid = "11111111-2222-3333-4444-555555555555"
        with tempfile.TemporaryDirectory() as tmp:
            self.addCleanup(setattr, self.copilot, "STATE_DIR", self.copilot.STATE_DIR)
            self.copilot.STATE_DIR = tmp
            self.assertIsNone(self.copilot.open_tasks(sid))
            (Path(tmp) / sid).mkdir()
            con = sqlite3.connect(Path(tmp) / sid / "session.db")
            con.execute("CREATE TABLE other (x)")
            con.commit()
            self.assertIsNone(self.copilot.open_tasks(sid))
            con.executescript(
                "CREATE TABLE todos (id TEXT PRIMARY KEY, title TEXT, status TEXT);"
                "INSERT INTO todos VALUES ('a','A','pending'), ('b','B','blocked'),"
                " ('c','C','in_progress'), ('d','D','done');"
            )
            con.commit()
            con.close()
            self.assertEqual(self.copilot.open_tasks(sid), 3)

    def test_describe_prefers_pinned_name_then_title_then_prompt(self):
        def write(tmp, records):
            path = Path(tmp) / "s.jsonl"
            path.write_text("\n".join(json.dumps(r) for r in records) + "\n")
            return str(path)

        preamble = {"type": "user", "message": {"content":
                    "This session is being continued from a previous conversation"}}
        prompt = {"type": "user", "message": {"content": "fix the shed AP"}}
        with tempfile.TemporaryDirectory() as tmp:
            d = self.claude.describe_with_source
            self.assertEqual(d(write(tmp, [preamble, prompt])), ("fix the shed AP", False))
            self.assertEqual(
                d(write(tmp, [prompt, {"type": "ai-title", "aiTitle": "Generated"}])),
                ("Generated", True),
            )
            self.assertEqual(
                d(write(tmp, [{"type": "ai-title", "aiTitle": "Generated"},
                              {"type": "agent-name", "agentName": "Pinned"}])),
                ("Pinned", True),
            )

    def test_transcripts_skip_set_aside_files(self):
        sid = "5d9f2c83-4e6b-4a71-8f32-8b7c6d5e4f30"
        with tempfile.TemporaryDirectory() as tmp:
            proj = Path(tmp) / "-w"
            proj.mkdir()
            for name in (f"{sid}.jsonl", f"{sid}.orphaned-1795638911463-55473b59.jsonl",
                         "notes.jsonl"):
                (proj / name).write_text("{}\n")
            self.addCleanup(setattr, self.claude, "PROJECTS", self.claude.PROJECTS)
            self.claude.PROJECTS = tmp
            self.assertEqual([s for s, _ in self.claude.transcripts()], [sid])


    def test_copilot_falls_back_to_immutable_open(self):
        import sqlite3
        calls = []
        real = sqlite3.connect

        def fake(target, **kw):
            calls.append(target)
            if "immutable" not in target:
                raise sqlite3.OperationalError("unable to open database file")
            return real(":memory:")

        self.addCleanup(setattr, self.copilot.sqlite3, "connect", real)
        self.copilot.sqlite3.connect = fake
        self.copilot.connect_ro("/x/store.db").close()
        self.assertEqual(len(calls), 2)
        self.assertIn("immutable=1", calls[1])

    def test_copilot_unreadable_store_fails_loudly(self):
        with tempfile.TemporaryDirectory() as tmp:
            bad = Path(tmp) / "session-store.db"
            bad.write_text("not a database")
            self.addCleanup(setattr, self.copilot, "DB", self.copilot.DB)
            self.copilot.DB = str(bad)
            with self.assertRaises(SystemExit) as ctx:
                self.copilot.emit_tsv()
            self.assertEqual(ctx.exception.code, 1)

    def test_copilot_task_statuses_and_open_count(self):
        import sqlite3
        sid = "cccccccc-0000-0000-0000-000000000000"
        with tempfile.TemporaryDirectory() as tmp:
            self.addCleanup(setattr, self.copilot, "STATE_DIR", self.copilot.STATE_DIR)
            self.copilot.STATE_DIR = tmp
            self.assertIsNone(self.copilot.task_statuses(sid))
            (Path(tmp) / sid).mkdir()
            con = sqlite3.connect(Path(tmp) / sid / "session.db")
            con.execute("CREATE TABLE todos (id, title, status)")
            con.executemany("INSERT INTO todos VALUES (?, 't', ?)",
                            [(1, "pending"), (2, "blocked"), (3, "done")])
            con.commit()
            con.close()
            self.assertEqual(self.copilot.task_statuses(sid),
                             {"pending": 1, "blocked": 1, "done": 1})
            self.assertEqual(self.copilot.open_tasks(sid), 2)

    def test_claude_task_statuses(self):
        sid = "abcdef12-0000-0000-0000-000000000000"
        with tempfile.TemporaryDirectory() as tmp:
            self.addCleanup(setattr, self.claude, "TASKS", self.claude.TASKS)
            self.claude.TASKS = tmp
            self.assertIsNone(self.claude.task_statuses(sid))
            d = Path(tmp) / "session-abcdef12"
            d.mkdir()
            self.assertEqual(self.claude.task_statuses(sid), {})
            for i, st in enumerate(["pending", "completed", "completed"]):
                (d / f"{i}.json").write_text(json.dumps({"status": st}))
            self.assertEqual(self.claude.task_statuses(sid),
                             {"pending": 1, "completed": 2})
            self.assertEqual(self.claude.open_tasks(sid), 1)

    def test_note_matches_reports_paths_and_searched_folders(self):
        sid = "22222222-2222-2222-2222-222222222222"
        with tempfile.TemporaryDirectory() as tmp:
            note = Path(tmp) / "n.md"
            note.write_text(f"**Session:** `{sid}`\n", encoding="utf-8")
            profiles = {"a": {"notes": [tmp]}, "b": {"notes": [tmp + "/missing"]}}
            matches, searched = self.renderer.note_matches(profiles, [])
        self.assertEqual(matches[sid], [str(note)])
        self.assertEqual([(n, e) for n, _, e in searched], [("a", True), ("b", False)])

    def test_status_finds_by_id_alias_and_unique_prefix(self):
        recs = [{"id": "aaaaaaaa-1111", "aliases": ["parent-0000-xx"]},
                {"id": "bbbbbbbb-2222", "aliases": []}]
        find = self.status.find_records
        self.assertEqual(find(recs, "BBBBBBBB-2222"), [recs[1]])
        self.assertEqual(find(recs, "parent-0000-xx"), [recs[0]])
        self.assertEqual(find(recs, "aaaaaaaa"), [recs[0]])
        self.assertEqual(find(recs, "aaaa"), [])  # too short to be a prefix

    def test_status_summarized_with_tasks_is_still_open(self):
        rec = {"id": "i", "client": "copilot", "cwd": "/w", "desc": "d", "aliases": [],
               "resume": "r", "open_tasks": 2}
        self.addCleanup(setattr, self.status, "task_evidence", self.status.task_evidence)
        self.status.task_evidence = lambda r: (r["id"], {"pending": 2})
        item = self.status.describe(rec, self.renderer, {"i": ["/n.md"]}, [])
        self.assertEqual((item["verdict"], item["marker"]), ("OPEN", "●2 ✓"))
        self.status.task_evidence = lambda r: (r["id"], {"completed": 2})
        done = self.status.describe(dict(rec, open_tasks=0), self.renderer,
                                    {"i": ["/n.md"]}, [])
        self.assertEqual((done["verdict"], done["marker"]), ("DONE", "✓"))
        bare = self.status.describe(dict(rec, open_tasks=0), self.renderer, {}, [])
        self.assertEqual((bare["verdict"], bare["marker"]), ("OPEN", "○"))

    def test_failed_adapter_is_reported_not_swallowed(self):
        self.addCleanup(setattr, self.renderer, "ADAPTERS", self.renderer.ADAPTERS)
        self.renderer.ADAPTERS = ["no-such-adapter"]
        failures = []
        import argparse
        self.renderer.collect(argparse.Namespace(all_sessions=False, subagents=False), failures)
        self.assertEqual([n for n, _ in failures], ["no-such-adapter"])
        self.assertIn("INCOMPLETE", self.renderer.failure_banner(failures))


    def test_status_unreadable_tasks_are_unknown_never_done(self):
        rec = {"id": "i", "client": "copilot", "cwd": "/w", "desc": "d", "aliases": [],
               "resume": "r", "open_tasks": 0}
        def boom(_):
            raise OSError("denied")
        self.addCleanup(setattr, self.status, "task_evidence", self.status.task_evidence)
        self.status.task_evidence = boom
        item = self.status.describe(rec, self.renderer, {"i": ["/n.md"]}, [])
        self.assertEqual((item["verdict"], item["marker"]), ("UNKNOWN", "●? ✓"))
        self.status.task_evidence = lambda r: ("i", None)
        item = self.status.describe(dict(rec, open_tasks=None), self.renderer,
                                    {"i": ["/n.md"]}, [])
        self.assertEqual(item["verdict"], "DONE (no task list recorded)")

    def test_claude_broken_task_file_is_unreadable_not_zero(self):
        sid = "abcdef12-0000-0000-0000-000000000000"
        with tempfile.TemporaryDirectory() as tmp:
            self.addCleanup(setattr, self.claude, "TASKS", self.claude.TASKS)
            self.claude.TASKS = tmp
            d = Path(tmp) / "session-abcdef12"
            d.mkdir()
            (d / "1.json").write_text('{"status": "comp')
            self.assertEqual(self.claude.open_tasks(sid), "?")

    def test_claude_chain_counts_come_from_one_source(self):
        with tempfile.TemporaryDirectory() as tmp:
            self.addCleanup(setattr, self.claude, "TASKS", self.claude.TASKS)
            self.claude.TASKS = tmp
            def tasks(sid, *statuses):
                d = Path(tmp) / sid
                d.mkdir(exist_ok=True)
                for i, st in enumerate(statuses):
                    (d / f"{i}.json").write_text(json.dumps({"status": st}))
            tasks("parent", "pending", "pending")
            tasks("child")
            # An empty child list leaves the parent's work speaking.
            self.assertEqual(self.claude.chain_task_statuses("child", ["parent"]),
                             ("parent", {"pending": 2}))
            tasks("child", "completed")
            self.assertEqual(self.claude.chain_task_statuses("child", ["parent"]),
                             ("child", {"completed": 1}))

    def test_claude_fork_branches_are_not_ancestors(self):
        nodes = {
            "a": {"linked": {"b", "c"}, "continued": {"b", "c"}},
            "b": {"linked": {"a"}, "continued": set()},
            "c": {"linked": {"a"}, "continued": set()},
        }
        self.assertEqual(self.claude.ancestors("c", nodes), {"a"})
        self.assertEqual(self.claude.ancestors("b", nodes), {"a"})

    def test_claude_status_rows_cover_branches_and_hidden_chains(self):
        def node(epoch, linked=(), continued=(), recovery=False):
            return {"epoch": epoch, "has_messages": True, "linked": set(linked),
                    "continued": set(continued), "recovery": recovery}
        nodes = {"a": node(1, {"b", "c"}, {"b", "c"}), "b": node(3, {"a"}),
                 "c": node(2, {"a"}), "r": node(4, recovery=True)}
        found = {k: (n["epoch"], "/w", k.upper()) for k, n in nodes.items()}
        recs = [(3, "/w", "b", "B", "", "a,c")]
        self.addCleanup(setattr, self.claude, "TASKS", self.claude.TASKS)
        self.claude.TASKS = "/nonexistent"
        self.claude.add_status_rows(recs, nodes, found, True)
        rows = {r[2]: (r[3], r[5]) for r in recs}
        self.assertEqual(rows["b"], ("B", "a"))
        self.assertEqual(rows["c"], ("(fork branch) C", "a"))
        self.assertEqual(rows["r"][0], "(recovery run) R")

    def test_report_leaves_out_only_the_running_session(self):
        recs = [(2, "/w", "own", "Own", "1", "old"),
                (1, "/w", "fork", "(fork branch) Fork", "1", "old")]
        with unittest.mock.patch.dict(os.environ, {"CLAUDE_CODE_SESSION_ID": "own"}):
            self.assertEqual([r[2] for r in self.claude.without_running_session(recs)],
                             ["fork"])
        with unittest.mock.patch.dict(os.environ):
            os.environ.pop("CLAUDE_CODE_SESSION_ID", None)
            self.assertEqual(self.claude.without_running_session(recs), recs)

    def test_copilot_reads_pending_wal_when_ro_open_fails(self):
        import sqlite3, shutil
        with tempfile.TemporaryDirectory() as tmp:
            src = Path(tmp) / "live.db"
            writer = sqlite3.connect(src)
            writer.execute("PRAGMA journal_mode=WAL")
            writer.execute("PRAGMA wal_autocheckpoint=0")
            writer.execute("CREATE TABLE t (v)")
            writer.commit()
            writer.execute("PRAGMA wal_checkpoint(TRUNCATE)")
            writer.execute("INSERT INTO t VALUES ('in-wal')")
            writer.commit()
            real = sqlite3.connect

            def fake(target, **kw):
                if "mode=ro" in str(target):
                    raise sqlite3.OperationalError("unable to open database file")
                return real(target, **kw)

            self.addCleanup(setattr, self.copilot.sqlite3, "connect", real)
            self.copilot.sqlite3.connect = fake
            con = self.copilot.connect_ro(str(src))
            self.assertEqual(con.execute("SELECT v FROM t").fetchall(), [("in-wal",)])
            con.close()
            writer.close()

    def test_opencode_unreadable_db_fails_loudly(self):
        with tempfile.TemporaryDirectory() as tmp:
            bad = Path(tmp) / "opencode.db"
            bad.write_text("not a database")
            with self.assertRaises(SystemExit) as ctx:
                self.opencode.load_db(str(bad))
            self.assertEqual(ctx.exception.code, 1)


    def test_report_shows_fork_branch_work_without_hidden_chains(self):
        def node(epoch, linked=(), continued=(), recovery=False):
            return {"epoch": epoch, "has_messages": True, "linked": set(linked),
                    "continued": set(continued), "recovery": recovery}
        nodes = {"a": node(1, {"b", "c"}, {"b", "c"}), "b": node(3, {"a"}),
                 "c": node(2, {"a"}), "r": node(4, recovery=True)}
        found = {k: (n["epoch"], "/w", k.upper()) for k, n in nodes.items()}
        recs = [(3, "/w", "b", "B", "", "a,c")]
        with tempfile.TemporaryDirectory() as tmp:
            self.addCleanup(setattr, self.claude, "TASKS", self.claude.TASKS)
            self.claude.TASKS = tmp
            for sid, status in (("b", "completed"), ("c", "pending")):
                (Path(tmp) / sid).mkdir()
                (Path(tmp) / sid / "1.json").write_text(json.dumps({"status": status}))
            self.claude.add_status_rows(recs, nodes, found, False)
        self.assertEqual({r[2]: r[4] for r in recs}, {"b": "0", "c": "1"})

    def test_status_verdict_follows_the_evidence_it_prints(self):
        rec = {"id": "i", "client": "claude", "cwd": "/w", "desc": "d", "aliases": [],
               "resume": "r", "open_tasks": None}
        self.addCleanup(setattr, self.status, "task_evidence", self.status.task_evidence)
        self.status.task_evidence = lambda r: ("stub", {"pending": 2})
        item = self.status.describe(rec, self.renderer, {"i": ["/n.md"]}, [])
        self.assertEqual((item["verdict"], item["open_tasks"]), ("OPEN", 2))

    @unittest.skipIf(os.name == "nt", "chmod does not block listing on Windows")
    def test_unlistable_task_directory_is_unreadable(self):
        sid = "abcdef12-0000-0000-0000-000000000000"
        with tempfile.TemporaryDirectory() as tmp:
            self.addCleanup(setattr, self.claude, "TASKS", self.claude.TASKS)
            self.claude.TASKS = tmp
            os.chmod(tmp, 0)
            try:
                self.assertEqual(self.claude.open_tasks(sid), "?")
            finally:
                os.chmod(tmp, 0o700)


if __name__ == "__main__":
    unittest.main()
