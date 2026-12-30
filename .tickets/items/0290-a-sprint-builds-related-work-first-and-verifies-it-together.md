---
id: "0290"
title: A sprint builds related work first and verifies it together, and never waits with what must be checked at once
type: feature
next: develop
status: in-progress
qa_level: unit
close_by: verify
size: l
created: 2026-12-30
source: split
parent: "0286"
blocked_by: []
relates: ["0289", "0291"]
expects:
<<<<<<< ours
claimed_by: "8636"
claimed_at: 2026-12-30T07:03:08Z
=======
  - skills/queue/templates/next
  - .tickets/next
  - skills/queue/templates/item.md
  - .tickets/item.md
  - skills/queue/SKILL.md
  - skills/sprint/SKILL.md
  - skills/develop/SKILL.md
  - skills/verify/SKILL.md
  - tests/next-proposal.test.sh
  - tests/next-design.test.sh
  - tests/next-outcomes.test.sh
  - tests/declared-copies.test.sh
  - tests/batching.test.sh
  - CHANGELOG.md
claimed_by: "8636"
claimed_at: 2026-12-30T07:03:08Z
>>>>>>> theirs
touches:
ac_digest: AC3=4d91c327 AC4=61fbd84c AC5=abbd3b68 AC6=463c9fbe AC7=5da602fa AC8=c5595e66 AC10=b5b4c02f
---

## Outcome

Slice S2 of 0286. The outcome, the problem and the NFRs belong to the outcome: [items/0286-choose-each-ticket-s-tests-by-what-it-changes-verify-related.md](0286-choose-each-ticket-s-tests-by-what-it-changes-verify-related.md).

## Functional requirements

- FR5 — **Some work is never left until later, and the item says so.** An item carries `verify_now:`, either `yes — <reason>` or `no — <reason>`. `queue` writes `yes` for a migration, a change in who may see or do what, a secret, or data that could be lost. Where the field is absent, an item whose NFR table has a *Security* or a *Migration* row counts as `yes`, so forgetting it costs a session and not a hole. Such a ticket is tested in full at its own level and verified before anything is built on it.
- FR6 — **`./next --drive --propose` prints each ticket's tests**: a `TESTS` line with its level, its plan's first line, and `now` or `together`; and a `GROUP` line for each set of tickets that will share a verify, naming what joins them.
- FR7 — **With `--scope`, related work is built first and verified together.** Related is: slices of one outcome; tickets whose `expects:` or `touches:` share a file; and any set the supervisor names with `--group <id>,<id>[,<id>]`, for work that is alike and shares no file. `--drive` goes on dispatching the develop rows of a group, and sends its built rows to one verify when no row of it can be built.
- FR8 — **A verify session holds at most `gate_max_rows` rows**, in rank order and, within an outcome, in slice order. When a group has that many built and waiting, they go to verify before more of it is built.
- FR9 — **A row that counts as `verify_now` goes to verify as soon as it is built**, before any other develop row of its group. It takes with it the rows of its group that are already built.
- FR10 — **A slice this run built that waits at verify no longer holds the next slice of its outcome back**, unless it counts as `verify_now`. One develop session at a time, as today. With no `--scope`, and for a slice another run left at verify, nothing changes.
- FR11 — **A verify that fails one ticket sends back that ticket alone.** The others in the session keep their verdicts, and the failed one is verified again by itself once it is rebuilt. Rows of the group not yet built go on.
- FR12 — **A ticket that holds its slices in one file is split into child tickets before its first dispatch.** `--propose` names it on a `SPLIT` line, and the supervisor runs `./capture --split <id>` once the scope is confirmed. The rules above are about rows, and slices inside one file have none.

## Acceptance criteria

- [ ] AC3 — Given a scope of three develop rows sharing a file, when the first is built and `--drive --completed develop:<first> --started <first>` runs with all three in `--scope`, then it dispatches develop for what is left and no verify; when all three are at verify, then one `DISPATCH  verify` line names all three. The same holds for three child slices of one outcome, and for two rows that share nothing and are named in `--group` (FR7, FR10). Red: today's order, which verifies the first at once; a slice at verify that holds its sibling back.
- [ ] AC4 — Given the same three with `verify_now: yes — migration` on the first, when it is built, then `--drive` dispatches its verify before the second is built (FR5, FR9). Given no such field and a *Security* row in its NFR table, then the same. Given `verify_now: no — <reason>` and that row, then it waits for the others. Red: an absent field read as `no`.
- [ ] AC5 — Given `gate_max_rows: 2` and a group of four, when two are built, then `--drive` dispatches a verify of those two before the third is built, and later one of the other two (FR8). Red: a verify that holds all four.
- [ ] AC6 — Given a verify over three rows that passed two and failed one, when `--drive` is called with that outcome, then develop is dispatched for the failed one alone, and after it a verify that names it alone (FR11). Red: the two that passed sent again.
- [ ] AC7 — Given no `--scope`, when a run has a built row at verify, then `--drive` dispatches it before a new develop row, as today; and given a row at verify that this run did not start, then no group takes it in (FR10). Red: the order changed for a caller that confirmed no scope.
- [ ] AC8 — Given a scope with a group, a `verify_now` row and a ticket holding its slices in one file, when `--drive --propose` runs, then it prints one `TESTS` line for each ticket with its level, its plan's first line and `now` or `together`, one `GROUP` line naming what joins the rows, and one `SPLIT` line; and an item with an empty *Specific checks* is printed as having no plan (FR6, FR12). Red: a ticket with no line, or a missing plan printed as if there were one.
- [ ] AC10 — Given `skills/sprint/SKILL.md`, `skills/develop/SKILL.md`, `skills/verify/SKILL.md` and the comments of `skills/queue/templates/next` as shipped, when they are read against the outcome's table, its rows for FR7, FR8 and FR10, then none of the sentences named there is left, and what may share a verify session is stated in one place that the others cite (FR7, FR8, FR10). Red: a stage still told that only one develop gate's rows may be verified together.

## QA plan

- **Why that level:** the order is a shell script's, with behaviour tests. AC10 is read.
- **Specific checks:** `tests/next-proposal.test.sh`, `tests/next-design.test.sh`, `tests/next-outcomes.test.sh`, `tests/next.test.sh`, `tests/declared-copies.test.sh`, `tests/batching.test.sh`, `tests/backlog-scripts-installed.test.sh`. The outcome's QA plan names the older cases that change on purpose.

## Notes & decisions

- Split from 0286 on 2026-12-30 (`./capture --split`). Its notes and QA evidence from before the split stay in the outcome.

## QA evidence
