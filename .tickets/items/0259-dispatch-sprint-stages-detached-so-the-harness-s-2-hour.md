---
id: "0259"
title: Dispatch sprint stages detached so the harness's 2-hour background limit cannot kill them
type: bug
next: queue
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
claimed_by: "2817"
claimed_at: 2026-12-01T16:45:17Z
touches:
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
- 2026-12-01 — develop [3f41], f6b66cd. Step 3's fence now launches `setsid nohup claude -p … < /dev/null > "$CAPTURE" 2> "${CAPTURE%.out}.err" &` then `STAGE_PID=$!`; the prose after it says to record it as `pid` in the `dispatch` event and wait with `until ! kill -0 "$STAGE_PID"` as the background task, heartbeat in the same call (AC1). Next paragraph: a waiter exiting at the limit with the PID alive is re-armed on the same PID, never re-dispatched or `stage_killed`; a dead PID whose capture holds no outcome is Step 7's host-kill path, `stage_killed` (AC2). FR3's sentence cites Traitors-and-Allies run-20261128T041347Z. Step 7's host-kill paragraph now says the notice is the waiter finding the PID dead, not the background-task wrapper.
- Run, not reasoned: from a non-interactive `sh -c`, `setsid nohup sleep 3 … & P=$!` gives a P that is the sleep itself (PID = PGID = SID), so `$!` is the stage and not a short-lived setsid parent; the waiter would otherwise see a dead PID at once and read a live stage as killed.
- tests/sprint.test.sh's heartbeat cases (0153, 0234) extract the Step 3 fence holding `.active/held-by` and replace its `^#.*dispatch` comment with a stand-in, so the placeholder keeps the word: `# ... the waiter on the stage dispatch above ($STAGE_PID), in this same Bash call ...`. Rewording it without `dispatch` reds five cases (observed once in this build, 389/389 after).
- No script added (NFR): the dispatch is one command plus one `until` line. Size: skills/sprint/SKILL.md 75,984 → ~77,500 bytes, inside the 5,000 MARGIN over its argued-at size; tests/skill-size.test.sh green.
- Whole suite green at ce36375 (both tickets of this gate).
- 2026-12-01 — verify [5b97]: **not verified, handed to `queue`.** The frontmatter declares `qa_level: review`, and `.tickets/config.yml` has no `review:` block, so the level has no checklist to run; verify Step 2 says to stop rather than substitute a lower level, and `review` is named as not exempt. Neither AC was checked or ticked. The constraint: the declared `qa_level` must be one `.tickets/config.yml` configures — the open question FINDINGS.md parked on 2026-11-30 for 0255 and 0259, which `queue` owns. The QA plan's `for t in tests/*.test.sh` is `commands.unit`, and no case in it checks AC1/AC2's prose. The build at f6b66cd is untouched by this hand-off; the full suite is green over it (below).

## QA evidence

verify [5b97], 2026-12-01, HEAD 0282144 (branch claude/dreamy-hamilton-hrhkfy). Not performed: no `review:` block configured.

Conventions: ../ai-building-conventions
Command run (the QA plan's suite line, `commands.unit_by_file` form): `for t in tests/*.test.sh; do "$t" || true; done` — 51 files, every one `N passed, 0 failed`, none ABORTED; `tests/sprint.test.sh`: `389 passed, 0 failed, 0 skipped`.
AC digest: `./next --ac-digest 0259 --check` → `0259: ac_digest matches`.

| Row | Check | Result |
|---|---|---|
| AC1 | review level, no `review:` checklist in `.tickets/config.yml` | not checked |
| AC2 | as AC1 | not checked |
| NFR no new script | not checked (review level) | not checked |
