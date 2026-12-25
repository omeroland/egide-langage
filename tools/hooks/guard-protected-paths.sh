#!/usr/bin/env bash
# PreToolUse hook: blocks edits to protected paths (AGENTS.md rule 6) unless the current git branch is
# adr/* or governance/*. New Proposed ADRs and tests/security additions are allowed on any branch.
# Input: Claude Code hook JSON on stdin. Exit 2 = block (stderr is shown to the agent).
set -euo pipefail

input="$(cat)"
file="$(printf '%s' "$input" | python3 -c 'import json,sys; d=json.load(sys.stdin); print(d.get("tool_input",{}).get("file_path") or d.get("tool_input",{}).get("notebook_path") or "")')"
[ -z "$file" ] && exit 0

root="${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel 2>/dev/null || pwd)}"
file="$(readlink -m -- "$file")"
# A file may live in a linked worktree of this repository (e.g. .claude/worktrees/<id>/). Resolve its path and branch
# against that worktree, not against the main checkout, otherwise every path in a worktree under .claude/ looks
# protected and the branch reported is the main checkout's. Only worktrees registered by git for this repository are
# accepted (longest prefix wins); a nested repository or a symlink cannot move the root, so it cannot dodge the guard.
best="$root"
while IFS= read -r wt; do
  wt="$(readlink -m -- "$wt")"
  if [[ "$file" == "$wt"/* && ${#wt} -gt ${#best} ]]; then best="$wt"; fi
done < <(git -C "$root" worktree list --porcelain 2>/dev/null | sed -n 's/^worktree //p')
root="$best"
rel="${file#"$root"/}"
branch="$(git -C "$root" symbolic-ref --short HEAD 2>/dev/null || echo detached)"

case "$branch" in adr/*|governance/*) exit 0 ;; esac

# New ADR proposals may be created anywhere; existing ADRs may not be edited.
if [[ "$rel" == docs/adr/[0-9][0-9][0-9][0-9]-*.md && ! -e "$root/$rel" ]]; then exit 0; fi
# tests/security is append-only: creating new files is allowed, editing existing ones is not.
if [[ "$rel" == tests/security/* && ! -e "$root/$rel" ]]; then exit 0; fi

case "$rel" in
  spec/*|docs/adr/*|AGENTS.md|CLAUDE.md|.claude/*|agents/*|tools/hooks/*|.github/*|tests/security/*|tasks/PHASE)
    echo "BLOCKED: '$rel' is a protected path (AGENTS.md rule 6). Current branch '$branch'." >&2
    echo "Spec changes need an ADR (/new-adr) on an adr/* branch; governance changes go on governance/*." >&2
    echo "If you think the spec is wrong or unclear, write a spec-question (agents/escalation.md)." >&2
    exit 2 ;;
esac
exit 0
