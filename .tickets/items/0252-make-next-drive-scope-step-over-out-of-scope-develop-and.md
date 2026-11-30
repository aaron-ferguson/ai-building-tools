---
id: "0252"
title: Make ./next --drive --scope step over out-of-scope develop and verify rows as it does design rows
type: bug
next:
status: done
qa_level: unit
close_by: verify
size: m
created: 2026-11-29
source: user
parent:
blocked_by: []
relates: ["0188", "0231", "0168", "0128"]
expects:
  - skills/queue/templates/next
  - .tickets/next
  - tests/next.test.sh
  - skills/sprint/SKILL.md
  - tests/sprint.test.sh
  - CHANGELOG.md
claimed_by:
claimed_at:
touches:
ac_digest: AC1=784b1b84 AC2=ddb606a7 AC3=66c510f6 AC4=d1325ede AC5=bb3f7bc3 AC6=a58fe132 AC7=9d13474a AC8=52454757
closed: 2026-11-30
---

## Problem

`./next --drive --scope <id>…` honours the confirmed scope for some stages and not others. In the
rank walk of `skills/queue/templates/next` (the `case "$rnext"` under `--drive`, as at `df13a13`), a
`design` row, a `waiting` row and a `next: queue` row the scope does not name are each stepped over
with a `NOTE … outside the confirmed scope — stepping over it`. The `develop)` and `verify)` arms have
no such check: the first takeable develop or verify row at the top of the rank is dispatched whether
the person confirmed it or not. And a develop gate formed from an in-scope lead is built by
`gate_from` over `takeable_develop`, which admits joiners the scope does not name;
`skills/sprint/SKILL.md` (*A designed ticket the confirmed scope does not name is not added to the
running gate*) has the supervisor drop them from the dispatch by hand.

`skills/sprint/SKILL.md` Step 1 says *"Work is taken in rank order within the confirmed scope"*, and
Step 2 forbids dispatching against `--drive`. So a supervisor that obeys both has no compliant path
when `--drive` names an out-of-scope row, and one routing on the exit code alone dispatches work
nobody confirmed.

**Four observations across three sprints, held in `.tickets/FINDINGS-HELD.md` and filed at the
person's request on 2026-11-29.** Verbatim:

> 2026-11-27 — **`./next --drive --scope 0242` named `DISPATCH verify 0192` after 0242 closed, rather
> than stepping over an out-of-scope row and exiting 5.** In the same call it stepped over
> out-of-scope design rows 0243 and 0244 with a NOTE, so the step-over applies to design rows and not
> to verify rows. A supervisor routing on the exit code alone would have verified an unconfirmed
> ticket instead of starting the tail (sprint run-20261127T024025Z; pointer:
> `skills/queue/templates/next`, the `--scope` handling in `--drive`).

> 2026-11-27 — **The `--scope` gap in `./next --drive` covers `develop` rows too, not only
> `verify`.** sprint run-20261127T205235Z: once closing 0192 unblocked 0240, `--drive --scope 0245
> --scope 0064 --scope 0192` printed `DISPATCH  develop 0240` (out of scope, rank above 0064). The
> person chose 0064, and the supervisor dispatched it against `--drive`, which Step 2 forbids, so the
> run had no compliant path to its own scope (pointer: `skills/queue/templates/next`, rank walk under
> `--scope`).

> 2026-11-27 — **`./next --drive --scope` names an out-of-scope `verify` row as the next dispatch
> instead of stepping over it.** sprint run-20261127T205235Z, scope 0245 and 0064: after 0245
> closed, `--drive --scope 0245 --scope 0064` printed `DISPATCH  verify 0192`, while it stepped over
> out-of-scope design rows 0243 and 0244 with a NOTE. The person added 0192 to the scope;
> unattended, the supervisor would have dispatched work nobody confirmed (pointer:
> `skills/queue/templates/next`, the `--scope` filter; `skills/sprint/SKILL.md` Step 2).

