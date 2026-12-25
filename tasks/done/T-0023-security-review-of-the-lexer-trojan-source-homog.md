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
2026-12-25 security-reviewer (T-0023): Claimed (draft PR #39). The sandbox switch lacked ppx_deriving (a declared dependency in egide.opam); it was installed into the 5.2.1 switch, together with cppo. In a nested worktree, dune resolves the parent checkout, so `make ci` was run with a scratch `dune` wrapper that pins `--root` to the worktree.
2026-12-25 security-reviewer (T-0023): `make ci` exits at `fmt-check`: ocamlformat 0.26.2 is installed and .ocamlformat pins 0.28.1. The other steps were run one by one and pass. This is not caused by this change.
2026-12-25 security-reviewer (T-0023): The E0046 clause of LEX-051 is not implemented. It is an ordinary unimplemented rule (ADR-0020 is still Proposed), so it is filed as T-1165. The reproduction is not committed, since tests/security/README.md forbids committing unfixed successful attacks; it is in the review report.
2026-12-25 security-reviewer (T-0023): A mid-identifier homoglyph and a homoglyph in a template prefix are rejected, but with E0051 (LEX-060), not with the E0010 that docs/diagnostics.md allocates to LEX-020. The gap is already tracked by T-0025, so no test is committed for it.

## Outcome

Executive summary. The lexer rejects all 28 attack files written for this review, each at the position and with the code that the spec gives. One control (a raw tab in a plain string) is accepted, as the spec requires. Two gaps are tracked as follow-ups: a rule not implemented (T-1165) and a diagnostic code not emitted (T-0025).

Evidence labels: *established* = reproduced by running `main.exe lex` or the conformance runner, or checked against a spec or source text; *extrapolated* = inference.

- *established*: the lexer rejects each attack at the spec position. Covered: BOM at byte 0 (E0002); raw tab in a comment, an interpolation, a character literal and a byte string (E0005, E0043); 7-digit, surrogate and above-U+10FFFF escapes (E0041); ZWSP, ZWJ, soft hyphen, tag and variation selector inside code and identifiers (E0004); U+2028 as a token separator (E0004); U+3000 between tokens (E0051); fullwidth number sign as comment start (E0051); en dash as operator (E0051); curly quotes as delimiters (E0051); mathematical-bold and fullwidth identifiers and keywords (E0051); raw RLO in a string nested in an interpolation and in a triple-quoted string (E0004); NEL in a triple-quoted string (E0004); raw NUL in a string (E0004); lone CR as the last byte (E0003); truncated UTF-8 in a comment, overlong `/`, and an encoding above U+10FFFF (E0001).
- *established*: the forbidden set is wired end to end. `Forbidden_set.mem` searches `Forbidden_table.ranges` (compiler/lib/diagnostics/forbidden_set.ml). A probe of 163 code points (every range endpoint, and the code points just before and after each range, excluding surrogates, LF, HT and CR) gave a verdict that matches table membership in every case, with E0004 on each rejection.
- *established*: the table's Cf and Cc sets equal those of Python 3.14 `unicodedata` (Unicode 16.0.0). Its DICP and Variation_Selector sets are not checked against independent data (Python does not expose those properties): *not verified*.
- *established*: `Source_check` runs on the raw input before tokenising (compiler/lib/syntax/lexer.ml:1052). The LEX-003 check therefore covers comments, strings, templates and interpolations alike.

Gaps (not committed as tests):
- *established*: the E0046 clause of LEX-051 is not implemented. Follow-up T-1165. The reproduction is in the review report, not here, because tests/security/README.md forbids committing unfixed successful attacks. *Extrapolated* impact: value and visual deception in multi-line strings, not authority or memory safety.
- *established*: a non-ASCII character inside an identifier (mid-identifier, or in a template prefix) is rejected with E0051 (LEX-060), not with E0010 (LEX-020, allocated in docs/diagnostics.md). The rejection holds; the code differs. Tracked by T-0025.

Minor spec ambiguity (no security impact, *established*): a raw tab in a comment is in the LEX-003 set (HT is excluded only inside string literals) and is also E0005 under LEX-004. The lexer reports E0005. Both reject; the spec text does not fix the code.

Tests added (tests/security/lexical/, all new files, all active at phase 0): 28 attacks (25 at text positions and 3 at byte level) and 1 control. Positions were computed from the file contents, not copied from compiler output, and the runner matched each expected code and position. Rules cited: LEX-001, LEX-002, LEX-003, LEX-004, LEX-010, LEX-020, LEX-021, LEX-050, LEX-051, LEX-053, LEX-054, LEX-055, LEX-060. Duplicates of existing tests (encoded_surrogate_in_string, escape_forbidden_scalars_accepted) were dropped. The T-1038 set (58 files) already covers the LEX-003 property gaps and noncharacters, the NBSP and C1 cases, and most escape and bidi-in-string forms.

Verification: `make build`, `spec-check`, `tasks-check`, `generated-check`, `unit` (`dune test`), `conformance` (lexical security: 93 passed at phase 1), `runtime-test` (go test -race ok) and gofmt pass. `make ci` as a whole exits 2 at `fmt-check` (ocamlformat version mismatch, see Log); the other steps passed when run individually.

Follow-ups: T-1165 (E0046, LEX-051), T-0025 (E0010, LEX-020, already on the board).

Open questions: (1) Is E0046 binding while ADR-0020 is Proposed? The spec text says yes; the owner decides (see T-1165). (2) E0005 vs E0004 for a raw tab in a comment (spec text). (3) The DICP and Variation_Selector sets are not checked against independent Unicode 16.0.0 data.
