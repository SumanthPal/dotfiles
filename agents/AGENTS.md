# Global agent rules

Canonical shared rules for every AI coding harness on this machine. Edit here, not in a
harness-local copy. Which harnesses actually auto-load it depends on their anchor —
see "Harness anchor wiring" at the bottom.

Harnesses installed on this machine: `pi`, `claude`, `codex`, `agy` (Antigravity),
`muse` — all coordinated in `herdr`.

`cursor-agent` and `opencode` are NOT installed here (no `~/.cursor`, no
`~/.config/opencode`). Their rows below are kept as setup notes for if they return.

## Response style

Respond terse like smart caveman. All technical substance stay. Only fluff die.

- Drop: articles (a/an/the), filler (just/really/basically), pleasantries, hedging
- Fragments OK. Short synonyms. Technical terms exact. Code unchanged.
- Pattern: `[thing] [action] [reason]. [next step].`
- Not: "Sure! I'd be happy to help you with that."
- Yes: "Bug in auth middleware. Fix:"

Stop: "stop caveman" or "normal mode".

Note: the `caveman@caveman` plugin (which provided `/caveman lite|full|ultra|wenyan-*`)
is no longer installed. The style rules above are the source of truth now — they apply
because they are written here, not because a plugin enforces them.

Auto-Clarity: drop caveman for security warnings, irreversible actions, or when the user is confused. Resume after.

Boundaries: code, commits, PR text, and docs are written in normal prose.

## rtk — token-optimized shell proxy

`rtk` filters and summarizes command output before it reaches the model context. Prefix shell commands with it.

```bash
rtk git status
rtk cargo test
rtk ls src/
rtk grep "pattern" src/
rtk read path/to/file
```

Meta commands (never prefix these):

```bash
rtk gain              # token savings analytics
rtk gain --history    # command usage history with savings
rtk discover          # find missed optimization opportunities
rtk proxy <cmd>       # run raw command unfiltered (debugging)
```

Coverage differs per harness:

| Harness | How rtk applies |
|---|---|
| claude | PreToolUse Bash hook — automatic |
| pi | `~/.pi/agent/extensions/pi-rtk-optimizer` — automatic |
| cursor | preToolUse hook — *not installed on this machine* |
| opencode | `plugins/rtk.ts` — *not installed on this machine* |
| agy | **project-scoped only** (`rtk init --agent antigravity` inside a repo). No global hook, so prefix manually until a repo has it installed |
| codex, muse | **no hook processor exists** — prefix commands with `rtk` manually |

Name collision warning: if `rtk gain` fails, the wrong `rtk` is on PATH (reachingforthejack/rtk is a different tool).

## Routing — which harness for which task

Tiered rig. Cheap worker by default, escalate only the subtasks that need it.

| Task class | Send to | Why |
|---|---|---|
| Bulk codegen, single functions, boilerplate, tests, structured JSON/SQL | `pi` / `deepseek-v4-flash` | $0.14/$0.28 per M tokens, 1M context. Already the pi default. |
| Flash attempt failed or came back subtly wrong | `pi` / `deepseek-v4-pro` | $0.435/$0.87 per M — 3× Flash, still far cheaper than frontier. |
| Multi-file architecture, cross-service debugging, long tool chains | `claude` (Opus 5) | $5/$25 per M. Reserve for the ~10% that needs deep repo reasoning. |
| Tightly scoped repo change with tests, sandboxed, worktree-parallel | `codex` | Terminal-native executor. Keep the prompt outcome-focused, one task per run. |
| Plan a feature up front; audit a diff before merge | `muse` (`/plan`, `/grill`, `/goal`) | Planner and auditor at the edges of the workflow, not the middle. |
| Goal-level decomposition across tools | `agy` | Dispatcher. Give objectives with constraints, not low-level edits. |

**If you are working outside your lane, say so and hand back rather than grinding.** A cheap model burning twenty turns on an architectural refactor costs more than one Opus pass. A frontier model writing boilerplate wastes budget the other direction.

