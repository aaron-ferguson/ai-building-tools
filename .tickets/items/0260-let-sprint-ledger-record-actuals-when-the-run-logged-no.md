---
id: "0260"
title: Let sprint-ledger record actuals when the run logged no estimate
type: bug
next: design
status: in-progress
qa_level: unit
close_by: verify
qa_manual:
size: s
created: 2026-11-30
source: retro
parent:
blocked_by: []
relates: ["0135"]
expects:
  - tools/sprint-ledger.sh
  - tests/sprint-ledger.test.sh
  - skills/sprint/SKILL.md
claimed_by: "6308"
claimed_at: 2026-12-13T18:46:20Z
touches:
slice:
ac_digest: AC1=32189fa9
---

## Problem

`tools/sprint-ledger.sh record` refuses without `--estimate-tickets`/`--estimate-tokens` ("a default
would forge one"), so a sprint that skipped the estimate at scope confirmation ends with no ledger
entry at all, and its actuals are lost to every later estimate. Seen in a consuming project
(Traitors-and-Allies, run-20261128T041347Z).

## Open design question

Which fix: (a) make the estimate a hard step at sprint scope confirmation, so `record` can never meet a
run without one; or (b) let `record` write actuals-only with the estimate marked `absent` (never a
default figure), and have `estimate` skip such rows when scoring accuracy while still using their
actuals. Recommendation: (b) — the actuals are measured and worth keeping, and (a) still loses them
whenever a run is resumed or scoped by hand.

## Functional requirements

- FR1 — Per the decision above.

## Non-functional requirements

- No figure is ever defaulted (0135's rule): an absent estimate reads `absent`, never 0.

## Acceptance criteria

- [ ] AC1 — Given a run log with no estimate event, `record` either refuses at scope confirmation per (a), or writes a LEDGER.md row whose estimate columns read `absent` per (b) (tests/sprint-ledger.test.sh).

## QA plan

Unit: `tests/sprint-ledger.test.sh`.

## Out of scope

Changing how estimates are derived.

## Notes & decisions

- 2026-11-30 — Filed by retro (tail of sprint run-20261130T062412Z) from a consumer-confirmed FINDINGS entry.
