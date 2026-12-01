---
id: "0258"
title: Stop sprint preflight repairing a clean claude/* branch with git switch main
type: bug
next: verify
status: in-progress
qa_level: unit
close_by: verify
qa_manual:
size: s
created: 2026-11-30
source: retro
parent:
blocked_by: []
relates: ["0257"]
expects:
  - skills/sprint/preflight
  - tests/sprint-preflight.test.sh
  - skills/sprint/SKILL.md
claimed_by: "21a6"
claimed_at: 2026-12-01T16:34:21Z
touches:
slice:
ac_digest: AC1=49aac3ec AC2=b541b7d8 AC3=464a45f0
---

## Problem

`skills/sprint/preflight`'s branch check treats any checkout not on the shared branch as a finding,
and on a clean `claude/*` branch with nothing blocking it prints `REPAIR git switch <shared>`, which
`--repair` (the form sprint Step 1 runs) then executes. `tests/sprint-preflight.test.sh` AC1 asserts
exactly that. 0257 (the user's decision, 2026-11-30) made it wrong: the backlog scripts now accept
the assigned branch unless the shared branch holds backlog commits it lacks, and `CLAUDE.md` says a
`claude/*` assignment is not a reason to switch to `main`. So a sprint on its assigned branch is moved
off it by its own preflight. Found by develop 0257, sprint run-20261130T062412Z.

## Functional requirements

- FR1 — On a `claude/*` branch, preflight emits no `REPAIR git switch` line and never switches branch,
  with or without `--repair`.
- FR2 — Where the shared branch (local or `origin/` ref) holds backlog commits `HEAD` lacks — the same
  test the backlog scripts apply (`skills/queue/templates/claim`, the `git merge` refusal) — preflight
  prints `FINDING` naming the ref and count and `ASK git merge <ref>`, and repairs nothing.
- FR3 — Otherwise the branch check prints `OK` for a `claude/*` branch.
- FR4 — A non-`claude/*` branch keeps today's behaviour (FINDING + ASK, assumed deliberate).
- FR5 — Any prose in `skills/sprint/SKILL.md` Step 1 describing the branch repair matches FR1–FR3.

## Non-functional requirements

- POSIX sh, as the script is today.

## Acceptance criteria

- [ ] AC1 — Given a clean `claude/x` checkout level with `main`, when `preflight --repair` runs, then no line starts `REPAIR git switch`, the branch check prints `OK`, and HEAD is still `claude/x` (tests/sprint-preflight.test.sh).
- [ ] AC2 — Given `main` holds a backlog commit `claude/x` lacks, when preflight runs, then it prints `ASK git merge main` and HEAD is unchanged (tests/sprint-preflight.test.sh).
- [ ] AC3 — Given a checkout on a non-`claude/*` branch, the output is as before this change (tests/sprint-preflight.test.sh).

## QA plan

Unit: `tests/sprint-preflight.test.sh`, run alone and in the full suite.

## Out of scope

Changing which branch the backlog scripts accept (0257 settled that).

## Notes & decisions

- 2026-11-30 — Filed by retro (tail of sprint run-20261130T062412Z) from develop 0257's park. This repo's own finding, filed rather than held because it is an invalidation of the user's 0257 decision, which the retro skill says to correct where it lives.
- 2026-12-01 — develop [3f41], ce36375. The branch check now cases on `claude/*` first: for each of `refs/heads/<shared>` and `refs/remotes/origin/<shared>` that exists, `git rev-list --count HEAD..<ref> -- .tickets` (claim's `refuse_off_shared_branch` test, first hit wins); >0 prints `FINDING branch … '<ref>' has N backlog commit(s) HEAD lacks` + `ASK git merge <ref>`, else `FINDING branch …` + `OK` (FR1–FR3). Non-`claude/*` and detached HEAD keep the old two lines and still call `show_reasons` (FR4). No REPAIR switch line remains anywhere, so `git switch $SB` is also gone from `--repair`'s permitted list and the header; the unused `UNIQUE` count is removed. For a `claude/*` branch with no local shared branch, the currency check now prints OK rather than `ASK git switch <shared> creates it`, since nothing asks it to switch. SKILL.md Step 1 prose matches (FR5).
- tests/sprint-preflight.test.sh: 0246's AC1 block asserted the switch and is falsified by this ticket; replaced by 0258 AC1 (incl. a non-backlog commit on main → still OK), AC2 (local main holds a .tickets commit → `ASK git merge main`, HEAD/sha unchanged) and AC3 (topic branch's FINDING+ASK pair compared byte-for-byte to output captured from the pre-change script). Run, not reasoned: before the script change 10 cases were red and AC3 green; after, 57/57.
- Whole suite green at ce36375.
