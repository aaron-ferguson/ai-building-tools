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

## QA evidence

2026-12-13 — verify 32da, against `d5637b41` (HEAD `ecff12b3` at the claim). **PASS.**

Conventions: ../ai-building-conventions
Level `unit` (frontmatter; QA plan agrees). Command, verbatim, in its reporting form
(`commands.unit_by_file`): `for t in tests/*.test.sh; do "$t" || true; done` — 52 files, every tally
`, 0 failed`; `tests/sprint-ledger.test.sh`: `431 passed, 0 failed`. lint/typecheck: none configured.
`./next --ac-digest 0260 --check`: `0260: ac_digest matches`. Copy executed: the repo's
`tools/sprint-ledger.sh` (the tests call it by repo path), not the installed plugin.
Tree: `git status --porcelain` empty at Step 2 and, apart from this pass's own scratch directory
`.verify-scratch/` (untracked), at verdict time; dirty ∩ evidence = ∅, so not advisory.

**Clause table** (each row's guard is the mutation that reddened it, run by this pass against
`tools/sprint-ledger.sh`, restored by path after each, control run `431 passed, 0 failed` after the last):

| AC | Clause | Mutation | Result |
|---|---|---|---|
| AC1 | Given a run log and transcripts, `--no-estimate '<reason>'`, no `--estimate-*` flag | M10 beside-flag allowed (see AC3); the AC1 fixture passes none | covered |
| AC1 | exits 0 | M7 `sys.exit(3)` after the record | 430/1 FAIL `record --no-estimate exited 3` |
| AC1 | six figure rows *each* read `absent` | M1 ABSENT→`no prior`; M2 ABSENT→`0`; M3 only `usd` absent, rest `0` | 419/12; 419/12; 426/5 (`tickets estimate reads '0'`) |
| AC1 | source cell carries `absent — resumed without the proposal`, each row | M4 reason dropped; M5 reason on `tokens` row only | 425/6; 426/5 |
| AC1 | same Actual cells as a with-estimate record | M6 `usd` actual +1 under `--no-estimate` | 430/1 FAIL `usd actual is '17.00' where … '16.00'` |
| AC2 | Given no `--no-estimate`, one flag omitted | M9 `no_estimate` defaults to a value (forgotten flag → declared absence) | 313/118, incl. every `AC1/FR8 -- record without --estimate-* refused without naming it` |
| AC2 | exits non-zero naming the flag, appends nothing | M8 `--estimate-usd` dropped from the refusal loop | 428/3 FAIL `record without --estimate-usd exited 0` |
| AC3 | `--no-estimate` plus *any* `--estimate-*` flag → non-zero | M10 refusal disabled; M11 refused only beside `--estimate-tickets` | 410/21; 413/18 (`with --estimate-active exited 0`) |
| AC3 | `--no-estimate ''` → non-zero | M12 empty-reason refusal disabled | 428/3 |
| AC3 | message names `--no-estimate` | M13 beside-refusal message reworded without it | 424/7 |
| AC3 | appends no sprint block | M14 `record(opts)` called before the checks | 422/9 FAIL `appended a sprint block` |
| AC4 | per-ticket means over both blocks | M15 `read_ledger` skips rows whose Estimate is `absent` | 427/4: usd `16.00` vs `13.0000`, elapsed/active `300` vs `215.0000` |
| AC4 | label counts two blocks | M15 | FAIL `the label does not count two blocks` |

Note: under M15 the `tokens` mean stays green (the fixture's two blocks have the same tokens per
ticket), so that one of the four means cannot tell the difference; usd, elapsed and active do, and the AC's outcome
moved. Not a gap under Step 3's test, recorded as observed.

**NFR** — *No figure is ever defaulted; an absent estimate reads `absent`, never 0 nor `no prior`*:
holds, and guarded — M1/M2/M3 (estimate becomes `no prior`/`0`) and M9 (a forgotten flag defaults to a
declaration) each red. Always-on (`CONVENTIONS_CORE.md`): input validated at the top with
descriptive refusals (`ABSENT` is a named constant, and the time flags' passed-ness is
tracked so an omission is not taken for `no-prior`); nothing newly reachable beyond the one flag.
**Privacy observation, not a fail:** the `--no-estimate` block writes an em dash and a free-text reason into
committed `LEDGER.md`. Both are outside the aggregate-figures character set that the `AC5/privacy`
guard in `tests/sprint-ledger.test.sh` checks, and that guard reads only the with-estimate `$BLOCK`. AC1 requires that text,
and `--estimate-source` already writes supervisor-authored free text into the same column, so the
exposure is the same kind. Parked in `.tickets/FINDINGS.md`.

Evidence set: `tools/sprint-ledger.sh`, `tests/sprint-ledger.test.sh`, `skills/sprint/SKILL.md`
(the added `--no-estimate` sentence, read), `.tickets/items/0260-*.md`.
