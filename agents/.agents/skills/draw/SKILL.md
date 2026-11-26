---
name: draw
description: Teach or explain anything visually on a live Excalidraw canvas the human can watch and mark up — a PR or diff, a codebase, a concept, a paper, or the agent's own plan. Use when asked to "draw", "diagram", "show me visually", "explain this on a canvas", or to walk someone through something until they understand it.
---

# Draw to teach

Goal: the human understands, not a pretty picture. Start small, expand only where they ask, then check it landed.
Drawing technique (layout, sizing, arrows, screenshot-and-fix) lives in the `excalidraw-skill` skill. Follow it, but drive the canvas through `board` below instead of `npx`.

## The board

```
B=~/.agents/skills/draw/scripts/board
$B add file.json          # any excalidraw-canvas command, auto-starts the board
$B new                    # fresh private board on a free port → then use: $B -p <port> ...
$B -a <you> marks         # human marks routed to you that still need handling
$B -a <you> claim <id>    # take a mark before acting on it; exit 1 = another agent has it, skip it
$B -a <you> done <id>     # after answering, so nobody picks it up again
$B -a <you> state drawing "matrix view"    # your state, shown in the canvas header bar
$B -a <you> watch         # wait until there is work for you (updates your header state itself)
```

Always pass `-a <you>` (your harness name: claude, pi, grok, …).

The human watches the canvas, not your terminal, so keep your header state honest:
- `watch` sets "your turn" while waiting and "saw your edit, working…" the instant they edit. You do nothing for those.
- When you start a visible step, set `state drawing "<what>"`, or `state "<any short state>"` (e.g. "reading src/auth.ts").
- If you stop without a watcher (end of session, harness can't wake), set `state idle`.

- Default board is port 3000, shared by all agents. Use `$B new` only for a task unrelated to what is already on 3000.
- Tell the human the URL once (`http://127.0.0.1:<port>`) so they can watch and mark up.
- Local only. Never run `share` (it uploads to excalidraw.com) unless the human asks.

## Ownership rules (multiple agents can share a board)

- Every element you create gets an id `<you>.<name>` (e.g. `claude.auth-flow`, `pi.retry`). The `.` is what marks it as yours; ids the human creates never contain one.
- Put everything inside one frame you own: `{"id":"<you>.frame","type":"frame","name":"<you> · <topic>"}`, and set `frameId` on your elements. Place the frame to the right of existing content (check `describe` first).
- Only update or delete your own elements.
- **One mark, one agent.** `marks` already routes them: a mark starting `@name` goes to that agent; a mark inside an agent's frame goes to that agent; anything else is open to all. Before acting on any mark, `claim` it. If the claim fails, another agent has it: skip it, do not answer it too. After answering, `done` it. Editing a mark's text reopens it as a new question.
- Tell the human once: "start a note with @<agent> to ask one of us specifically."

## The loop

1. **Level.** One quick question ("what do you know about X already?"), or infer it from context. Skip what they know.
2. **Overview.** 5–7 boxes max: the big parts and how they connect. Pick the form that fits: flow (data/control), layers (systems), timeline (processes), before/after (changes). For code changes use colors: new green, changed yellow, removed red, context gray. Screenshot and fix per `excalidraw-skill`, then tell the human it is ready and how to mark it.
3. **Wait for marks, then read them.** After each drawing turn, start `$B -a <you> watch` as a background task (it costs nothing while waiting) and end your turn. It exits when the human edits the board, pauses for 6s, and there is a mark routed to you; it prints those marks and its exit wakes you. If your harness cannot wake on a background exit, ask the human to say "check the board" and run `$B -a <you> marks`. For each mark: `claim` it (skip on failure), act on it, then `done` it:
   - `?` near a box → expand it: a small sub-diagram beside it, linked by a dashed arrow. Then delete their `?`.
   - `✓` (or "ok") near a box → collapse it: shrink or gray it out, remove its sub-diagram. Delete their `✓`.
   - Their own arrow (`from` / `to`; an end not snapped to a box is null, use `near` for it) → it is a claim ("does A call B?"). Confirm with a short text note, or correct it and say why. Keep their arrow.
   - Any other text → a question; answer with a note beside it.
   If they ask "this one" in chat, use `$B selection` to see what they selected.
4. **Check it landed.** When most boxes are `✓`: blank one label or arrow and ask "what goes here?", or ask them to predict ("if X fails, where does the error go?") by drawing on the canvas. Wrong answer → back to step 3 for that part.
5. **Keep it.** Export your frame when done or when asked:
   `$B export --out <path>.excalidraw` and `$B screenshot --frame <you>.frame --out <path>.png`.
   Where: next to the code for a codebase map, the PR's evidence dir for a review (`pr` skill), `~/notes/drawings/` for a concept.

Explain with the drawing; keep chat text to what a drawing cannot show. Accuracy over looks: every box and arrow must match the real code or source. Read before you draw.
