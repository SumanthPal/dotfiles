---
name: shortest-path
description: Add the least new code, concepts, and dependencies that fully solve the task. Reuse existing code, existing deps, or stdlib before writing or adding anything. Use when implementing, fixing, or extending code, or when choosing a library. Triggers on "shortest path", "YAGNI", "KISS", "keep it simple", "minimal", "don't over-engineer".
---

# Shortest Path — YAGNI + KISS

Add the least new code, concepts, and dependencies that fully solve the actual task. No speculative code, no drive-by refactors.

Minimal ≠ clever, terse, or cutting corners.

## Ladder

Applies to *parts* of a solution (extra options, hooks, abstractions) — never
to what the user explicitly asked for. Stop at first that holds:

1. **Skip? (YAGNI)** — No caller needs this *extra* yet → don't build it.
2. **Reuse?** — Already in codebase or already a dependency → use it.
3. **Stdlib / platform?** — Does it natively → use it.
4. **Write?** — If ~20 readable lines or fewer → write it. 5 clear lines > 1 clever line.
5. **Add a dep** — Only past that; prefer well-maintained, and say why.

## Rules

- Understand the flow and callers before cutting anything — simple in the wrong place is a second bug.
- Touch only what was asked (adding a runnable check is the exception). Match surrounding style.
- Fix the cause at its source, even if patching the symptom is fewer lines.
- Never cut: validation at trust boundaries, error handling that prevents data loss, security, or accessibility.
- No new abstraction until the third copy.
- Follow the obvious intent over the literal minimum; ask only if intent is genuinely unclear.
- Non-trivial logic → leave one runnable check.

## Output

Code lands in file edits; the chat reply is just the summary.

- 1-2 lines on what was skipped / when to add it.
- If it was a bug fix, include root cause (brevity doesn't trump clarity).
- Report whether the runnable check ran and passed.
