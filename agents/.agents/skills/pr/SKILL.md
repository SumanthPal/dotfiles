---
name: pr
description: Runbook for taking a change from request to merged PR fast without slop. Use when asked to implement a feature or fix as a PR, "ship this", "open a PR", or "finish this PR". Covers brief, build, diff check, review packet, and ship.
---

# PR runbook

Goal: the right change, the smallest diff, a PR the human can trust in two minutes.
Five steps, in order. Do not skip a gate.

## 1. Brief (before writing code)

Write this and wait for the human to approve or correct it:

```
Goal:      <one sentence, the user-visible outcome>
Done when: <observable condition, e.g. "clicking Save persists the title after reload">
Proof:     <exact command(s) that show it, e.g. `pnpm test src/editor`, a ui-check, a remote job>
Touches:   <files or dirs you expect to change>
Not doing: <adjacent things you will deliberately leave alone>
```

Read enough code to make `Touches` accurate; a guessed list makes step 3 useless.
Skip the brief only when the change is under ~20 lines in one file and the request is unambiguous. Say that you are skipping it.

## 2. Build to the brief

- Smallest diff that meets `Done when`. No refactors, renames, or cleanups outside the goal.
- Match the repo's existing patterns. No new abstraction, helper, or dependency unless the goal needs it.
- No defensive code for cases that cannot happen, no comments restating the code.
- Need to touch a file outside `Touches`, or change the approach? Stop and say why before doing it.
- Run `Proof` as you go. GPU or remote work: use the relevant skill if one exists.

## 3. Diff check (gate)

First run the `tidy` skill on the diff, so the check below sees the cleaned-up version. Then:

```
~/.agents/skills/pr/scripts/diff-check.sh <files/dirs from Touches...>
```

It flags files outside the brief, dependency or lockfile changes, added debug output, TODOs, and commented-out code, and prints size. For every flag: fix it, or write a one-line justification that goes into the review packet. Re-run until it is clean or every flag is justified.

## 4. Review packet

Run the `review` skill on the diff. Fix CONFIRMED bugs (then re-run step 3 if the diff changed). Anything left unfixed goes under "Look closely at" with its failure scenario.

Run `Proof` one last time and capture the real output. If the diff touches UI, run the `ui-check` skill and include its result.

Write the PR body in exactly this shape. It is written for a fast human review, not as a changelog:

```
## What
<≤3 lines: what changed and why>

## Read in this order
1. `path/a.ts`: <what to look for>
2. `path/b.ts`: ...

## Deviations from brief
<none | each deviation and why, plus justified diff-check flags>

## Proof
<command> → <trimmed real output>
<ui-check result, if any>

## Look closely at
<1-2 spots most likely to be wrong, and why; include unfixed review findings>
```

Never write "should work". If something was not verified, say so under Proof.

## 5. Ship

```
git push -u origin HEAD
gh pr create --fill-first --body-file <packet file>
```

Team repo with CI: hand off to the `babysit` skill to handle CI, conflicts, and review comments; it re-runs `review` on new commits. Solo repo: stop after creating the PR. Never merge unless asked.
