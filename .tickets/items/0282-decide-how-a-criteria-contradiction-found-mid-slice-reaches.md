---
id: "0282"
title: Decide how a criteria contradiction found mid-slice reaches queue without re-dispatching develop
type: bug
next: verify
status: in-progress
qa_level: unit
close_by: verify
qa_manual:
size: m
created: 2026-12-22
source: agent
parent:
blocked_by: []
relates: ["0274", "0231", "0234"]
expects:
  - skills/queue/templates/handoff
  - .tickets/handoff
  - skills/queue/templates/item.md
  - .tickets/item.md
  - skills/verify/SKILL.md
  - skills/develop/SKILL.md
  - skills/sprint/SKILL.md
  - tests/handoff.test.sh
claimed_by: "3479"
claimed_at: 2026-12-26T14:47:56Z
touches:
ac_digest: AC1=dbb99ddc AC2=a363d479 AC3=ae790e4f AC4=49679298 AC5=e7e3cf17 AC6=8a668160
---

## Problem

Two entries parked in this buffer from one consuming project's sprint (Traitors-and-Allies 0087),
verbatim:

- 2026-12-19: "verify, a sliced ticket's leg: the leg's ACs passed, but an AC the NEXT slice owns
  contradicts a passed one (the 0087 AC1/AC2 case parked above). handoff has no verify->queue --slice
  route, only verify->develop --slice, so the pass goes to develop with a note that its first act is a
  queue hand-off naming the AC. Either add the route, or have verify Step 5 name this case."
- 2026-12-22 (second half): "a develop or verify outcome whose escalation says one AC contradicts
  another (0087 AC1 vs AC2) leaves the row at next: develop, so --drive re-dispatches develop into the
  contradiction; with the verify->queue --slice route missing (entry of 2026-12-19 above) these are
  one routing gap."

Still true at filing (2026-12-22): `skills/queue/templates/handoff` accepts `--slice` only on
`develop->develop|develop->verify|verify->develop` (~863–869). A verify pass that must both tick the
leg it passed and send the contract to `queue` cannot do both in one hand-off. The row lands at
`next: develop`, and `--drive` reads it as buildable.

## Functional requirements

- FR1 — **`handoff` takes `verify -> queue --slice S<n>`**: the leg passed, and a later slice's
  criteria are wrong. In one locked commit it ticks the leg, sets `slice: S<n>`, and leaves the row at
  `next: queue`, `status: ready` with the claim released. It obeys every refusal `verify -> develop
  --slice` has: S<n> is the slice verify was handed, no `unspecified` slice in the leg, no dirty
  `touches:` path. The header comment, the usage text and the wrong-transition refusal name it.
- FR2 — **It refuses the closing leg.** Where S<n> is the last slice, nothing later is left to be
  wrong, and ticking it would leave a ticket with every slice ticked and no close. The refusal names
  `./handoff <id> <token> queue` with no `--slice`, the stale-contract hand-off, and changes nothing.
- FR3 — **`./next` does not change.** `--drive --completed verify:<id>` already dispatches `queue` on
  an in-scope row at `next: queue / ready`, and escalates (exit 4) on one outside a confirmed scope;
  neither dispatches develop. After the repair, `--completed queue:<id>` dispatches the next leg.
- FR4 — **The prose names the case where the session meets it.**
  - `skills/verify/SKILL.md`, the sliced-ticket paragraph and Step 5's hand-back commands: a passed leg
    whose later slice's criteria contradict it goes to `queue --slice S<n>`, after a *Notes &
    decisions* entry naming both `ACn`, why they cannot both hold, and the proposed text; reported as
    `pass` with `next: queue`. A leg that did not pass still hands back without `--slice`.
  - `skills/develop/SKILL.md`, *Only the author changes a criterion*: on a sliced ticket, a session
    that has built an AC-discharging slice before finding a later slice's criterion wrong records the
    same entry and ends the leg to `verify --slice S<n>`; verify checks the leg and sends the row on
    to `queue`. With nothing built this leg, `./handoff <id> <token> queue` stands as today.
  - `skills/sprint/SKILL.md`, the sliced-ticket paragraph: a `pass` with `next: queue` sends a `queue`
    repair, then the next leg.
  - `skills/queue/templates/item.md`, `## Progress`: the leg bullet names the route, and *Ticked slices
    are history* says a repair that changes an AC a ticked slice named moves that AC to the first
    unticked slice where its new text becomes true, and leaves the tick alone.

## Acceptance criteria

