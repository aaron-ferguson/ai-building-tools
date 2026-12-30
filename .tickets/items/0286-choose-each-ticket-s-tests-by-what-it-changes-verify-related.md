---
id: "0286"
title: Choose each ticket's tests by what it changes, verify related work together, and run every suite once
type: feature
next:
status: active
qa_level: unit
close_by: verify
qa_manual:
size: l
created: 2026-12-30
source: user
parent:
blocked_by: []
relates: ["0131", "0132", "0220", "0231", "0243", "0275", "0284"]
expects:
  - skills/develop/SKILL.md
  - skills/verify/SKILL.md
  - skills/queue/SKILL.md
  - skills/sprint/SKILL.md
  - skills/queue/templates/item.md
  - skills/queue/templates/config.yml
  - skills/queue/templates/next
  - .tickets/item.md
  - .tickets/next
  - tests/next-proposal.test.sh
  - tests/next-design.test.sh
  - tests/next-outcomes.test.sh
  - tests/declared-copies.test.sh
  - tests/batching.test.sh
  - tests/sprint.test.sh
  - README.md
  - CHANGELOG.md
claimed_by:
claimed_at:
touches:
slice:
ac_digest:
---

## Outcome

**A sprint spends its time building, and loses no quality by it.** Each ticket gets the tests its change needs, work that belongs together is verified together, and every suite runs once, when the sprint's work goes to the shared branch.

**Measure:** a sprint like the one below, three tickets in sixteen build legs, takes about 8 hours of stage time where it took 32. Read from the ledger after each of the first two sprints that run on this, and written in *Notes & decisions* whatever it says. Beside it, the number of reds the full run found that a ticket's own tests should have: the price, if there is one.

## Problem

A sprint in a using project ran 44 hours over three tickets and still had work left. It had about 32 hours of stage time: 16 develop sessions (22 h) and 16 verify sessions (9 h). About 25 of the 32 were spent in test commands or waiting for them. That is measured from the transcripts and counts waits, so it is an upper figure. About 7 hours were everything else. Each slice had its own build, its own run of every suite, its own verify that ran them again, and its own push.

The person, 2026-12-30, in three messages:

> "we should push freely to our feature branch without needing to run all of the heavy time-based tests, just the unit tests that actually matter for the tests that we write for the changes that we are making, and the quick unit test pass. Then we should run all of the tests at the end of the sprint when we're pushing all of that work to dev. Then we may or may not choose to push dev to main also at the end of a sprint, depending on if we are ready for another release or not. And when we push to main, we will run the tests again if it's more than one sprint's worth of work. But if we had just tested everything on dev, then we should be able to accept that on our push to main. And I want the sprint skill to be smart enough and autonomous enough to look at the work that is proposed for each ticket and know what tests to run for each and when to let us bypass or when to enforce using a test."

> "instead of 36 hours of runtime, it should have taken us more like 8 hours for the whole thing. But because we're running the whole suite of tests after every single slice, we are eating up so much time unnecessarily."

> "all of this should back up our core philosophy, which is quality first, effectiveness first, efficiency second. So if running a test is important to make sure that we write quality code and are effective at what we're building and don't end up needing to fix a bunch of bugs later, then those tests are worth it. They are worth the time up front. However, when we're splitting up a ticket into multiple slices and doing all of them in the same sprint, or even when we're doing more than one ticket in the same sprint, if they share files or are similar in any way, we should be smart enough about how we coordinate our sprint that we can combine work for our verify sessions."

**The skills say the opposite today**, so a project's own rule is overruled by the stage that reads them:

| Where | What it says | What replaces it |
|---|---|---|
| `skills/develop/SKILL.md` Step 5 | "the project's whole test suite once — every runner it has" for each ticket, and again before a light close | FR3 |
| `skills/verify/SKILL.md` Step 2 | the declared level "and everything below it", and Step 5: a leg's ACs "plus the whole suite" | FR1, FR4 |
| `skills/verify/SKILL.md` and `skills/develop/SKILL.md`, near the top; `skills/sprint/SKILL.md` Step 2 | only what one develop gate built may share a verify, and widening that is "the one mistake to avoid" | FR7, FR8 |
| `skills/sprint/SKILL.md` Step 2 | a sliced ticket gets one verify for each leg that comes back built | FR7 |
| `skills/queue/templates/next` | `--drive` sends a built row to verify before it opens a new build, and a slice waiting at verify holds the next one back | FR7, FR10 |
| `skills/sprint/SKILL.md` Step 6 | a red in the full gate reopens nothing and goes to the person | FR14 |

