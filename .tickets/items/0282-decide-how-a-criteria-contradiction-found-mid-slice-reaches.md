---
id: "0282"
title: Decide how a criteria contradiction found mid-slice reaches queue without re-dispatching develop
type: bug
next: design
status: in-progress
qa_level: unit
close_by: verify
qa_manual:
size: m
created: 2026-12-22
source: agent
parent:
blocked_by: []
relates: ["0274", "0231", "0234"]
expects:
  - skills/queue/templates/handoff
  - skills/queue/templates/next
  - skills/verify/SKILL.md
  - tests/handoff.test.sh
claimed_by: "3d09"
claimed_at: 2026-12-26T13:52:33Z
touches:
ac_digest: AC1=bb13aa94
---

## Problem

Two entries parked in this buffer from one consuming project's sprint (Traitors-and-Allies 0087),
verbatim:

- 2026-12-19: "verify, a sliced ticket's leg: the leg's ACs passed, but an AC the NEXT slice owns
  contradicts a passed one (the 0087 AC1/AC2 case parked above). handoff has no verify->queue --slice
  route, only verify->develop --slice, so the pass goes to develop with a note that its first act is a
  queue hand-off naming the AC. Either add the route, or have verify Step 5 name this case."
- 2026-12-22 (second half): "a develop or verify outcome whose escalation says one AC contradicts
  another (0087 AC1 vs AC2) leaves the row at next: develop, so --drive re-dispatches develop into the
  contradiction; with the verify->queue --slice route missing (entry of 2026-12-19 above) these are
  one routing gap."

Still true at filing (2026-12-22): `skills/queue/templates/handoff` accepts `--slice` only on
`develop->develop|develop->verify|verify->develop` (~863–869). A verify pass that must both tick the
leg it passed and send the contract to `queue` cannot do both in one hand-off. The row lands at
`next: develop`, and `--drive` reads it as buildable.

## Functional requirements

- FR1 — A verify pass on a sliced ticket whose leg passed, but which found a contradiction in a
  later slice's criteria, leaves the row ticked at that leg and at `next: queue`, through a scripted
  route the design names.
- FR2 — `./next --drive` does not dispatch develop on a row whose last outcome is that case.

## Open design question

- **Question:** should `handoff` gain a `verify -> queue --slice S<n>` route (tick the passed leg, send
  the row to queue), or should verify pass the leg to develop as today, with `--drive` reading a
  marker the hand-off leaves and routing to queue instead?
- **Why it blocks specification:** AC1's command and AC2's `--drive` expectation differ under each
  answer, and the first changes the route table `0231` designed.
- **Settle it with:** `/ai-building-tools:design`.

## Acceptance criteria

- [ ] AC1 — Given a fixture sliced ticket at `next: verify`, `slice: S1`, when verify hands it off by
  the route design names, then S1 is ticked, the row is at `next: queue`, and `./next --drive` prints
  a queue dispatch for it, not develop. Red under the current route table (no such route).

## QA plan

- **Why that level:** scripts over a fixture backlog.
- **Specific checks:** AC1; `tests/handoff.test.sh` and the `--drive` tests in full.

## Out of scope

- 0274's findings-gate ordering, which the 2026-12-22 entry's first half recurred on (absorbed
  there).

## Notes & decisions

- 2026-12-22 — queue (Traitors-and-Allies findings gate after retro 62b942ea): filed from two
  consuming-project entries, clustered because the second calls them one routing gap. Amend-first
  test: 0274 holds the gate's ordering only, and 0234 (done) added the verify-bounce re-dispatch this
  extends. Routed `design`: which of two route shapes is a decision that changes 0231's route table.
  Ranked below the slice-refusal ticket filed the same day: it recurred once against that one's
  certain cost on every omitted flag.
