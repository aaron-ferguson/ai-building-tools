---
id: "0272"
title: Stop handoff counting a gate's other claim commits as the first ticket's undeclared scope
type: bug
next:
status: done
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
claimed_by:
claimed_at:
touches:
slice:
ac_digest: AC1=f92f60d6 AC2=41152f5e AC3=7dd74d21
closed: 2026-12-11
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

- [x] AC1 — Given a fixture gate where rows A and B are claimed in turn and A's work commit touches only
  A's declared path, when `./handoff A <token> verify` runs, then its scope line reads that `touches:` and
  the commits agree (`tests/handoff.test.sh`). Red: the current `$bookkeeping` rule — it names B's item file.
- [x] AC2 — Given the same fixture plus an undeclared `src/z.js` in A's work commit, when it hands off,
  then `src/z.js` is named undeclared (`tests/handoff.test.sh`). Red: excluding every path in the window.
- [x] AC3 — Given the suite, when `for t in tests/*.test.sh; do "$t" || exit 1; done` runs, then it is green.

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
- 2026-12-11 — verify (e8db): **PASS.** All three ACs re-checked from this pass's own runs and
  mutations (below). One published non-gap: a mutation excluding *every* path of a scripted commit
  (not only its backlog-directory paths) stays green — FR2's "other paths of a scripted commit are
  still compared" has no behavioural guard. AC2's named outcome is an undeclared path in A's
  hand-written work commit, which that mutation leaves named, so it is not an AC gap; left uncovered.

## QA evidence

Conventions: ../ai-building-conventions
Level: `unit` (frontmatter; the QA plan names no other). Command, as configured `commands.unit_by_file`
form for attribution: `for t in tests/*.test.sh; do "$t" || true; done`
Copy executed: the repo template `skills/queue/templates/handoff` (copied into each fixture by
`tests/handoff.test.sh`); installed `.tickets/handoff` and `.tickets/close` are byte-identical to
their templates. Tree at Step 2: clean. `./next --ac-digest 0272 --check`: `0272: ac_digest matches`.

Clause table:

| AC | Clause | Kind | Guard |
|---|---|---|---|
| AC1 | rows A and B are claimed in turn | Given | `gate_fixture` commits `Claim 9721 [tok0]` then `Claim 9722 [tok0]` |
| AC1 | A's work commit touches only A's declared path | Given | fixture `Build 9721` edits only `src/a.js`, declared |
| AC1 | `./handoff A <token> verify` runs | predicate | `run_handoff 9721 tok0 verify` |
| AC1 | scope line reads that `touches:` and the commits agree | outcome | assert "touches: and the commits agree" |
| AC2 | same fixture plus undeclared `src/z.js` in A's work commit | Given | `src/z.js` added in `Build 9721` |
| AC2 | it hands off | predicate | same |
| AC2 | `src/z.js` is named undeclared | outcome | assert "names src/z.js as undeclared" |
| AC3 | the suite is green | outcome | whole-suite run |

| Check | How | Result |
|---|---|---|
| AC1 | `tests/handoff.test.sh` 0272 AC1 block; mutation M1 (`return 1` at the head of `scripted_subject` in `skills/queue/templates/handoff` = the old `$bookkeeping`-only rule) | M1: `FAIL — touches: and the commits agree`, `FAIL — B's item file is not named`, `302 passed, 4 failed`. Restored by path; control `306 passed, 0 failed` |
| AC2 | `tests/handoff.test.sh` 0272 AC2 block; mutation M2 (replace the per-path `case "$scripted"…` line with `continue` = exclude every path in the window) | M2: `FAIL — names src/z.js as undeclared` among others. Restored; control green |
| AC3 | whole suite, 52 files | 52 tallies, every one `0 failed` (e.g. `tests/handoff.test.sh`: `306 passed, 0 failed`; `tests/declared-copies.test.sh`: `declared-copies: 26 passed, 0 failed`) |
| FR2 nuance (not an AC) | M3: `in_backlog` returns 0 always (every path of a scripted commit excluded) | `306 passed, 0 failed` — unguarded, published, not a gap under AC2's wording |
| NFRs | none declared; always-on core pass: shell script change with a behaviour test, AI trailer on `b772f5c`, no secret, log field or egress touched | holds |

Evidence set: `skills/queue/templates/handoff`, `skills/queue/templates/close`, `.tickets/handoff`,
`.tickets/close`, `tests/handoff.test.sh`, `tests/*.test.sh`. Dirty set at Step 2: empty; at verdict:
only this pass's own scratch (removed). Intersection empty — not advisory.
