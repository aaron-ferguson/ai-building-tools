---
id: "0286"
title: Choose each ticket's tests by what it changes, verify related work together, and run every suite once
type: feature
next: develop
status: ready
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
ac_digest: AC1=05154c0d AC2=97eab1b8 AC3=4d91c327 AC4=61fbd84c AC5=abbd3b68 AC6=463c9fbe AC7=5da602fa AC8=c5595e66 AC9=03c5c652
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

- FR1 — **An item's QA plan is its test plan.** *Specific checks* names what runs for this ticket, and why. `qa_level` goes on naming the slowest runner the ticket needs. The project's quick suite, `commands.unit`, runs whole every time. Of each slower runner, what runs is what the plan names; where the plan names nothing for the declared level, that level's command runs as configured, never less. `templates/item.md`, `queue` Step 2 and `verify` Step 2 say the same thing in the same words, and say it once each.
- FR2 — **The plan is drawn from what the change can break, not from the files it touches alone.** It holds the tests written for the change, those of the files it touches, and every test that reaches the change through something shared, a test helper above all. A list drawn from the changed files alone once missed eleven browser cases that broke through a shared helper. `queue` writes the plan, `develop` corrects it against the code, and `verify` adds what it finds missing. No stage takes a check out without saying why in *Notes & decisions*.
- FR3 — **`develop` runs the plan and the quick suite, and leaves the rest to the full run where one is still to come.** One is to come in a sprint whose config has `commands.full_gate`; the dispatch prompt says so. It writes one line in *Notes & decisions*, `Left to the full run: <what, and why it was safe to leave>`. Outside a sprint, or with no such command, every suite runs once before the work goes to the shared branch, not once for each ticket or slice. A light close (`close_by: develop`) follows the same rule.
- FR4 — **`verify` runs the plan, for each ticket it holds, and not the whole suite for each leg.** It stays a session of its own, apart from the one that built. Each ticket keeps its own verdict, its own evidence and its own proof that a check can go red. The full run still discharges no ticket's criteria.
- FR5 — **Some work is never left until later, and the item says so.** An item carries `verify_now:`, either `yes — <reason>` or `no — <reason>`. `queue` writes `yes` for a migration, a change in who may see or do what, a secret, or data that could be lost. Where the field is absent, an item whose NFR table has a *Security* or a *Migration* row counts as `yes`, so forgetting it costs a session and not a hole. Such a ticket is tested in full at its own level and verified before anything is built on it.
- FR6 — **`./next --drive --propose` prints each ticket's tests**: a `TESTS` line with its level, its plan's first line, and `now` or `together`; and a `GROUP` line for each set of tickets that will share a verify, naming what joins them.
- FR7 — **With `--scope`, related work is built first and verified together.** Related is: slices of one outcome; tickets whose `expects:` or `touches:` share a file; and any set the supervisor names with `--group <id>,<id>[,<id>]`, for work that is alike and shares no file. `--drive` goes on dispatching the develop rows of a group, and sends its built rows to one verify when no row of it can be built.
- FR8 — **A verify session holds at most `gate_max_rows` rows**, in rank order and, within an outcome, in slice order. When a group has that many built and waiting, they go to verify before more of it is built.
- FR9 — **A row that counts as `verify_now` goes to verify as soon as it is built**, before any other develop row of its group. It takes with it the rows of its group that are already built.
- FR10 — **A slice this run built that waits at verify no longer holds the next slice of its outcome back**, unless it counts as `verify_now`. One develop session at a time, as today. With no `--scope`, and for a slice another run left at verify, nothing changes.
- FR11 — **A verify that fails one ticket sends back that ticket alone.** The others in the session keep their verdicts, and the failed one is verified again by itself once it is rebuilt. Rows of the group not yet built go on.
- FR12 — **A ticket that holds its slices in one file is split into child tickets before its first dispatch.** `--propose` names it on a `SPLIT` line, and the supervisor runs `./capture --split <id>` once the scope is confirmed. The rules above are about rows, and slices inside one file have none.
- FR13 — **The proposal says which tests each ticket gets, why, what is left to the full run, and what is verified together**, in words a person can answer. The person may change any of it. What was agreed is in `scope_confirmed`, and every dispatch prompt carries its ticket's part. Quality comes first: where the supervisor is unsure whether a slow test matters, it runs.
- FR14 — **The full run comes before the push to the shared branch, and a red in it is put right by the run.** It runs once, at the commit that is to be pushed. On a red, one `queue` session reopens the ticket that caused it, or gives it a row where none did, as for a red baseline. That is built and verified, and the full run is made again at the new commit. A case that is red in two full runs goes to the person. The shared branch moves only to a commit whose full run is green, and by the sprint itself only where the project's `CLAUDE.md` says that push needs no approval.
- FR15 — **The checklist at the end says whether a release may use that run.** It may, when the commit released is the very one that was tested, the project's own limit on its age is kept, and the release holds this sprint's work alone. Otherwise the line says that a new full run is owed.

