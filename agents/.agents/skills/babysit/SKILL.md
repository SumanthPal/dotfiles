---
name: babysit
description: Watch an open PR and handle CI failures, merge conflicts, and review comments until it is merged, closed, or blocked on a human decision. Never merges. Use when asked to babysit, watch, or steward a PR, or as step 5 of the pr runbook for team repos with CI.
---

# Babysit a PR

Goal: keep the PR green and answered until a human merges it. Never merge.

## Setup

- PR: the one for the current branch (`gh pr view --json number,url,state`), or the number given.
- Round limit: 10 passes unless told otherwise.
- Confirm the working tree is clean and on the PR's branch before changing anything.

## One pass

```
gh pr view --json state,mergeable,reviewDecision,headRefName,baseRefName
gh pr checks
gh pr view --comments
gh api repos/{owner}/{repo}/pulls/<n>/comments   # inline review comments
```

Handle in this order:

1. **Merged or closed:** stop and report.
2. **Conflicts** (`mergeable: CONFLICTING`): `git fetch`, merge the base into the branch, resolve, rerun tests, push. Use merge, not rebase, unless the repo clearly rebases; never force-push without asking.
3. **CI failure:** `gh run view <id> --log-failed`. Reproduce locally if possible, fix the root cause (not the test, unless the test is wrong), rerun locally, push. Flaky and unrelated to the diff? Rerun once with `gh run rerun <id> --failed` and say so.
4. **Review comments:** for each unresolved one, either make the change, or reply with a short reason you did not. Questions that need the author's judgment (scope, product, design direction) are a blocker: do not guess.
5. **All green, no open comments:** report "ready for merge" and stop.

After any push, rerun the `review` skill on the new commits if it is available, and keep the PR body's Proof section accurate.

## Repeating

- If the agent has a scheduler or loop tool, schedule the next pass (CI: when the run should finish, about 5-10 min; waiting on reviewers: 20-30 min).
- Otherwise loop in-session: `gh pr checks --watch` to wait for CI, then rerun the pass. While waiting on reviewers only, `sleep 600` between passes.
- Stop at the round limit and report what is still open.

## Never

- Merge, approve, or enable auto-merge.
- Force-push, rewrite published history, or dismiss reviews without asking.
- Disable, skip, or loosen a check or test to get green.
- Push changes unrelated to the PR's goal.

## Report (each time you stop)

```
PR #<n>: <merged | closed | ready for merge | blocked | round limit>
Done:    <fixes pushed, comments answered>
Open:    <anything left, with links>
Needs you: <decision required, if any>
```
