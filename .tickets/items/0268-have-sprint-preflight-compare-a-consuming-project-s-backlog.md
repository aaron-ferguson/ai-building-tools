---
id: "0268"
title: Have sprint preflight compare a consuming project's backlog scripts with the installed release
type: feature
next: develop
status: in-progress
qa_level: unit
close_by: verify
qa_manual:
size: m
created: 2026-12-09
source: agent (consuming project, via retro)
parent:
blocked_by: []
relates: []
expects:
  - skills/sprint/preflight
  - tests/sprint-preflight.test.sh
  - skills/sprint/SKILL.md  # Step 1 check 1's description
claimed_by: "7483"
claimed_at: 2026-12-11T03:57:48Z
touches:
  - skills/sprint/preflight
  - tests/sprint-preflight.test.sh
  - skills/sprint/SKILL.md
slice:
ac_digest: AC1=d0fad0e1 AC2=2e97d034 AC3=24e496e2 AC4=1a75391d
---

## Problem

Two design resumes in a consuming project's sprint, 2026-12-02 (0072 and 0061), from the retro hand-off `.tickets/runs/retro-to-queue-2026-12-09.md` in Traitors-and-Allies (sprint run-20261202T013757Z) (U8):

> The dispatch ran `./.tickets/reopen <id> --resume` against this project's 0.9.52 scripts, which
> have no `--resume` (usage, exit 2), and `./claim` refuses a `waiting` row, so an answered waiting
> row had no scripted exit. No script syncs a project's vendored backlog scripts to the installed
> release (`migrate` only moves legacy directories). This project was re-synced to 0.9.56 in the
> same run, which fixed it here, not the cause: sprint preflight could compare the synced scripts'
> version with the installed plugin's before dispatching.

`skills/sprint/preflight` checks the install's version and bytes only in this plugin's own checkout.
`queue` Step 0 re-syncs by byte comparison, but only when a queue session runs.

## Functional requirements

- FR1 — In a consuming project, `preflight` compares, byte for byte, every executable in the installed
  release's `skills/queue/templates/` plus `item.md` with the project's backlog copy, and prints one
  `FINDING scripts` line naming each file that differs or is missing, or one saying all match.
- FR2 — With `--repair`, where queue Step 0's branch check would accept (no backlog commits on the shared
  branch that `HEAD` lacks), `preflight` re-copies the differing and missing files, sets them executable
  where the template is, and commits only those paths by pathspec; where it would refuse, it prints `ASK`
  naming the current and shared branches instead and copies nothing. It never touches `config.yml`,
  `QUEUE.md`, `DONE.md`, `FINDINGS.md` or `RANKING.md`.
- FR3 — Sprint Step 1, check 1's description names the scripts comparison.

## Acceptance criteria

- [ ] AC1 — Given a fixture project whose backlog `reopen` differs from the template by one byte and whose
  `rank` is missing, when `preflight` runs without `--repair`, then it prints a `FINDING scripts` line naming
  both and changes nothing (`tests/sprint-preflight.test.sh`). Red: comparing a version string instead of bytes.
- [ ] AC2 — Given the same fixture, when `preflight --repair` runs on an accepted branch, then both files
  equal the template, are executable, and one new commit touches exactly those two paths
  (`tests/sprint-preflight.test.sh`). Red: a `git add -A` commit, or a project-owned file in it.
- [ ] AC3 — Given the fixture with the shared branch carrying a backlog commit `HEAD` lacks, when
  `preflight --repair` runs, then it prints `ASK` naming both branches and copies nothing
  (`tests/sprint-preflight.test.sh`). Red: the branch check removed.
- [ ] AC4 — Given the suite, when `for t in tests/*.test.sh; do "$t" || exit 1; done` runs, then it is green.

## QA plan

- **Specific checks:** the suite; AC1–AC3's reds applied and reverted.

## Out of scope

- A version line in the scripts (queue Step 0: compare the bytes, not a version string).
- Syncing outside a sprint; `queue` Step 0 already covers a queue session.

## Notes & decisions

- 2026-12-09 — queue: **minted.** Filed, not held: two sessions in a consuming project. Amend-first: 0246
  (done) built preflight's report; no open row extends it.
- 2026-12-09 — queue: **`next: develop`** — a script change with a right answer; the re-copy rule is
  queue Step 0's, reused.
- 2026-12-11 — develop 7483: **built in 9d65e29, fixture tightened in 331cad7.** `preflight` gains
  `scripts_check`, run only in the consuming-project branch (beside the two `SKIPPED` install lines):
  every executable in the install's `skills/queue/templates/` plus `item.md`, `cmp` against
  `.tickets/<name>`, one `FINDING scripts … differs: <names>; missing: <names>` line or one saying all
  match; no `.tickets` at all is `FINDING scripts no .tickets directory …` + `OK`, so 0246 AC9's
  "two SKIPPED, no ASK" holds. Accepted branch → `REPAIR re-copy …`, and `--repair` runs `sync_scripts`
  (cp, `chmod +x` where the template is, `git add -- <paths> && git commit -- <paths>`); refused
  (detached, or `refs/heads/<shared>`/`refs/remotes/origin/<shared>` carrying backlog commits HEAD
  lacks — `claim`'s own test) → `ASK` naming the current and shared branches, nothing copied.
  Project-owned files are not in the list at all, so FR2's never-touch is structural.
  **Mutations, run:** M1 `cmp` → `false` reds AC1/AC2; M2 commit as `git add -A && git commit` reds
  AC2's two path checks; M3 branch test → `false` reds all three AC3 checks; M4 chmod removed survived
  at 9d65e29 (`cp` keeps an existing file's mode and `rank` was new, so the mode came from the
  source) — fixed by dropping `reopen`'s `+x` in the fixture (331cad7), after which M4 reds "both are
  executable". All restored; 76/0.
  **Falsified check, re-anchored:** 0246 AC5's in-progress case asserted `main unchanged`; its fixture
  backlog holds only `QUEUE.md`, so `--repair` now commits a scripts re-sync on main there, which FR2
  permits (gated on the branch check alone). The check now asserts what it meant: main was not
  fast-forwarded (`! merge-base --is-ancestor origin/main main`).
  **Left as written, for verify to weigh:** FR1 is bytes only, so a mode-only drift (same bytes, no
  `+x`) is not reported; and the re-copy overwrites an uncommitted local edit to a backlog script, the
  same as `queue` Step 0's (the templates are the source). Suite green at 9d65e29, clean tree.
