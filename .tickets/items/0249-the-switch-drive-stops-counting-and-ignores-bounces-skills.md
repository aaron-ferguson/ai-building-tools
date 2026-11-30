---
id: "0249"
title: the switch: `--drive` stops counting and ignores `--bounces`, `skills/sprint/SKILL.md` makes judgement the default and names the run-log events, `bounce_max:`'s comment and the CHANGELOG (FR1, FR3–FR5, FR6's S2 line, FR14–FR17)
type: feature
next:
status: done
qa_level: unit
close_by: verify
size:
created: 2026-11-29
source: split
parent: "0244"
blocked_by: []
relates: []
expects:
claimed_by:
claimed_at:
touches:
ac_digest: AC1=59f07451 AC3=729acd33 AC4=11a144c3 AC5=9bc207d6
closed: 2026-11-29
---

## Outcome

Slice S2 of 0244. The outcome, the problem and the NFRs belong to the outcome: [items/0244-make-sprint-judge-loops-and-likely-loops-itself-instead-of.md](0244-make-sprint-judge-loops-and-likely-loops-itself-instead-of.md).

## Functional requirements

- FR3 — On a loop it can address, the supervisor addresses it and records what it did in the run log
  as a `loop_addressed` event (FR16). It escalates only a loop or likely loop it cannot address, naming
  the ticket, the evidence and what it tried. **Which response fits a given signal is the supervising
  session's judgement, stated as default guidance in `skills/sprint/SKILL.md` (FR15), not as a ladder.**
  The script tests the recorded half (FR11's `ADDRESSED` line). The judgement half is prose and stays
  unguarded (`CLAUDE.md`, *Tests*).
- FR5 — `skills/sprint/SKILL.md` states which loops the supervisor addresses and which it escalates,
  and `--drive`'s usage text matches it: `--drive` routes every re-entry and never counts, and the loop
  judgement belongs to the supervisor.
- FR15 — `skills/sprint/SKILL.md`, in the routing paragraph that today begins *A bounce is routed, not
  escalated, up to `bounce_max`*, and in the escalation section (Step 8):
  - After every outcome, the supervisor runs `tools/sprint-ledger.sh loops --run <run log>` and reads
    what it says about the tickets it is about to dispatch.
  - **Judgement is the default**, as default guidance rather than a ladder:
    - On a `LIKELY-LOOP`, address it. Re-dispatch with every listed diagnosis and the loop evidence in
      the prompt, or route the ticket to `queue` (the contract is wrong) or to `design` (the question
      was never settled), whichever the diagnoses point to.
    - Escalate a likely loop that recurs after an `ADDRESSED` for that ticket, unless the supervisor can
      name what will make the next attempt differ.
    - Escalate any loop whose only remaining fix is a person's: a narrowed contract, a design question
      on taste, a scope change.
    - Weigh `REVIEW` and spend, and never treat either as an ending by itself.
  - Every escalation names the ticket, the evidence lines and what was tried.
  - **A fixed rule the person states** (in the scope confirmation or the project's `CLAUDE.md`, e.g.
    "escalate any ticket past three re-entries") is followed. Fixed rules are allowed where they earn
    their place, and they are not the default.
  - The `--bounces` instruction is deleted.
- FR16 — `skills/sprint/SKILL.md`'s run-log section names three events with a `tickets` array of ids,
  because `loops` reads them:
  - `loop_addressed`: `ticket`-scoped, with `signal`, `action` and `reason`. The supervisor writes it
    whenever it acts on a signal.
  - `escalation_answered`.
  - `scope_amended`.
  The last two already appear in run logs (`.tickets/runs/run-20261127T024025Z.jsonl`, machine-local)
  with no shape the skill names.
- FR17 — `skills/queue/templates/config.yml`'s `bounce_max:` comment states FR12's meaning: attention,
  not a cap. It says the key is read by `tools/sprint-ledger.sh loops` and no longer by `./next`. This
  repo's `.tickets/config.yml` sets no `bounce_max:` (checked 2026-11-28) and needs no change.


## Acceptance criteria

- [x] AC1 — Given a `tests/next.test.sh` fixture with an in-scope row bounced from verify to
  `next: develop` / `ready`, `bounce_max: 2`, and `--completed verify:<id> --bounces <id>=3`, when
  `./next --drive` runs, then it exits 0, prints `DISPATCH  develop <id>` and the `--bounces is ignored`
  NOTE, and prints no ESCALATE line; and with the row instead at `next: design` / `ready` it exits 0
  with no ESCALATE line. Red: today's `past_bound` arms exit 4.
- [x] AC3 — Given 0242's case, a `--completed design:<id>` hand-off to `next: queue` / `ready` in scope
  with `--bounces <id>=3` and `bounce_max: 2`, when `./next --drive` runs, then it dispatches `queue`
  and prints no ESCALATE line. The same row out of scope, with no `--scope`, or after `--completed
  queue:<id>` still exits 4 on the stale-contract line. Red: 0242 FR72's bounded arm (0242 AC87's
  past-bound case).
