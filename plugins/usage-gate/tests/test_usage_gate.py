"""Run with: python -m unittest discover -s plugins/usage-gate/tests"""
import json
import os
import pathlib
import shutil
import subprocess
import tempfile
import time
import unittest

PLUGIN = pathlib.Path(__file__).parents[1]
# On Windows a bare "bash" can start WSL's instead of the one on PATH.
BASH = shutil.which("bash")
HOUR, DAY = 3600, 86400
DROPPED = ("COPILOT_PLUGIN_ROOT", "CLAUDE_CONFIG_DIR", "USAGE_GATE_5H", "USAGE_GATE_7D")


class TempHome(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = pathlib.Path(tmp.name)
        self.dir = self.home / ".claude" / "usage-gate"
        self.dir.mkdir(parents=True)
        self.state = self.dir / "state"
        self.now = int(time.time())

    def run_script(self, path, *args, stdin="", **env):
        base = {k: v for k, v in os.environ.items() if k not in DROPPED}
        done = subprocess.run([BASH, (PLUGIN / path).as_posix(), *args], input=stdin, text=True,
                              env={**base, "HOME": str(self.home), **env}, encoding="utf-8",
                              capture_output=True, check=True)
        self.assertEqual(done.stderr, "")
        return done.stdout


class Gate(TempHome):
    def gate(self, five, week, event="prompt", prompt="hi", session="s-1", **env):
        """Returns the reason for a stop, or None when the gate lets the event through."""
        self.state.write_text(f"{five[0]} {five[1]} {week[0]} {week[1]} org\n", newline="\n", encoding="utf-8")
        out = self.run_script("hooks/usage-gate.sh", event, 
                              stdin=json.dumps({"session_id": session, "prompt": prompt}), **env)
        if not out:
            return None
        reply = json.loads(out)
        if event == "prompt":
            if "decision" not in reply:
                self.context = reply["hookSpecificOutput"]["additionalContext"]
                return None
            self.assertEqual(reply["decision"], "block")
            return reply["reason"]
        self.assertEqual(reply["hookSpecificOutput"]["permissionDecision"], "deny")
        return reply["hookSpecificOutput"]["permissionDecisionReason"]

    def setUp(self):
        super().setUp()
        self.low = (5, self.now + HOUR)
        self.spent_week = (90, self.now + 3 * DAY + 90)

    def test_passes_below_both_limits(self):
        self.assertIsNone(self.gate((89, self.now + HOUR), (89, self.now + DAY)))

    def test_stops_at_either_limit(self):
        for event in ("prompt", "tool"):
            reason = self.gate((90, self.now + HOUR + 90), (14, self.now + DAY), event)
            self.assertIn("90% of the 5-hour limit is used (the gate is set to 90%). It resets in 1h", reason)
            self.assertIn("The weekly limit is at 14%.", reason)
            reason = self.gate(self.low, self.spent_week, event)
            self.assertIn("90% of the weekly limit is used (the gate is set to 90%). It resets in 3d 0h.", reason)

    def test_ignores_a_reading_after_its_reset(self):
        self.assertIsNone(self.gate((100, self.now - 5), (100, self.now - 5)))
        self.assertIn("weekly", self.gate((100, self.now - 5), self.spent_week))

    def test_passes_without_readings(self):
        self.assertEqual(self.run_script("hooks/usage-gate.sh", "tool", stdin="{}"), "")

    def test_percentages_can_be_changed(self):
        self.assertIsNone(self.gate(self.low, self.spent_week, USAGE_GATE_7D="95"))
        self.assertIn("5-hour", self.gate(self.low, (1, self.now + DAY), USAGE_GATE_5H="5"))

    def test_a_mistyped_percentage_does_not_stop_everything(self):
        week = (14, self.now + DAY)
        for typed, limit in (("95%", 95), (" 95 % ", 95), ("95.5", 90), ("0.95", 90), ("ninety", 90),
                             ('95"', 90), ("9" * 20, 90)):
            with self.subTest(typed):
                self.assertIsNone(self.gate((limit - 1, self.now + HOUR), week, USAGE_GATE_5H=typed))
                reason = self.gate((limit, self.now + HOUR), week, USAGE_GATE_5H=typed)
                self.assertIn(f"(the gate is set to {limit}%)", reason)
                self.assertEqual("USAGE_GATE_5H is not a whole number from 0 to 999999999" in reason, limit == 90)
        self.assertIsNone(self.gate(self.low, self.spent_week, USAGE_GATE_7D="95%"))
        self.assertIn("USAGE_GATE_7D is not", self.gate(self.low, self.spent_week, USAGE_GATE_7D="ninety"))

    def test_digits_of_other_scripts_do_not_stop_everything(self):
        # Only some locales count these as part of the range 0-9.
        locale = {"LC_ALL": "en_US.UTF-8"}
        if subprocess.run([BASH, "-c", "[[ \u00b2 =~ [0-9] ]]"], env={**os.environ, **locale}, capture_output=True).returncode:
            self.skipTest("needs a locale that sorts other digits between 0 and 9")
        for typed in ("9\u00b2", "\u0669\u0665"):
            self.assertIsNone(self.gate(self.low, (14, self.now + DAY), USAGE_GATE_5H=typed, **locale), typed)

    def test_a_damaged_reading_does_not_stop_everything(self):
        later, week = self.now + HOUR, (14, self.now + DAY)
        for damaged in (("9" * 25, later), ("95x", later), (95, "9" * 25), (95, f"0{later}"), ("9\u00b2", later)):
            for event in ("prompt", "tool"):
                with self.subTest(damaged, event=event):
                    self.assertIsNone(self.gate(damaged, week, event))
            with self.subTest(damaged, event="override"):
                self.assertIsNone(self.gate(damaged, week, prompt="OVERRIDE go"))
                self.assertIn("300 minutes", self.context)
                (self.dir / "overrides" / "s-1").unlink()
        # The other limit still counts.
        self.assertIn("weekly", self.gate(("9" * 25, later), self.spent_week))

    def test_zero_stops_everything(self):
        self.assertIn("set to 0%", self.gate((0, self.now + HOUR), (14, self.now + DAY), USAGE_GATE_5H="0"))

    def test_override_covers_the_tool_calls_that_follow(self):
        self.assertIsNone(self.gate(self.low, self.spent_week, prompt="OVERRIDE go"))
        self.assertIn("approval to spend", self.context)
        self.assertIsNone(self.gate(self.low, self.spent_week, "tool"))
        for until in (self.now - 1, 9999999999):
            (self.dir / "overrides" / "s-1").write_text(f"{until}\n", newline="\n")
            self.assertIsNotNone(self.gate(self.low, self.spent_week, "tool"))

    def test_override_lasts_until_the_five_hour_limit_resets(self):
        grant = self.dir / "overrides" / "s-1"
        self.gate((95, self.now + 2 * HOUR), (14, self.now + DAY), prompt="OVERRIDE")
        self.assertEqual(int(grant.read_text()), self.now + 2 * HOUR)
        self.gate((95, self.now + HOUR), (14, self.now + DAY), prompt="OVERRIDE", USAGE_GATE_5H="95%")
        self.assertEqual(int(grant.read_text()), self.now + HOUR)
        self.gate((5, self.now + 60), self.spent_week, prompt="OVERRIDE")
        self.assertAlmostEqual(int(grant.read_text()), self.now + 5 * HOUR, delta=60)

    def test_a_stopped_session_is_recorded_until_it_goes_on(self):
        five, week = (95, self.now + 2 * HOUR), (14, self.now + DAY)
        record = self.dir / "stopped" / "s-1"
        for event in ("prompt", "tool"):
            self.gate(five, week, event)
            stopped, reset = map(int, record.read_text().split())
            self.assertAlmostEqual(stopped, self.now, delta=60)
            self.assertEqual(reset, five[1])
            self.assertIsNone(self.gate((3, self.now + 6 * HOUR), week, event))
            self.assertFalse(record.exists())
        self.gate(five, self.spent_week)
        self.assertEqual(int(record.read_text().split()[1]), self.spent_week[1])

    def test_an_override_clears_only_its_own_record(self):
        for session in ("s-1", "s-2"):
            self.gate(self.low, self.spent_week, "tool", session=session)
        self.gate(self.low, self.spent_week, prompt="OVERRIDE")
        self.assertEqual([f.name for f in (self.dir / "stopped").iterdir()], ["s-2"])

    def test_override_leaves_other_sessions_stopped(self):
        self.gate(self.low, self.spent_week, prompt="OVERRIDE")
        for event in ("prompt", "tool"):
            self.assertIsNotNone(self.gate(self.low, self.spent_week, event, session="s-2"))

    def test_only_a_line_that_starts_with_the_word_unlocks(self):
        reason = self.gate(self.low, self.spent_week)
        for text in (f"<task-notification>\nStopped: {reason}\n</task-notification>", "what does OVERRIDE do?", "OVERRIDES"):
            self.assertIsNotNone(self.gate(self.low, self.spent_week, prompt=text), text)
        self.assertIsNone(self.gate(self.low, self.spent_week, prompt="<note>x</note>\n\nOVERRIDE"))

    def tool(self, name, **tool_input):
        payload = {"session_id": "s-1", "cwd": "/x/usage-gate/off", "tool_name": name, "tool_input": tool_input}
        out = self.run_script("hooks/usage-gate.sh", "tool", stdin=json.dumps(payload))
        return json.loads(out)["hookSpecificOutput"]["permissionDecisionReason"] if out else ""

    def test_agents_cannot_change_the_switches_even_when_unlocked(self):
        self.gate(self.low, self.spent_week, prompt="OVERRIDE")
        for command in ("touch ~/.claude/usage-gate/off", "echo 1 > ~/.claude/usage-gate/overrides/s-2",
                        "rm -r ~/.claude/usage-gate/*", "rm ~/.claude/usage-gate/state"):
            self.assertIn("only the user", self.tool("Bash", command=command), command)
        self.assertIn("only the user", self.tool("Write", content="1", file_path="C:\\x\\.claude\\usage-gate\\off"))
        self.assertIn("only the user", self.tool("Edit", file_path="/h/.claude/settings.json", new_string='"disableAllHooks": true'))

    def test_leaves_setup_and_reading_alone(self):
        self.assertEqual(self.tool("Read", file_path="/h/.claude/usage-gate/state"), "")
        self.assertEqual(self.tool("Write", content="x", file_path="/h/.claude/usage-gate/my-statusline.sh"), "")
        self.assertEqual(self.tool("Edit", file_path="/h/.claude/settings.json",
                                   new_string="bash ~/.claude/usage-gate/statusline.sh"), "")

    def test_off_lasts_a_day(self):
        off = self.dir / "off"
        off.touch()
        self.assertIsNone(self.gate(self.low, self.spent_week, "tool"))
        self.assertAlmostEqual(int(off.read_text()), self.now + DAY, delta=60)
        off.write_text(f"{self.now - 1}\n", newline="\n")
        self.assertIsNotNone(self.gate(self.low, self.spent_week, "tool"))
        self.assertFalse(off.exists())

    def test_leaves_copilot_alone(self):
        self.assertIsNone(self.gate(self.low, self.spent_week, COPILOT_PLUGIN_ROOT="x"))


class StatusLine(TempHome):
    def render(self, five=None, week=None, org="org-a"):
        account = {"cachedArtifactRoster": {"organizationUuid": "stale"},
                   "oauthAccount": {"emailAddress": "a@example.com", "organizationUuid": org}}
        (self.home / ".claude.json").write_text(json.dumps(account, indent=2))
        limits = {name: {"used_percentage": w[0], "resets_at": w[1]}
                  for name, w in (("five_hour", five), ("seven_day", week)) if w}
        out = self.run_script("scripts/statusline.sh", stdin=json.dumps({"rate_limits": limits}))
        return out.strip(), self.state.read_text().split() if self.state.exists() else None

    def test_records_and_shows_both_limits(self):
        out, state = self.render((40.7, self.now + HOUR), (20, self.now + DAY))
        self.assertEqual(out, "5h 40% | week 20%")
        self.assertEqual(state, ["40", str(self.now + HOUR), "20", str(self.now + DAY), "org-a"])

    def test_replaces_a_damaged_reading(self):
        five, week = (40, self.now + HOUR), (20, self.now + DAY)
        for damaged in (f"{'9' * 25} {five[1]}", f"{'9' * 15} {five[1]}", f"95 {'9' * 25}", f"95 0{five[1]}"):
            with self.subTest(damaged):
                self.state.write_text(f"{damaged} 20 {week[1]} org-a\n", newline="\n")
                self.assertEqual(self.render(five, week)[1], ["40", str(five[1]), "20", str(week[1]), "org-a"])

    def test_an_idle_session_cannot_lower_a_reading(self):
        five, week = (95, self.now + HOUR), (92, self.now + DAY)
        _, state = self.render(five, week)
        self.assertEqual(self.render((7, five[1]), (1, week[1]))[1], state)
        self.assertEqual(self.render()[1], state)

    def test_a_new_window_or_organization_starts_over(self):
        week = (92, self.now + DAY)
        self.render((95, self.now + HOUR), week)
        self.assertEqual(self.render((3, self.now + 6 * HOUR), week)[1][:3], ["3", str(self.now + 6 * HOUR), "92"])
        state = self.render((2, self.now + 60), (1, self.now + HOUR), org="org-b")[1]
        self.assertEqual((state[0], state[2], state[4]), ("2", "1", "org-b"))

    def test_records_nothing_without_limits(self):
        self.assertEqual(self.render(), ("", None))

    def test_runs_the_users_own_status_line_with_the_same_input(self):
        (self.dir / "my-statusline.sh").write_text("cat", newline="\n")
        out, state = self.render((40, self.now + HOUR), (20, self.now + DAY))
        self.assertEqual(json.loads(out)["rate_limits"]["five_hour"]["used_percentage"], 40)
        self.assertEqual(state[0], "40")


class SessionStart(TempHome):
    def test_says_so_until_readings_arrive(self):
        message = json.loads(self.run_script("hooks/session-start.sh"))["systemMessage"]
        self.assertIn("will not stop anything", message)
        for script in (PLUGIN / "scripts").iterdir():
            self.assertEqual((self.dir / script.name).read_bytes(), script.read_bytes(), script.name)
        self.state.write_text(f"1 {self.now + HOUR} 1 {self.now + DAY} org\n", newline="\n")
        self.assertEqual(self.run_script("hooks/session-start.sh"), "")

    def test_is_quiet_once_connected(self):
        settings = {"statusLine": {"type": "command", "command": "bash ~/.claude/usage-gate/statusline.sh"}}
        (self.home / ".claude" / "settings.json").write_text(json.dumps(settings))
        self.assertEqual(self.run_script("hooks/session-start.sh"), "")


if __name__ == "__main__":
    unittest.main()
