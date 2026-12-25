---
id: T-1165
title: Lexer: enforce E0046 for blank-rendering characters in triple-quoted strings
kind: task
phase: 0
role: syntax-engineer
depends_on: [T-0006]
spec: [LEX-051]
paths: [compiler/lib/syntax/, compiler/test/syntax/, tests/conformance/lexical/]
estimate: S
labels: [security]
status: backlog
claimed_by:
claimed_at:
---

## Goal

The lexer enforces LEX-051's E0046 clause: a blank-rendering character as the first non-space character of a content
line, or of the closing-delimiter line, of a triple-quoted string (plain, raw and template forms) is rejected.

## Context

- Rule: spec/02-lexical-structure.md, LEX-051 (text at the E0046 clause). Diagnostic: docs/diagnostics.md lists E0046
  as "proposed (ADR-0020)".
- ADR-0020 has status Proposed. The owner must confirm that E0046 is binding before this task starts; the spec text
  already states it.
- Found during the T-0023 security review (lexer). `grep -rn E0046 compiler/` finds no emitter: the rule is not
  implemented.
- Remedy the spec allows and that must keep working: `\u{A0}` in plain and `f` strings.

## Acceptance criteria

- [ ] E0046 is emitted at the position LEX-051 gives, for plain and raw triple-quoted strings, on content lines and on
      the closing-delimiter line.
- [ ] A mid-line blank-rendering character, and the `\u{A0}` escape at the line start, are accepted.
- [ ] Conformance tests under tests/conformance/lexical/ cite LEX-051 and pass.
- [ ] `make ci` green.

## Out of scope

- Attack tests in tests/security/ for this rule: they are added by the security-reviewer once the rule is fixed,
  per tests/security/README.md.
- The diagnostic code of non-ASCII identifier characters (E0010): T-0025.

## Log

- 2026-12-25 security-reviewer: filed from the T-0023 review. The reproduction cases are in the review report, not in
  this file, because they are unfixed attacks (tests/security/README.md).

## Outcome