- [ ] AC1 — Given a fixture sliced ticket claimed at `next: verify`, `slice: S2`, with S1–S3 unticked, when `handoff <id> <token> queue --slice S2` runs, then it exits 0, S1 and S2 are ticked and S3 is not, `slice:` reads S2, the claim is empty, the item and the row read `queue` / `ready`, and `./next --drive --completed verify:<id> --scope <id>` prints `DISPATCH  queue <id>` and no `DISPATCH  develop` (`tests/handoff.test.sh`).
- [ ] AC2 — Given the same fixture with `slice: S3`, its last slice, when `handoff <id> <token> queue --slice S3` runs, then it exits non-zero, its message names `./handoff <id> <token> queue` without `--slice`, and the item and the row are byte-identical (`tests/handoff.test.sh`).
- [ ] AC3 — Given the AC1 fixture, when `handoff … queue --slice` names a slice other than `slice:`, or a path in `touches:` is dirty, then each exits non-zero naming the handed slice or the dirty path, and the item and the row are byte-identical (`tests/handoff.test.sh`).
- [ ] AC4 — Given the AC1 result claimed by a queue session, when `handoff <id> <token> develop` runs and then `./next --drive --completed queue:<id> --scope <id>`, then S1 and S2 are still ticked and it prints `DISPATCH  develop <id>` (`tests/handoff.test.sh`).
- [ ] AC5 — Given the four prose files FR4 names, when `verify` reads them, then each states what FR4 gives it. Read, not grepped (`CLAUDE.md`, *Tests*).
- [ ] AC6 — Given the full `tests/*.test.sh` suite, then every file exits 0, and no existing case in `tests/handoff.test.sh` or `tests/next.test.sh` was edited to pass.

## QA plan

- **Why that level:** scripts over a fixture backlog.
- **Specific checks:** AC1–AC4 seen red before the change (today the route is refused, so all four
  fixtures red on it; AC2 and AC3 red on their message, not on the exit code); the full suite.
- **Watch for:** the installed `.tickets/handoff` and `.tickets/item.md` are re-synced from the
  templates in the same change, and `tests/skill-size.test.sh` bounds each skill file's growth.

## Out of scope

- 0274's findings-gate ordering, which the 2026-12-22 entry's first half recurred on (absorbed
  there).
- The epic shape, where a slice is a child ticket (0243). `handoff` refuses `--slice` there, and a
  verify that finds a sibling child's criteria wrong has no scripted route to that sibling. No entry
  reports it, so it is not specified here.
- A `develop -> queue --slice` route for a leg of AC-less slices. No entry reports it; today that leg
  ends `develop --slice`, and the next develop session hands the row to `queue`.

## Notes & decisions

- 2026-12-26 — design (3d09): **decided: add the `verify -> queue --slice S<n>` route to `handoff`.**
  - **Why:** the row's `next:` then says what is true, and the routing already exists. Observed on a
    scratch copy with only the transition added to the route table: the hand-off ticked S1 and S2 of
    three, `--drive --completed verify:<id> --scope <id>` printed `DISPATCH  queue <id>` with
    `skills/queue/templates/next` untouched, and after a queue hand-off to develop the next leg was
    dispatched. Without the change the hand-off is refused.
  - **Rejected: pass to develop and leave a marker `--drive` reads.** `next: develop` would be false,
    so every reader (`./next develop`, `./claim`, a person driving by hand) would need the marker too,
    and something would have to clear it. It wins only if the route table could not change.
  - **Rejected: today's workaround**, a develop session whose first act is a queue hand-off. It pays
    for a whole session to move one field.
  - **Cost accepted:** a fourth `--slice` transition in 0231's table, and a slice stays ticked while a
    criterion it discharged may be rewritten. The closing verify checks every AC, so that rewrite is
    still caught; FR4 says where the changed AC goes.
  - **Found by the spike:** the one-line change also accepts the closing leg and leaves every slice
    ticked with no close, hence FR2.
  - **Criteria:** AC1 kept and made exact (its fixture's leg now ends at S2, and `--drive` takes
    `--scope`, without which the row escalates rather than dispatches). AC2–AC6 are new. The old FR1
    is FR1; the old FR2 is met by FR3 with no code. `expects:` drops `next` and gains the prose files
    and the two installed copies. `qa_level` and `close_by` re-read and unchanged.

- 2026-12-22 — queue (Traitors-and-Allies findings gate after retro 62b942ea): filed from two
  consuming-project entries, clustered because the second calls them one routing gap. Amend-first
  test: 0274 holds the gate's ordering only, and 0234 (done) added the verify-bounce re-dispatch this
  extends. Routed `design`: which of two route shapes is a decision that changes 0231's route table.
  Ranked below the slice-refusal ticket filed the same day: it recurred once against that one's
  certain cost on every omitted flag.

