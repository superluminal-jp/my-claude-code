#!/usr/bin/env python3
"""Put the reminder of the rules before Claude, with a prompt or a compaction.

Called by two hooks of the writing-check plugin: UserPromptSubmit, and
SessionStart after a compaction, which summarizes away the reminders given
before it. The reminder is reminder.md in the plugin's directory. The script
prints it as the `additionalContext` of a hook output, which Claude Code adds
to the context. The hook output has to name its event, so the event is the
script's one argument, UserPromptSubmit when it is left out.

UserPromptSubmit also fires when a background command or subagent reports
back, and the reminder given with the person's prompt still stands then, so a
prompt that is only such reports brings none. The hook input has no field for
where a prompt came from, so the script goes by the prompt's shape; a shape it
does not know, or an input it cannot read, brings the reminder.

The script prints nothing when the reminder cannot be read, and always exits
0, because a failure here must not disturb the prompt it follows. Standard
library only.
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

REMINDER = Path(__file__).resolve().parent.parent / "reminder.md"
REPORT_START = re.compile(
    r"<task-notification>|<agent-message [^>\n]*>\s*\[Subagent hand-back\]"
)
REPORT_END = ("</task-notification>", "</agent-message>")


def is_report(hook_input: bytes) -> bool:
    """Tell whether the prompt is only the report of background work."""
    try:
        prompt = json.loads(hook_input)["prompt"].strip()
    except (ValueError, KeyError, TypeError, AttributeError):
        return False
    return bool(REPORT_START.match(prompt)) and prompt.endswith(REPORT_END)


def remind(event: str) -> None:
    text = REMINDER.read_text(encoding="utf-8").strip()
    if text:
        output = {"hookEventName": event, "additionalContext": text}
        print(json.dumps({"hookSpecificOutput": output}))


def main() -> int:
    try:
        event = sys.argv[1] if len(sys.argv) > 1 else "UserPromptSubmit"
        if event != "UserPromptSubmit" or not is_report(sys.stdin.buffer.read()):
            remind(event)
    except Exception:  # noqa: BLE001 - see the module docstring
        pass
    return 0


if __name__ == "__main__":
    sys.exit(main())
