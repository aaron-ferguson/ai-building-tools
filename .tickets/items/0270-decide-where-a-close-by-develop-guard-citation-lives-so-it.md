---
id: "0270"
title: Decide where a close_by: develop guard citation lives so it leaves ac_digest alone
type: feature
next: design
status: in-progress
qa_level: unit
close_by: verify
qa_manual:
size: s
created: 2026-12-09
source: agent (consuming project, via retro)
parent:
blocked_by: []
relates: []
expects:
  - skills/queue/templates/close
  - skills/queue/templates/item.md
  - skills/queue/SKILL.md  # close_by: develop
  - tests/close-by.test.sh
claimed_by: "9191"
claimed_at: 2026-12-11T03:49:17Z
touches:
slice:
ac_digest: AC1=f49c2cc9
---

## Problem

Develop 0090 in a consuming project, 2026-12-08, from the retro hand-off `.tickets/runs/retro-to-queue-2026-12-09.md` in Traitors-and-Allies (sprint run-20261202T013757Z) (U4):

> `close` refuses unless each AC cites its guard in backticks, but a citation on the AC's own line
> moves `ac_digest`. A capture that does not cite guards leaves only a column-0
> ``Guard: `path` `` line under each AC, which `close` folds into the bullet and the digest
> excludes. Either the capture template requires the citation, or `close` reads a `Guard:` line by
> design.

## Open design question

Which is the contract: (a) `queue` must write each light ticket's guard citation on the AC line at capture,
so the digest covers it from the start and develop never edits criteria; or (b) `close` reads a
column-0 `Guard:` line under an AC by design, documented in `templates/item.md`, so develop may add it
without touching the digest. Today (b) works by accident and nothing states it.

## Functional requirements

- FR1 — The chosen placement is stated in `templates/item.md` and `queue` Step 2's `close_by: develop`
  paragraph, and `close` reads it by design. (Design writes the concrete FRs.)

## Acceptance criteria

- [ ] AC1 — Given a `close_by: develop` fixture whose guard citations sit where the decision places them,
  when `./close` runs after `./next --ac-digest` was stamped at capture, then it neither refuses for a
  missing citation nor for digest drift (`tests/close-by.test.sh`). Red: the citation moved to the other
  placement.

## QA plan

- **Specific checks:** the suite; AC1's red.

## Out of scope

- Which paths count as a guard (`close`'s existing rule).

## Notes & decisions

- 2026-12-09 — queue: **minted, `next: design`** — the finding names two contracts and no basis to pick;
  choosing is trigger 1. Filed, not held: observed in a consuming project. Amend-first: no open row names
  `close_by` or `ac_digest`.