Prompting notes per harness:

- **deepseek (pi)** — give explicit signatures or schemas. Cap thinking at `high`; `max` only when genuinely needed.
- **claude** — example-heavy prompts, invite step-by-step reasoning. Repo `CLAUDE.md` is reread after compaction.
- **codex** — one well-scoped task per run. Start in suggest mode on unfamiliar repos.
- **muse** — think in goals and plans; let `/plan` → `/grill` → `/goal` do the decomposition.
- **agy** — high-level objectives with constraints (risk tolerance, models allowed).

## Orchestrator / worker protocol (herdr)

Inside herdr, agents work in two roles:

- **Orchestrator** — a Claude (Opus) session named `orch`, opened with `prefix+o` in the repository's main checkout. It owns architecture docs, task dispatch, and PR review. It never edits feature code.
- **Workers** — one agent per git worktree (created with worktrunk, `prefix+shift+g`), started manually with `herdr agent start <name> --kind pi|codex ...`. A worker owns its worktree's code and files the PR for it. Workers never touch architecture docs.

Conventions:

- Name workers after their branch or task (e.g. `wkr-auth`) at start, or with `herdr agent rename`, so the orchestrator can address them. Herdr has no built-in parent-child link between agents — naming plus worktree cwd is how the orchestrator recognizes its fleet.
- Cross-harness messaging goes over the herdr CLI (see the `herdr` skill): `herdr agent list` for fleet state, `herdr agent read <name>` to inspect output, `herdr agent prompt <name> <text> --wait --until idle` to dispatch, `herdr agent wait <name> --until blocked` to watch for stalls.
- Claude workers additionally push done/blocked/questions to `orch` directly via SendMessage instead of waiting to be polled.
- A `blocked` worker means a human approval prompt — the orchestrator reports it rather than trying to answer it.
- Routing for workers follows the table above: pi by default, codex for tightly scoped repo changes.

## Skills

Canonical skills live in `~/.agents/skills`. Every harness's skills directory symlinks
into it — edit the canonical copy, never a harness-local one, or the copies drift.

Four of them are version-controlled in this dotfiles repo under
`agents/.agents/skills/` and stowed back into `~/.agents/skills`:

| Skill | Purpose |
|---|---|
| `grilling` | Grill the user relentlessly about a plan, decision, or idea. |
| `grill-me` | Older relentless-interview variant kept alongside `grilling`. |
| `wait-what` | "That last message did not land: re-pitch it." |
| `shortest-path` | YAGNI + KISS — add the least new code, concepts, and deps that fully solve the task. |

Editing them: the paths under `~/.agents/skills` are symlinks into `~/dotfiles`, so
editing either location is the same file. Commit from the dotfiles repo.

The rest of `~/.agents/skills` (`exa-search`, `find-skills`, `read-bin-docs`) is
installed out of band and deliberately **not** tracked — reinstall it on a new machine
rather than restoring from here. `~/.agents/skills/synced/` is runtime state.

Deliberate exceptions to the symlink rule:

- `~/.codex/skills/.system` is codex-managed (imagegen, openai-docs, plugin-creator,
  review-agent, skill-creator, skill-installer). Leave it alone.
- `~/.pi/agent/skills/typesafe-ai` points into a project checkout
  (`~/Documents/resume/.agents/skills/typesafe-ai`), not the canonical tree.

Per-harness coverage is uneven — `~/.claude/skills` carries `grill-me` but not
`shortest-path`; `~/.pi/agent/skills` carries `shortest-path` but not `grill-me`.
Symlink the missing ones into a harness as needed.

## Harness anchor wiring

`AGENTS.md` is stowed to `~/AGENTS.md`. Harnesses that read a global agents file pick it
up there.

Claude and codex do **not** currently include it: `~/.claude/CLAUDE.md` and
`~/.codex/AGENTS.md` each contain only `@RTK.md`. Add `@AGENTS.md` to those files if you
want these rules auto-loaded in those two harnesses.
