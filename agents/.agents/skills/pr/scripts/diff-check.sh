#!/usr/bin/env bash
# Flag slop in the current branch's diff against its base.
# Usage: diff-check.sh [--base REF] [expected-path...]
# Expected paths are files or directory prefixes from the brief's "Touches".
# Exits 1 if anything is flagged, 0 if clean.
set -euo pipefail

base=""
if [[ "${1:-}" == "--base" ]]; then base="$2"; shift 2; fi
expected=("$@")

git rev-parse --git-dir >/dev/null 2>&1 || { echo "not a git repo" >&2; exit 2; }

if [[ -z "$base" ]]; then
  for ref in origin/HEAD origin/main origin/master main master; do
    if git rev-parse --verify -q "$ref" >/dev/null; then base=$(git merge-base HEAD "$ref"); break; fi
  done
fi
[[ -n "$base" ]] || { echo "no base ref found; pass --base REF" >&2; exit 2; }

changed=$( { git diff --name-only "$base"; git ls-files --others --exclude-standard; } | sort -u)
[[ -n "$changed" ]] || { echo "no changes vs $(git rev-parse --short "$base")"; exit 0; }

flags=0
flag() { echo "FLAG  $*"; flags=$((flags + 1)); }

# Files outside the brief.
if ((${#expected[@]})); then
  while IFS= read -r f; do
    ok=0
    for e in "${expected[@]}"; do
      e=${e%/}
      [[ "$f" == "$e" || "$f" == "$e"/* ]] && { ok=1; break; }
    done
    ((ok)) || flag "outside brief: $f"
  done <<<"$changed"
fi

# Dependency changes.
while IFS= read -r f; do
  case "$(basename "$f")" in
    package.json|pnpm-lock.yaml|package-lock.json|yarn.lock|bun.lock|bun.lockb|pyproject.toml|uv.lock|poetry.lock|requirements*.txt|Cargo.toml|go.mod)
      flag "dependency file changed: $f" ;;
  esac
done <<<"$changed"

# Added lines: tracked diffs plus full contents of untracked files.
added=$( {
  git diff -U0 "$base" | awk '/^\+\+\+ /{f=substr($0,7); next} /^\+/{print f ":" substr($0,2)}'
  git ls-files --others --exclude-standard -z | while IFS= read -r -d '' f; do
    [[ -f "$f" ]] && grep -IHn '' "$f" 2>/dev/null | sed -E 's/^([^:]+):[0-9]+:/\1:/' || true
  done
} )

scan() { # label, extended regex
  local hits
  hits=$(grep -E "$2" <<<"$added" || true)
  [[ -z "$hits" ]] && return
  while IFS= read -r h; do flag "$1: ${h:0:160}"; done <<<"$hits"
}
scan "debug output" '(console\.(log|debug)\(|debugger;|breakpoint\(\)|^[^:]+\.py:[[:space:]]*print\()'
scan "todo"         '(TODO|FIXME|XXX|HACK)'
scan "commented-out code" ':[[:space:]]*(//|#)[[:space:]]*(const|let|var|if|for|while|return|import|export|def|class|from|await|function)[[:space:](]'

# Size.
read -r files ins del < <(git diff --shortstat "$base" | awk '{print $1+0, $4+0, $6+0}')
untracked=$(git ls-files --others --exclude-standard | wc -l | tr -d ' ')
echo "SIZE  ${files} tracked files changed, +${ins} -${del}, ${untracked} new untracked files (base $(git rev-parse --short "$base"))"

if ((flags)); then echo "$flags flag(s): fix or justify each in the review packet"; exit 1; fi
echo "clean"
