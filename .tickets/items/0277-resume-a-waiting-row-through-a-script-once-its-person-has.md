---
id: "0277"
title: Resume a waiting row through a script once its person has answered
type: feature
next: queue
status: in-progress
qa_level: unit
close_by: verify
qa_manual:
size: s
created: 2026-12-15
source: agent (consuming projects, via retro)
parent:
blocked_by: []
relates: ["0210"]
expects:
  - skills/queue/templates/claim
  - tests/claim.test.sh
  - skills/verify/SKILL.md
  - skills/queue/SKILL.md
claimed_by: "q77fd"
claimed_at: 2026-12-27T04:52:40Z
touches:
slice:
ac_digest: AC1=3ff80aef
---

## Problem

`./claim` refuses any row that is not `ready` (`<id> is 'waiting', not ready — pick another row`),
and no script or skill step moves an answered `waiting` row back to work. Every session that resumed
one hand-edited `status:` in the item and `QUEUE.md` under a by-hand lock, which
`CONCURRENCY.md` says never to do to `QUEUE.md`. This is 0210, withdrawn on 2026-10-28 as unconfirmed;
it is now confirmed by consuming projects six times over:

- verify resuming an answered `## Waiting on` (two projects, 2026-12-14 and an earlier 0060 resume);
- queue re-specifying a `waiting` row at `next: verify` back to `develop` after the person's answer
  changed the layout — `./capture --restamp` commits the item only, never the row (2026-12-13);
- queue answering a `waiting` row's brief, moving it to `blocked` with a `blocked_by:` (2026-12-07);
- queue's sibling-consequence path (a) on an unheld `waiting` sibling (2026-12-07);
- develop on a sliced ticket whose brief said "claim, then hand off" (2026-11-27).

0210's FRs and ACs (`claim --resume <id> "<answer>"`) are the starting specification; the instances
above add queue and design as resuming stages, and a resume that lands somewhere other than
`in-progress` (`blocked`, or a different `next:`).

## Acceptance criteria

- [ ] AC1 — Given a fixture backlog with a `waiting` row, a scripted resume moves the row and its item
  out of `waiting` in one commit under the lock, with the answer recorded under `## Waiting on`, and
  no hand edit of `QUEUE.md` is needed.

## Notes & decisions

- 2026-12-15 — filed by retro from six consuming-project findings in the tools buffer; supersedes
  withdrawn 0210, whose spec it reuses. next: queue to settle which stages may resume and where a
  resume may land.
- 2026-12-22 — queue (Traitors-and-Allies findings gate after retro 62b942ea), absorbing the work half
  of a 2026-12-22 tools-buffer entry: three queue passes (2026-12-16/18/20) resumed an answered
  waiting row with `./reopen <id> --resume queue` before `./claim`, and verify did the same. So the
  scripted resume this row asks for exists already (`templates/reopen` header, `--resume`, 0243
  FR22). The re-specify should first check which of the six instances above `--resume` already
  discharges. The candidate left is the discoverability gap: `./claim`'s refusal (`templates/claim`
  ~514, `is 'waiting', not ready — pick another row`) could name `./reopen <id> --resume`. The
  entry's skill-text lessons stay with retro (`[->0277]` in `FINDINGS.md`).
