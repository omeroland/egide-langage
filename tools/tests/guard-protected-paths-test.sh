#!/usr/bin/env bash
# Tests for tools/hooks/guard-protected-paths.sh: protected paths stay protected, linked worktrees under .claude/ are
# resolved against their own root and branch, and a nested repository cannot be used to dodge the guard.
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
hook="$here/hooks/guard-protected-paths.sh"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
repo="$tmp/repo"; git init -q -b main "$repo"
mkdir -p "$repo/spec" "$repo/compiler"; : > "$repo/spec/a.md"; : > "$repo/compiler/x.ml"
git -C "$repo" add -A; git -C "$repo" commit -qm init
git -C "$repo" worktree add -q "$repo/.claude/worktrees/w1" -b t-0001-x
git -C "$repo" worktree add -q "$repo/.claude/worktrees/w2" -b governance/g
mkdir -p "$repo/spec/nested" "$repo/.claude/worktrees/w1/spec/nested"; git init -q "$repo/spec/nested"

fail=0
run() { # name expected_exit path
  local rc=0
  printf '{"tool_input":{"file_path":"%s"}}' "$3" | CLAUDE_PROJECT_DIR="$repo" "$hook" >/dev/null 2>&1 || rc=$?
  if [ "$rc" != "$2" ]; then echo "FAIL $1: exit $rc, expected $2"; fail=1; else echo "ok   $1"; fi
}
run "main checkout, ordinary path"        0 "$repo/compiler/x.ml"
run "main checkout, spec blocked"         2 "$repo/spec/a.md"
run "worktree, ordinary path allowed"     0 "$repo/.claude/worktrees/w1/compiler/x.ml"
run "worktree, new file allowed"          0 "$repo/.claude/worktrees/w1/compiler/new.ml"
run "worktree, spec still blocked"        2 "$repo/.claude/worktrees/w1/spec/a.md"
run "worktree, .claude/ settings blocked" 2 "$repo/.claude/worktrees/w1/.claude/settings.json"
run "governance worktree may edit spec"   0 "$repo/.claude/worktrees/w2/spec/a.md"
run "main .claude/ blocked"               2 "$repo/.claude/settings.json"
run "nested repo cannot dodge the guard"  2 "$repo/spec/nested/b.md"
run "nested repo in worktree cannot dodge" 2 "$repo/.claude/worktrees/w1/spec/nested/b.md"
run "dotdot traversal into spec blocked"  2 "$repo/.claude/worktrees/w1/compiler/../spec/a.md"
exit $fail
