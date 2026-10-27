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

    def test_summarized_filter_keeps_stale_and_unknown_sessions(self):
        summarized_id = "11111111-1111-1111-1111-111111111111"
        stale_id = "22222222-2222-2222-2222-222222222222"
        unknown_id = "33333333-3333-3333-3333-333333333333"

        with tempfile.TemporaryDirectory() as tmp:
            note = Path(tmp) / "summary.md"
            note.write_text(
                f"**Session:** `{summarized_id}`\n"
                f"**Session:** {stale_id}\n",
                encoding="utf-8",
            )
            noted_at = 10_000
            os.utime(note, (noted_at, noted_at))
            profiles = {"test": {"notes": [tmp]}}
            records = [
                {"id": summarized_id, "epoch": noted_at - 1},
                {
                    "id": stale_id,
                    "epoch": noted_at + self.renderer.RESUME_GRACE_S + 1,
                },
                {"id": unknown_id, "epoch": noted_at},
            ]

            result = self.renderer.filter_summarized(records, profiles, ["test"])

        self.assertEqual([record["id"] for record in result], [stale_id, unknown_id])
        self.assertTrue(result[0]["stale_summary"])
        self.assertNotIn("stale_summary", result[1])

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


if __name__ == "__main__":
    unittest.main()
