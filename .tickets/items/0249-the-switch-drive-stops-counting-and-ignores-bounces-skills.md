---
id: "0249"
title: the switch: `--drive` stops counting and ignores `--bounces`, `skills/sprint/SKILL.md` makes judgement the default and names the run-log events, `bounce_max:`'s comment and the CHANGELOG (FR1, FR3–FR5, FR6's S2 line, FR14–FR17)
type: feature
next: develop
status: in-progress
qa_level: unit
close_by: verify
size:
created: 2026-11-29
source: split
parent: "0244"
blocked_by: []
relates: []
expects:
claimed_by: "6fdb"
claimed_at: 2026-11-29T19:57:06Z
touches:
  - skills/queue/templates/next
  - .tickets/next
  - tests/next.test.sh
  - skills/sprint/SKILL.md
  - skills/queue/templates/config.yml
  - CHANGELOG.md
  - README.md
ac_digest: AC1=59f07451 AC3=729acd33 AC4=11a144c3 AC5=9bc207d6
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

- [ ] AC1 — Given a `tests/next.test.sh` fixture with an in-scope row bounced from verify to
  `next: develop` / `ready`, `bounce_max: 2`, and `--completed verify:<id> --bounces <id>=3`, when
  `./next --drive` runs, then it exits 0, prints `DISPATCH  develop <id>` and the `--bounces is ignored`
  NOTE, and prints no ESCALATE line; and with the row instead at `next: design` / `ready` it exits 0
  with no ESCALATE line. Red: today's `past_bound` arms exit 4.
- [ ] AC3 — Given 0242's case, a `--completed design:<id>` hand-off to `next: queue` / `ready` in scope
  with `--bounces <id>=3` and `bounce_max: 2`, when `./next --drive` runs, then it dispatches `queue`
  and prints no ESCALATE line. The same row out of scope, with no `--scope`, or after `--completed
  queue:<id>` still exits 4 on the stale-contract line. Red: 0242 FR72's bounded arm (0242 AC87's
  past-bound case).
- [ ] AC4 — Given `skills/sprint/SKILL.md`, `skills/queue/templates/config.yml` and `./next --help` after
  the change, when verify reads the routing, escalation and run-log sections, then they state FR3, FR5,
  FR15, FR16 and FR17, no sentence ends a run on a bounce count, and the `--bounces` instruction is gone.
  A reading, not a guard (`CLAUDE.md`, *Tests*).
- [ ] AC5 — Given the tree after S2, when `for t in tests/*.test.sh; do "$t" || exit 1; done` runs, then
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
