---
id: "0253"
title: Record active and elapsed time and interruptions in the sprint ledger, and estimate them
type: chore
next: verify
status: in-progress
qa_level: unit
close_by: verify
size: m
created: 2026-11-29
source: user
parent: "0128"
blocked_by: []
relates: ["0240", "0254", "0255", "0164", "0128"]
expects:
  - tools/sprint-ledger.sh
  - tests/sprint-ledger.test.sh
  - skills/sprint/SKILL.md
  - tests/sprint.test.sh
claimed_by: "06c4"
claimed_at: 2026-12-02T02:15:49Z
touches:
ac_digest: AC1=bc4e711d AC2=97488ec2 AC3=6da60e10 AC4=f74ff1ae AC5=b430a22c
---

## Problem

**Siblings under 0128, in its `## Progress` order:** 0240 (effort), 0253 (active and elapsed time), 0254 (Sonnet 5.5 and Haiku 5.5 pricing), 0255 (the overhead decision). The outcome they share, from 0240's Problem: every sprint's cost is priced for every model it ran on, attributed to effort and to real working time, and estimated from that record, and its avoidable per-session overhead is decided.

**The ledger counts a session-limit wait as work, and neither the estimate nor the ledger knows that
interruptions happen.** On this repo they are routine, because tokens run out mid-session on local
unpushed work.

Parked from run-20260913T034946Z, verbatim:

> Ledger wall-clock is first-to-last run-log event, so a session-limit wait counts as work: 646 min
> recorded. The run log needs limit-hit and resumed events, and the ledger needs active and elapsed
> time as separate figures.

> The sprint estimate has no term for a mid-session stop, which re-pays a session's context on
> resume. Stops will be routine here, so the estimate should price expected interruptions and the
> ledger should record how many occurred.

The run-log half is done: `a666012` gave sprint Step 7 `limit_hit` and `resumed` events. The ledger
half is not:

- `wall_clock_minutes()` in `tools/sprint-ledger.sh` still returns the last event minus the first.
- `FIGURES` has no interruption count.
- `estimate()` emits one `wall_clock_min` line.


## Functional requirements

- FR1 *(was 0164 FR1)* — `record` computes three figures:
  - `elapsed_min`: last event − first event.
  - `active_min`: elapsed, minus every interval from a `limit_hit` event to the next `resumed`
    event. An unmatched `limit_hit` runs to the last event.
  - `interruptions`: the count of `limit_hit` events.
- FR2 *(was 0164 FR2)* — A recorded block's figures are `tickets`, `active_min`, `elapsed_min`, `interruptions`,
  `tokens`, `usd`, replacing `wall_clock_min`.
- FR3 *(was 0164 FR3)* — `read_ledger` reads a legacy block's `wall_clock_min` as `elapsed_min` and never as
  `active_min`.
- FR4 *(was 0164 FR4)* — `estimate` emits `active_min`, `elapsed_min` and `interruptions`, each as per-ticket history
  mean × tickets, or `no-prior` where no recorded block holds that figure.
- FR5 *(was 0164 FR5)* — The cost of a resume's context re-pay reaches the estimate through history: `tokens`/`usd`
  history is harvested by session id, covering both legs of a resumed session. On the priors path
  (no history), the `usd` source line says it excludes resume re-pay.
- FR6 *(was 0164 FR6)* — `record`'s `--estimate-wall` flag becomes `--estimate-active` and `--estimate-elapsed`, plus
  `--estimate-interruptions`, each accepting `no-prior`. `skills/sprint/SKILL.md`'s `record` and
  `estimate` invocations, and its Step 5 description of the ledger's actuals, match.

## Non-functional requirements

| Dimension | Requirement for this item | How it would red | Convention |
|---|---|---|---|
| Observability | Waiting time is never reported as active time | AC1 | `measurement-conventions.md` |
| Migration / schema | Existing `LEDGER.md` blocks stay readable without rewriting them | AC3 | `migration-conventions.md` |

## Acceptance criteria

- [ ] AC1 — *(was 0164 AC1)* Given a fixture run log with a first event at 00:00, `limit_hit` at 00:30, `resumed` at
  01:30 and a last event at 01:40, when `record` runs, then the block reads `active_min` 40,
  `elapsed_min` 100, `interruptions` 1. Red: today's single `wall_clock_min` 100.
