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
        """Returns the line's parts, without colors."""
        base = {k: v for k, v in os.environ.items() if k not in DROPPED}
        path = os.pathsep.join([str(self.home / "bin"), os.environ["PATH"]])
        done = subprocess.run([BASH, SCRIPT.as_posix()], input=json.dumps(payload), text=True,
                              env={**base, "HOME": str(self.home), "PATH": path, "LC_ALL": "C"},
                              cwd=self.repo, encoding="utf-8", capture_output=True, check=True)
        self.assertEqual(done.stderr, "")
        self.assertFalse(self.started.exists())
        return re.sub(r"\x1b\[[\d;]*m", "", done.stdout).rstrip("\n").split(" │ ")

    def test_shows_every_field(self):
        (self.home / ".claude.json").write_text(json.dumps({"oauthAccount": {"emailAddress": "you@example.com"}}))
        now = int(time.time())
        parts = self.render(
            model={"display_name": "Opus"},
            context_window={"used_percentage": 42.4, "total_input_tokens": 1_250_000, "total_output_tokens": 8_900},
            cost={"total_cost_usd": 1.5},
            rate_limits={"five_hour": {"used_percentage": 61, "resets_at": now + 2 * HOUR + 90},
                         "seven_day": {"used_percentage": 23, "resets_at": now + 3 * DAY + HOUR + 90}},
            workspace={"current_dir": "C:\\src\\demo"},
            session_id="s-1",
        )
        limits = parts.pop(3)
        self.assertEqual(parts, ["Opus", "ctx:42%", "$1.5000", "feat/demo", "demo", "@example", "s-1", "↓1.2M ↑8.9K"])
        # The clock times depend on the time zone.
        self.assertRegex(limits, r"^5h:61% \(2h01m→\d{1,2}:\d\d[ap]m\) 7d:23% \(3d01h→\w{3} \d{1,2}:\d\d[ap]m\)$")

    def test_leaves_out_what_is_missing(self):
        self.assertEqual(self.render(), ["?", "ctx:0%", "$0.0000", "5h:0% 7d:0%", "feat/demo", "↓0 ↑0"])


if __name__ == "__main__":
    unittest.main()
