#!/usr/bin/env python3
"""Check the writing-check plugin: its manifest, its hook, and its script.

Usage: python3 tests/test_writing_check.py
Standard library only. Writes only under a temporary directory.
"""

from __future__ import annotations

import json
import re
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
PLUGIN = REPO / "harness" / "plugins" / "writing-check"
SCRIPT = PLUGIN / "scripts" / "remind.py"
REMINDER = PLUGIN / "reminder.md"

TASK_REPORT = """<task-notification>
<task-id>b1</task-id>
<status>completed</status>
<summary>Background command "Run the checks" completed (exit code 0)</summary>
</task-notification>"""
AGENT_REPORT = """<agent-message from="a1">
[Subagent hand-back] The text below is the final report of a subagent.
  pong
</agent-message>"""


def load(path: Path) -> dict:
    return json.loads(path.read_text(encoding="utf-8"))


def handlers(hooks: dict, event: str) -> list[dict]:
    return [h for group in hooks["hooks"].get(event, []) for h in group["hooks"]]


class Manifests(unittest.TestCase):
    def test_marketplace_points_at_the_plugin(self) -> None:
        market = load(REPO / ".claude-plugin" / "marketplace.json")
        self.assertTrue(market["name"])
        self.assertTrue(market["owner"]["name"])
        entries = {p["name"]: p["source"] for p in market["plugins"]}
        self.assertEqual(entries, {"writing-check": "./harness/plugins/writing-check"})

    def test_plugin_manifest_names_the_plugin(self) -> None:
        manifest = load(PLUGIN / ".claude-plugin" / "plugin.json")
        self.assertEqual(manifest["name"], "writing-check")
        self.assertTrue(manifest["description"])


class Hooks(unittest.TestCase):
    def setUp(self) -> None:
        self.hooks = load(PLUGIN / "hooks" / "hooks.json")

    def test_a_prompt_and_a_compaction_are_hooked_and_nothing_else(self) -> None:
        # The answer is not reviewed when the turn ends, so no Stop hook and
        # no list of written documents for one to read.
        self.assertEqual(set(self.hooks["hooks"]), {"UserPromptSubmit", "SessionStart"})

    def test_a_compaction_brings_the_reminder_back(self) -> None:
        # Compaction summarizes away what hooks added earlier, and it can come
        # in the middle of a turn, with no prompt after it. The other sources
        # of SessionStart are followed by a prompt, which brings the reminder.
        groups = self.hooks["hooks"].get("SessionStart", [])
        self.assertEqual([g.get("matcher") for g in groups], ["compact"])
        (handler,) = handlers(self.hooks, "SessionStart")
        self.assertEqual(handler["type"], "command")
        self.assertEqual(
            handler["command"],
            'python3 "${CLAUDE_PLUGIN_ROOT}/scripts/remind.py" SessionStart',
        )

    def test_a_prompt_brings_the_reminder_without_a_model_call(self) -> None:
        (handler,) = handlers(self.hooks, "UserPromptSubmit")
        self.assertEqual(handler["type"], "command")
        self.assertEqual(
            handler["command"], 'python3 "${CLAUDE_PLUGIN_ROOT}/scripts/remind.py"'
        )


class Reminder(unittest.TestCase):
    """The text put before Claude with a prompt and after a compaction."""

    def remind(
        self, stdin: str, *args: str, script: Path = SCRIPT
    ) -> subprocess.CompletedProcess:
        return subprocess.run(
            [sys.executable, str(script), *args],
            input=stdin, capture_output=True, text=True, check=False,
        )

    def test_the_reminder_reaches_claude_as_added_context(self) -> None:
        # A hook input that cannot be read still brings the reminder.
        for stdin in (json.dumps({"session_id": "s", "prompt": "hello"}), "not json", ""):
            result = self.remind(stdin)
            self.assertEqual((result.returncode, result.stderr), (0, ""), stdin)
            self.assertEqual(
                json.loads(result.stdout),
                {
                    "hookSpecificOutput": {
                        "hookEventName": "UserPromptSubmit",
                        "additionalContext": REMINDER.read_text(encoding="utf-8").strip(),
                    }
                },
            )

    def test_a_report_of_delegated_work_does_not_bring_the_reminder(self) -> None:
        # UserPromptSubmit also fires when background work reports back, so
        # five subagents would bring the same text five times. The shapes are
        # those Claude Code 2.1.353 passed as the prompt on 2026-12-20.
        for prompt in (TASK_REPORT, AGENT_REPORT, f"{TASK_REPORT}\n{AGENT_REPORT}\n"):
            result = self.remind(json.dumps({"prompt": prompt}))
            self.assertEqual(
                (result.returncode, result.stdout, result.stderr), (0, "", ""), prompt
            )

    def test_every_other_prompt_brings_the_reminder(self) -> None:
        for prompt in (
            f"{TASK_REPORT}\nNow fix the second finding.",
            f"What does this mean?\n{AGENT_REPORT}",
            "Explain the <task-notification> tag.",
            # Another session's message can start new work.
            '<agent-message from="other">\nPlease review the plan.\n</agent-message>',
            None,
        ):
            result = self.remind(json.dumps({"prompt": prompt}))
            self.assertEqual((result.returncode, result.stderr), (0, ""), prompt)
            self.assertIn("additionalContext", result.stdout, prompt)

    def test_a_compaction_brings_the_reminder_whatever_the_input_says(self) -> None:
        result = self.remind(json.dumps({"prompt": TASK_REPORT}), "SessionStart")
        self.assertIn("additionalContext", result.stdout)

    def test_the_output_names_the_event_that_called_the_script(self) -> None:
        result = self.remind("{}", "SessionStart")
        self.assertEqual((result.returncode, result.stderr), (0, ""))
        output = json.loads(result.stdout)["hookSpecificOutput"]
        self.assertEqual(output["hookEventName"], "SessionStart")
        self.assertEqual(
            output["additionalContext"], REMINDER.read_text(encoding="utf-8").strip()
        )

    def test_a_missing_reminder_does_not_disturb_the_prompt(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            scripts = Path(tmp) / "plugin" / "scripts"
            scripts.mkdir(parents=True)
            copy = scripts / SCRIPT.name
            copy.write_bytes(SCRIPT.read_bytes())
            result = self.remind("{}", script=copy)
        self.assertEqual((result.returncode, result.stdout, result.stderr), (0, "", ""))

    def test_the_reminder_points_at_the_rules_and_fits_the_hook_output_cap(self) -> None:
        text = REMINDER.read_text(encoding="utf-8")
        # The only size limit is Claude Code's own: the hooks reference caps
        # `additionalContext` at 10,000 characters, and past the cap it puts
        # a file path and a preview in place of the text.
        self.assertLessEqual(len(text), 10_000)
        # The criteria stay in the installed rules: the reminder names them,
        # and each is one this repository installs.
        self.assertIn("field of the work from the conversation", text)
        named = set(re.findall(r"rules/([a-z-]+\.md)", text))
        self.assertEqual(
            named, {"communication.md", "delegation.md", "standards.md", "safety.md"}
        )
        for name in named:
            self.assertTrue((REPO / "harness" / "rules" / name).is_file(), name)

    def test_the_reminder_does_not_promise_a_review(self) -> None:
        # No reviewer runs when the turn ends, so the reminder must not say one does.
        self.assertNotIn("reviewer", REMINDER.read_text(encoding="utf-8").lower())


if __name__ == "__main__":
    unittest.main(verbosity=1)
