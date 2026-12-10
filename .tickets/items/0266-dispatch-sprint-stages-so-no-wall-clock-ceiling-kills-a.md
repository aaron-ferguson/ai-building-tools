---
id: "0266"
title: Dispatch sprint stages so no wall-clock ceiling kills a working stage, and judge stalled from still running
type: feature
next: develop
status: in-progress
qa_level: verify
close_by: verify
qa_manual:
size: m
created: 2026-12-09
source: agent (consuming project, via retro)
parent:
blocked_by: []
relates: []
expects:
  - skills/sprint/SKILL.md  # Step 3 dispatch, Step 7 waiting
  - tests/sprint.test.sh  # may pin the old dispatch block
claimed_by: "d5db"
claimed_at: 2026-12-10T16:17:05Z
touches:
  - skills/sprint/SKILL.md
  - tests/sprint.test.sh
slice:
ac_digest: AC1=cc6f2518 AC2=239aaf27 AC3=e9ad2bde
---

## Problem

Observed in a consuming project's sprint (run-20261202T013757Z), raised by the person on 2026-12-03, from the retro hand-off `.tickets/runs/retro-to-queue-2026-12-09.md` in Traitors-and-Allies (sprint run-20261202T013757Z) (U7):

> `setsid nohup … &` (sprint Step 3) was reaped when its launching Bash call returned — the first
> queue stage died at ~25 s — so the supervisor ran every stage in a harness background task, whose
> 2-hour cap kills a develop stage that is only waiting on a long e2e or mutation run. `setsid -f`
> survives the call. The person's direction: no hard ceiling; when a waiter's limit is reached,
> re-arm it and judge from the stream (tool calls or test output advancing → let it run; no
> progress, a hung process or a dead PID with no outcome → diagnose, fix or resume, and log why).
> Suggested: Step 3 dispatch uses `setsid -f` with a pidfile; the waiter is always re-armable; Step
> 7 gains a "stalled vs still running" judgement read from the capture's last-event timestamp.
> Working shape: this project's `.tickets/runs/dispatch.sh` and `wait.sh`.

`skills/sprint/SKILL.md` still dispatches with `setsid nohup claude -p \ …` (line ~524) and records `$!`.

## Functional requirements

- FR1 — Step 3's dispatch block starts the stage with `setsid -f` (or an equivalent that survives the
  launching shell's exit) and writes the stage's PID to a pidfile beside its capture, which every later
  step reads instead of `$!`.
- FR2 — Step 7 separates the stage from its waiter: a waiter that stops (a harness limit, a supervisor
  turn ending) leaves the stage running, and the supervisor re-arms a waiter on the same pidfile and
  capture. No step imposes a wall-clock limit on a stage process itself; `stage_budget_usd` stays the
  spend bound.
- FR3 — Step 7 states the stalled-vs-running judgement the person directed: on each re-arm, read the
  capture's last event time and whether the PID is alive; events advancing → let it run; no new event
  over a stated quiet period, a hung process, or a dead PID with no outcome → diagnose, then fix, resume
  or end the stage, and write one run-log line saying which and why.
- FR4 — The sprint skill names no hard ceiling on a stage's duration anywhere, and says why (the
  person's direction, 2026-12-03).

## Acceptance criteria

- [ ] AC1 — Given Step 3's dispatch block with `claude -p …` replaced by `sleep 120`, when it is run from a
  Bash call that returns immediately, then 60 s later the pidfile's PID is still alive. Red: the
  `setsid nohup … &` form, which the 2026-12-02 run measured reaped at ~25 s.
- [ ] AC2 — Given Step 7 as rewritten, when a reviewer reads it against FR2–FR4, then it names the re-arm,
  the three stalled signals and the run-log line, and no sentence sets a wall-clock limit on a stage.
  Red: a stage timeout restored.
- [ ] AC3 — Given the suite, when `for t in tests/*.test.sh; do "$t" || exit 1; done` runs, then it is
  green; a prose guard that reds on the correct rewording is deleted, not re-anchored (CLAUDE.md, *Tests*).

## QA plan

- **Specific checks:** AC1 run as written (a scripted check at QA time, not a committed prose guard); AC2
  read against `grep -n -i "setsid\|timeout\|ceiling\|re-arm" skills/sprint/SKILL.md`; the suite.

## Out of scope

- Shipping `dispatch.sh`/`wait.sh` as plugin scripts — the skill's blocks are the contract; a script is a
  later ticket if the prose proves too long.
- `stage_budget_usd` and the headroom gate.

## Notes & decisions

- 2026-12-09 — queue: **minted.** Filed, not held: observed in a consuming project and directed by the
  person (CLAUDE.md, *Where toolkit work comes from*). Amend-first: 0128 (sprint reshape) is at `verify`
  and owns slice planning, not dispatch mechanics; no other open row names dispatch or wait.
- 2026-12-09 — queue: **`next: develop`.** The person gave the direction; the mechanism has a right answer.
  `qa_level: verify` (prose, with AC1 as a scripted check).
