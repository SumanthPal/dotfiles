---
name: tidy
description: Clean up the lines a diff touched (reuse existing helpers, remove dead code and needless abstraction, fix obvious inefficiency) without changing behavior, then rerun proof. Use when asked to tidy, simplify, or clean up a change, or as part of step 3 of the pr runbook. Not a bug hunt; use review for that.
---

# Tidy

Goal: the same behavior in less, plainer code. Quality only, no bug hunting.

## Scope

Only lines the diff added or changed:
```
base=$(git merge-base HEAD origin/HEAD 2>/dev/null || git merge-base HEAD main)
git diff "$base"
```
Do not touch untouched code, even if it is ugly. Note it in one line at most.

## Look for

- **Reuse:** new code that duplicates a helper, util, or pattern that already exists in the repo. Search before deciding (`rg` for the function's key operation).
- **Dead code:** unused variables, imports, params, branches, and leftover debug output.
- **Needless abstraction:** a wrapper, class, interface, or config option with one caller and no reason. Inline it.
- **Defensive noise:** checks for cases the types or callers make impossible.
- **Inefficiency:** repeated work in a loop, N+1 calls, rereading the same file, building something only to discard it.
- **Comments:** ones that restate the code. Keep comments that explain why.
- **Repo fit:** naming, error style, and structure that differ from neighboring code.

## Apply

1. Make each change only if it is behavior-preserving. If it might change behavior (ordering, error type, timing, output format), do not apply it; list it instead.
2. Rerun the project's tests or the pr brief's `Proof` command. If anything fails, revert that change.
3. Keep the diff smaller or equal. A tidy that grows the diff is not a tidy.

## Report

```
Applied:
- path/file.ts:30  inlined single-use wrapper `fooHelper`
- path/b.py:12     reused existing `utils.parse_date`
Not applied (could change behavior):
- path/c.ts:88     <what and why>
Proof: <command> → <trimmed result>
```
If nothing was worth changing, say so in one line.
