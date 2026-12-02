---
id: "0265"
title: Reword sprint's supervisor absolutes as soft defaults, keeping hard wording only for harmful actions
type: feature
next: develop
status: in-progress
qa_level: verify
close_by: verify
qa_manual:
size: s
created: 2026-12-01
source: user (2026-11-30, after run-20261130T062412Z), via retro of run-20261201T175555Z
parent:
blocked_by: []
relates: []
expects:
  - skills/sprint/SKILL.md
claimed_by: "d495"
claimed_at: 2026-12-02T01:28:41Z
touches:
  - skills/sprint/SKILL.md
  - tests/sprint.test.sh
slice:
ac_digest: AC1=2a60c44e AC2=914ee54a AC3=53caeeb7
---

## Problem

The person said, after run-20261130T062412Z, that **the sprint supervisor is an autonomous agent
working within parameters, not a rulebook that forbids it from making changes.** Priority is
effective first, efficient second. `skills/sprint/SKILL.md` instead states several prohibitions as
absolutes that are not about harm — Step 8's *"It never writes to the backlog except to park
findings — … Every other backlog write belongs to a stage"* is the one the person named. An absolute
the supervisor must obey forces a whole stage dispatch for a change it could make in one call (the
person's example: removing a one-line config key after the tail, when no further turns are
expected), and every dispatch is paid for in startup cost.

The reason behind the default is real and stays: every action the supervisor takes enlarges the
context it re-sends on every later turn, so by default it hands work to stage sessions. That is a
cost rule, and a cost rule is a judgement, not a ban.

## Functional requirements

- **FR1** — Each prohibition in `skills/sprint/SKILL.md` whose breach is not harmful is reworded as a
  default with its reason (the supervisor's context cost) and the exception: a change small enough,
  or one made at the end of a sprint when no more turns are expected, the supervisor makes itself;
  a change that would bloat its context or is large is handed to a stage.
- **FR2** — Hard wording ("never", "refuses", "forbidden") is kept only for the harmful set: a gated
  push (to `main` or any deploying branch), a release / version bump / install / restart, and
  deleting work. Each kept absolute is left as it is.
- **FR3** — The skill says what the supervisor does when unsure whether a change is its own to make:
  do the sprint's work and park a finding asking the person after the sprint, so the toolkit is
  refined with them.

## Acceptance criteria

- [ ] AC1 — Step 8's backlog-write bullet reads as a default with the exception in FR1, and no
  sentence in `skills/sprint/SKILL.md` outside the FR2 set forbids the supervisor an action outright.
- [ ] AC2 — The FR2 harmful set is still stated as hard, and FR3's ask-after-the-sprint route is
  present.
- [ ] AC3 — `for t in tests/*.test.sh; do "$t" || exit 1; done` is green; a prose guard that reds on
  the correct rewording is deleted, not re-anchored (CLAUDE.md, *Tests*).

## QA plan

- **Level:** verify. A reviewer reads every `never`/`must not`/`forbid` in `skills/sprint/SKILL.md`
  (`grep -n -i -E 'never|must not|forbid|refuse'` at QA time, not a committed guard — *No new guard
  greps prose*) and classifies each as FR2-harmful or reworded; then runs the suite.

## Out of scope

- The other stage skills' absolutes. This is the supervisor's latitude only.
- Changing what the supervisor escalates (design questions, narrowed contracts stay escalations).

## Notes & decisions

- 2026-12-01 (retro, run-20261201T175555Z) — Filed, not held: user-requested (FINDINGS.md entry
  2026-11-30). `tests/sprint.test.sh` pins sprint prose in places (held finding 2026-11-27, develop
  0064), so expect AC3 to touch a prose guard.
