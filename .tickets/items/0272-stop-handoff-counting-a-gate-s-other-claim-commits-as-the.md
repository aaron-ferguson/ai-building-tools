---
id: "0272"
title: Stop handoff counting a gate's other claim commits as the first ticket's undeclared scope
type: bug
next: develop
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
  - skills/queue/templates/handoff
  - tests/handoff.test.sh
claimed_by: "37a6"
claimed_at: 2026-12-11T06:08:08Z
touches:
  - skills/queue/templates/handoff
  - skills/queue/templates/close
  - .tickets/handoff
  - .tickets/close
  - tests/handoff.test.sh
  - CHANGELOG.md
slice:
ac_digest: AC1=f92f60d6 AC2=41152f5e AC3=7dd74d21
---

## Problem

Develop gate 0074/0071 in a consuming project, 2026-12-02, from the retro hand-off `.tickets/runs/retro-to-queue-2026-12-09.md` in Traitors-and-Allies (sprint run-20261202T013757Z) (U3):

> In a multi-row develop gate, `./handoff <first id>` printed
> `scope: touched but undeclared: .tickets/items/<second id>-*.md`: the second row's claim commit,
> made before the first hand-off as the gate rule asks. A note, not a refusal, but it reads as a
> scope slip that did not happen.

`skills/queue/templates/handoff` skips only `$bookkeeping` paths when listing undeclared ones.

## Functional requirements

- FR1 — `handoff`'s scope note excludes every backlog-directory path changed by a commit that is itself a
  backlog script's commit (a claim, hand-off, capture or other scripted write) since the claim, so another
  row's claim in the same gate is not reported against this one.
- FR2 — A source path changed in the same window is still reported as today.

## Acceptance criteria

- [ ] AC1 — Given a fixture gate where rows A and B are claimed in turn and A's work commit touches only
  A's declared path, when `./handoff A <token> verify` runs, then its scope line reads that `touches:` and
  the commits agree (`tests/handoff.test.sh`). Red: the current `$bookkeeping` rule — it names B's item file.
- [ ] AC2 — Given the same fixture plus an undeclared `src/z.js` in A's work commit, when it hands off,
  then `src/z.js` is named undeclared (`tests/handoff.test.sh`). Red: excluding every path in the window.
- [ ] AC3 — Given the suite, when `for t in tests/*.test.sh; do "$t" || exit 1; done` runs, then it is green.

## QA plan

- **Specific checks:** the suite; AC1 and AC2's reds.

## Out of scope

- Making the scope note a gate.

## Notes & decisions

- 2026-12-09 — queue: **minted.** Filed, not held: observed in a consuming project. Amend-first: no open
  row names `handoff`'s scope note. **`next: develop`** — a script fix with a right answer; `size: s`.
- 2026-12-11 — develop (37a6): **built in `b772f5c`.** `scope_note` now recognises a backlog script's
  commit by the subject each script writes (`Claim`, `Re-scope`, `Hand off`, `Close`, `Resume`, `Reopen`,
  `Rank`, `Withdraw`, `Capture`, `Split`, `Restamp`, `Park finding`, `Drain finding`) and leaves that
  commit's backlog-directory paths out; its other paths, and every path of a hand-written commit, are
  still compared (FR2). The block is a declared copy, so `skills/queue/templates/close` carries the same
  change (`tests/declared-copies.test.sh` green), and the installed `.tickets/{handoff,close}` were
  synced to the templates. Mutations, **run** against `skills/queue/templates/handoff` (the file the test
  copies into its fixture): the old rule (no exclusion) reds AC1 at "touches: and the commits agree";
  excluding every path in the window reds AC2 at "names src/z.js as undeclared". Whole suite green.
  `CHANGELOG.md` was declared in `touches:` but not written: per its header, `verify` writes the entry
  through `./close --note`.
