import datetime
import importlib.machinery
import importlib.util
import json
import os
import tempfile
import unittest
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
        index = {"parent-id": 10_000, "done-id": 10_000}
        grace = self.renderer.RESUME_GRACE_S
        state = self.renderer.summary_state
        self.assertEqual(state({"id": "done-id", "epoch": 9_999}, index), "ok")
        self.assertEqual(
            state({"id": "done-id", "epoch": 10_000 + grace + 1}, index), "stale"
        )
        self.assertEqual(state({"id": "other", "epoch": 1}, index), "none")
        # A collapsed child row still counts its parent's summary note.
        self.assertEqual(
            state({"id": "child", "aliases": ["parent-id"], "epoch": 9_000}, index),
            "ok",
        )

    def test_note_index_reads_session_lines(self):
        sid = "11111111-1111-1111-1111-111111111111"
        with tempfile.TemporaryDirectory() as tmp:
            note = Path(tmp) / "summary.md"
            note.write_text(f"**Session:** `{sid}`\n", encoding="utf-8")
            os.utime(note, (10_000, 10_000))
            index = self.renderer.note_index({"t": {"notes": [tmp]}}, ["t"])
        self.assertEqual(index, {sid: 10_000})

    def test_open_marker_and_filter(self):
        marker, is_open = self.renderer.open_marker, self.renderer.is_open
        self.assertEqual(marker({"open_tasks": 3, "summary": "ok"}), "●3 ✓")
        self.assertEqual(marker({"open_tasks": 0, "summary": "none"}), "○")
        self.assertEqual(marker({"open_tasks": None}), "")
        self.assertTrue(is_open({"open_tasks": 2, "summary": "ok"}))
        self.assertTrue(is_open({"open_tasks": 0, "summary": "stale"}))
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
                "work": {"notes": ["/vault/0 Work/AI Sessions"]},
                "personal": {"notes": ["/vault/0 AI Sessions", "/vault/Archive"]},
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
                "work": {"notes": ["/root/Main/0 Work/AI Sessions"]},
                "cars": {"notes": ["/root/Recipes/AI"]},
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


if __name__ == "__main__":
    unittest.main()
