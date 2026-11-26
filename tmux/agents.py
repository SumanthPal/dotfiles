#!/usr/bin/env python3
"""Agent view for tmux: live Claude, Codex, Grok, and Pi panes.

  agents.py [SESSION]     status line: a dot per non-idle agent, SESSION's first,
                          then the other sessions' after a divider
  agents.py --pane CLIENT  fzf list of every agent in every session; Enter jumps
  agents.py --list        the same rows the picker shows
  agents.py --check       self-test

State comes from the @agent_state pane option when an agent's hooks set it
(see agent-state.sh). Otherwise it falls back to the pane title: a leading
braille spinner means working.
"""

import json
import re
import subprocess
import sys

VERSION = re.compile(r"\d+\.\d+\.\d+")
SHELLS = {"zsh", "bash", "fish", "sh", "dash", "login"}
TASK_LEN = 32
SEP = "\t"
FIELDS = [
    "pane_id",
    "session_name",
    "window_index",
    "pane_index",
    "pane_current_command",
    "pane_title",
    "@agent",
    "@agent_state",
    "@agent_status",
]

# Tokyo Night. Unseen completions stay distinct until the pane is visited.
STATES = {
    "input": ("#f7768e", "needs you"),
    "unread": ("#bb9af7", "done · new"),
    "working": ("#7aa2f7", "working"),
    "done": ("#9ece6a", "done"),
    "idle": ("#737c9e", "idle"),
}
GLYPHS = {"input": "!", "unread": "◆", "working": "●", "done": "●", "idle": "○"}
DIM = "#565f89"
TEXT = "#a9b1d6"


def agent_of(cmd, title):
    if cmd in SHELLS:
        return None
    folded = cmd.lower()
    for name in ("grok", "codex", "claude"):
        if folded.startswith(name):
            return name
    if folded == "pi" or (folded == "node" and title.startswith("π - ")):
        return "pi"
    # Claude Code sets its process name to its version, e.g. 2.1.325.
    if VERSION.fullmatch(cmd):
        return "claude"
    return None


def is_spinner(ch):
    return "⠀" <= ch <= "⣿"


def clean_task(title, name):
    title = " ".join(title.split())
    if name == "pi" and title.startswith("π - "):
        title = title[len("π - "):]
    suffix = " - " + name
    if title.lower().endswith(suffix):
        title = title[: -len(suffix)]
    # Drop a leading status glyph (spinner, ✳, etc.) and separators.
    while title and not title[0].isalnum():
        title = title[1:]
    title = title.split(" - ")[0].strip()
    if len(title) > TASK_LEN:
        title = title[: TASK_LEN - 1] + "…"
    return title.replace("#", "")


def parse(rows, focused=(), remember=False):
    agents = []
    for r in rows:
        title = r["pane_title"]
        name = agent_of(r["pane_current_command"], title)
        if name is None:
            continue
        # Hook state is only valid for the harness currently in front.
        state = r["@agent_state"] if r["@agent"] == name else ""
        if state not in STATES:
            state = "working" if title[:1] and is_spinner(title[0]) else "idle"
        # A non-spinning title alone means idle, not completed. Only a
        # working -> idle transition (or an explicit done hook) means done.
        try:
            previous = json.loads(r.get("@agent_status") or "{}")
            if not isinstance(previous, dict) or previous.get("name") != name:
                previous = {}
        except (ValueError, TypeError):
            previous = {}
        done = state == "done" or (
            state == "idle" and (previous.get("state") == "working" or previous.get("done", False))
        )
        unread = done and r["pane_id"] not in focused and (
            not previous.get("done") or previous.get("unread", False)
        )
        saved = dict(name=name, state=state, done=done, unread=unread)
        if remember and saved != previous:
            subprocess.run(
                ["tmux", "set-option", "-p", "-t", r["pane_id"], "@agent_status", json.dumps(saved)],
                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=1,
            )
        if done:
            state = "unread" if unread else "done"
        agents.append(
            {
                "id": r["pane_id"],
                "session": r["session_name"],
                "loc": f'{r["window_index"]}.{r["pane_index"]}',
                "target": f'{r["session_name"]}:{r["window_index"]}.{r["pane_index"]}',
                "name": name,
                "state": state,
                "task": clean_task(title, name),
            }
        )
    order = list(STATES)
    agents.sort(key=lambda a: (order.index(a["state"]), a["loc"]))
    return agents


