---
id: "0283"
title: Make room in queue, prototype and design, then land eight lessons a using project confirmed
type: chore
next:
status: done
qa_level: verify
close_by: verify
qa_manual:
size: s
created: 2026-12-26
source: agent (a consuming project, via retro)
parent:
blocked_by: []
relates: ["0277", "0251"]
expects:
  - skills/queue/SKILL.md
  - skills/prototype/SKILL.md
  - skills/design/SKILL.md
  - tests/skill-size.test.sh
claimed_by:
claimed_at:
touches:
slice:
ac_digest: AC1=be341c6d AC2=c382ab45
closed: 2026-12-27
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

## Functional requirements

Each is one or two sentences in the place named, stating the rule and the failure it prevents.

- FR1 — queue Step 1, sibling-consequences path (a): a `blocked` sibling, which `./claim` refuses, is
  amended unclaimed and stamped and committed with `./capture --restamp <id>` (lesson 2).
- FR2 — queue Step 2, the paragraph on a QA plan's absence assertions: an absence criterion is also
  checked against the same ticket's other criteria and against the live code (lesson 3).
- FR3 — queue, *Set `next` now*: a new ticket that only observes code already built and verified
  elsewhere enters at `next: verify` (lesson 4). The section's opening statement that every ticket
  leaves at `design` or `develop` is corrected to agree.
- FR4 — prototype Level 2, *From a base product*: simulated OS chrome is scoped away from the product's
  global element rules and its window-pinned header (lesson 5).
- FR5 — design Step 1: a brief the person superseded rather than answered is deleted, with a dated
  Notes line saying what superseded it (lesson 6).
- FR6 — design Step 3, unattended: a question with fact and taste parts has its fact parts decided and
  recorded and only the rest briefed (lesson 7). The paragraph's *Never record the decision* is
  reworded so the two do not contradict.
- FR7 — design Step 4: a prototype the decision updates is expected scope, though `./handoff` reports it
  as touched but undeclared (lesson 8).

## Acceptance criteria

- [x] AC1 — Each of the eight lessons is in the file and step named above, or this item records why it was dropped or where it went instead, and `tests/skill-size.test.sh` passes with no cap raised. Lesson 1 is recorded as carried by 0277 FR1.
- [x] AC2 — Given the three files after the change, when each edited section is read whole, then no sentence left in it contradicts the lesson added: queue's opening rule on where a ticket enters, and design's *Never record the decision*, are the two known to. Red if either still reads as it did at 1ae3376.

## QA plan

- **Why that level:** the change is prose, with no runner for its meaning.
- **Specific checks:** `tests/skill-size.test.sh`; `tests/citations.test.sh`; the full suite, since
  existing guards read these files; the diff read against each FR.

## Out of scope

- New guards over the wording (`CLAUDE.md`, *Tests*).
- Moving anything out of the three files: see the 2026-12-27 note.

## Notes & decisions

- 2026-12-26 — filed by retro (sprint run-20261226T133920Z) from the 2026-12-22 findings entry. next:
  queue to choose what moves out of each file, to check each lesson is still missing, and to settle
  lesson 1 with 0277.
- 2026-12-27 — queue: re-specified. **The "make room" half is no longer needed.** At 1ae3376 the size
  guard allows about 5,200 more bytes in queue and 5,000 in each of prototype and design, since their
  reasons were re-argued by 0214, 0250 and 0069. Size drops from m to s. Checked each lesson against
  the current text: 2, 4, 5, 6 and 8 are absent; 3 is half there (shipped guards only); 7 is half there
  (*Fact-turning questions you still decide*, which *Never record the decision* contradicts for a mixed
  question). Lesson 1 goes to 0277 FR1. Edits the same file as 0251 in a different section. Routed
  `develop`: no decision left.
- 2026-12-27 — develop eeb2: built in 0d55072. Where each lesson is:

  | Lesson | Where it is |
  |---|---|
  | 1 | carried by 0277 FR1 (`done`): `./claim`'s refusal of a waiting row names the resume command. Nothing written here |
  | 2 | queue Step 1, the sibling-consequences row, path (a) |
  | 3 | queue Step 2, the paragraph *Check a QA plan's absence assertions* |
  | 4 | queue, *Set `next` now*, its opening statement |
  | 5 | prototype Level 2, *From a base product* |
  | 6 | design Step 1, after *A brief answered in part* |
  | 7 | design Step 3, the unattended paragraph |
  | 8 | design Step 4, item 3 |

  - **Sentences reworded so none contradicts a lesson (AC2):** queue's opening rule on where a ticket
    leaves; *Those two exits … a third*, now that a new ticket can also enter at `verify`; *both
    permitted exits*; and *Everything else routes to `develop`*, limited to work with something to build.
    In design, *Never record the decision* is now *Never record an answer to what the brief asks*, so
    the fact parts of a mixed question can be recorded, stamped in `ac_digest` included.
  - Checked against the scripts: `capture` accepts a draft at `next: verify`; `--restamp` stamps and
    commits an unclaimed item; `handoff`'s *touched but undeclared* line is a note and never a refusal.
  - Suite: `tools/run-suite` at 0d55072 in a clean worktree, 60 files, 0 red. No size cap was raised.

## QA evidence

### 2026-12-27, verify d50d — PASS

Conventions: ../ai-building-conventions

Commands: `tools/run-suite` at 59a26a8 in a clean detached worktree: 61 files, 0 red, 6045 cases passed. `tests/skill-size.test.sh`:
47 passed. `tests/citations.test.sh`: 52 passed. No lint or typecheck is configured. `ac_digest` matches.
The tree was clean at the first capture and at the last.

| Row | How it was checked | Paths | Result |
|---|---|---|---|
| AC1 | Each lesson found in its named step in the diff of 0d55072: 2 in the sibling-consequences row (a); 3 in the absence-assertions paragraph; 4 in *Set `next` now*; 5 in *From a base product*; 6 in design Step 1; 7 in Step 3, unattended; 8 in Step 4 item 3. Lesson 1 is recorded as 0277 FR1's, 0277 is `done`, and `./claim`'s refusal of a waiting row names `./reopen <id> --resume`. No size cap was changed by the commit | `skills/queue/SKILL.md`, `skills/prototype/SKILL.md`, `skills/design/SKILL.md`, `.tickets/claim`, `tests/skill-size.test.sh` | pass |
| AC2 | Each edited section read whole. Queue's opening rule now admits a third entry, `verify`, and the re-entry paragraph and *Everything else … routes to `develop`* agree with it. Design's *Never record the decision* now covers only what the brief asks, so it agrees with recording the fact parts. Neither reads as it did at 1ae3376, and a search of `skills/` and `references/` finds no other statement of only two exits | the three skill files | pass |

Checked against the scripts the lessons name: `capture` accepts `next: verify` and `--restamp` takes an
unclaimed item; `handoff`'s *touched but undeclared* is a note. No guard covers the new wording, as *Out
of scope* and `CLAUDE.md`, *Tests* intend, so there is nothing to mutate.
