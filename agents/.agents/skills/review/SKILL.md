---
name: review
description: Find correctness bugs in a diff and report them with concrete failure cases. Does not edit files unless asked to fix. Use when asked to review a diff, branch, PR, or path, "check this for bugs", or as step 4 of the pr runbook.
---

# Review

Goal: find the bugs, prove each one, report only what survives.
Correctness only. Style, cleanups, and naming belong to `tidy`.

## 1. Get the diff

- Default: current branch against its base, plus uncommitted changes.
  ```
  base=$(git merge-base HEAD origin/HEAD 2>/dev/null || git merge-base HEAD main)
  git diff "$base"          # committed + uncommitted vs base
  git status --short        # catch new untracked files
  ```
- PR number: `gh pr diff <n>` and `gh pr view <n>` for the stated intent.
- Path: review those files as they are now.

Know what the change is meant to do (PR body, brief, commit messages). A bug is behavior that differs from that intent or breaks something that used to work.

## 2. Hunt

Read each changed hunk with its surrounding function, and the callers of anything whose signature or behavior changed. Look for:

- Logic errors: wrong condition, off-by-one, inverted check, wrong variable.
- Edge cases: empty, null, zero, very large, concurrent, first run, missing file.
- Broken callers or contracts: changed return shape, renamed field, new required arg.
- Error handling: swallowed errors, partial writes, cleanup skipped on failure.
- API misuse: wrong units, async not awaited, mutating shared state, resource leaks.
- Security on input boundaries: injection, path traversal, secrets in logs.

## 3. Verify every candidate

For each one, write the failure scenario: "given <input/state>, <code> does <wrong thing> instead of <right thing>".
Then confirm it: trace the code path, or run a quick test or script. Drop it if:

- you cannot write a concrete scenario,
- the case is impossible given the callers or types,
- existing code or tests already handle it.

Mark survivors CONFIRMED (reproduced or traced end to end) or PLAUSIBLE (traced, not run).

## 4. Report

Ranked, most severe first. Nothing else: no praise, no summary of the diff.

```
1. [bug, CONFIRMED] path/file.ts:42
   <one-line statement of the defect>
   Fails when: <concrete scenario>
2. [likely bug, PLAUSIBLE] ...
3. [nit] ...
```

Severity: `bug` (wrong behavior), `likely bug` (wrong under realistic conditions), `nit` (harmless but worth a look). If nothing survives, say "No bugs found" and list what you checked in one line.

Do not edit files. If asked to fix: fix CONFIRMED items one at a time, rerun the relevant test after each, and report which were fixed.
