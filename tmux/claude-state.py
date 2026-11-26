#!/usr/bin/env python3
"""Translate Claude lifecycle hooks into explicit tmux pane state."""
import json
from pathlib import Path
import subprocess
import sys


def state_for(event):
    # Background subagents must not mark the foreground conversation complete.
    if event.get("agent_id"):
        return None
    name = event.get("hook_event_name")
    if name == "PreToolUse" and event.get("tool_name") == "AskUserQuestion":
        return "input"
    if name == "Notification":
        return "input" if event.get("notification_type") in {
            "permission_prompt", "elicitation_dialog"
        } else None
    return {
        "SessionStart": "idle",
        "UserPromptSubmit": "working",
        "PreToolUse": "working",
        "PostToolUse": "working",
        "PostToolUseFailure": "working",
        "PreCompact": "working",
        "PermissionRequest": "input",
        "Elicitation": "input",
        "ElicitationResult": "working",
        "Stop": "done",
        "StopFailure": "input",
        "SessionEnd": "off",
    }.get(name)


def main():
    try:
        state = state_for(json.load(sys.stdin))
        if state:
            subprocess.run(
                ["sh", str(Path(__file__).with_name("agent-state.sh")), state, "claude"],
                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=2,
            )
    except (ValueError, OSError, subprocess.SubprocessError):
        pass  # Status reporting must never block or alter Claude's decisions.


if __name__ == "__main__":
    main()