> 2026-11-29 — sprint run-20261129T153938Z (supervisor): ./next --drive --scope steps over
> out-of-scope design rows but not out-of-scope develop rows — after 0249 closed, --drive --scope
> 0246 named DISPATCH develop 0240 (rank above 0246, not in the confirmed scope), so the supervisor
> had to drop it and dispatch 0246 by hand. sprint SKILL.md says work is taken in rank order within
> the confirmed scope; --drive should apply that to develop gates too.

In run-20261129T153938Z this happened twice: develop 0240 was named on two calls when only 0246
remained in scope (the person's account, 2026-11-29).

## Functional requirements

- FR1 — In `--drive`'s rank walk, given `--scope`, a takeable `develop` row the scope does not name
  is stepped over with one `NOTE      <id> is at next: develop outside the confirmed scope —
  stepping over it` line, and the walk continues to the next row.
- FR2 — The same for a `verify` row: `NOTE      <id> is at next: verify outside the confirmed scope
  — stepping over it`, and the walk continues.
- FR3 — Given `--scope`, the develop gate `--drive` dispatches admits only rows the scope names: an
  out-of-scope row that would join the in-scope lead through a shared file is left out of the
  `DISPATCH  develop` line. With no `--scope`, gate formation is unchanged.
- FR4 — When every row the walk could dispatch is out of scope, the walk ends as it does at the end
  of a scope today: the findings gate decides (exit 5 when crossed) or the run is `COMPLETE` (exit
  3). A stepped-over out-of-scope row never produces exit 0 or an `ESCALATE`.
- FR5 — With no `--scope`, every develop and verify dispatch is byte-identical to today's.
- FR6 — The re-entry routes that run before the rank walk (`--completed …`, `--started`'s
  finish-before-start: `started_verify`, `started_leg`) are unchanged; a row the run already started
  is finished whether or not the scope names it.
- FR7 — The edit lands in `skills/queue/templates/next` and is re-copied to `.tickets/next` (queue
  Step 0's byte-compare), and `./next --help`'s `--scope` paragraph says develop and verify rows are
  stepped over too.
- FR8 — `skills/sprint/SKILL.md`'s instruction that the supervisor drops out-of-scope rows `--drive`
  adds to a gate is replaced by the statement that `--drive` leaves them out, so no step tells the
  supervisor to override `--drive`.
- FR9 — `CHANGELOG.md` `## Unreleased` gains one entry naming the behaviour change.

## Non-functional requirements

| Dimension | Requirement for this item | How it would red | Convention |
|---|---|---|---|
| Progressive delivery | A run with no `--scope` dispatches exactly as before | AC5: remove the `[ -n "$SCOPE" ]` guard and the no-scope fixture prints a NOTE or a different DISPATCH | `progressive-delivery-conventions.md` |
| Observability | Every out-of-scope row stepped over is named on its own NOTE line, so a supervisor's log shows what was not done and why | AC1/AC2: drop the `printf` and the NOTE assertion reds | `observability-conventions.md` |
| Documentation | The help text and the sprint skill describe the new step-over; the CHANGELOG names it | AC7 and AC8 are readings | `documentation-conventions.md` |

## Acceptance criteria

- [x] AC1 — Given a fixture with develop row 0001 above develop row 0002, disjoint `expects:`, when
  `./next --drive --scope 0002` runs, then it exits 0, prints a `NOTE      0001` line containing
  `outside the confirmed scope`, and prints `DISPATCH  develop 0002`. Red: remove the develop-arm
  scope check, and it prints `DISPATCH  develop 0001`. (`tests/next.test.sh`)
- [x] AC2 — Given verify row 0001 above develop row 0002, when `./next --drive --scope 0002` runs,
  then it prints a `NOTE      0001` line containing `outside the confirmed scope` and `DISPATCH
  develop 0002`, and no `DISPATCH  verify`. Red: remove the verify-arm scope check.
  (`tests/next.test.sh`)
- [x] AC3 — Given develop rows 0001 and 0002 sharing one `expects:` path, when `./next --drive --scope
  0001` runs, then the `DISPATCH  develop` line names 0001 and not 0002. Red: form the gate over the
  unfiltered `takeable_develop`. (`tests/next.test.sh`)
- [x] AC4 — Given develop row 0001 and `--scope 9999` (a confirmed id with no row, the run's scope
  finished), with the findings buffer below threshold, when `./next --drive --scope 9999` runs, then
  it exits 3 with `COMPLETE` and no `DISPATCH`; with the buffer at threshold, it exits 5. Red: let the
  develop arm dispatch 0001, which exits 0. (`tests/next.test.sh`)
- [x] AC5 — Given AC1's and AC3's fixtures, when `./next --drive` runs with no `--scope`, then AC1's
  prints `DISPATCH  develop 0001` with no `outside the confirmed scope` NOTE, and AC3's names both 0001
  and 0002. Red: apply the filter when `SCOPE` is empty. (`tests/next.test.sh`)
- [x] AC6 — Given a verify row 0001 out of scope and `--started 0001 --scope 0002`, when `--drive`
  runs, then it prints `DISPATCH  verify 0001` (finish before start). Red: apply the scope filter
  inside `started_verify`. (`tests/next.test.sh`)
- [x] AC7 — Given `.tickets/next` and `skills/queue/templates/next`, when compared byte for byte, then
  they are identical, and `./next --help`'s `--scope` paragraph names develop and verify rows. The
  comparison is `tests/backlog-scripts-installed.test.sh`'s; the help text is a reading. Red: either
  copy left behind.
- [x] AC8 — Given `skills/sprint/SKILL.md` and `CHANGELOG.md`, when read, then no step tells the
  supervisor to drop an out-of-scope row `--drive` named, the scope paragraph says `--drive` leaves
  them out, and `## Unreleased` names the change. A reading (`CLAUDE.md`, *Tests*). Red: the old
  drop instruction left in place.

## QA plan

- **Why that level:** the behaviour is `./next`'s output over fixture backlogs, which
  `tests/next.test.sh` already builds for `0188 AC7` (the design-row step-over this mirrors).
- **Specific checks:** AC1–AC6 as new cases in `tests/next.test.sh` next to `0188 AC7`, each mutation
  named on its AC applied once; the whole `tests/*.test.sh` suite, since `tests/sprint.test.sh`
  guards sprint's scope prose; AC7 and AC8 read from the files.

## Out of scope

- The re-entry routes that run before the rank walk, including 0234 AC9's out-of-scope verify bounce
  escalation, which turns on scope a person owns and stays an escalation.
- Which ids a supervisor passes as `--scope`; that is `skills/sprint/SKILL.md` Step 1's.
- `--propose`'s plan, which is drawn before a scope exists.

## QA evidence  *(written by `verify`, never by `queue` or `develop`)*

**Verdict: PASS** — 2026-11-30, verify token 6093, sprint run-20261130T062412Z. Copy executed: the repo
copy (`skills/queue/templates/next` via `tests/next.test.sh`'s `NEXT_SRC`, and `.tickets/next`); the
installed skill 0.9.53 ran this verify session only.

Conventions: ../ai-building-conventions (resolved from `.tickets/config.yml` `conventions.path`)

Command (`commands.unit_by_file`, since this session held two tickets): `for t in tests/*.test.sh; do "$t" || true; done`
— 51 files, every tally `0 failed`; `tests/next.test.sh: 873 passed, 0 failed`,
`tests/sprint.test.sh: 389 passed, 0 failed, 0 skipped`, `tests/backlog-scripts-installed.test.sh: 106 passed, 0 failed`.
`./next --ac-digest 0252 --check`: `0252: ac_digest matches`.

Tree: `git status --porcelain` empty at Step 2 and after the last check, so the dirty set is empty and
the intersection with the evidence set is empty — not advisory.

Mutations were run in a detached worktree of `HEAD` (`baf899d`), never the shared checkout, over a slice of
`tests/next.test.sh` (its lines 1–415, its `first_line` helper, and the 0252 cases): control `25 passed, 0 failed`
before and after; every mutation's diff was non-empty and was applied to `skills/queue/templates/next`, the copy the harness installs.

**Clause table**

| AC | Given | Predicate | Object / qualifier |
|---|---|---|---|
| AC1 | develop 0001 above develop 0002, disjoint `expects:` | `--drive --scope 0002` exits 0 | NOTE 0001 `outside the confirmed scope`; `DISPATCH  develop 0002` |
| AC2 | verify 0001 above develop 0002 | `--drive --scope 0002` | NOTE 0001 `outside the confirmed scope`; `DISPATCH  develop 0002`; no `DISPATCH  verify` |
| AC3 | develop 0001, 0002 sharing one `expects:` | `--drive --scope 0001` | DISPATCH names 0001, not 0002 |
| AC4 | develop 0001, `--scope 9999`; buffer below / at threshold | exits 3 `COMPLETE`, no DISPATCH / exits 5 | — |
| AC5 | AC1's and AC3's fixtures, no `--scope` | `--drive` | `DISPATCH  develop 0001`, no NOTE; gate `0001 0002` |
| AC6 | out-of-scope verify 0001, `--started 0001 --scope 0002` | `--drive` | `DISPATCH  verify 0001` |
| AC7 | `.tickets/next` vs template; `--help` | byte-identical; `--scope` paragraph | names develop and verify rows |
| AC8 | `skills/sprint/SKILL.md`, `CHANGELOG.md` | read | no drop instruction; `--drive` leaves them out; `## Unreleased` entry |

| AC / NFR | How checked | Result |
|---|---|---|
| AC1 | `tests/next.test.sh` "0252 AC1"; mutation M1 (develop-arm scope check deleted) → slice `19 passed, 6 failed` (NOTE, `DISPATCH  develop 0002`, never 0001, and AC4's three below-threshold asserts) | PASS |
| AC2 | "0252 AC2"; M2 (verify-arm check `if false`) → `22 passed, 3 failed` (NOTE, develop 0002, no verify dispatch) | PASS |
| AC3 | "0252 AC3"; M3 (gate over unfiltered `takeable_develop`) → `24 passed, 1 failed` (the gate is 0001 alone) | PASS |
| AC4 | "0252 AC4"; M1 reds the below-threshold half (exit 3, `COMPLETE`, no DISPATCH). **The exit-5 half is not moved by the AC's own named mutation**: with the develop check deleted, `findings_gate gate` fires before the dispatch and exits 5 anyway. At the AC's altitude, M8 (end-of-walk `findings_gate complete` deleted) → `24 passed, 1 failed` ("at the threshold it exits 5"), so the half is guarded | PASS |
| AC5 | "0252 AC5" ×2; M4a (pool filter applied with `SCOPE` empty) → `24 passed, 1 failed` (gate 0001 0002); M4b (develop-arm `[ -n "$SCOPE" ]` guard removed) → `22 passed, 3 failed` | PASS |
| AC6 | "0252 AC6" three fixtures; M5 (scope filter inside `started_verify_pool`) → `23 passed, 2 failed` (below the gate); M6 (`--started` exemption dropped from verify arm) → `23 passed, 2 failed` (alone) | PASS |
| AC7 | `diff -q skills/queue/templates/next .tickets/next` → identical; `tests/backlog-scripts-installed.test.sh` 106/0; `./next --help` reads "a takeable design, develop or verify row the scope does not name is stepped over with a NOTE, a develop gate admits only rows the scope names" (a reading) | PASS |
| AC8 | Read `skills/sprint/SKILL.md` *A designed ticket the confirmed scope does not name…*: "`--drive` leaves every other row out … the `DISPATCH` line is dispatched as printed and never trimmed by hand"; `grep -niE 'drop\|trim'` over the file finds no other drop instruction. `CHANGELOG.md` `## Unreleased` carries the 0252 entry (a reading) | PASS |
| NFR Progressive delivery | M4a/M4b above red the no-scope fixtures; `progressive-delivery-conventions.md` *Deploy Is Not Release* — the change is reachable only by passing `--scope` | PASS, guarded |
| NFR Observability | M7 (develop NOTE `printf` deleted, silent `continue`) → `24 passed, 1 failed`; verify NOTE reds under M2. `observability-conventions.md` *Structured Logs* — each NOTE names the entity id and the reason | PASS, guarded |
| NFR Documentation | AC7/AC8 readings; `documentation-conventions.md` | PASS, unguarded (readings) |
| Newly reachable | A develop/verify row is now skipped under `--scope`; a started row is still finished (AC6), and an emptied scope ends at `COMPLETE`/exit 5, never exit 0 (AC4). No destructive path opened | — |
| Always-on (`CONVENTIONS_CORE.md`) | TDD cases present; no secrets, PII or egress; commits carry the trailer | PASS |

## Notes & decisions

- **2026-11-29 (queue) — filed at the person's request** after sprint run-20261129T153938Z, from four
  held observations across three runs (`.tickets/FINDINGS-HELD.md`), which satisfies the held-findings
  policy (`CLAUDE.md`, *Where toolkit work comes from*: "or the user asks"). The four held entries are
  quoted verbatim in the Problem and removed from the held file in the commit after this capture.
- **Amend-first test applied:** no open ticket's outcome is `--drive`'s scope filter; 0188 (the
  design-row step-over) and 0231 (waiting rows) are closed. Minted.
- **Routing: `develop`.** No surface and no open decision: the rule is already stated (sprint Step 1,
  *"Work is taken in rank order within the confirmed scope"*) and already implemented for design,
  waiting and queue rows; this extends it to the two arms that lack it.
- **FR6 is a judgement, recorded so a reviewer can overturn it:** a row the run already started is
  finished even if the scope does not name it, because 0131's finish-before-start promise is the
  stronger rule and `--started` is the supervisor's own record of what this run opened.
- **2026-11-30 (develop, token 3e4e, sprint run-20261130T062412Z) — built** in `c7f3bf4` (code,
  tests), `e5e7308` (AC6 fixtures), `95f7229` (sprint prose, CHANGELOG).
  - **Where the checks sit.** The verify arm steps over an out-of-scope row unless `--started` names
    it; the develop arm's check comes AFTER `started_verify` and `started_leg`, so an out-of-scope
    develop lead still triggers finish-before-start (FR6). The gate's pool is `takeable_develop`
    filtered to `$SCOPE` only when `--scope` is given (FR3/FR5).
  - **A `set -e` trap met on the way:** `$(for … do contains_word … && printf …; done)` exits 1
    when the last id is out of scope, which killed `--drive` silently (empty output, exit 1). Written
    as `if …; then printf; fi` instead.
  - **AC4's exit-5 half prints `DISPATCH  retro, then queue`**, which is the tail rather than a
    dispatch of the out-of-scope row, so that half asserts no `DISPATCH  develop` and exit 5.
  - **AC6 needed three fixtures, not one, to make each route's mutation red** (run, not reasoned).
    With verify 0001 ranked above the in-scope develop row the verify arm reaches it first, so
    AC6's named mutation (scope filter inside `started_verify`) stayed green. Added: 0001 alone
    (only the verify-arm `--started` exemption finishes it) and 0001 ranked below develop 0002 (only
    `started_verify` finishes it).
  - **Mutations, each run once against the committed file over the 0252 cases** (scratch slice of
    `tests/next.test.sh`, control 25/0):

    | Mutation | AC | Result |
    |---|---|---|
    | develop-arm scope check removed | AC1, AC4 | red (6) |
    | verify-arm scope check removed | AC2 | red (3) |
    | gate formed over unfiltered `takeable_develop` | AC3 | red (1) |
    | `--started` exemption dropped from the verify arm | AC6 | red (2) |
    | scope filter inside `started_verify_pool` | AC6 | red (2) |
    | pool filter applied with `SCOPE` empty | AC5 | red (1) |
    | develop-arm check moved above `started_verify` (silent `continue`) | — | red on AC1's NOTE only; no fixture has an out-of-scope develop lead with a started verify row below it |

  - **AC7/AC8 (readings):** `.tickets/next` is a byte copy of the template; `--help`'s `--scope`
    paragraph names design, develop and verify rows; `skills/sprint/SKILL.md`'s *A designed ticket
    the confirmed scope does not name…* paragraph now says `--drive` leaves them out and the
    `DISPATCH` line is never trimmed by hand; `CHANGELOG.md` `## Unreleased` has the entry.
