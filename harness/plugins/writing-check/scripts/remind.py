#!/usr/bin/env python3
"""Put the reminder of the rules before Claude, with a prompt or a compaction.

Called by two hooks of the writing-check plugin: UserPromptSubmit, and
SessionStart after a compaction, which summarizes away the reminders given
before it. The reminder is reminder.md in the plugin's directory. The script
prints it as the `additionalContext` of a hook output, which Claude Code adds
to the context. The hook output has to name its event, so the event is the
script's one argument, UserPromptSubmit when it is left out. The script does
not read the hook input.

The script prints nothing when the reminder cannot be read, and always exits
0, because a failure here must not disturb the prompt it follows. Standard
library only.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

REMINDER = Path(__file__).resolve().parent.parent / "reminder.md"


def remind(event: str) -> None:
    text = REMINDER.read_text(encoding="utf-8").strip()
    if text:
        output = {"hookEventName": event, "additionalContext": text}
        print(json.dumps({"hookSpecificOutput": output}))


def main() -> int:
    try:
        remind(sys.argv[1] if len(sys.argv) > 1 else "UserPromptSubmit")
    except Exception:  # noqa: BLE001 - see the module docstring
        pass
    return 0


if __name__ == "__main__":
    sys.exit(main())