- 2026-12-26 — develop (d49f): **built.** Tests `3d0adf6e`, script `eb606548`, prose `2018d460`.
  - **Red first (run):** the new cases gave 19 reds on the unchanged script, AC2 and AC3 on their
    message rather than on the exit code, as the QA plan expected.
  - **Refusal order is deliberate:** the handed-slice check runs before the closing-leg check, so
    `--slice S3` over `slice: S2` names the handed slice (AC3), not the last one (AC2).
  - **Closing leg means the last slice line by position**, whether or not it is ticked.
  - **Not changed, as FR3 asks:** `skills/queue/templates/next`. `verify -> develop --slice` on the
    closing leg still ticks every slice; that is design's parked finding of today, not this ticket.
  - **Mutations, all run** against `tests/handoff.test.sh` in scratch trees, control 346 passed, 0
    failed. Reds: route removed 18; closing leg allowed 5; closing message adding `--slice` 1;
    handed-slice check off for queue 7; no tick on queue 4; dirty check off for queue 3; unspecified
    check off for queue 3; refusal text without the route 1.
  - **AC5 is a reading**, so no guard was written for the prose (`CLAUDE.md`, *Tests*). The sites:
    `skills/verify/SKILL.md` Step 5 (sliced paragraph, command block, stale-contract branch),
    `skills/develop/SKILL.md` *Only the author changes a criterion*, `skills/sprint/SKILL.md`
    sliced paragraph, `skills/queue/templates/item.md` `## Progress`.
  - **Suite (run at `2018d460`, clean tree):** `files 53, red 0, cases passed 5579`. The diff to
    `tests/` is additions only, in `tests/handoff.test.sh`; `tests/next.test.sh` is untouched.
  - **Release note:** none written here; it is verify's, through `./close --note`.

## QA evidence

**PASS** — 2026-12-26, verify (3479), at `8ceaba79` (code `eb606548`, prose `2018d460`).

Conventions: ../ai-building-conventions

- Commands run: `.tickets/runs/suite.sh . .tickets/runs/v0282/suite 2` (every `tests/*.test.sh`, one
  log per file, the `commands.unit` set without its fail-fast): `files 53, red 0, cases passed 5579`.
- `./next --ac-digest 0282 --check`: `0282: ac_digest matches`.
- Tree clean before the suite and after the last check, so not advisory.
- The repo copy is what was verified. The installed 0.9.66 `handoff` and `verify` predate this change.
- Mutations ran in separate copies of `HEAD`, each on `skills/queue/templates/{handoff,next}`, the copy
  `tests/handoff.test.sh` runs. Control: `346 passed, 0 failed`.

| Row | How checked | Result |
|---|---|---|
| AC1 | `tests/handoff.test.sh` 0282 AC1. Reds: script before the change 10 in this case; ticking slices past the leg (S3); ticking only S2 (S1); wrong `slice:`; `next` printing develop for the queue dispatch (both `--drive` assertions) | pass |
| AC2 | 0282 AC2. Reds: closing-leg check off 5; `-lt` to `-le` 5; message naming `--slice` 1. Refusing the slice before the last too reds AC1, so the check stops only the last | pass |
| AC3 | 0282 AC3, S1 and S3 over `slice: S2`, and a dirty `src/one.ts`. Reds: handed-slice check off for queue 7; dirty check off for queue 3 | pass |
| AC4 | 0282 AC4. Reds: a plain hand-off that unticks slices (S1, S2); `next` not dispatching develop | pass |
| AC5 | Read against FR4: `skills/verify/SKILL.md` (sliced paragraph, command block, stale-contract branch), `skills/develop/SKILL.md` *Only the author changes a criterion*, `skills/sprint/SKILL.md` sliced paragraph, `skills/queue/templates/item.md` `## Progress`. Each states what FR4 gives it | pass |
| AC6 | Suite above; `git diff --numstat bee9d3b4 HEAD -- tests` is `76 0 tests/handoff.test.sh`, so no existing case was edited and `tests/next.test.sh` is untouched | pass |
| FR1 | An `unspecified` slice in the leg refuses (check off for queue: 3 red); header, usage and wrong-transition refusal read and name the route | pass |
| FR3 | `skills/queue/templates/next` has no diff. Probe on the AC1 result: `--drive --completed verify:0909` with another scope, and with none, printed `ESCALATE` at exit 4 and no develop dispatch. No 0282 case guards this | pass, unguarded here |
| NFRs | The ticket declares none. The diff adds no log field, egress, auth or UI, so none is missing. Always-on rules: refusals are loud and precede any write; installed copies are byte-identical to the templates | pass |

Clause table: AC1 Given (S1–S3 unticked, `slice: S2`), exit 0, S1 and S2 ticked, S3 not, `slice:`, claim,
item, row, queue dispatched, develop not; AC2 Given (last slice), exit, message, item and row unchanged;
AC3 other slice (two values), dirty path, each exit, name and unchanged; AC4 Given (claimed by queue),
S1 and S2 kept, develop dispatched. Every clause has an assertion; none stayed green under its mutation.
