"""Run with: python -m unittest discover -s statusline/tests"""
import json
import os
import pathlib
import re
import shutil
import subprocess
import tempfile
import time
import unittest

SCRIPT = pathlib.Path(__file__).parents[1] / "statusline.sh"
# On Windows a bare "bash" can start WSL's instead of the one on PATH.
BASH = shutil.which("bash")
HOUR, DAY = 3600, 86400
# MSYS_NO_PATHCONV would keep Git Bash from giving jq a path that it can open.
DROPPED = ("CLAUDE_STATUSLINE_DEBUG", "GIT_DIR", "GIT_WORK_TREE", "MSYS_NO_PATHCONV")


@unittest.skipUnless(shutil.which("jq"), "the status line needs jq")
class StatusLine(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = pathlib.Path(tmp.name)
        self.repo = self.home / "demo"
        self.repo.mkdir()
        subprocess.run(["git", "init", "-q", str(self.repo)], check=True)
        subprocess.run(["git", "-C", str(self.repo), "symbolic-ref", "HEAD", "refs/heads/feat/demo"], check=True)

        # Stands in for the real CLI, which these tests must never start.
        self.started = self.home / "claude-was-started"
        stub = self.home / "bin" / "claude"
        stub.parent.mkdir()
        stub.write_text('#!/bin/sh\n: > "$HOME/claude-was-started"\n', newline="\n")
        stub.chmod(0o755)

    def render(self, **payload):
        """Returns the items of each row, without colors."""
        base = {k: v for k, v in os.environ.items() if k not in DROPPED}
        path = os.pathsep.join([str(self.home / "bin"), os.environ["PATH"]])
        done = subprocess.run([BASH, SCRIPT.as_posix()], input=json.dumps(payload), text=True,
                              env={**base, "HOME": str(self.home), "PATH": path, "LC_ALL": "C"},
                              cwd=self.repo, encoding="utf-8", capture_output=True, check=True)
        self.assertEqual(done.stderr, "")
        self.assertFalse(self.started.exists())
        plain = re.sub(r"\x1b\[[\d;]*m", "", done.stdout)
        return [row.split("    ") for row in plain.splitlines()]

    def transcript(self, *lines):
        path = self.home / "session.jsonl"
        path.write_text("".join(line + "\n" for line in lines), encoding="utf-8", newline="\n")
        return path.as_posix()

    def test_shows_every_field(self):
        (self.home / ".claude.json").write_text(json.dumps({"oauthAccount": {"emailAddress": "you@example.com"}}))
        now = int(time.time())
        where, usage = self.render(
            model={"display_name": "Opus"},
            effort={"level": "high"},
            context_window={"used_percentage": 42.4, "total_input_tokens": 1_250_000, "total_output_tokens": 8_900},
            cost={"total_cost_usd": 1.5},
            rate_limits={"five_hour": {"used_percentage": 61, "resets_at": now + 2 * HOUR},
                         "seven_day": {"used_percentage": 97, "resets_at": now + 3 * DAY}},
            workspace={"project_dir": "C:\\src\\home", "current_dir": "C:\\src\\demo"},
            session_id="s-1",
        )
        self.assertEqual(where, ["Opus·high·ultra ○", "workspace home", "folder demo", "branch feat/demo",
                                 "account @example", "session s-1"])
        # The clock times depend on the time zone.
        self.assertRegex(usage.pop(1), r"^5h ▰▰▰▰▰▰▱▱▱▱ 61% resets \d{1,2}:\d\d[ap]m$")
        self.assertRegex(usage.pop(1), r"^week ▰▰▰▰▰▰▰▰▰▰ 97% resets \w{3} \d{1,2}:\d\d[ap]m$")
        self.assertEqual(usage, ["context ▰▰▰▰▱▱▱▱▱▱ 42%", "cost $1.50", "tokens ↓1.2M ↑8.9K"])

    def test_copes_with_what_is_missing(self):
        empty = "▱" * 10
        self.assertEqual(self.render(), [
            ["?·ultra ○", "workspace none", "folder none", "branch feat/demo"],
            [f"context {empty} 0%", f"5h {empty} 0%", f"week {empty} 0%", "cost $0.00", "tokens ↓0 ↑0"],
        ])

    def test_names_a_linked_worktree(self):
        where, _ = self.render(workspace={"project_dir": "/w/home", "current_dir": "/r/demo-fix", "git_worktree": "demo-fix"})
        self.assertEqual(where[1:3], ["workspace home", "worktree demo-fix"])

    def test_ultra_follows_the_latest_record(self):
        on = '{"attachment":{"type":"ultra_effort_enter"}}'
        off = '{"attachment":{"type":"ultra_effort_exit"}}'
        quoted = json.dumps({"content": on})
        for lines, dot in (((on,), "●"), ((on, off), "○"), ((off, on), "●"), ((quoted,), "○")):
            with self.subTest(lines=lines):
                where, _ = self.render(transcript_path=self.transcript(*lines))
                self.assertEqual(where[0], f"?·ultra {dot}")

    def test_ultra_falls_back_to_the_setting(self):
        settings = self.home / ".claude" / "settings.json"
        settings.parent.mkdir()
        settings.write_text('{"ultracode": true}')
        self.assertEqual(self.render()[0][0], "?·ultra ●")
        off = self.transcript('{"attachment":{"type":"ultra_effort_exit"}}')
        self.assertEqual(self.render(transcript_path=off)[0][0], "?·ultra ○")


if __name__ == "__main__":
    unittest.main()
