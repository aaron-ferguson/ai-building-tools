---
id: "0259"
title: Dispatch sprint stages detached so the harness's 2-hour background limit cannot kill them
type: bug
next:
status: done
qa_level: verify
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
claimed_by:
claimed_at:
touches:
slice:
ac_digest: AC1=bf6f9aec AC2=29d46b78 AC3=b5f3f84d
closed: 2026-12-01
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

- [x] AC1 — Given `skills/sprint/SKILL.md`, when Step 3 (from `## Step 3` to `## Step 4`, newlines collapsed) is read, then its dispatch fence launches the stage with `setsid nohup … &` and sets `STAGE_PID=$!`, its prose says to record that PID as `pid` in the `dispatch` event, and it gives the waiter `until ! kill -0 "$STAGE_PID"` as the background task; and given `sh -c 'setsid nohup sleep 3 >/dev/null 2>&1 & P=$!; ps -o pid=,sid= -p $P'`, when run, then the two columns are equal (`$!` is the stage itself, not a short-lived parent). Red if the fence launches without `setsid nohup`, if no `pid` is recorded in `dispatch`, if the waiter is absent, or if the `ps` columns differ (observed differing when `setsid` is dropped).
- [x] AC2 — Given the same Step 3 text, when read, then it says a waiter exiting at the limit while `kill -0` still succeeds is re-armed on the same PID, never re-dispatched or `stage_killed`, and that a dead PID whose capture holds no outcome is Step 7's host-kill path logged `stage_killed`. Red if either branch is missing, or the two are stated as one outcome.
- [x] AC3 — Given the change, when `for t in tests/*.test.sh; do "$t" || exit 1; done` runs, then it is green. Red if a guard of the edited fence reds (tests/sprint.test.sh's heartbeat cases extract this fence).

## QA plan

`qa_level: verify`. For AC1 and AC2, extract Step 3 with `awk '/^## Step 3 /{f=1} /^## Step 4 /{f=0} f' skills/sprint/SKILL.md | tr '\n' ' '` and grep the short phrases each AC names (`setsid nohup`, `STAGE_PID=$!`, ``record it as `pid` ``, `until ! kill -0`, `re-armed on the same`, `` `stage_killed` ``); run AC1's `ps` line and show its output. These are QA-time assertions, not committed guards (CLAUDE.md, *No new guard greps prose*). Whether the matched sentences say what the AC says is a reading; verify records it per AC. AC3 is `commands.unit`; `unit_by_file` to attribute a red. The NFR (no new script) is checked with `git show --stat f6b66cd`: the build commit adds no new file under `tools/` or `skills/`.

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
- 2026-12-01 — queue [2817], re-specified (repair). The code at `f6b66cd` is right and stays; the suite was green over it at 0282144 (verify 5b97). Corrected: `qa_level: review` → `verify`, since `.tickets/config.yml` configures no `review:` block and verify cannot run the level (FINDINGS 2026-11-30, the same constraint 0261-0263 were filed at `verify` for). AC1/AC2 keep their outcomes and are rewritten as given/when/then with named QA-time greps plus an executed `setsid` PID check (observed: PID = SID with `setsid`, differing without it); AC3 makes the QA plan's suite line a criterion. Nothing narrowed: no AC removed, no outcome weakened, no FR moved out of scope. `next: verify` because no FR gains code.
- 2026-12-01 — verify [85bc]: PASS at `qa_level: verify`, every AC re-checked from this pass's own evidence (QA evidence, the second section). Note that two of the QA plan's section-wide phrases (`setsid nohup`, `` `stage_killed` ``) occur twice in Step 3, so a single-site mutation leaves them matching. The fence and sentence were checked with narrower scope.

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

### verify [85bc], 2026-12-01, HEAD f737921 (build f6b66cd), branch claude/dreamy-hamilton-hrhkfy — PASS

Conventions: ../ai-building-conventions
Level: `qa_level: verify` (frontmatter and QA plan agree). Copy executed: the repo copy of `skills/sprint/SKILL.md` (the change is prose; nothing of it runs from the install).
Command run (AC3, `commands.unit` as configured): `for t in tests/*.test.sh; do "$t" || exit 1; done` → `EXIT=0`; 51 files, 51 tally lines of the form `N passed, 0 failed`.
AC digest: `./next --ac-digest 0259 --check` → `0259: ac_digest matches`.
Dirty set at Step 2: empty. Fresh capture after the last check: empty. Evidence set: `skills/sprint/SKILL.md`, `tests/*.test.sh`. Intersection empty, so not advisory.

Clause table:

| AC | Clause | Check | Mutation → result |
|---|---|---|---|
| AC1 | Given Step 3 (`## Step 3` to `## Step 4`, newlines collapsed) | the QA plan's `awk … \| tr '\n' ' '` extraction | — |
| AC1 | fence launches with `setsid nohup … &` | fence-scoped grep `^setsid nohup claude -p` in the first `sh` fence of Step 3 → 1; read lines 519–530, which end `&` | drop `setsid nohup` from the fence → 0. The section-wide grep stays at 1 under this mutation because the prose repeats `setsid nohup … &` (line 539); the gap test holds, and the fence-scoped check covers it |
| AC1 | sets `STAGE_PID=$!` | grep → 1 (line 531) | delete line → 0 |
| AC1 | prose: record the PID as `pid` in the `dispatch` event | grep ``record it as `pid` `` → 1; reads "record it as `pid` in this stage's `dispatch` event" | reword → 0 |
| AC1 | waiter `until ! kill -0 "$STAGE_PID"` as the background task | grep → 1 (line 544); prose: "wait with a re-armable waiter on that PID, as the background task" | delete line → 0 |
| AC1 | `ps` columns equal (`$!` is the stage) | `sh -c 'setsid nohup sleep 3 >/dev/null 2>&1 & P=$!; ps -o pid=,sid= -p $P'` → `15636 15636` | without `setsid` → `15639 15618` (differ) |
| AC2 | waiter exiting at the limit while `kill -0` succeeds is re-armed on the same PID, never re-dispatched or `stage_killed` | grep `re-armed on the same` → 1; lines 547–548 state all three | reword → 0 |
| AC2 | dead PID with no outcome in the capture → Step 7's host-kill path, logged `stage_killed` | sentence grep `A dead PID[^.]*stage_killed\`` → 1 | drop `stage_killed` from that sentence → 0 (the section-wide grep stays at 1 under this mutation, via "never `stage_killed`") |
| AC2 | the two are stated as separate outcomes | read: two bolded sentences, re-arm vs killed stage | — (reading) |
| AC3 | suite green; edited-fence guard can red | `commands.unit` → `EXIT=0` | `dispatch` removed from the fence's `# ... the waiter on the stage dispatch above` comment → `tests/sprint.test.sh` `382 passed, 7 failed, 0 skipped` (0153 AC2/FR1, 0234 AC25/AC26, 0165 AC2); restored by path; control `389 passed, 0 failed, 0 skipped`; tree clean |

| Row | Check | Result |
|---|---|---|
| AC1 | the greps and the `ps` line above, mutated | pass |
| AC2 | the greps above, mutated, plus a reading of lines 547–549 | pass |
| AC3 | `commands.unit`; the fence mutation reds sprint.test.sh | pass |
| NFR no new script | `git show --stat f6b66cd` → `skills/sprint/SKILL.md \| 30 ++++++++++++++++++++++++------`, 1 file changed, no new file | pass. Unguarded: no check would red if a script were added |
| FR3 | lines 536–538 cite Traitors-and-Allies run-20261128T041347Z in one sentence | pass (reading) |
| Always-on (CONVENTIONS_CORE.md) | diff has no absolute path or company material; co-author trailer present on f6b66cd; no new prose guard | pass |