def status(agents, session=None):
    # Dots only. Each one is clickable (MouseDown1Status jumps to the pane).
    # Idle agents stay out of the bar; ` a still lists them.
    def dots(group):
        return " ".join(
            f"#[range=user|{a['id']}]#[fg={STATES[a['state']][0]}]{GLYPHS[a['state']]}#[norange]#[default]"
            for a in group
        )

    shown = [a for a in agents if a["state"] != "idle"]
    if session is None:
        return dots(shown)
    here = [a for a in shown if a["session"] == session]
    elsewhere = [a for a in shown if a["session"] != session]
    # The divider always leads the other sessions' dots, so "│ !" alone still
    # reads as "something elsewhere needs you".
    parts = [dots(here)] if here else []
    if elsewhere:
        parts.append(f"#[fg={DIM}]│#[default] " + dots(elsewhere))
    return " ".join(parts)


def ansi(hex_color):
    r, g, b = (int(hex_color[i : i + 2], 16) for i in (1, 3, 5))
    return f"\033[38;2;{r};{g};{b}m"


def rows_for_pane(agents):
    # Grouped by session. First tab field is the jump target, hidden by fzf.
    agents = sorted(agents, key=lambda a: (a["session"], a["loc"]))
    reset, dim = "\033[0m", ansi(DIM)
    lines = []
    for a in agents:
        color, label = STATES[a["state"]]
        lines.append(
            f"{a['target']}{SEP}{ansi(color)}{GLYPHS[a['state']]}{reset} {a['session'][:14]:<14} {a['loc']:<5} "
            f"{a['name']:<6} {ansi(color)}{label:<9}{reset} {dim}{a['task']}{reset}"
        )
    return "\n".join(lines)


def focused_panes():
    return subprocess.check_output(
        ["tmux", "list-clients", "-F", "#{pane_id}"],
        stderr=subprocess.DEVNULL, timeout=1, text=True,
    ).splitlines()


def live_agents():
    return parse(live_rows(), focused_panes(), remember=True)


def live_rows():
    fmt = SEP.join("#{" + f + "}" for f in FIELDS)
    raw = subprocess.check_output(
        ["tmux", "list-panes", "-a", "-F", fmt],
        stderr=subprocess.DEVNULL,
        timeout=1,
        text=True,
    )
    rows = []
    for line in raw.splitlines():
        parts = line.split(SEP)
        if len(parts) == len(FIELDS):
            rows.append(dict(zip(FIELDS, parts)))
    return rows


def pane(client):
    # One snapshot, fed on stdin. Reloading from a bind clears the list while
    # the refresh command sleeps, so Enter accepts nothing and the popup closes.
    try:
        rows = rows_for_pane(live_agents())
    except (subprocess.SubprocessError, OSError):
        return
    if not rows:
        print("no agents")
        return
    try:
        picked = subprocess.run(
            [
                "fzf", "--ansi", "--no-sort", "--layout=reverse", "--delimiter", SEP,
                "--with-nth", "2..", "--prompt", "agent> ", "--no-info",
                "--header", "enter jump · esc close",
            ],
            input=rows + "\n", stdout=subprocess.PIPE, text=True,
        ).stdout.strip()
    except FileNotFoundError:
        print("fzf not found")
        return
    if not picked:
        return
    # A target containing ':' or '.' switches session, window, and pane.
    # select-window ignores the pane part, so it must not run after this.
    target = picked.split(SEP)[0]
    client_args = ["-c", client] if client else []
    subprocess.run(["tmux", "switch-client", *client_args, "-t", target])


