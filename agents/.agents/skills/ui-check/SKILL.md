---
name: ui-check
description: Prove a web UI change works in a real browser using the agent-browser CLI, producing evidence for a PR or review. Use when a diff touches frontend code, when reviewing someone's UI PR, or when asked to "check it in the browser", screenshot, or verify a page.
---

# UI check

Evidence, not vibes: drive the real page, confirm the behavior, and capture proof.
For command details, run `agent-browser skills get core` (version-matched to the installed CLI). Do not guess flags.

## Inputs

- URL: the local dev server (start it if not running; note the command) or a preview deployment.
- The behavior to verify: the brief's "Done when", or the PR's stated change.

## Steps

1. **Open and read.** `agent-browser open <url>`, then `agent-browser snapshot` to get element refs. Use refs (`@e3`) over CSS selectors.
2. **Exercise the change.** Perform the exact user flow from "Done when" (click, fill, press, navigate). After each action that should change the page, `snapshot` again and confirm the expected text or state.
3. **Check for breakage.** `agent-browser errors` and `agent-browser console`: any new error is a failure, not a footnote.
4. **Capture proof.** Save to `${TMPDIR:-/tmp}/pr-evidence/<branch>/`:
   - `screenshot` of the final state.
   - For visual changes: take a baseline on the base branch first, then `diff screenshot --baseline <file>`.
   - For multi-step flows worth showing: `record start <path>.webm` / `record stop`.
5. **Responsive (only if layout changed).** `set viewport 390 844`, repeat the screenshot.
6. **Close.** `agent-browser close`.

Optional, only when the change is about them: `a11y <url>` for accessibility, `vitals <url>` for performance.

## Report

```
UI check: PASS | FAIL
Flow:     <steps performed>
Saw:      <what confirmed it, quoted from snapshot>
Errors:   none | <errors/console output>
Evidence: <paths to screenshots/recordings>
```

FAIL if the flow did not complete, the expected state never appeared, or new console or page errors showed up. Say exactly where it broke.
Screenshots stay local; mention their paths in the PR (gh cannot attach images from the CLI).