- [ ] AC2 — *(was 0164 AC2)* Given a run log with an event at 00:00, a `limit_hit` at 00:20 and a
  last event at 00:30, with no `resumed`, when `record` runs, then `active_min` is 20 and
  `interruptions` is 1. Red: an unmatched `limit_hit` ignored gives `active_min` 30.
- [ ] AC3 — *(was 0164 AC3)* Given a `LEDGER.md` with one legacy block (`wall_clock_min` 60 over 2 tickets) and one new
  block (`active_min` 20, `elapsed_min` 50 over 1 ticket), when `estimate --tickets 2` runs, then
  `elapsed_min` is 73 ((60 + 50) / 3 × 2) and `active_min` is 40 (20 / 1 × 2). Red: the legacy block
  ignored prints `elapsed_min` 100; the legacy figure read as active prints `active_min` 53.
- [ ] AC4 — *(was 0164 AC4)* Given a ledger holding no `interruptions` figure, when `estimate` runs, then its
  `interruptions` line reads `no-prior`. Red: an invented default.
- [ ] AC5 — *(was 0164 AC5)* Given `skills/sprint/SKILL.md`, when `tests/sprint.test.sh` runs, then it contains
  `--estimate-active` and no `--estimate-wall`. Red: the old invocation left in place.



## QA plan

- **Why that level:** `tools/sprint-ledger.sh` is fixture-tested; the skill invocation is a prose
  guard.
- **Specific checks:** AC1–AC4 in `tests/sprint-ledger.test.sh`; AC5 in `tests/sprint.test.sh`.


## Out of scope

- An unpriced harvest — 0162.
- Pricing a resume from `MEASUREMENT.md` priors. No prior records the resume re-pay, so the estimate
  labels the omission (FR5) rather than inventing a figure.
- Rewriting committed `LEDGER.md` blocks.


## QA evidence  *(written by `verify`, never by `queue` or `develop`)*

**Verify, 2026-12-02 (run-20261202T003646Z, token 06c4) — PASS.**

Conventions: ../ai-building-conventions
Level: `unit` (frontmatter; QA plan agrees). Command, run by file so every file reports:
`for t in tests/*.test.sh; do "$t" || true; done` — every file green, including
`tests/sprint-ledger.test.sh` `362 passed, 0 failed` and `tests/sprint.test.sh` `386 passed, 0 failed, 0 skipped`.
Copy executed: the repo copy (`tools/sprint-ledger.sh` is run by path by the tests; `skills/sprint/SKILL.md` read from the checkout).
`./next --ac-digest 0253 --check`: `0253: ac_digest matches` (AC2 as re-specified by queue this run).
Tree: `git status --porcelain` empty at Step 2 and after the last check, so there is no dirty set and the label is not advisory.

Clause table (the fixtures in `tests/sprint-ledger.test.sh` were read against each Given verbatim):

