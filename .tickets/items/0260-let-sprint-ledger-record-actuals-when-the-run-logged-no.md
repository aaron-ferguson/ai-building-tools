---
id: "0260"
title: Let sprint-ledger record actuals when the run logged no estimate
type: bug
next: verify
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
claimed_by: "32da"
claimed_at: 2026-12-13T19:23:48Z
touches:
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

- 2026-12-13 — develop d450, built in `d5637b41`. `record --no-estimate '<reason>'` (`tools/sprint-ledger.sh`,
  the `0260` branch in the `record` dispatch and `ABSENT`) writes all six figure rows with Estimate
  `absent` and source `absent — <reason> @ <stamp>` (the stamp keeps FR8's provenance rule; the time
  rows still append `, actual from <log>`). Actuals come from the unchanged `record()` path.
  **Mechanism worth knowing:** the time flags default to `no prior`, so their values cannot tell an
  omission from an explicit `no-prior`. `parse()` therefore records which `--estimate-*` flags were
  *passed* (`passed_estimate`). That key was first named `estimate_flags`, and the existing
  AC1/FR8 guard, which derives its subject list from `"estimate_*"` keys in `parse()`, picked it
  up as a new estimate figure and went red. Renamed; the guard did its job.
  **Added beyond the ACs:** a reason holding `|` or a line break is refused (it would end the table
  row and drop later figures from `read_ledger`), with its own case. The omitted-flag refusal
  message now also names `--no-estimate`, so a session that hits it has a way forward.
  `skills/sprint/SKILL.md` Step 1's `record` paragraph gains one sentence naming the flag.
  **AC → assertion** (`tests/sprint-ledger.test.sh`, the `0260` block): AC1 = exit 0, per-figure
  `Estimate == absent` (exact match, so a number, `0` or `no prior` reds), source carries
  `absent — resumed without the proposal`, Actual cell equal to the with-estimate `$BLOCK`'s;
  AC2 = the existing AC1/FR8 loop (no `--no-estimate` passed), unchanged and green;
  AC3 = each of the seven `--estimate-*` flags beside `--no-estimate`, plus `--no-estimate ''`:
  non-zero, names `--no-estimate`, no block appended; AC4 = a ledger of one with-estimate block
  (USD 16.00) and one `--no-estimate` block from a develop-only run (USD 10.00), with the expected
  usd/tokens/elapsed/active means computed from both blocks' Actual cells and the label
  `LEDGER.md 2 recorded sprint(s)`.
  **Mutation sweep, run (not reasoned)** against `d5637b41`, each restored in the same call:
  Estimate→`no prior` 6 FAIL; Estimate→`0` 6; reason dropped from source 6; `--estimate-*` beside
  allowed 21; empty reason allowed 3; `read_ledger` skipping `absent` blocks 4 (AC4); time flags
  untracked 9; `|` allowed 1; declaration falling through to the omitted-flag refusal 13.
  **Whole suite:** one red, `tests/measurement.test.sh` (home-directory path privacy guard), in
  `.tickets/items/0264-*.md` lines 50-55, committed by `cbc93a8b` ("Hand off 0264 to design
  [fdaf]") minutes before this run. Not this ticket's file; parked in FINDINGS.md. Every other file green.
