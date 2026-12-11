---
id: "0273"
title: Decide how an unattended design session treats an external fact it cannot check
type: feature
next: design
status: in-progress
qa_level: verify
close_by: verify
qa_manual:
size: s
created: 2026-12-09
source: agent (consuming project, via retro)
parent:
blocked_by: []
relates: []
expects:
  - skills/design/SKILL.md
  - skills/sprint/SKILL.md  # stage tool permissions
claimed_by: "3ecd"
claimed_at: 2026-12-11T03:49:42Z
touches:
slice:
ac_digest: AC1=4266dd74
---

## Problem

Design 0072 in a consuming project, 2026-12-02, from the retro hand-off `.tickets/runs/retro-to-queue-2026-12-09.md` in Traitors-and-Allies (sprint run-20261202T013757Z) (U9):

> A design question turning on iOS/Android notification behaviour and store fees could not
> re-check them: WebSearch is refused in an unattended `claude -p` stage. The brief marked those
> facts as model knowledge only. Either sprint grants WebSearch to design stages, or design names
> how an unverifiable external fact is presented. The retro landed nothing for this; it is one
> decision.

## Open design question

(a) Sprint's dispatch grants web search to `design` stages (cost, and what else it opens), or (b) `design`
states how a decision resting on an external fact it could not check is presented — marked, dated as
model knowledge, and carried as a `## Waiting on` check for the person before the decision is acted on —
or both.

## Functional requirements

- FR1 — `design` (and, under (a), `sprint`'s dispatch) state the chosen treatment. (Design writes the
  concrete FRs.)

## Acceptance criteria

- [ ] AC1 — Given an unattended design pass whose question turns on a current external fact, when a
  reviewer follows the changed skills, then the pass either checks the fact or records it in the form the
  decision names, never silently as settled. Red: a decision citing an unchecked fact with no marker.

## QA plan

- **Specific checks:** design replaces AC1 with concrete criteria; the suite stays green.

## Out of scope

- Other stages' tool permissions.

## Notes & decisions

- 2026-12-09 — queue: **minted, `next: design`** — the retro framed it as one decision between two
  treatments (trigger 1). Filed, not held: observed in a consuming project. Amend-first: no open row names
  web access or external facts.
