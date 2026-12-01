---
id: "0259"
title: Dispatch sprint stages detached so the harness's 2-hour background limit cannot kill them
type: bug
next: develop
status: in-progress
qa_level: review
close_by: verify
qa_manual:
size: s
created: 2026-11-30
source: retro
parent:
blocked_by: []
relates: []
expects:
  - skills/sprint/SKILL.md
claimed_by: "3f41"
claimed_at: 2026-12-01T16:23:26Z
touches:
  - skills/sprint/SKILL.md
  - skills/sprint/preflight
  - tests/sprint-preflight.test.sh
slice:
ac_digest: AC1=b15202fa AC2=4a90e10b
---

## Problem

A consuming project (Traitors-and-Allies, sprint run-20261128T041347Z) had three develop/verify stage
sessions killed mid-mutation-run: the stage was the harness background task, and a background task is
stopped at the 2-hour limit, silently. Each was recovered with `claude -p --resume`. The fix that held:
launch the stage with `setsid nohup … &`, record its PID, and wait on it with a separate re-armable
waiter (an `until ! kill -0 <pid>` loop run in the background), so only the waiter meets the limit and
is simply re-armed. `skills/sprint/SKILL.md` dispatches the stage as the background task itself.

## Functional requirements

- FR1 — The sprint skill's dispatch step launches each `claude -p` stage detached (`setsid nohup`, output to the run's outcome file), records the PID in the run log's `dispatch` event, and waits with a separate background waiter on that PID.
- FR2 — A waiter that hits the limit is re-armed on the same PID; a dead PID with no outcome file is the existing crash/kill path (`stage_killed`).
- FR3 — The skill states the failure this prevents in one sentence, citing the consumer run.

## Non-functional requirements

- No new script unless the review finds the dispatch cannot be stated as one command.

## Acceptance criteria

- [ ] AC1 — `skills/sprint/SKILL.md`'s dispatch step names the detached launch, the recorded PID and the re-armable waiter (review).
- [ ] AC2 — The step says what a waiter's limit exit means (re-arm) versus a dead PID with no outcome (`stage_killed`) (review).

## QA plan

Review against the FRs; `for t in tests/*.test.sh` stays green.

## Out of scope

Changing the `--resume` recovery path, which already works.

## Notes & decisions

- 2026-11-30 — Filed by retro (tail of sprint run-20261130T062412Z) from a consumer-confirmed FINDINGS entry (Traitors-and-Allies, three stage_killed events in run-20261128T041347Z).