`skills/sprint/SKILL.md` Step 6 already runs `commands.full_gate` once (0275). What is missing is stages that leave it to that run.

## Functional requirements

## Non-functional requirements

| Dimension | Requirement for this item | How it would red | Convention |
|---|---|---|---|
| Security | A change in who may see or do what is never left to the end by an oversight. | AC4's case of an item with a *Security* row and no `verify_now:`; mutation: an absent field read as `no`. | `security-conventions.md` |
| Observability | The run log says, for each ticket, which tests were planned, what was left to the full run and which session verified it. | Read at verify: the event fields in `sprint` Step 5 hold all three; AC8. | `observability-conventions.md` |
| Documentation | `CHANGELOG.md` tells a project what changes for it, `commands.full_gate` first: without it, nothing is left to a later run. | Read at verify: the entry is missing or does not say so. | `documentation-conventions.md` |

## Acceptance criteria

The scripts' criteria run in fixture backlogs, each in a case of the `tests/next*.test.sh` files.

## Progress

- [ ] S1 — 0289 — The stages run the tests a ticket's plan names, and leave the rest to the full run
- [ ] S2 — 0290 — A sprint builds related work first and verifies it together, and never waits with what must be checked at once
- [ ] S3 — 0291 — A sprint agrees its tests with the person, runs everything once before the shared branch, and repairs a red itself

## QA plan

- **Why that level:** the order of work is decided by a shell script with behaviour tests. The rest is prose, which no guard may grep here (`CLAUDE.md`, *Tests*), so it is walked through and read.
- **Specific checks:** `tests/next-proposal.test.sh`, `tests/next-design.test.sh`, `tests/next-outcomes.test.sh`, `tests/next.test.sh`, `tests/batching.test.sh`, `tests/sprint.test.sh`, `tests/declared-copies.test.sh`, `tests/backlog-scripts-installed.test.sh`; then `tools/run-suite` once for the whole of this ticket.
- **Existing cases change on purpose:** 0131's and 0132's in `tests/next-proposal.test.sh`, and 0231's and 0220's in `tests/next-design.test.sh`, where they pass `--scope`; and the guards in `tests/batching.test.sh` and `tests/sprint.test.sh` that hold the sentences in the table.

## Out of scope

- Two develop sessions at once (0234 S6).
- Who closes a ticket (`close_by:`), and a builder that verifies its own work. Neither changes.
- A tool that works out a test plan from the code. The plan is a judgement, written down where it can be corrected.
- The test commands themselves: a project sets them in its `config.yml`.
- The way a commit reaches `main` in this repository: 0284.

## QA evidence

## Notes & decisions

- 2026-12-30 — **One outcome from three entries of `FINDINGS.md`**, all of that date and all confirmed by the person: how tests are chosen, what a 44-hour sprint was spent on, and when verify sessions are combined. No open ticket serves it; 0284 is about the push to `main` of this repository alone.
- 2026-12-30 — **To `develop`:** the person settled what happens and why. How the scripts do it is below, and no one has to look at a surface.
- 2026-12-30 — **What the older rules protected is kept, or its loss is named.** 0131 had a built ticket finished before another was begun, so that a run never ended with work built and not verified: FR7 keeps that inside the confirmed scope, FR8 bounds how much can wait, and a run that stops early must verify what it has built before its tail. 0132 kept a verify to one gate because verdicts read together colour each other and a red can be laid at the wrong ticket: FR4 keeps a verdict, evidence and a proof for each, and FR8 caps the number. The person weighed the rest and chose.
- 2026-12-30 — **Chosen here, NOT yet the person's decision, and each cheap to change:** the cap on a verify is the develop gate's own number, `gate_max_rows`; an item that does not say so counts as *verify now* when it has a *Security* or a *Migration* row; a red in the full run is repaired by the sprint, and goes to the person only when the same case is red twice; a ticket with its slices in one file is split when its sprint begins.
- 2026-12-30 — **A release is needed before any project has this**, and none can go out until 0284.
