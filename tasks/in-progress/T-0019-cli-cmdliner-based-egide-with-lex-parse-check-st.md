---
id: T-0019
title: CLI: cmdliner-based `egide` with lex, parse, check stubs
kind: task
phase: 0
role: tooling-engineer
depends_on: [T-0002]
spec: [TOOL-040, TOOL-042]
paths: [compiler/bin/, compiler/lib/driver/]
estimate: S
labels: []
status: in-progress
claimed_by: tooling-engineer/agent-adbc1d47c48cd84c4
claimed_at: 2026-12-25
---

## Goal

Replace the seed argv parsing with cmdliner: `egide lex|parse|check [--error-format=human|json] FILE…`, `--version`, exit codes per tooling-engineer rules.

## Context

Spec rules: TOOL-040, TOOL-042. See docs/architecture.md and the role file `.claude/agents/tooling-engineer.md`.

## Acceptance criteria

- [ ] `egide --help` lists subcommands of spec/13 (unimplemented ones print 'not implemented yet' and exit 2)
- [ ] Exit codes tested

## Out of scope

Anything not listed in the acceptance criteria; create follow-up tasks.

## Log

- 2026-12-25 (tooling-engineer): claimed; draft PR opened. Baseline `make ci` on main: only `fmt-check` fails
  (installed ocamlformat 0.26.2, pin 0.28.1; pre-existing). Conformance baseline: 144 passed, 0 failed, 99 skipped.
  Worktree `make ci` needs a `dune --root .` shim because the worktree sits under the parent checkout.
- Design: `egide.driver` (`compiler/lib/driver/`, module `Cmdline`) runs the cmdliner tree and maps outcomes to
  0/1/2/70; cmdliner's own output is captured and returned so `bin/` writes it through `Output`. Bare `--help` is
  rewritten to `--help=plain` because cmdliner's `auto` format writes ANSI/pager output straight to the terminal.
  Cmdliner reports missing arguments as term errors, so both parse and term errors map to exit 2.
- `check`: runs the parser only. Clean syntax exits 2 with a "not implemented yet" notice (never a silent 0), and
  the same notice is a JSON `not_implemented` line in JSON mode.
- Unimplemented subcommands (and bare `egide`) are refused before cmdliner parses them, so `build --backend go`
  and `run f --x` report "not implemented yet" instead of an unknown-option error.
- Dependency: `cmdliner (>= 1.3)` added to `dune-project` (outside the declared paths; needed to build). `egide.opam`
  regenerated.
- Tests: `compiler/test/driver/` (outside declared paths; the role file puts unit tests in `compiler/test/`). It is
  registered in `compiler/test/dune`.
- BLOCKER: the PreToolUse hook refuses a Write to `compiler/bin/main.ml` as a "protected path". The worktree lives
  under `.claude/worktrees/`, so the `.claude/` segment appears to match. `compiler/bin/` is not in AGENTS.md rule 6.
  Work on main.ml is paused until the owner or orchestrator resolves the hook. Nothing was written there.

## Outcome