| AC | Clause | Guard | Mutation (run, on committed HEAD, restored by path) | Result |
|---|---|---|---|---|
| AC1 | Given 00:00 / `limit_hit` 00:30 / `resumed` 01:30 / last 01:40 | fixture `ac1.jsonl` | — (the fixture matches the AC) | read |
| AC1 | `active_min` 40 | case *0253 AC1* | M1: matched wait not subtracted | red: `active_min actual is '100', expected 40` |
| AC1 | `elapsed_min` 100 | case *0253 AC1* | M4: elapsed returned net of waits | red: `elapsed_min actual is '40', expected 100` |
| AC1 | `interruptions` 1 | case *0253 AC1* | M3: `limit_hit` not counted | red: `interruptions actual is '0', expected 1` |
| AC2 | Given 00:00 / `limit_hit` 00:20 / last 00:30, no `resumed` | fixture `ac2.jsonl` | — (the fixture matches the AC) | read |
| AC2 | `active_min` 20 | case *0253 AC2* | M2: unmatched wait ignored (the AC's own red) | red: `active_min actual is '30', expected 20` |
| AC2 | `interruptions` 1 | case *0253 AC2* | M3 | red: `interruptions actual is '0', expected 1` |
| AC3 | Given legacy `wall_clock_min` 60/2 + new 20/50/1, `--tickets 2` | fixture `ac3.md` | — | read |
| AC3 | `elapsed_min` 73 | case *0253 AC3* | M6: legacy block ignored | red: `estimate elapsed_min is '100', expected 73` |
| AC3 | `active_min` 40 | case *0253 AC3* | M5: legacy read as active | red: `active_min is '53', expected 40` (and elapsed `100`) |
| AC4 | `interruptions` line is labelled, no invented default | case *0253 AC4* | M7: absent time figure emitted as 0 | red: `interruptions line is not labelled no prior: 'ESTIMATE  interruptions   0.00 …'` |
| AC5 | contains `--estimate-active` | `tests/sprint.test.sh` *0253 AC5* | M8: `--estimate-active` → `--estimate-wall` in `skills/sprint/SKILL.md` | red: `does not pass --estimate-active` |
| AC5 | no `--estimate-wall` | same | M8 | red: `still passes --estimate-wall, which record now refuses` |

Control runs after the mutations: `362 passed, 0 failed` and `386 passed, 0 failed, 0 skipped`; `git status --porcelain` empty.

AC4's literal text says `no-prior`; the tool prints its established `no prior` label (`NO_PRIOR`), as develop's build note records, and the `--estimate-*` flags accept both spellings. The outcome the AC names (a labelled absence, not an invented default) holds and is guarded (M7). Queue left AC4 as it was when it re-specified the ticket this run.

| NFR | Check | Result |
|---|---|---|
| Observability: waiting time is never reported as active time (`measurement-conventions.md`) | AC1/AC2 guards; M1 and M2 red | holds, guarded |
| Migration: existing `LEDGER.md` blocks stay readable without being rewritten (`migration-conventions.md`) | AC3 guard; M5 and M6 red; `git log 6260122^..HEAD -- .tickets/LEDGER.md` shows no commits | holds, guarded |

Always-on pass (`CONVENTIONS_CORE.md`): the diff adds no egress, credentials or log fields, and no company material. Machine-specific path and privacy guards are green in the suite.
Evidence set: `tools/sprint-ledger.sh`, `tests/sprint-ledger.test.sh`, `skills/sprint/SKILL.md`, `tests/sprint.test.sh`, `.tickets/LEDGER.md`.

## Notes & decisions

- **2026-11-29 (queue) — split out of 0240, at the person's direction.** The person's rule, verbatim (2026-11-29): *"For 240, we will do all of the work for a parent ticket at once. If one of the children needs to be split, then it's just two different children under the same parent that reference each other. The sprint skill should be able to be between sprint and queue. It should be fairly easy to order them in a way that we preserve context, have the right pointers in place, and get everything done. Everything should happen within the same sprint anyway, so we should split the ticket and then just be intentional about where we put the pieces."* This was 0240's S3, FR13–FR18 and AC17–AC21, which 0240 had absorbed from 0164; its text is carried verbatim, with this ticket's FR and AC numbers renumbered from 0240's (the `was NNNN` tags still give the original ticket's numbers). It is a sibling of 0240 under 0128, not a grandchild, and `relates:` names the other siblings. 0240's *Notes & decisions* records the mapping and why 0128's Progress orders the siblings as it does.
- **Routing: `develop`**, as 0164 and 0240 were: no surface and no open decision.

### Carried from 0164 (via 0240)

- **2026-09-13 — filed by a `queue` sweep of FINDINGS.md** (run-20260913T034946Z). Two entries became
  one ticket: both read the same `limit_hit`/`resumed` events and change the same `FIGURES` list.
  Routed to `develop`.
- **AC3's figures were chosen so the rules disagree.** Each wrong reading gives a different number
  from the right one on the figure it corrupts: 100 against 73 for elapsed, 53 against 40 for
  active.
- 2026-10-10 — Absorbed by retro (tail of quantum-catan run-20261010T212209Z): a second instance: quantum-catan run-20261010T011031Z logged `limit_hit` then `resumed` around queue session 1419ed92 and the ledger reported wall_clock 311 min (estimate 178) and that window's elapsed as 283.4 min, nearly all of it the reset wait. Print the subtracted minutes when this lands.

