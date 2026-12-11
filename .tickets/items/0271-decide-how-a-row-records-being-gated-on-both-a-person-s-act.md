---
id: "0271"
title: Decide how a row records being gated on both a person's act and an open ticket
type: feature
next: develop
status: in-progress
qa_level: unit
close_by: verify
qa_manual:
size: m
created: 2026-12-09
source: agent (consuming project, via retro)
parent:
blocked_by: []
relates: []
expects:
  - skills/queue/SKILL.md  # Step 1, the waiting/blocked rules
  - skills/queue/templates/next  # --drift
  - skills/queue/templates/item.md
  - tests/next.test.sh
  - tests/close.test.sh
claimed_by: "7483"
claimed_at: 2026-12-11T04:17:53Z
touches:
  - skills/queue/SKILL.md
  - skills/queue/templates/next
  - skills/queue/templates/item.md
  - tests/next.test.sh
  - tests/close.test.sh
  - .tickets/next
  - .tickets/item.md
slice:
ac_digest: AC1=1cdb4281 AC2=8df17636 AC3=9e5b6892 AC4=8e18adc9
---

## Problem

Queue in a consuming project (its 0086 and 0087), 2026-12-08, from the retro hand-off `.tickets/runs/retro-to-queue-2026-12-09.md` in Traitors-and-Allies (sprint run-20261202T013757Z) (U5):

> `status: waiting` with a non-done `blocked_by` is drift to `./next --drift`, so 0086 (waits on
> the owner's merge and smoke, and logically on 0061) kept 0061 only in its brief; 0087 (blocked_by
> 0086 plus "after it has run cleanly for a while") became a claim-time FR telling develop to hand
> back. Neither keeps the graph and the person gate both machine-readable. queue Step 1's
> "Something blocked by a non-ticket is not blocked" assumes exactly one of the two.

## Functional requirements

The double gate is **`status: blocked`, the ticket in `blocked_by`, and the person's gate written now
as a complete `## Waiting on` brief that lies dormant until the blockers close** — the representation
`close`'s reconcile already implements (Notes & decisions, 2026-12-11).

