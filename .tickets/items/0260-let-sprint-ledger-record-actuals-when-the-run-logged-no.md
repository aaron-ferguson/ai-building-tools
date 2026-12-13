---
id: "0260"
title: Let sprint-ledger record actuals when the run logged no estimate
type: bug
next: develop
status: in-progress
qa_level: unit
close_by: verify
qa_manual:
size: s
created: 2026-11-30
source: retro
parent:
blocked_by: []
relates: ["0135"]
expects:
  - tools/sprint-ledger.sh
  - tests/sprint-ledger.test.sh
  - skills/sprint/SKILL.md
claimed_by: "d450"
claimed_at: 2026-12-13T19:10:51Z
touches:
  - tools/sprint-ledger.sh
  - tests/sprint-ledger.test.sh
  - skills/sprint/SKILL.md
slice:
ac_digest: AC1=3d0b24c7 AC2=5e7387e3 AC3=67df5292 AC4=7b767a6a
---

## Problem

`tools/sprint-ledger.sh record` refuses without `--estimate-tickets`/`--estimate-tokens` ("a default
would forge one"), so a sprint that skipped the estimate at scope confirmation ends with no ledger
entry at all, and its actuals are lost to every later estimate. Seen in a consuming project
(Traitors-and-Allies, run-20261128T041347Z).

## Non-functional requirements

- No figure is ever defaulted (0135's rule): an absent estimate reads `absent`, never 0 and never
  `no prior` (that label means no ledger history, a different fact, 0253).

## Acceptance criteria

- [ ] AC1 — Given a run log and transcripts, when `record` runs with `--no-estimate 'resumed without the proposal'` and no `--estimate-*` flag, then it exits 0 and the appended block's six figure rows each read `absent` in the Estimate cell, carry `absent — resumed without the proposal` in the source cell, and hold the same Actual cells a with-estimate record of that log writes. **Red if** any Estimate cell holds a number, `0`, or `no prior` (tests/sprint-ledger.test.sh).
- [ ] AC2 — Given `record` without `--no-estimate` and with one of `--estimate-tickets`, `--estimate-tokens`, `--estimate-usd`, `--estimate-source` omitted, when it runs, then it exits non-zero naming that flag and appends no sprint block, as before this ticket (tests/sprint-ledger.test.sh).
- [ ] AC3 — Given `record` with `--no-estimate` plus any `--estimate-*` flag, or with `--no-estimate ''`, when it runs, then it exits non-zero, its message names `--no-estimate`, and it appends no sprint block (tests/sprint-ledger.test.sh).
- [ ] AC4 — Given a ledger holding one block recorded with an estimate and one recorded with `--no-estimate`, when `estimate` runs, then its per-ticket means equal those computed over both blocks' actuals and its label counts two blocks. **Red if** the `absent` block is skipped (tests/sprint-ledger.test.sh).

## QA plan

Unit: `tests/sprint-ledger.test.sh`.

## Out of scope

Changing how estimates are derived.

## Notes & decisions

- 2026-11-30 — Filed by retro (tail of sprint run-20261130T062412Z) from a consumer-confirmed FINDINGS entry.
- 2026-12-13 — design 6308: **decided (b), as an explicit `--no-estimate '<reason>'` declaration.**
  (a) is already the rule — `skills/sprint/SKILL.md` Step 1 says the estimate is kept before the first
  dispatch — and the consumer run skipped it anyway, so a second prose rule saying the same thing would
  not have saved those actuals; and a resumed or hand-scoped run has no proposal to re-read, so (a)
  cannot reach it. (b) keeps measured actuals that the `estimate` mode already learns from.
  **Rejected:** (a) alone, for the reasons above; (b) as a silent default when the flags are missing,
  because that turns a forgotten flag into a declared absence and undoes 0135's refusal. A flag whose
  only meaning is "no estimate, because <reason>" keeps the reason in the source column (the
  provenance rule in the script's header) and leaves the omitted-flag refusal intact.
  **Cost accepted:** a `--no-estimate` block is an actual with no forecast beside it, which is exactly
  the shape 0135 AC1's "red if recorded as an actual only" names. That is narrowed here for the
  declared case only. 0135 is `done` and its refusal test (`tests/sprint-ledger.test.sh`, the AC1/FR8
  block) still holds under FR2, so nothing in 0135 changes: no sibling consequence.
  **The question's "skip such rows when scoring accuracy" needs no code:** `estimate` never scores
  accuracy. `read_ledger` in `tools/sprint-ledger.sh` reads only the Actual column (observed
  2026-12-13), so FR4/AC4 pin that behaviour rather than change it.
  **Criteria accounting:** the old AC1 is replaced by AC1 (the `absent` row, now concrete) and AC2
  (the kept refusal); AC3 and AC4 are added. `qa_level: unit` and `close_by: verify` re-read and
  kept. A `size: s` still fits: one flag, one validation and one skill sentence.

