---
id: "0283"
title: Make room in queue, prototype and design, then land eight lessons a using project confirmed
type: chore
next: queue
status: in-progress
qa_level: verify
close_by: verify
qa_manual:
size: m
created: 2026-12-26
source: agent (a consuming project, via retro)
parent:
blocked_by: []
relates: ["0277"]
expects:
  - skills/queue/SKILL.md
  - skills/prototype/SKILL.md
  - skills/design/SKILL.md
  - tests/skill-size.test.sh
claimed_by: "q83a9"
claimed_at: 2026-12-27T04:52:43Z
touches:
slice:
ac_digest: AC1=97569a4c
---

## Problem

A project using these tools confirmed eight lessons its sessions had to work out for themselves, and a
retro on 2026-12-22 could not write any of them down: `tests/skill-size.test.sh` refuses each
destination file at its margin. Something has to move out of each file before a lesson can go in, so
the next session keeps meeting the same gaps.

The lessons, with the place each belongs and when it was observed:

1. queue Step 1, the re-specify row: an answered `waiting` row resumes with
   `./reopen <id> --resume queue` before `./claim` (three passes improvised it, 2026-12-16, 18 and
   20). The cheaper form is `./claim`'s refusal naming that command, which 0277 carries.
2. queue Step 1, sibling-consequences path (a): a blocked sibling, which `./claim` refuses, is amended
   unclaimed and then re-stamped with `./capture --restamp` (2026-12-21).
3. queue's absence-assertion paragraph: check an absence criterion against the same ticket's other
   criteria and the live code (2026-12-19).
4. queue, *Set next now*: a new ticket that only observes code built and verified elsewhere enters at
   `next: verify` (2026-12-18).
5. prototype Level 2, *From a base product*: scope simulated OS chrome away from the product's global
   element rules and its window-pinned header (2026-12-16).
6. design Step 1: a brief the person superseded rather than answered is deleted, with a dated Notes
   line (2026-12-20).
7. design Step 3, unattended: a question with fact and taste parts decides the fact parts and briefs
   the rest (2026-12-20).
8. design Step 4: a prototype the decision updates is expected scope, though `./handoff` reports it
   as touched but undeclared (twice, 2026-12-21).

## Acceptance criteria

- [ ] AC1 — Each of the eight lessons is in the file and step named above, or this item records why it
  was dropped or where it went instead, and `tests/skill-size.test.sh` passes with no cap raised.

## Notes & decisions

- 2026-12-26 — filed by retro (sprint run-20261226T133920Z) from the 2026-12-22 findings entry. next:
  queue to choose what moves out of each file, to check each lesson is still missing, and to settle
  lesson 1 with 0277.
