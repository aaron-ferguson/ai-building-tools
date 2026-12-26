---
id: "0274"
title: Hold the findings gate off while an in-scope row is re-entering queue
type: bug
next:
status: done
qa_level: unit
close_by: verify
qa_manual:
size: s
created: 2026-12-13
source: agent (consuming project, via retro)
parent:
blocked_by: []
relates: []
expects:
  - skills/queue/templates/next
  - tests/next.test.sh
claimed_by:
claimed_at:
touches:
slice:
ac_digest: AC1=716e33c8 AC2=4457f6b4 AC3=7dd74d21
closed: 2026-12-26
---

## Problem

Traitors-and-Allies sprint run-20261212T073909Z, parked 2026-12-12: after develop handed in-scope
0104 (that project's id) to `next: queue`, `./next --drive` printed `NOTE … dispatching queue to
repair the contract` and then exited `5`, dispatching the findings tail mid-scope. The repair rode on
the tail's queue sweep instead of its own in-scope dispatch. `sprint` Step 6 says the gate defers while
any `--scope` ticket is still dispatchable.

Cause, read in `skills/queue/templates/next` on 2026-12-13: the in-scope queue re-entry arm calls
`findings_gate gate` before `DISPATCH  queue <id>`, and `scope_live` counts a scope row live only at
`next:` `design|develop|verify`. A scope row at `next: queue`, `ready` — the very row about to be
dispatched — reads as finished scope, so a crossed gate fires instead of deferring.

## Functional requirements

- FR1 — A crossed findings gate defers (prints the deferral `NOTE`, dispatches the re-entry) when the
  `--completed` row is in `--scope`, was handed to `next: queue`, `ready` by verify, develop or design,
  and the queue re-entry arm would dispatch it.
- FR2 — A scope whose every row is closed, or at `next: queue` with no in-scope re-entry being
  dispatched, still fires the gate as today.

## Acceptance criteria

- [x] AC1 — Given a fixture whose buffer is over `findings_threshold`, `--scope A` and A handed by
  develop to `next: queue`, `ready`, when `./next --drive --scope A --completed develop:A` runs, then it
  prints `DISPATCH  queue A`, exits 0 and prints the deferral `NOTE` (`tests/next.test.sh`). Red:
  today's `scope_live` — it exits 5 with `DISPATCH  retro, then queue`.
- [x] AC2 — Given the same buffer and a scope whose only row is closed, when `--drive` runs, then it
  exits 5 (`tests/next.test.sh`). Red: a fix that defers unconditionally.
- [x] AC3 — Given the suite, when `for t in tests/*.test.sh; do "$t" || exit 1; done` runs, then it is
  green.

## QA plan

- **Specific checks:** AC1 and AC2's reds, run as mutations against `skills/queue/templates/next`.

## Out of scope

- Changing which stages `scope_live` counts for any site other than the queue re-entry.

## Notes & decisions

- 2026-12-13 — retro: **filed** from `.tickets/FINDINGS.md` (2026-12-12, Traitors-and-Allies sprint).
  Filed, not held: observed in a consuming project. A rule that exists (sprint Step 6) and did not fire,
  because the script disagrees with it — so the fix is the script, not more prose.
- 2026-12-15 — Absorbed by retro: recurred in a consuming project's sprint (run-20261213T080633Z, 2026-12-14) — `next --drive` printed the `NOTE … dispatching queue to repair the contract` line for an in-scope row at `next: queue, ready`, then `DISPATCH retro, then queue` with exit 5. Same shape as this row's Problem; expected exit 0 `DISPATCH queue <id>`.
- 2026-12-22 — Absorbed by queue (Traitors-and-Allies findings gate after retro 62b942ea): a third
  recurrence, run-20261218T184737Z (parked there 2026-12-19) — `--drive` printed the `dispatching
  queue to repair the contract` NOTE and `DISPATCH retro, then queue` for an in-scope row at `next:
  queue`, and the supervisor routed the repair by hand. Same cause as this row's Problem. The same
  entry's second half (a contradiction escalation leaving the row at `next: develop`) is not this
  row's; it went to the routing-gap design ticket filed the same day.
- 2026-12-26 — **built (develop `27ae`), 1df48d12.** `findings_gate` gains a third site, `reentry`,
  which the queue re-entry arm passes and which always defers; `scope_live` is unchanged, as *Out of
  scope* asks. The arm has already established what `scope_live` would ask (in scope, `ready`, about
  to be dispatched), so no second predicate was written. `.tickets/next` was re-copied from the template.
  - AC1 red, run: the new case against the unfixed template failed 12 of 12 (exit 5 for each of a
    develop, verify and design hand-off), green after. It covers all three completed stages, not only
    `develop:A`, because FR1 names all three.
  - AC2 red, run: with the deferral made unconditional (`if true`), the AC2 case and 25 other gate
    assertions fail; restored, green. The mutation ran in a throwaway copy, never in this tree.
  - AC3: all 52 suite files exit 0 at 1df48d12, 5256 passed, 0 failed.
  - An out-of-scope row at `next: queue` still escalates (0234 AC9, unchanged).

## QA evidence

**PASS**, 2026-12-26, verify `fe8e`. Checked the committed tree at 8f2f7c22, in a detached worktree.

Conventions: ../ai-building-conventions
Command: `.tickets/runs/suite.sh .tickets/runs/ver2/base .tickets/runs/ver2/suite-out 3`, which runs every `tests/*.test.sh` of `commands.unit_by_file`, three at a time. Result: `files 53, red 0, cases passed 5539`.
`./next --ac-digest 0274 --check`: `ac_digest matches`.

Clause table and mutations. Each mutant ran in its own scratch copy, over the `0168` and `0274` sections of `tests/next.test.sh` (control 34 passed, 0 failed); the whole file is green in the suite run.

| AC / clause | How it was checked | Mutation | Result |
|---|---|---|---|
| AC1 Given: buffer over the threshold, A in scope, handed to `next: queue`, `ready` | `tests/next.test.sh`, 0274 AC1, after each of develop, verify and design | the arm passes `gate`, as before the fix | red, 12 of 12 |
| AC1 prints `DISPATCH  queue A`, exits 0 | same case | same | red |
| AC1 prints the deferral `NOTE` | same case | the NOTE's wording changed | red, 5 |
| AC2 a scope whose only row is closed exits 5 | 0274 AC2 | deferral made unconditional | red, 8 |
| AC3 the suite is green | the command above | n/a | 53 files, 0 red |

- FR2, the scope row at `next: queue` that no re-entry dispatches: probed by hand with no `--completed`, with another row completed, and with `--completed queue:<id>`. Each escalates with exit 4, on code this change does not touch.
- Evidence set: `skills/queue/templates/next`, `tests/next.test.sh`. The tree was clean at the first and last capture, so the intersection is empty and the verdict is not advisory.