- 2026-10-24 — Absorbed by retro (second leg of AetherWorks run-20261024T195310Z's tail): parked again from AetherWorks run-20261018T011502Z: a verify stopped on the session limit, `limit_hit` 02:09Z, `resumed` ~12h later, and `record` logged `wall_clock_min` 901 against an estimate of 147 with ~170 min of work. That actual becomes the next estimate's prior, inflated ~5x — the cost of leaving FR-ledger half unbuilt. `stage_killed`→`resumed` windows are the same shape and should be subtracted too.


### Build, 2026-12-02 (develop, run-20261202T003646Z) — handed to `queue` for AC2

- **AC2 is wrong as written, and only the author changes a criterion.** Its fixture puts the
  `limit_hit` *last*, at 00:30. FR1 says an unmatched `limit_hit` runs to the last event, which is
  the `limit_hit` itself, so nothing is subtracted and `active_min` is 30, not 20. No rule FR1 states
  gives 20, and AC2's own red (an unmatched `limit_hit` ignored) also gives 30, so the fixture cannot
  tell the rule from its absence. **Proposed AC2 text:** *Given a run log with an event at 00:00, a
  `limit_hit` at 00:20 and a last event at 00:30, with no `resumed`, when `record` runs, then
  `active_min` is 20 and `interruptions` is 1. Red: an unmatched `limit_hit` ignored gives 30.*
  `tests/sprint-ledger.test.sh` (case *0253 AC2*) is already built to that proposed fixture and
  comments why; if `queue` words AC2 differently, the fixture follows it.
- **Everything else is built** in `6260122`: FR1–FR6, AC1, AC3, AC4, AC5, suite green. Five
  mutations of `tools/sprint-ledger.sh`, **run**, each red: unmatched wait not subtracted (AC2),
  matched wait not subtracted (AC1), interruption not counted (AC1, AC2, FR4), legacy read as
  active (AC3: 53 and 100), legacy ignored (AC3: 100).
- **`no-prior` in FR4/AC4 is read as the tool's existing `no prior` label** (`NO_PRIOR`, with a
  space), which every estimate line and ledger cell already prints and the 0135 AC2 guard asserts;
  the hyphenated form is what the `--estimate-*` flags accept, and both spellings are accepted
  there. No new spelling was introduced.
- **`interruptions` estimate prints two decimals** (mean × tickets is fractional: 0.67 expected
  stops is a real forecast); the recorded actual is an integer count.
- **The subtracted minutes are printed** in the `active_min` row's source cell (`less N min from
  limit_hit to resumed`), as the 2026-10-10 retro note asked. **`stage_killed`→`resumed` windows
  are not subtracted**: the 2026-10-24 note suggests it, but FR1 names `limit_hit` only, so it
  stays out of scope here.

### Re-specified, 2026-12-02 (queue, run-20261202T003646Z)

- **The code at `6260122` is right and stays**; AC1, AC3–AC5 are untouched. **AC2 repaired, not
  narrowed:** its fixture put the unmatched `limit_hit` last, so FR1's rule (an unmatched
  `limit_hit` runs to the last event) subtracts nothing and could not be told from its absence.
  The `limit_hit` now sits at 00:20 before a last event at 00:30, so the rule gives 20 and the red
  gives 30 — develop's proposed text, adopted verbatim in substance. The outcome asserted (an
  unmatched wait is subtracted, the stop is counted) is unchanged. AC2 stays unticked.
- **Routing: `develop`**, as the dispatch directs: `tests/sprint-ledger.test.sh` case *0253 AC2*
  is already built to this fixture, so the leg confirms it red-then-green against the stamped
  criterion and hands to `verify`.
- Existing guards that pinned `wall_clock_min` / `--estimate-wall` (0135 AC2/AC3/FR2, 0175 AC7,
  0192 AC4, the FR8 exception) were **falsified** by this ticket, not exposed, and were moved onto
  `elapsed_min`/`active_min` and the three new flags.

### Re-develop, 2026-12-02 (develop, run-20261202T003646Z, token 3c37) — AC2 confirmed

- **No code change this leg.** `tests/sprint-ledger.test.sh` case *0253 AC2* (lines ~2415–2430)
  already carries the stamped fixture verbatim: event 00:00, `limit_hit` 00:20, last event 00:30,
  no `resumed`; it asserts `active_min` 20 and `interruptions` 1.
- **Red-then-green, run** against committed HEAD `07985ca`: in `active_times()` of
  `tools/sprint-ledger.sh`, the tail `if hit is not None: waited += (last - hit)...` was replaced
  with `pass` (the AC's red: an unmatched `limit_hit` ignored). The file was reported
  `0253 AC2 -- active_min actual is '30', expected 20`, 361 passed / 1 failed, which is exactly the
  figure the AC's red names. Restored with `git checkout --` (the file was clean at HEAD) → 362 passed / 0 failed.
  AC2's `interruptions` half was proved by the earlier leg's *interruption not counted* mutation
  (run, recorded above).
- **Whole suite (`tests/*.test.sh`), run** on a clean `git status` at `07985ca`: every file green.
