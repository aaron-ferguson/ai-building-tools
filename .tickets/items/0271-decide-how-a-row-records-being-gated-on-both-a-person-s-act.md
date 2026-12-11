---
id: "0271"
title: Decide how a row records being gated on both a person's act and an open ticket
type: feature
next: design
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
claimed_by: "8ac4"
claimed_at: 2026-12-11T03:49:30Z
touches:
slice:
ac_digest: AC1=1cdb4281
---

## Problem

Queue in a consuming project (its 0086 and 0087), 2026-12-08, from the retro hand-off `.tickets/runs/retro-to-queue-2026-12-09.md` in Traitors-and-Allies (sprint run-20261202T013757Z) (U5):

> `status: waiting` with a non-done `blocked_by` is drift to `./next --drift`, so 0086 (waits on
> the owner's merge and smoke, and logically on 0061) kept 0061 only in its brief; 0087 (blocked_by
> 0086 plus "after it has run cleanly for a while") became a claim-time FR telling develop to hand
> back. Neither keeps the graph and the person gate both machine-readable. queue Step 1's
> "Something blocked by a non-ticket is not blocked" assumes exactly one of the two.

## Open design question

When a row waits on a person **and** on an open ticket, what is its `status:` and where does the other
gate live? Options seen: a claim-time FR (0087's shape); `waiting` with `blocked_by` allowed and `--drift`
taught that pair; `blocked` with the person's gate as a `## Waiting on` that becomes live when the blocker
closes. The choice changes `./next --drift`, `close`'s reconcile, and queue Step 1.

## Functional requirements

- FR1 — `queue` Step 1, `templates/item.md` and `./next --drift` agree on one representation for the
  double gate, and `close`'s reconcile of dependents leaves such a row in the state the decision names.
  (Design writes the concrete FRs.)

## Acceptance criteria

- [ ] AC1 — Given a fixture row gated on an open ticket and a person, recorded as the decision says, when
  `./next --drift` runs, then it reports no drift, and when the blocker closes, `./next` does not offer the
  row until the person's gate is answered (`tests/next.test.sh`, `tests/close.test.sh`). Red: the row
  offered as takeable on the blocker's close.

## QA plan

- **Specific checks:** the suite; AC1's red.

## Out of scope

- Re-filing the consuming project's 0086/0087; they keep their current shape until this lands.

## Notes & decisions

- 2026-12-09 — queue: **minted, `next: design`** — several representations are plausible and each changes
  scripts; the choice is trigger 1. Filed, not held: observed in a consuming project. Amend-first: no open
  row names `waiting` with `blocked_by`.
