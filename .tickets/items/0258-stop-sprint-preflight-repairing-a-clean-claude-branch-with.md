---
id: "0258"
title: Stop sprint preflight repairing a clean claude/* branch with git switch main
type: bug
next:
status: done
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
claimed_by:
claimed_at:
touches:
slice:
ac_digest: AC1=49aac3ec AC2=b541b7d8 AC3=464a45f0
closed: 2026-12-01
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

- [x] AC1 — Given a clean `claude/x` checkout level with `main`, when `preflight --repair` runs, then no line starts `REPAIR git switch`, the branch check prints `OK`, and HEAD is still `claude/x` (tests/sprint-preflight.test.sh).
- [x] AC2 — Given `main` holds a backlog commit `claude/x` lacks, when preflight runs, then it prints `ASK git merge main` and HEAD is unchanged (tests/sprint-preflight.test.sh).
- [x] AC3 — Given a checkout on a non-`claude/*` branch, the output is as before this change (tests/sprint-preflight.test.sh).

## QA plan

Unit: `tests/sprint-preflight.test.sh`, run alone and in the full suite.

## Out of scope

Changing which branch the backlog scripts accept (0257 settled that).

## Notes & decisions

- 2026-11-30 — Filed by retro (tail of sprint run-20261130T062412Z) from develop 0257's park. This repo's own finding, filed rather than held because it is an invalidation of the user's 0257 decision, which the retro skill says to correct where it lives.
- 2026-12-01 — develop [3f41], ce36375. The branch check now cases on `claude/*` first: for each of `refs/heads/<shared>` and `refs/remotes/origin/<shared>` that exists, `git rev-list --count HEAD..<ref> -- .tickets` (claim's `refuse_off_shared_branch` test, first hit wins); >0 prints `FINDING branch … '<ref>' has N backlog commit(s) HEAD lacks` + `ASK git merge <ref>`, else `FINDING branch …` + `OK` (FR1–FR3). Non-`claude/*` and detached HEAD keep the old two lines and still call `show_reasons` (FR4). No REPAIR switch line remains anywhere, so `git switch $SB` is also gone from `--repair`'s permitted list and the header; the unused `UNIQUE` count is removed. For a `claude/*` branch with no local shared branch, the currency check now prints OK rather than `ASK git switch <shared> creates it`, since nothing asks it to switch. SKILL.md Step 1 prose matches (FR5).
- tests/sprint-preflight.test.sh: 0246's AC1 block asserted the switch and is falsified by this ticket; replaced by 0258 AC1 (incl. a non-backlog commit on main → still OK), AC2 (local main holds a .tickets commit → `ASK git merge main`, HEAD/sha unchanged) and AC3 (topic branch's FINDING+ASK pair compared byte-for-byte to output captured from the pre-change script). Run, not reasoned: before the script change 10 cases were red and AC3 green; after, 57/57.
- Whole suite green at ce36375.

## QA evidence

verify [21a6], 2026-12-01, at ce36375 (branch claude/dreamy-hamilton-hrhkfy, HEAD 812a5a5). PASS.

Conventions: ../ai-building-conventions
Command (`commands.unit_by_file`, the reporting form of `commands.unit`): `for t in tests/*.test.sh; do "$t" || true; done` — 51 files, every one printing `N passed, 0 failed`, none ABORTED; `tests/sprint-preflight.test.sh`: `57 passed, 0 failed` alone and in the run. Copy executed: the repo's `skills/sprint/preflight` (the test's `TOOL="$ROOT/skills/sprint/preflight"`); the installed 0.9.53 differs and was not under test. `/bin/sh` is dash, so the suite ran the script under a POSIX shell.
AC digest: `./next --ac-digest 0258 --check` → `0258: ac_digest matches`.

Clause table (every row reddened by at least one mutation below):

| AC | Clause | Guard (tests/sprint-preflight.test.sh) | Reddened by |
|---|---|---|---|
| AC1 | Given a clean `claude/x` checkout level with `main` | `0258 AC1` fixture; plus a non-backlog commit on main still OK | M1 |
| AC1 | when `preflight --repair` runs | `run --repair` cases | M1, M3 |
| AC1 | no line starts `REPAIR git switch` | `--repair: no line starts REPAIR git switch` | M1 |
| AC1 | the branch check prints `OK` | `--repair: the branch check prints OK` | M1 |
| AC1 | HEAD is still `claude/x` | `--repair: HEAD is still claude/x` | M1, M3 |
| AC2 | Given `main` holds a backlog commit `claude/x` lacks | `0258 AC2` fixture (`.tickets/QUEUE.md` commit on main) | M2 |
| AC2 | prints `ASK git merge main` | `AC2 prints ASK git merge main` | M1, M2 |
| AC2 | HEAD is unchanged | `AC2 HEAD is unchanged` (ref and sha) | M3, M4 |
| AC3 | Given a non-`claude/*` branch | `0258 AC3` fixture (`topic`) | M5 |
| AC3 | the output is as before this change | `AC3 the branch block is the two lines it was` | M5; stays green under M1 (the pre-change script), so the expected text is the old output |

Mutations (each applied to `skills/sprint/preflight`, diff confirmed non-empty, restored by that path, control after):

| # | Mutation | Result |
|---|---|---|
| M1 | whole file replaced by `ce36375^` (pre-change) | `47 passed, 10 failed` — every 0258 AC1/AC2 case red, AC3 green |
| M2 | lacks-test threshold `-gt 0` → `-gt 999` | `55 passed, 2 failed` — AC2 count and `ASK git merge main` |
| M3 | `claude/*` arm runs `git switch -q "$SB"` under `--repair` | `53 passed, 4 failed` — AC1 HEAD still claude/x, AC2 HEAD unchanged |
| M4 | `ASK git merge` arm also executes `git merge` | `56 passed, 1 failed` — AC2 HEAD unchanged |
| M5 | non-`claude/*` ASK wording "deliberate" → "intended" | `56 passed, 1 failed` — AC3 |
| control | restored | `57 passed, 0 failed` |

| Row | Check | Result |
|---|---|---|
| AC1 | above | pass |
| AC2 | above | pass |
| AC3 | above | pass |
| NFR POSIX sh | `#!/bin/sh`; `dash -n skills/sprint/preflight` → parse ok; suite executes it under dash (`/bin/sh -> dash`) | pass; guarded only by the suite running under dash on this host |
| FR5 SKILL.md prose | read `git diff ce36375^ ce36375 -- skills/sprint/SKILL.md`: `--repair` applies only `git merge --ff-only`, claude/* is OK unless the shared branch holds backlog commits it lacks, then `ASK git merge <ref>` | matches FR1–FR3 (prose, unguarded by design) |
| Always-on (CONVENTIONS_CORE.md) | diff read; trailers present; no company material | pass. Note: `git rev-list … 2>/dev/null \|\| _n=0` reads a failed count as 0 (no lacking commits) — mirrors the ref having been verified just above, so not raised |

Not asserted by any AC, so not a gap in this verdict: FR2's `origin/<shared>` ref arm has no fixture (AC2 uses local `main`).
Unreleased note for 0246 in `CHANGELOG.md` still says a `claude/*` branch is repaired with `git switch`; the close note below records the supersession.

Dirty set at Step 2: empty. A foreign path appeared mid-pass (`.tickets/items/0256-…`, another session's) — outside this evidence set, so not advisory.