## Non-functional requirements

| Dimension | Requirement for this item | How it would red | Convention |
|---|---|---|---|
| Security | A change in who may see or do what is never left to the end by an oversight. | AC4's case of an item with a *Security* row and no `verify_now:`; mutation: an absent field read as `no`. | `security-conventions.md` |
| Observability | The run log says, for each ticket, which tests were planned, what was left to the full run and which session verified it. | Read at verify: the event fields in `sprint` Step 5 hold all three; AC8. | `observability-conventions.md` |
| Documentation | `CHANGELOG.md` tells a project what changes for it, `commands.full_gate` first: without it, nothing is left to a later run. | Read at verify: the entry is missing or does not say so. | `documentation-conventions.md` |

## Acceptance criteria

The scripts' criteria run in fixture backlogs, each in a case of the `tests/next*.test.sh` files.

- [ ] AC1 — Given the four skills and `templates/item.md` as shipped (FR1, FR2, FR3, FR4), when they are read against the table in *Problem*, then none of the sentences named there is left, in those words or in others, and each of FR1 to FR4 is stated in one place that the others cite. Red: a stage that is still told to run every suite for each ticket or leg.
- [ ] AC2 — Given a dispatch prompt that says a full run is to come, and an item whose plan names one browser file and one unit file, when `develop` and then `verify` are walked through step by step from their text, then the commands each would run are the quick suite, those two files, and nothing else; and with no `commands.full_gate` in the config, `develop` also runs every suite once before the shared branch (FR3). Red: a step that sends either to a whole slow suite.
- [ ] AC3 — Given a scope of three develop rows sharing a file, when the first is built and `--drive --completed develop:<first> --started <first>` runs with all three in `--scope`, then it dispatches develop for what is left and no verify; when all three are at verify, then one `DISPATCH  verify` line names all three. The same holds for three child slices of one outcome, and for two rows that share nothing and are named in `--group` (FR7, FR10). Red: today's order, which verifies the first at once; a slice at verify that holds its sibling back.
- [ ] AC4 — Given the same three with `verify_now: yes — migration` on the first, when it is built, then `--drive` dispatches its verify before the second is built (FR5, FR9). Given no such field and a *Security* row in its NFR table, then the same. Given `verify_now: no — <reason>` and that row, then it waits for the others. Red: an absent field read as `no`.
- [ ] AC5 — Given `gate_max_rows: 2` and a group of four, when two are built, then `--drive` dispatches a verify of those two before the third is built, and later one of the other two (FR8). Red: a verify that holds all four.
- [ ] AC6 — Given a verify over three rows that passed two and failed one, when `--drive` is called with that outcome, then develop is dispatched for the failed one alone, and after it a verify that names it alone (FR11). Red: the two that passed sent again.
- [ ] AC7 — Given no `--scope`, when a run has a built row at verify, then `--drive` dispatches it before a new develop row, as today; and given a row at verify that this run did not start, then no group takes it in (FR10). Red: the order changed for a caller that confirmed no scope.
- [ ] AC8 — Given a scope with a group, a `verify_now` row and a ticket holding its slices in one file, when `--drive --propose` runs, then it prints one `TESTS` line for each ticket with its level, its plan's first line and `now` or `together`, one `GROUP` line naming what joins the rows, and one `SPLIT` line; and an item with an empty *Specific checks* is printed as having no plan (FR6, FR12). Red: a ticket with no line, or a missing plan printed as if there were one.
- [ ] AC9 — Given `skills/sprint/SKILL.md` as shipped (FR13, FR14, FR15), when a run is walked through it from the proposal to the checklist, once with a green full run and once with a red one, then the green one pushes the shared branch only where the project allows it, at the tested commit; the red one pushes nothing, repairs, and runs the full run again at the new commit; and the checklist's line on a release is right for the same commit, for a later one, and for a release holding two sprints' work. Red: a path on which the shared branch moves to a commit with no green run.

## Progress

- [ ] S1 — The stages run the tests a ticket's plan names, and leave the rest to the full run — discharges AC1, AC2
- [ ] S2 — A sprint builds related work first and verifies it together, and never waits with what must be checked at once — discharges AC3, AC4, AC5, AC6, AC7, AC8
- [ ] S3 — A sprint agrees its tests with the person, runs everything once before the shared branch, and repairs a red itself — discharges AC9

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