def check():
    def row(cmd, title, tag="", state=""):
        return {
            "pane_id": "%9", "session_name": "0", "window_index": "1", "pane_index": "2",
            "pane_current_command": cmd, "pane_title": title, "@agent": tag, "@agent_state": state,
        }

    cases = [
        (row("grok-1.0.77-mac", "⠋ - Map agent child processes - grok"), ("grok", "working", "Map agent child processes")),
        (row("grok-1.0.77-mac", "Tmux agent status bar design - grok"), ("grok", "idle", "Tmux agent status bar design")),
        (row("2.1.325", "✳ Neovim netsail SSH", "claude", "working"), ("claude", "working", "Neovim netsail SSH")),
        (row("2.1.325", "✳ Fix it", "claude", "input"), ("claude", "input", "Fix it")),
        (row("2.1.325", "plain title"), ("claude", "idle", "plain title")),
        (row("codex", "⠸ Respond to greeting | projects"), ("codex", "working", "Respond to greeting | projects")),
        (row("zsh", "✳ stale", "claude", "working"), None),
        (row("Python", "sail"), None),
        (row("grok-1.0.77-mac", "Grok task - grok", "claude", "input"), ("grok", "idle", "Grok task")),
        (row("node", "π - sumanth", "claude", "input"), ("pi", "idle", "sumanth")),
        (row("pi", "π - Task", "claude", "working"), ("pi", "idle", "Task")),
        (row("node", "Other app", "claude", "working"), None),
        (row("codex", "Fix it", "claude", "input"), ("codex", "idle", "Fix it")),
    ]
    for r, want in cases:
        got = parse([r])
        have = (got[0]["name"], got[0]["state"], got[0]["task"]) if got else None
        if have != want:
            print(f"fail {r['pane_current_command']!r} {r['pane_title']!r}: {have!r} != {want!r}", file=sys.stderr)
            return 1
    def transition(state, previous=None, focused=False):
        r = row("pi", "π - Task", "pi", state)
        r["@agent_status"] = json.dumps(previous or {})
        return parse([r], ["%9"] if focused else [])[0]["state"]

    working = dict(name="pi", state="working", done=False, unread=False)
    unseen = dict(name="pi", state="idle", done=True, unread=True)
    seen = dict(name="pi", state="idle", done=True, unread=False)
    assert transition("idle") == "idle"
    assert transition("idle", working) == "unread"
    assert transition("idle", working, focused=True) == "done"
    assert transition("idle", unseen) == "unread"
    assert transition("idle", unseen, focused=True) == "done"
    assert transition("idle", seen) == "done"
    assert transition("working", unseen) == "working"
    assert transition("input", unseen) == "input"
    assert transition("done") == "unread"
    assert transition("done", focused=True) == "done"
    assert transition("idle", dict(working, name="claude")) == "idle"
    for state, glyph in GLYPHS.items():
        if state != "idle":
            assert glyph in status([dict(id="%9", state=state)])
    assert status([dict(id="%9", state="idle")]) == ""
    mixed = [
        dict(id="%1", session="a", state="working"),
        dict(id="%2", session="a", state="idle"),
        dict(id="%3", session="b", state="input"),
    ]
    out = status(mixed, "a")
    assert out.index("%1") < out.index("│") < out.index("%3") and "%2" not in out
    assert status(mixed[:2], "a").count("│") == 0
    assert status(mixed[2:], "a").startswith(f"#[fg={DIM}]│")
    return 0


def acknowledge(pane_id):
    raw = subprocess.check_output(
        ["tmux", "show-option", "-p", "-v", "-t", pane_id, "@agent_status"],
        stderr=subprocess.DEVNULL, timeout=1, text=True,
    )
    try:
        saved = json.loads(raw)
    except ValueError:
        return
    if isinstance(saved, dict) and saved.get("unread"):
        saved["unread"] = False
        subprocess.run(
            ["tmux", "set-option", "-p", "-t", pane_id, "@agent_status", json.dumps(saved)],
            check=True, timeout=1,
        )
        subprocess.run(["tmux", "refresh-client", "-S"], timeout=1)


def main():
    if sys.argv[1:2] == ["--check"]:
        sys.exit(check())
    try:
        if sys.argv[1:2] == ["--ack"]:
            acknowledge(sys.argv[2])
            return
        if sys.argv[1:2] == ["--pane"]:
            pane(sys.argv[2] if len(sys.argv) > 2 else "")
            return
        agents = live_agents()
        if sys.argv[1:2] == ["--list"]:
            print(rows_for_pane(agents))
            return
    except (subprocess.SubprocessError, OSError):
        return
    if agents:
        sys.stdout.write(status(agents, sys.argv[1] if sys.argv[1:] else None))


if __name__ == "__main__":
    main()