- [x] AC4 — Given `skills/sprint/SKILL.md`, `skills/queue/templates/config.yml` and `./next --help` after
  the change, when verify reads the routing, escalation and run-log sections, then they state FR3, FR5,
  FR15, FR16 and FR17, no sentence ends a run on a bounce count, and the `--bounces` instruction is gone.
  A reading, not a guard (`CLAUDE.md`, *Tests*).
- [x] AC5 — Given the tree after S2, when `for t in tests/*.test.sh; do "$t" || exit 1; done` runs, then
  it exits 0. The 0234 and 0242 AC87 fixtures that asserted a `bounce_max` ESCALATE now assert the
  dispatch. Red: a fixture left asserting the escalation.

## Notes & decisions

- Split from 0244 on 2026-11-29 (`./capture --split`). Its notes and QA evidence from before the split stay in the outcome.
- **2026-11-29 (develop `6fdb`) — built.**
  - `7d99eb1` FR14 (+FR1, FR4): `bounce_count`, `past_bound`, `read_bounce_max`, `BOUNCE_MAX` gone from
    `skills/queue/templates/next`; `.tickets/next` is a byte copy. The three former `past_bound` arms
    route as below the bound, and their NOTEs lost `(n of m)`. `--bounces` takes any value (or none,
    when the next token starts with `--`), sets a flag, and one NOTE prints after argument parsing,
    however many times it was passed. The stale-contract catch-all is untouched.
  - **A behaviour FR14 implies but does not name, settled here:** a malformed `bounce_max:` no longer
    makes `--drive` exit 1, since `--drive` no longer reads the key (FR12 moved validation to `loops`).
    Asserted in `tests/next.test.sh`, "0249 FR12". The CHANGELOG says so.
  - Tests (AC5): the 0234 AC3/AC4/AC5/AC6/AC14/AC19 bound fixtures and 0242 AC87's past-bound half were
    rewritten to assert the dispatch; AC1 and AC3 have their own named cases (`0249 AC1`, `0249 AC3`).
    Red first, run: 30+ FAILs against the old template, then 848/0 after.
  - The help text keeps `a verify, develop or design sent to next: queue` on one line for 0242 AC91's
    guard (a first rewrap split it and the guard red, run).
  - Prose (AC4, a reading): `skills/sprint/SKILL.md` Step 2's routing paragraph is replaced by "A
    re-entry is routed, never counted" plus the judgement guidance (FR3, FR15); Step 5 names
    `loop_addressed` / `escalation_answered` / `scope_amended` (FR16; `action` is one word, because
    `loops` withholds anything else); Step 8's "repeated failure past `bounce_max`" became "a loop it
    cannot address (Step 2)". The file is 72,437 bytes, under the 75,331 skill-size bound.
    `skills/queue/templates/config.yml`'s `bounce_max:` comment states FR12/FR17. CHANGELOG `##
    Unreleased` gains three S2 lines, and the S1 line's "`--drive` still counts until S2" clause is
    removed as now false.
  - **`README.md` added to `touches:`**: its sprint paragraph said a bounce is routed "up to
    `bounce_max`", which this ticket makes false. One sentence changed.

## QA evidence

**2026-11-29 (verify `617d`) — PASS.** Verified at `27c90d4` (HEAD after develop's hand-off).

Conventions: ../ai-building-conventions
Level: `qa_level: unit`. Commands run verbatim: `for t in tests/*.test.sh; do "$t" || exit 1; done`
(configured `commands.unit`), plus `commands.unit_by_file` for attribution. No lint/typecheck configured.
Copy executed: the repo copy (`skills/queue/templates/next`, which `tests/next.test.sh` runs); the
installed plugin (0.9.52) is not under test. `ac_digest` matches (`./next --ac-digest 0249 --check`).
Tree: `git status --porcelain` empty at Step 2 and at verdict; dirty set empty, so not advisory.
No NFR table in this item or its outcome (0244); always-on pass from `CONVENTIONS_CORE.md` run on
the diff (no machine-specific paths added, no new prose guard, company-agnostic).

Clause table:

| AC | Clause | Guard |
|---|---|---|
| AC1 | Given in-scope verify→`develop`/`ready`, `bounce_max: 2`, `--completed verify:<id> --bounces <id>=3` | `0249 AC1` fixture |
| AC1 | exits 0 / prints `DISPATCH  develop <id>` / prints the `--bounces is ignored` NOTE / no ESCALATE | `0249 AC1` asserts each |
| AC1 | row at `next: design`/`ready`: exits 0, no ESCALATE | `0249 AC1 — the row instead at next: design` (after verify, in scope, after develop) |
| AC3 | Given `--completed design:<id>` → `queue`/`ready`, in scope, `--bounces <id>=3`, `bounce_max: 2` | `0249 AC3` fixture |
| AC3 | dispatches `queue`, no ESCALATE | `0249 AC3` |
| AC3 | out of scope / no `--scope` / after `--completed queue:<id>` → exit 4 stale-contract | `0242 AC87 / 0249 AC3` |
| AC4 | routing, escalation and run-log sections state FR3, FR5, FR15–FR17; no count ends a run; `--bounces` instruction gone | reading |
| AC5 | whole suite exits 0; 0234/0242 AC87 bound fixtures assert the dispatch | suite run |

| AC | How checked | Result |
|---|---|---|
| AC1 | `tests/next.test.sh` `0249 AC1` cases (both). Mutation in a detached worktree at HEAD: `decide()` in `skills/queue/templates/next` escalates (exit 4) whenever `--bounces` was passed — the old past-bound behaviour at the AC's altitude. Red: all `0249 AC1` assertions (exits 0, re-dispatches develop, no ESCALATE, design-row arms). Control after restore-by-path: `848 passed, 0 failed`. | PASS |
| AC3 | `0249 AC3` and `0242 AC87 / 0249 AC3` cases. Same `decide()` mutation reddened `0249 AC3` (exits 0, dispatches queue, no ESCALATE). Second mutation, the stale-contract `ESCALATE … went back to next: queue` arm turned into `DISPATCH  queue`: reddened all four `0242 AC87 / 0249 AC3` branches (out of scope, no `--scope`, after queue, after another stage). Mutation run tally: `807 passed, 41 failed`; control `848 passed, 0 failed`. | PASS |
| AC4 | Read `skills/sprint/SKILL.md` Step 2 ("A re-entry is routed, never counted" + judgement guidance: `loops` after every outcome, LIKELY-LOOP addressed by re-dispatch/queue/design, escalate on recurrence after ADDRESSED or a person's fix, REVIEW and spend never an ending, escalations name ticket/evidence/what was tried, a person's fixed rule is followed), Step 5 (`loop_addressed` with `signal`/`action`/`reason`, `escalation_answered`, `scope_amended`, `tickets` array), Step 8 ("a loop it cannot address (Step 2)" replaces "repeated failure past `bounce_max`"). `grep -n -i 'bounces\|bounce_max'` over the skill: only "passed no `--bounces`, which it ignores" and "Weigh `REVIEW` (re-entries past `bounce_max`) … neither is an ending" — no instruction to pass `--bounces`, no sentence ending a run on a count. `./next --help`: "Every RE-ENTRY is routed and none is counted … the SUPERVISOR's judgement … bounce_max … an attention mark, never a cap"; `--bounces` accepted and ignored. `skills/queue/templates/config.yml` `bounce_max:` comment: attention not a cap, read by `loops` only, not `./next` (FR17). CHANGELOG `## Unreleased` carries the S2 notes. Step 8 states the loop escalation by cross-reference to Step 2 rather than restating it. | PASS (reading) |
| AC5 | `for t in tests/*.test.sh; do "$t" \|\| exit 1; done` → `UNIT-DONE rc=0`. By-file run: 50 files, 50 tallies at `0 failed`, 0 `ABORTED`; `tests/next.test.sh`: `848 passed, 0 failed`. Fixtures `0249 AC5 (was 0234 AC14)` and `0249 AC3 (was 0242 AC87's past-bound case)` assert the dispatch, and the `decide()` mutation reddened them. | PASS |

Release note: develop's three S2 lines under `## Unreleased` are the note (FR's scope names the
CHANGELOG); checked against the behaviour and closed without `--note`.