- FR1 — `queue` Step 1 states the double gate as the one case where a `blocked` row carries
  `## Waiting on`: the ticket gate in `blocked_by` (which derives `blocked`), the person gate as the
  full decision brief `templates/item.md` lays out, written when the row is filed. The rule
  "Something blocked by a non-ticket is not `blocked`" stays and gains this case in place of "There is
  no third case"; the Step 1 table row for "X is blocked on Y" names it. A claim-time FR telling a
  session to hand back (the consuming project's 0087 shape) is named as the representation not to use.
- FR2 — `templates/item.md`: the `## Waiting on` heading's qualifier and the `status:` comment admit a
  `blocked` row carrying the section, saying it goes live (`waiting`) when `close` frees the row.
- FR3 — `./next` derives a third value: a row whose written status (item `status:`) is `blocked`, with
  no `blocked_by` entry still open, and whose item carries `## Waiting on`, derives **`waiting`**, not
  `ready`. A row written `ready` (as `./reopen --resume` writes it) is unaffected, so a resumed row whose
  brief stays as the record is still offered. Every reader that asks the derivation honours it: the
  `./next <stage>` take loop does not offer the row (a `SKIP` line naming the person gate), bare
  `./next`'s why-not reads `waiting on: <first line>`, and the `--drive` walk treats it as waiting.
- FR4 — `./next --drift`: a `blocked` row with an open blocker and a `## Waiting on` section is no
  drift; a `blocked` row whose blockers are all done and that carries the section reports
  `written blocked, derived waiting` in place of `derived ready`. A row written `waiting` with an open
  `blocked_by` still reports drift as today (`derived blocked`), since that pair is not the
  representation.
- FR5 — `close`'s reconcile is unchanged: freeing a `blocked` dependent that carries `## Waiting on`
  writes `waiting` to its item and row (`skills/queue/templates/close`, the `new_status` line beside
  "A person is needed → waiting"). It is currently untested; this item adds the test.

## Acceptance criteria

- [ ] AC1 — Given a fixture row gated on an open ticket and a person, recorded as the decision says, when
  `./next --drift` runs, then it reports no drift, and when the blocker closes, `./next` does not offer the
  row until the person's gate is answered (`tests/next.test.sh`, `tests/close.test.sh`). Red: the row
  offered as takeable on the blocker's close.
- [ ] AC2 — Given a fixture item written `status: blocked` with a `## Waiting on` brief and a
  `blocked_by` entry naming a ticket, when `./close` closes that ticket, then the dependent's item and
  QUEUE.md row both read `waiting` and `./next --waiting` lists it (`tests/close.test.sh`). Red: either
  reads `ready`.
- [ ] AC3 — Given a fixture item written `status: blocked`, carrying `## Waiting on`, whose every
  `blocked_by` entry is done and whose reconcile never ran, when `./next <stage>` runs at its stage then
  the row is not offered, and `./next --drift` prints `written blocked, derived waiting` for it
  (`tests/next.test.sh`). Red: the row offered, or the drift line reading `derived ready`.
- [ ] AC4 — Given a fixture item written `status: ready` with no open blocker and a `## Waiting on`
  section kept as the record (as `./reopen --resume` leaves it), when `./next <stage>` runs at its stage
  then the row is offered (`tests/next.test.sh`). Red: the row skipped as waiting.

## QA plan

- **Specific checks:** the suite; each AC's red, observed by reverting FR3 (AC1, AC3) and by
  stubbing `close`'s `new_status` to `ready` (AC2).

## Out of scope

- Re-filing the consuming project's 0086/0087; they keep their current shape until this lands.

## Notes & decisions

- 2026-12-09 — queue: **minted, `next: design`** — several representations are plausible and each changes
  scripts; the choice is trigger 1. Filed, not held: observed in a consuming project. Amend-first: no open
  row names `waiting` with `blocked_by`.
- 2026-12-11 — design [8ac4]: **decided — `blocked` + `blocked_by` + a dormant `## Waiting on` brief.**
  Decided on fact, not taste: `close`'s reconcile already writes `waiting` to a freed dependent whose
  item carries `## Waiting on` (`skills/queue/templates/close`, "A person is needed → waiting"; read
  2026-12-11), so this is the product's existing answer, made consistent. What was missing, observed
  2026-12-11: `queue` Step 1 says "There is no third case"; `templates/item.md` scopes the section
  "only while `status: waiting`"; `./next`'s `derived_of` returns only `blocked`/`ready`, so a
  `blocked` row whose reconcile was skipped (dependent held at close, or blocker closed by hand) is
  offered by the take loop — AC1's red; and no test in `tests/` exercises the reconcile-to-`waiting`
  branch (`grep -l "Waiting on" tests/` names no close test). `./claim` already refuses a row whose
  Status column is not `ready`, so the exposure is `./next` offering, not a claim succeeding.
  Rejected: **`waiting` with `blocked_by` and `--drift` taught the pair** — the person is escalated to
  (`--waiting`, every `--drive` ESCALATE) for a row their answer cannot free, and `close`'s reconcile
  skips non-`blocked` dependents, so the ticket gate would clear with nothing recording it; it also
  merges the two stuck-kinds `queue` keeps apart by who clears them. **A claim-time FR** — not
  machine-readable, `./next` offers the row, and a session spends a claim to hand it back.
  Accepted cost: the person's gate is invisible to `./next --waiting` until the blocker closes, so a
  person cannot see it early; and a person answering early has no scripted path (the row is
  unclaimable while `blocked`). Neither is in scope.
  Criteria: AC1 confirmed unchanged; AC2–AC4 added. `qa_level: unit` and `close_by: verify` re-read
  against them and kept. `expects:` gains `tests/close.test.sh`.
- 2026-12-11 — develop 7483: **built in 1eb820c.** `next` gains `dormant_waiting <id>` (item
  `status: blocked` and a `^## Waiting on` heading; callers have already ruled out an open blocker),
  and `derived_of` returns `blocked` / `waiting` / `ready` in that order. Readers: the take loop
  prints `SKIP <id> | waiting on a person: <first line> — …` before its stale-`blocked` DRIFT line;
  `not_takeable_because` prints `waiting on: <first line>` (bare `./next`); `--drift` gains
  `written blocked, derived waiting` ahead of the `derived ready` branch; the `--drive` walk sets
  `rstatus=waiting` (and the `--completed` arm `lstatus=waiting`) so every waiting branch applies;
  `depth_stopper`, `plan_head` and `lane_holder` treat it as waiting too. Prose: `queue`'s
  "Something blocked by a non-ticket" bullet replaces "There is no third case" with the double gate
  and names the claim-time-FR shape as the one not to use; the Step 1 table's "X is blocked on Y"
  row names it; `item.md`'s `status:` comment and the `## Waiting on` qualifier admit it. Backlog
  copies `.tickets/next` and `.tickets/item.md` re-synced. `close` unchanged (FR5).
  **Tests:** `tests/next.test.sh` 0271 AC1 (no drift while open; not offered), AC3 (blocker done,
  no reconcile: not offered, SKIP names the gate, drift `derived waiting` and not `derived ready`,
  bare why-not, `--drive` escalates), AC4 (ready + kept brief is offered), FR4 (written waiting with
  an open blocker still drifts); `tests/close.test.sh` 0271 AC2 (row and item `waiting`, listed by
  `--waiting`) and AC1's close half (not offered after the close). AC1's no-drift check and FR4's
  case were green before the change: that is existing behaviour the ticket keeps.
  **Mutations, run** (all restored): M1 `dormant_waiting` → `return 1` reds AC3's six checks;
  M2 the item-status test dropped reds AC4; M3 `close`'s `new_status` stubbed to `ready` reds AC2's
  four and AC1's close half; M4 the new drift branch removed reds AC3's two drift checks.
  **Not observable, reasoned:** the `--drive` walk's `rstatus=waiting`, and the `depth_stopper`,
  `plan_head` and `lane_holder` changes. This state is drift by FR4, and `--drive` escalates on any
  drift before it walks (0142), so no fixture reaches those branches with the state intact; they are
  there for consistency with FR3's "every reader", and no assertion tells their presence from their
  absence. **Guard surprise:** `tests/backlog-scripts-installed.test.sh`'s quote-defect scan reads a
  ` ##` inside any single-quoted shell string as an awk comment, so the new messages say "Waiting on
  brief" rather than `## Waiting on`. Suite green at 1eb820c, clean tree.
