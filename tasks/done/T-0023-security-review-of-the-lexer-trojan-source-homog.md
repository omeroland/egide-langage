---
id: T-0023
title: Security review of the lexer (Trojan Source, homoglyphs)
kind: task
phase: 0
role: security-reviewer
depends_on: [T-0006]
spec: [LEX-003, LEX-004, LEX-020]
paths: [tests/security/lexical/]
estimate: S
labels: [security]
status: done
claimed_by: security-reviewer/claude-session-01NLgEFNgzVckBGnbQDhVtjU
claimed_at: 2026-12-25
---

## Goal

Attack the lexer with the Trojan Source techniques (bidi overrides, homoglyph identifiers, invisible characters in strings and comments) and record each attempt as a test.

## Context

Spec rules: LEX-003, LEX-004, LEX-020. See docs/architecture.md and the role file `.claude/agents/security-reviewer.md`.

## Acceptance criteria

- [ ] ≥ 10 attack tests under tests/security/lexical/, all rejected

## Out of scope

Anything not listed in the acceptance criteria; create follow-up tasks.

## Log

2026-11-10 language-architect (owner-delegated, ADR-0017, security review resolution): LEX-003 is now property-defined (T-1033).

2026-11-10 language-architect (owner-delegated, ADR-0016): The LEX-003 set grew (ADR-0016, T-1033): review the extended forbidden set and the Unicode-version pin; F1 (diagnostic flood) is T-1080, F3 (RTL) is LEX-005/T-1037.
2026-12-25 security-reviewer (T-0023): Claimed (draft PR). Environment: the sandbox switch lacked ppx_deriving (a declared dependency of egide.opam); installed it into the 5.2.1 switch. `dune` resolves the parent checkout from a nested worktree; `make ci` was run with a scratch `dune` wrapper pinning `--root`. `make ci` stops at `fmt-check` (ocamlformat 0.26.2 installed, 0.28.1 pinned; pre-existing, see the memory note on T-0024); every other step was run separately and passes.
2026-12-25 security-reviewer (T-0023): A finding on the enforcement of LEX-051 is withheld from this public branch per SECURITY.md and reported privately to the owner. No test for it is committed here.
## Outcome

Executive summary. The lexer rejects all 29 attack files written for this review, each at the position and with the code the spec gives. Two controls (escape and raw-tab forms that the spec allows) are accepted. One enforcement gap in LEX-051 is withheld from this branch (see Finding).

Evidence labels: *established* = reproduced by running `main.exe lex` or the conformance runner, or checked against a spec text; *extrapolated* = inference.

- *established*: the lexer rejects, at the spec position, every attack below: BOM at byte 0 (E0002), raw tab in comment, interpolation, character literal, byte string (E0005/E0043), 7-digit and surrogate and above-U+10FFFF escapes (E0041), ZWSP/ZWJ/soft hyphen/tag/variation selector inside code and identifiers (E0004), U+2028 as a token separator (E0004), U+3000 between tokens (E0051), fullwidth `＃` as comment start (E0051), en dash as operator (E0051), curly quotes as delimiters (E0051), mathematical bold and fullwidth identifiers and keywords (E0051), raw RLO inside a string nested in an interpolation and inside a triple-quoted string (E0004), NEL inside a triple-quoted string (E0004), raw NUL in a string (E0004), lone CR as the last byte (E0003), truncated UTF-8 in a comment (E0001), overlong `/` (E0001), U+10FFFF+ encodings (E0001), a surrogate encoded in UTF-8 (E0001).
- *established*: the two controls are accepted: the escape `\u{202E}` in a plain string (LEX-050), and a raw tab in a plain string (LEX-004).
- *established*: `Forbidden_set` (compiler/lib/source/forbidden_table.ml) agrees with Python 3.14 `unicodedata` (Unicode 16.0.0) on the full Cf and Cc sets (no Cf or Cc code point missing, and every table member is Cf, Cc, or in the explicit DICP / Variation_Selector / noncharacter / U+2028-2029 lists). *Not checked*: completeness of the DICP and Variation_Selector sets (Python does not expose those properties); those rest on the generator and the pinned digests.
- *established*: `Source_check` runs on the raw input before tokenising (compiler/lib/syntax/lexer.ml:1052), so the LEX-003 check covers comments, strings, templates and interpolations alike.

Finding (withheld from this branch, reported privately per SECURITY.md): one enforcement gap in LEX-051 was reproduced. *Established*: the lexer does not yet enforce the affected clause, and the spec text states it. *Extrapolated*: impact is value and visual deception in multi-line strings, not authority or memory safety. The reproduction, and whether a test may be committed before the fix, are for the owner to decide.

Minor spec ambiguity (no security impact, *established*): a raw tab in a comment is in the LEX-003 set (HT is excluded only inside string literals) and also E0005 under LEX-004. The lexer reports E0005. Both reject; the diagnostic code is not fixed by the spec text.

Tests added (all new files, tests/security/lexical/, all active at phase 0): 25 attacks and 4 byte-level attacks, plus 2 controls. Positions were computed from the file contents, not copied from compiler output; the runner matched each expected code and position. Rules: LEX-001, LEX-002, LEX-003, LEX-004, LEX-010, LEX-020, LEX-021, LEX-050, LEX-051, LEX-053, LEX-054, LEX-055, LEX-060. The T-1038 review (tests/security/lexical, 58 files) already covered the LEX-003 property gaps and noncharacters, the NBSP and C1 cases, and most escape and bidi-in-string forms. The new files add code-position and identifier cases, byte-level UTF-8 cases, and the nested and triple-quoted placements that the earlier set lacked.

Verification: `make build`, `spec-check`, `tasks-check`, `generated-check`, `unit` (`dune test`), `conformance` (175 passed, 0 failed, 99 skipped at phase 0; 95 of 95 lexical at phase 1), `runtime-test` (go test -race ok) and gofmt all pass. `make ci` as a whole stops at `fmt-check` on the ocamlformat version mismatch (0.26.2 installed, 0.28.1 pinned), which is not caused by this change.

Follow-ups: none committed. The enforcement task for the LEX-051 finding is to be created by the owner or orchestrator, through the private channel.

Open questions: (1) LEX-051 finding: status and disclosure (see Finding). (2) E0005 vs E0004 for a raw tab in a comment (spec text). (3) The DICP and Variation_Selector sets are not independently verified against Unicode 16.0.0 data.
