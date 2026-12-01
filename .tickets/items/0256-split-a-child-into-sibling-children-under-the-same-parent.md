---
id: "0256"
title: Split a child into sibling children under the same parent, never a grandchild, and let a sprint route to queue to do it
type: feature
next:
status: done
qa_level: unit
close_by: verify
size: l
created: 2026-11-29
source: user
parent:
blocked_by: []
relates: ["0243", "0128", "0240", "0253", "0254", "0255", "0234"]
expects:
  - skills/queue/templates/capture
  - .tickets/capture
  - tests/capture.test.sh
  - skills/queue/templates/next  # transient: AC12/AC13 mutation only, restored
  - tests/skill-size.test.sh
  - .tickets/next
  - tests/next.test.sh
  - skills/queue/templates/item.md
  - .tickets/item.md
  - skills/queue/SKILL.md
  - skills/develop/SKILL.md
  - skills/design/SKILL.md
  - skills/sprint/SKILL.md
  - tests/sprint.test.sh
  - CHANGELOG.md
claimed_by:
claimed_at:
touches:
ac_digest: AC1=8cb61941 AC2=c8ed870b AC3=1a6a0928 AC4=238e6af1 AC5=4ad47cc8 AC6=2b39692f AC7=58dbb3c6 AC8=79970de2 AC9=984ea79b AC10=cdc43071 AC11=5812e265 AC12=c7eed5d5 AC13=43557752 AC14=a02d784f AC15=7bd6b236 AC16=99ef1d97
slice: S4
closed: 2026-12-01
---

## Problem

**The person's rule, verbatim (2026-11-29, after sprint run-20261129T153938Z):**

> "For 240, we will do all of the work for a parent ticket at once. If one of the children needs to
> be split, then it's just two different children under the same parent that reference each other.
> The sprint skill should be able to be between sprint and queue. It should be fairly easy to order
> them in a way that we preserve context, have the right pointers in place, and get everything done.
> Everything should happen within the same sprint anyway, so we should split the ticket and then
> just be intentional about where we put the pieces."

The backlog holds two levels, an outcome and its slices (`templates/item.md`, `parent:`; 0243).
**The scripts handle a child that needs splitting by refusing.** `./capture --split <id>` refuses an
item with a `parent:` (`skills/queue/templates/capture`, the `--split` header: *"one with a
`parent:` (two levels)"*). 0243's migration left 0240 unsplit for that reason (`.tickets/items/0243-*.md`,
*Migration (FR27)*: *"0240 was not split. It has `parent: "0128"` … `--split` refuses it under the
two-level cap"*). So a child that outgrows one session has no scripted path: it either stays a
child holding its own slices, a third level in all but name, or someone restructures it by hand.

**Doing it by hand took five commits and three by-hand writes**, on 2026-11-29, for 0240:

- `7c9be43`: a one-row `Edit` of `QUEUE.md` under a by-hand lock to give 0128 a row, a by-hand
  `## Progress` for 0128, and a by-hand rewrite of 0240 down to its first slice with its digest
  copied across;
- `a237af6`, `e7d26bd`, `3ac4266`: one `./capture` per new sibling, from drafts assembled by a
  throwaway script that renumbered FRs and ACs.

**A second gap surfaced on the way.** 0128 was a legacy project parent: no `QUEUE.md` row, closed
children ranked in the old shape. `./next` reaches a child only through a ranked epic's `## Progress`
(`skills/queue/templates/next`, `all_ids` reads rows and `scope_compute` reads Progress from them).
So a `./capture` with `parent:` naming a rowless parent writes the Progress line, leaves the parent
without a row, and the new child is reached by nothing. And once the parent had a Progress section,
`./next --drift` reported every legacy child it did not list (`DRIFT 0041 | parent: 0128, whose
Progress does not list it`, eleven lines) until they were written in as ticked history lines.

**And a sprint cannot do this mid-run.** `--drive` dispatches a `queue` pass only as a re-entry, a
contract repair after an in-scope bounce to `next: queue` (`./next --help`, *Every RE-ENTRY is
routed*). Nothing lets a session say a ticket needs splitting, or lets the supervisor run the split
and carry on through the pieces in the same run. The person's direction is that it should, so a
parent's whole work finishes in one sprint.

## Functional requirements

- FR1 — `./capture --split <id>` on an open child (an item whose `parent:` names an epic whose
  `## Progress` lists it) with two or more unticked `## Progress` slice lines splits it into
  siblings, not grandchildren. The child keeps its id and its first unticked slice: the ACs that
  line's `discharges` names, and every FR no later slice's ACs cite. Each later slice becomes a new
  item with `parent:` set to the child's parent, holding the ACs its line names and the FRs only
  those ACs cite. AC keys keep their numbers, so each piece's `./next --ac-digest` entries are the
  child's own for those ACs, as `--split` already does for an outcome.
- FR2 — The new siblings' `S<n>` lines go into the parent's `## Progress` directly after the child's
  line, in slice order. Unticked lines after them are renumbered. Ticked lines are never renumbered or
  moved.
- FR3 — The child and every new sibling carry `relates:` naming every other piece of the split,
  added to whatever `relates:` each already held.
- FR4 — The child and every new sibling get one dated *Notes & decisions* line naming the split:
  which slice became which id, and that the child's notes before the split stay in the child. The
  child loses its `## Progress` section, since a slice holds no slices.
- FR5 — `--split` on a child refuses, changing nothing, where it refuses an outcome today (held,
  closed, a stamp `--check` rejects, an AC on no slice line or two), and also when the parent is held
  or the child has fewer than two unticked slice lines. The two-level refusal is kept only for an
  item whose parent's `## Progress` does not list it.
- FR6 — A rowless legacy parent is converted, not left unreachable. When `--split`, or a
  `./capture` draft with `parent:`, names a parent with no `QUEUE.md` row and no `parent:` of its
  own, the same commit gives the parent a row at the rank of its highest-ranked child that has a row.
  If no child has a row, it refuses and asks for a position. Every child already naming it is written
  into its `## Progress`: closed or withdrawn children as ticked history lines first, in id order,
  then open ones. Afterwards `./next --drift` reports no `whose Progress does not list it` line for
  that parent.
- FR7 — FR6 refuses, changing nothing, when the legacy parent has an open child other than the one
  being split that holds its own `QUEUE.md` row. It names those rows, since moving a ranked row under
  an epic is a rank decision for a person.
- FR8 — The rule is stated where the hierarchy is defined: `skills/queue/templates/item.md`'s
  `parent:` comment says that splitting a child yields sibling children under the same parent that
  reference each other, never a grandchild. `skills/queue/SKILL.md` Step 1's split row says
  `--split` works on a child too. `.tickets/item.md` is re-copied.
- FR9 — A sprint routes between itself and `queue` mid-run to split a **child** ticket and carries on
  through the pieces, so the parent's whole work is finished in the same sprint. The trigger is an
  existing hand-off and the route is the existing re-entry (FR11–FR15; decided 2026-12-01, *Notes &
  decisions*). No new `--drive` state and no new output line.
- FR11 — **The request.** `skills/develop/SKILL.md` and `skills/design/SKILL.md` each state: a session
  holding a child (an item whose `parent:` names an epic whose `## Progress` lists it) that finds the
  child is more than one leg writes the child's `## Progress` slice lines, two or more unticked, with
  every AC on exactly one line; adds one dated *Notes & decisions* line beginning `split requested:`
  and saying why; and releases with `./handoff <id> <token> queue`. It writes no other item.
- FR12 — **A parent is never split unattended.** The same two files state: a session holding an
  outcome (no `parent:`) does not request a split. It may re-split or re-order its own unticked slices
  in the file, as develop already may. Turning an outcome's slices into children, or any other change
  to what an outcome contains, is the person's: unattended, it is a `## Waiting on` brief and
  `./handoff <id> <token> <stage> waiting`, never a `split requested:` line.
- FR13 — **The split.** `skills/queue/SKILL.md` Step 1 gains a row for a ticket at `next: queue` whose
  Notes carry an unresolved `split requested:` line. On a child, queue runs `./capture --split <id>`
  with the row unheld, attended or not, since every AC is kept with its pre-split digest or the script
  refuses (AC3). It then claims the child, marks the line `resolved <date> queue <token>: split into
  <ids>`, and releases it with `./handoff <id> <token> develop`. If `--split` refuses, queue writes no
  piece by hand. It sets `status: waiting` with a `## Waiting on` brief naming the refusal, and in a
  sprint dispatch reports that in `escalation`. On an item with no `parent:`, the line is a parent split
  and gets the same waiting treatment (FR12), never `--split`.
- FR14 — **The sprint.** `skills/sprint/SKILL.md`'s escalation list (today "a ticket that needs
  splitting", about line 1028) keeps as escalations a split of an outcome, a split of an out-of-scope
  ticket, and a split `--split` refused. An in-scope child's `split requested:` hand-off is dispatched as
  a `queue` pass through the re-entry route (`./next --help`, *Every RE-ENTRY is routed*), and the
  pieces join the run through the confirmed epic's scope expansion.
- FR15 — **The route is tested, not assumed.** `tests/next.test.sh` holds fixtures proving that a
  child named only through its epic in `--scope` is dispatched to `queue` after a develop hand-off to
  `next: queue`, and that a sibling minted under that epic after the scope was named is dispatched on
  a later `--drive`.
- FR10 — `CHANGELOG.md` `## Unreleased` gains one entry per behaviour: `--split` on a child, the
  legacy-parent conversion, and (with S4) the sprint route.

## Non-functional requirements

| Dimension | Requirement for this item | How it would red | Convention |
|---|---|---|---|
| Migration / schema | A legacy parent's existing children stay reachable and drift-clean after the conversion, and no closed child's record is rewritten | AC7: skip the history lines and `--drift` prints the `does not list it` line; AC8: a closed child's file differs | `migration-conventions.md` |
| Observability | A split never loses a criterion: every stamped AC lands in exactly one piece with its pre-split digest | AC3: drop one AC from the move and the read-back refuses | `observability-conventions.md` |
| Documentation | The rule lives in the template comment and queue's Step 1, and the CHANGELOG names each behaviour | AC10 and AC11 are readings | `documentation-conventions.md` |

## Acceptance criteria

- [x] AC1 — Given a fixture epic 0010 whose `## Progress` lists child 0011, and 0011 holds `## Progress`
  lines S1 (discharges AC1) and S2 (discharges AC2), when `./capture --split 0011` runs, then it exits
  0, 0011 still exists with `parent: "0010"` and holds AC1 only, and a new item holds AC2 with
  `parent: "0010"`, not `parent: "0011"`. Red: restore the two-level refusal, and it exits non-zero.
  (`tests/capture.test.sh`)
- [x] AC2 — Given AC1's fixture with 0010's Progress reading `S1 — 0011`, `S2 — 0012`, when the split
  runs, then 0010's Progress reads `S1 — 0011`, `S2 — <new id>`, `S3 — 0012`, in that order. Red:
  append the new line at the end of the section. (`tests/capture.test.sh`)
- [x] AC3 — Given AC1's fixture, when the split runs, then `./next --ac-digest` over 0011 and the new
  item together prints the same `AC1=` and `AC2=` values 0011 printed before, and `--check` passes on
  both. Red: renumber the moved AC to its own `AC1`. (`tests/capture.test.sh`)
- [x] AC4 — Given AC1's fixture, when the split runs, then 0011's `relates:` names the new id and the
  new item's names 0011, and 0011 has no `## Progress` section. Red: skip the `relates:` write.
  (`tests/capture.test.sh`)
- [x] AC5 — Given AC1's fixture with 0011 claimed, when `--split 0011` runs, then it exits non-zero
  naming the claim, and `git status --porcelain` is empty. Red: drop the hold check.
  (`tests/capture.test.sh`)
- [x] AC6 — Given child 0011 with a single unticked slice line, when `--split 0011` runs, then it
  refuses naming the slice count. Red: accept one slice. (`tests/capture.test.sh`)
- [x] AC7 — Given a rowless legacy parent 0020 with closed child 0021, withdrawn child 0022, and open
  child 0023 holding a `QUEUE.md` row and two slice lines, when `--split 0023` runs, then `QUEUE.md`
  holds a 0020 row where 0023's row was and no 0023 row, and 0020's Progress lists 0021 and 0022
  ticked before 0023 and the new sibling. `./next --drift` prints no `does not list it` line. Red:
  skip the history lines. (`tests/capture.test.sh`)
- [x] AC8 — Given AC7's fixture, when the split runs, then the files of 0021 and 0022 are
  byte-identical to before. Red: write a Progress note into a closed child. (`tests/capture.test.sh`)
- [x] AC9 — Given AC7's fixture plus a second open child 0024 with its own row, when `--split 0023`
  runs, then it refuses naming 0024 and changes nothing. Red: convert the parent anyway.
  (`tests/capture.test.sh`)
- [x] AC10 — Given a rowless legacy parent 0030 with no child holding a row, when `./capture <draft
  with parent: "0030">` runs, then it refuses asking for a position, and no Progress line is written.
  Red: today's behaviour, a Progress line on a rowless parent. (`tests/capture.test.sh`)
- [x] AC11 — Given `skills/queue/templates/item.md`, `skills/queue/SKILL.md` and `CHANGELOG.md`, when
  read, then the `parent:` comment states the sibling rule, Step 1 says `--split` works on a child,
  and `## Unreleased` names both script behaviours. A reading (`CLAUDE.md`, *Tests*). Red: any of
  the three absent.
- [x] AC12 — Given a fixture epic 0010 whose `## Progress` lists child 0011 at `next: queue`, `status:
  ready`, unheld, with `--scope 0010` naming only the epic, when `./next --drive --scope 0010
  --completed develop:0011` runs, then it prints `DISPATCH  queue 0011`. Red: remove the epic
  expansion in `skills/queue/templates/next`'s `--scope` loop, and it does not. (`tests/next.test.sh`)
- [x] AC13 — Given AC12's epic after a split, with 0010's Progress listing 0011 ticked and a sibling
  0012 at `next: develop`, `status: ready`, unheld, and `--scope` still naming only 0010, when `./next
  --drive --scope 0010` runs, then it prints `DISPATCH  develop 0012`. Red: the same expansion removed.
  (`tests/next.test.sh`)
- [x] AC14 — Given `skills/develop/SKILL.md` and `skills/design/SKILL.md`, when read, then each states
  FR11's request on a child (Progress lines with every AC on one, a `split requested:` line, `./handoff
  … queue`) and FR12's rule that an outcome is never split unattended. A reading (`CLAUDE.md`,
  *Tests*). Red: either file lacks either rule.
- [x] AC15 — Given `skills/queue/SKILL.md`, when read, then Step 1 has FR13's row: `--split` on a
  child with a `split requested:` line, the line marked resolved, the child handed to `develop`, a
  refusal or a no-`parent:` item sent to `waiting` with a brief. A reading. Red: the row is absent, or
  it splits an outcome.
- [x] AC16 — Given `skills/sprint/SKILL.md` and `CHANGELOG.md`, when read, then the escalation list
  keeps outcome, out-of-scope and refused splits and no longer escalates an in-scope child's split,
  and `## Unreleased` names the sprint route (FR10). A reading. Red: the list unchanged, or no entry.

## Progress

**One outcome is one ticket, even across many sessions**; its slices are worked in order, each about
one develop session's work (`product-definition-conventions.md` → "Slice Vertically and Thinly").

- [x] S1 — `./capture --split` on a child yields siblings under the same parent, related and ordered (FR1–FR5) — discharges AC1, AC2, AC3, AC4, AC5, AC6
- [x] S2 — a rowless legacy parent is converted into a ranked epic, not left unreachable (FR6, FR7) — discharges AC7, AC8, AC9, AC10
- [x] S3 — the rule in the item template and queue Step 1, and the CHANGELOG (FR8, FR10) — discharges AC11
- [x] S4 — a sprint routes to `queue` mid-run to split a child ticket and carry on through the pieces (FR9, FR11–FR15, FR10's third entry) — discharges AC12, AC13, AC14, AC15, AC16

## QA plan

- **Why that level:** `./capture` and `./next` are fixture-tested shell scripts; `tests/capture.test.sh`
  already builds outcome fixtures for `--split` (0243 S4), and the child case extends them.
- **Specific checks:** AC1–AC10 in `tests/capture.test.sh`, each named mutation applied once; the whole
  `tests/*.test.sh` suite, since `tests/backlog-scripts-installed.test.sh` compares the template and
  installed copies; AC11 read from the files. S4: AC12 and AC13 in `tests/next.test.sh`, each with its
  named mutation applied once; AC14–AC16 read from the files.

## Out of scope

- Splitting an outcome (an item with no `parent:`), which `--split` already does (0243 FR26).
- Converting every legacy parent in a backlog at once; FR6 converts the one a split or capture names.
- Choosing where a split's pieces go beyond "directly after the child, in slice order". Any other
  order is a person's or `queue`'s re-rank of unticked lines.
- `--drive --scope`'s step-over for out-of-scope rows, which is 0252.
- A split-specific `NOTE` line in `--drive`. The existing re-entry NOTE calls the queue pass a
  contract repair; the queue session reads the `split requested:` line from the item, so the wording
  routes correctly and only the log reads loosely. Change it only if a run shows it misleads.
- A script-level refusal of an unattended outcome split. No backlog script can tell a sprint dispatch
  from an attended session, so FR12 is prose (`CLAUDE.md`, *Tests*).

## QA evidence  *(written by `verify`, never by `queue` or `develop`)*

**2026-12-01, verify 3aa9: leg S1–S3, PASS.** This is the leg verify, not the closing one: S4 is still `unspecified`, so no AC is ticked here (`./close` ticks them on the closing leg).

Conventions: ../ai-building-conventions
Command (`commands.unit_by_file`, so every file reports): `for t in tests/*.test.sh; do "$t" || true; done`, 51 files, none red. `tests/capture.test.sh` printed `capture: 236 passed, 0 failed`, and `tests/backlog-scripts-installed.test.sh` printed `106 passed, 0 failed`.
`./next --ac-digest 0256 --check` printed `0256: ac_digest matches`. Tree at Step 2: clean (`git status --porcelain` empty), at HEAD `4c97556`. Copy executed: the repo's template (`skills/queue/templates/capture`), which is what `tests/capture.test.sh` runs. `.tickets/capture` and `.tickets/item.md` are byte-identical to their templates.

Each mutation was applied to the committed `skills/queue/templates/capture`. Each diff was non-empty (1 line). Each run was `sh tests/capture.test.sh`, followed by a restore with `git checkout -- skills/queue/templates/capture`. Control after all of them: `capture: 236 passed, 0 failed`. Tree clean afterwards.

**Clause table** (Given / predicate / object, one row per clause; the fixture is the one the AC names in `tests/capture.test.sh`):

| AC | Clause | Mutation (what the AC claims, broken) | Result |
|---|---|---|---|
| AC1 | Given an epic whose Progress lists child 0011 holding S1, S2 | the two-level refusal is restored (`elif true`) | red: 215/21, in the AC1 to AC6 sections |
| AC1 | 0011 keeps `parent: "0010"` and AC1 only; the new item holds AC2 with `parent: "0010"`, not `"0011"` | the same mutation; also asserted directly | red (above) |
| AC2 | S2 — new id is directly after the child, and 0012 is renumbered to S3 | new lines are inserted after the section's last line | red: 230/6 (AC2, AC7) |
| AC3 | *every* AC keeps its pre-split digest; `--check` passes on both pieces (two ACs, AC1 and AC2, differing) | the moved AC is renumbered to AC1 | red: 212/24, via the split's own read-back refusal |
| AC4 | 0011's `relates:` names the new id | the child's `add_relates` is a no-op | red: 235/1 |
| AC4 | the new item's `relates:` names 0011 | the sibling's `add_relates` is a no-op | red: 235/1 |
| AC4 | 0011 has no `## Progress` | the child keeps its Progress section | red: 212/24 |
| AC5 | Given 0011 claimed: exits non-zero naming the claim, porcelain empty | the child's hold check is dropped | red: 228/8 |
| AC5 / FR5 | parent held | the parent's hold check is dropped | red: 232/4 |
| AC6 | a single unticked slice line is refused, naming the count | `-ge 2` changed to `-ge 1` | red: 232/4 |
| AC7 | Given closed 0021, withdrawn 0022 (*two* history children, differing in status) and ranked open 0023: 0020's row replaces 0023's, history lines are ticked first, and `--drift` is clean | the history lines are skipped | red: 230/6 (AC7, FR6) |
| AC8 | 0021 and 0022 are byte-identical | a line is appended to each closed child | red: 234/2 |
| AC9 | a second open ranked child 0024 makes it refuse, naming 0024, changing nothing | the FR7 check is dropped | red: 232/4 |
| AC10 | a rowless parent with no ranked child: refuses, asks for a position, writes no Progress line | legacy detection is off on the capture path (today's behaviour) | red: 228/8 (AC10, FR6) |
| AC11 | `parent:` comment, queue Step 1, two `## Unreleased` entries | reading (`CLAUDE.md`, *Tests*: no prose guard) | `skills/queue/templates/item.md:70-71` states the sibling rule; `skills/queue/SKILL.md:154` says `--split` works on a child; `CHANGELOG.md` `## Unreleased` holds the `--split` on a child entry and the legacy-parent conversion entry |

| NFR | Check | Result |
|---|---|---|
| Migration / schema | AC7 and AC8 mutations (history skipped; closed child written) | both red, so the row is guarded |
| Observability | AC3 mutation (an AC renumbered) | red, through the read-back refusal, so the row is guarded |
| Documentation | AC11 reading | holds; a reading, guarded by nothing (by design, `CLAUDE.md` *Tests*) |
| Always-on (`CONVENTIONS_CORE.md`) | diff `e838ae4..HEAD` touches only `expects:` paths; no auth, secrets, log field or egress; the commits carry the co-author trailer | holds; no privacy or security pass is triggered |

Evidence set: `skills/queue/templates/capture`, `.tickets/capture`, `tests/capture.test.sh`, `tests/backlog-scripts-installed.test.sh`, `skills/queue/templates/item.md`, `.tickets/item.md`, `skills/queue/SKILL.md`, `CHANGELOG.md`, and the whole `tests/` suite. Dirty set at Step 2: empty, so the intersection is empty and the verdict is not advisory.

**2026-12-01, verify 0d05: closing leg S4, PASS.** Every AC (AC1–AC16) checked, plus the whole suite.

Conventions: ../ai-building-conventions
Command (`commands.unit_by_file`, so every file reports): `for t in tests/*.test.sh; do "$t" || true; done`, 51 files, 51 printing `0 failed`. Among them: `tests/next.test.sh` `879 passed, 0 failed`, `tests/capture.test.sh` `capture: 236 passed, 0 failed`, `tests/sprint.test.sh` `389 passed, 0 failed, 0 skipped`, `tests/skill-size.test.sh` `45 passed, 0 failed`, `tests/backlog-scripts-installed.test.sh` `106 passed, 0 failed`.
`./next --ac-digest 0256 --check` printed `0256: ac_digest matches`. Tree at Step 2: clean, at HEAD `2b05e91` (the claim). Copy executed: the repo's templates (`skills/queue/templates/next`, `skills/queue/templates/capture`), which the tests run; the skills read for AC14–AC16 are the repo copies.

| AC | Clause | Check / mutation | Result |
|---|---|---|---|
| AC1–AC10 | as in the S1–S3 table above | `skills/queue/templates/capture`, `tests/capture.test.sh` and `skills/queue/templates/item.md` are unchanged since `4c97556` (`git diff --stat` empty), so the 3aa9 table still describes these guards; whole suite green for regression. Re-run here: AC6 (`-ge 2` → `-ge 1`) red `232 passed, 4 failed`; AC4 (the sibling-side `add_relates` on the child a no-op) red `235 passed, 1 failed`; control `236 passed, 0 failed` | pass |
| AC11 | `parent:` comment, queue Step 1, two `## Unreleased` entries | reading | still holds: `skills/queue/templates/item.md` `parent:` comment, `skills/queue/SKILL.md` Step 1 `--split` row, both `CHANGELOG.md` entries present |
| AC12 | Given epic 0010 listing child 0011 at `next: queue`, `ready`, unheld, `--scope 0010` naming only the epic; `--drive --completed develop:0011` prints `DISPATCH  queue 0011` | `tests/next.test.sh` *0256 AC12*; mutation `is_epic_id "$sc_e" \|\| continue` → `continue` in committed `skills/queue/templates/next` (diff 1 line) | red: `873 passed, 6 failed` (`exits 0 — a dispatch`, `queue on the child`, `and no escalation`) |
| AC13 | Given 0011 ticked and sibling 0012 at `develop`, `ready`, unheld, scope still only 0010; prints `DISPATCH  develop 0012` | `tests/next.test.sh` *0256 AC13*; same mutation | red in the same run (`exits 0 — a dispatch`, `develop on the new sibling`); restored by path, control `879 passed, 0 failed` |
| AC14 | develop and design each state FR11's request on a child and FR12's outcome rule | reading | holds: `skills/develop/SKILL.md` and `skills/design/SKILL.md` each carry *A child found to be more than one leg asks to be split; an outcome never does*: Progress lines with every AC on one, a `split requested:` line, `./handoff <id> <token> queue`; an outcome gets a `## Waiting on` brief and a `waiting` hand-off |
| AC15 | queue Step 1 has FR13's row | reading | holds: `skills/queue/SKILL.md` Step 1 row for an unresolved `split requested:` line: `--split` on a child, mark `resolved … split into <ids>`, hand to `develop`; a refusal or a no-`parent:` item goes `waiting` with a brief, never `--split` |
| AC16 | sprint escalation list keeps outcome, out-of-scope and refused splits, no longer escalates an in-scope child; `## Unreleased` names the route | reading | holds: `skills/sprint/SKILL.md` escalation paragraph; `CHANGELOG.md` *A sprint now splits a child mid-run and carries on through the pieces* |

| NFR | Check | Result |
|---|---|---|
| Migration / schema | AC7/AC8 guards unchanged since 3aa9's red mutations; suite green | holds, guarded |
| Observability | AC3 guard unchanged since 3aa9's red mutation; suite green | holds, guarded |
| Documentation | AC11, AC14–AC16 readings | holds; readings, guarded by nothing (by design, `CLAUDE.md` *Tests*) |
| Always-on (`CONVENTIONS_CORE.md`) | S4 commits `1eafb59`, `567b95e` touch only `expects:` paths; no auth, secrets, log field or egress; nothing newly reachable beyond the routed re-entry, and an outcome split stays a person's | holds |

**The `tests/skill-size.test.sh` red develop 2eab parked is not this build's.** At HEAD the file is green (`45 passed, 0 failed`). Reproduced: adding `(0256)` to the develop justification reds the existing 0035 FR6 stale-number check (`44 passed, 1 failed`), so the red was a drafting-time one from a pre-existing guard reading a ticket id as a byte count; the committed re-argument cites 0256 only in the `argued_at` comment. Restored by path; control green. The guard's behaviour is the parked finding's to settle, not this ticket's.

Evidence set: `skills/queue/templates/next`, `tests/next.test.sh`, `skills/queue/templates/capture`, `tests/capture.test.sh`, `tests/skill-size.test.sh`, `skills/develop/SKILL.md`, `skills/design/SKILL.md`, `skills/queue/SKILL.md`, `skills/sprint/SKILL.md`, `skills/queue/templates/item.md`, `CHANGELOG.md`, and the whole `tests/` suite. Dirty set at Step 2 and at the final capture: empty, so the intersection is empty and the verdict is not advisory.

## Notes & decisions

- **2026-11-29 (queue) — captured at the person's request**, with their words above as the source.
  The held-findings policy does not apply: the person asked for it (`CLAUDE.md`, *Where toolkit work
  comes from*).
- **Amend-first test applied.** 0243, whose outcome is the two-level hierarchy, is closed. 0128's
  outcome is the sprint's shape, and this ticket is about the backlog's. Minted as an outcome of its
  own, not a slice of 0128: two of its three script slices are `capture`'s, which every project
  runs, not only sprints.
- **Routing: `develop`.** S1–S3 have no surface and no open decision: the split's mechanics follow
  the existing outcome `--split` (0243 FR26), and the conversion is exactly what `7c9be43` did by
  hand. S4 is `unspecified` and carries the open question, so the ticket goes to `design` when S4 is
  next (`templates/item.md`, *Progress*).
- **Two judgements, recorded so they can be overturned.** (1) The child keeps its id and its first
  slice, rather than being withdrawn into new pieces, because citations to it stay true; 0240 was
  handled that way. (2) A legacy parent's other ranked open children make the conversion refuse
  (FR7) rather than moving their rows, because folding a ranked row under an epic changes the rank.
- **AC7's fixture is 0128's shape on 2026-11-29** (closed and withdrawn legacy children, one open
  ranked child), so the conversion is tested against the case that needed it.

- **2026-12-01 (develop 26aa) — S1–S3 built in one leg**: S1 `4011e78`, S2 `086d394`, S3 `f72d348` (S3 also reshapes two awk programs in `capture` to the quote form `tests/backlog-scripts-installed.test.sh` reads; no behaviour change). Whole suite green at `f72d348`, 51 files. S4 is still `unspecified`, so once verify has checked AC1–AC11 the ticket goes to `/ai-building-tools:design 0256` for the open question above.
- **Judgements this build made, recorded so they can be overturned:**
  (1) **An FR goes to a sibling only when that sibling's ACs alone cite it.** FR1 does not say where an FR goes when the kept slice and a later slice both cite it ("every FR no later slice's ACs cite" excludes it from the child, and "FRs only those ACs cite" excludes it from the sibling). It stays in the child, so no FR is dropped.
  (2) **The child keeps every ticked slice before its first unticked one.** A ticked line *after* the first unticked one is refused ("slices are worked in order"), which is a refusal FR5 does not list.
  (3) **A parent with no `QUEUE.md` row that has a `parent:` of its own is refused** (siblings under it would be reached by nothing). It is not a legacy parent under FR6, and the two-level rule covers it anyway.
  (4) **On the capture path, FR7's "other than the one being split" names nobody**, so any open child holding a row refuses the conversion. In practice the capture path converts only when a closed child still holds a row (tested as *0256 FR6*), and otherwise refuses with AC10's message.
  (5) **The conversion's child list is planned before the new item is on disk.** A sibling, or a capture's new item, names the parent too, and listing it in the conversion as well wrote its Progress line twice. The build hit this twice (once on each path) before the fix.
- **Mutations: each was run, never just reasoned about.** Each was applied to the committed template, and `tests/capture.test.sh` was run against it and then restored. AC1 (the two-level refusal restored): red. AC2 (new lines appended at the section's end): red. AC3 (moved AC renumbered to AC1): red, through the split's own read-back refusal. AC4 (`add_relates` a no-op): red. AC5 (hold check dropped): red. AC6 (`-ge 1`): red. AC7 (history lines skipped): red, through the read-back that requires every child to be listed. AC8 (a line appended to each closed child): red. AC9 (FR7 check dropped): red. AC10 (legacy detection disabled on the capture path): red. Control run after the restore: 236/236 green.
- **AC11 is a reading** (`CLAUDE.md`, *Tests*): `skills/queue/templates/item.md`'s `parent:` comment, `skills/queue/SKILL.md` Step 1's `--split` row, and the two `## Unreleased` entries in `CHANGELOG.md`. `skills/queue/SKILL.md` grew about 170 bytes, within `tests/skill-size.test.sh`'s 5000-byte margin, so the size argument was not reopened.
- **2026-12-01 (verify 3aa9) — leg S1–S3 PASS.** Every AC1–AC11 clause was re-checked, and each named mutation was re-run red (table under *QA evidence*). The leg is handed back with `--slice S3`. S4 is `unspecified`, so the next leg goes to `/ai-building-tools:design 0256` for the open question above (`./handoff` refuses a leg holding an unspecified slice).
- **2026-12-01 (develop 6e2e) — S4 not built; handed to `design`.** The next unticked slice, S4 (FR9), is marked `unspecified` and its trigger, `--drive` routing and confirmation rule are the *Open design question for S4* above. Building it here would invent the contract verify then checks against (develop Step 2: a missing decision is `design`'s), and `./handoff` refuses an `unspecified` slice. No code changed this leg. Next: `/ai-building-tools:design 0256`, in its own session.
- **2026-12-01 (design a92b): brief prepared, nothing decided.** The S4 trigger turns on what an unattended sprint may write without a person, which is an architecture and authority call. Under the unattended rule (`design` Step 3), the options and a recommendation are in `## Waiting on`, and no FR, AC or `ac_digest` was written. The *Open design question for S4* stays until a person answers.
- **2026-12-01 (design f8f8) — S4 decided: Option A, children only.** The person answered the brief
  design a92b prepared (the brief is in this file at `945599b`; this pass removed it from the row).
  Their words, verbatim: *"S4: A. As long as the details are preserved between tickets, then the
  splitting of tickets is not relevant at the business level. I don't care how tickets are split as
  long as the outcome is achieved and the outcome is the domain of the parent ticket we should make
  sure we're not splitting parent tickets without user input, but child tickets are up to the sprint
  coordinator and queue to manage."* So: develop or design requests a split on a **child** with a
  `split requested:` line and a hand-off to `queue`, `--drive` dispatches it as the existing re-entry,
  queue runs `--split` unattended, and the siblings join the run through the epic's scope expansion.
  A **parent** (outcome) split stays the person's (FR12, FR13, FR14). The person's condition,
  details preserved, is what `--split` already enforces: every AC lands in one piece with its
  pre-split digest, or the split refuses (AC3, verified red by 3aa9).
  **Rejected:** B, where every unattended split waits for a person, because it stalls the run the
  person wants finished and they said splitting a child is not a business decision. C, splitting at
  scope confirmation from `size`, because it cannot see the case that needs it (0240 outgrew its leg
  mid-build), and it has the supervisor judging a contract.
  **Accepted cost:** a child's split, including piece order and boundaries, lands unseen until the
  run ends. Undoing it is a by-hand edit.
  **Facts re-read 2026-12-01:** the re-entry arm in `skills/queue/templates/next` (about line 2388)
  dispatches `queue` for an in-scope row handed to `next: queue` after `develop` or `design`. The
  `--scope` loop (about line 1643) adds an in-scope epic's open children to the scope, and `FAMILY`
  is recomputed on each call, so a minted sibling is reached. No backlog script carries an unattended
  marker (`grep` over `capture`, `handoff`, `claim`), which is why FR12 is prose. The sprint's split
  escalation is now at `skills/sprint/SKILL.md:1028`. That file is in `expects:` of 0258, which verify
  holds, so develop should check the collision before opening it.
  **Criteria accounting:** AC1–AC11 are confirmed unchanged (S1–S3, verified). FR9 is rewritten from
  unspecified. FR11–FR15 and AC12–AC16 are added and discharged by S4. FR10's third CHANGELOG entry is
  now owed by S4 (AC16). `expects:` gains `skills/develop/SKILL.md` and `skills/design/SKILL.md`.
  `qa_level: unit` and `close_by: verify` hold: AC12 and AC13 are fixture tests, and the rest are
  readings. `size: l` holds for the whole outcome, and S4 is one leg.
- **2026-12-01 (develop 2eab) — S4 built, the closing leg.** `1eafb59` adds AC12 and AC13 to `tests/next.test.sh`. `567b95e` adds FR11 and FR12 to `skills/develop/SKILL.md` (the slice section, before *End the leg*) and to `skills/design/SKILL.md` (Step 4, after the sibling-consequence rule), FR13's row to `skills/queue/SKILL.md` Step 1, FR14 to `skills/sprint/SKILL.md`'s escalation list, and FR10's third entry to `CHANGELOG.md` `## Unreleased`. FR9 and FR15 needed no script change. The re-entry arm and the `--scope` epic expansion already route the split, as design f8f8 found, so S4 is tests plus prose. 0258, which design f8f8 flagged as holding `skills/sprint/SKILL.md`, was no longer in `QUEUE.md` at claim, and no row was in progress.
  **Mutation (run, not reasoned):** the named one for AC12 and AC13, `is_epic_id "$sc_e" || continue` changed to `continue` in the committed `skills/queue/templates/next`. Result: 873 passed, 6 failed. AC12 went red: exit 4, `ESCALATE  0011 went back to next: queue after develop — the contract is stale`. AC13 went red: exit 3, `NOTE      0012 is at next: develop outside the confirmed scope`. The file was restored with `git checkout --`, and the control run was 879/879. AC13's fixture keeps a ranked out-of-scope row 0020, so the green case also proves the scope is honoured.
  **AC14–AC16 are readings** (`CLAUDE.md`, *Tests*: no new prose guard). **Size:** develop's FR11/FR12 paragraph put `skills/develop/SKILL.md` 5793 bytes past its argued size, over the 5000 margin (it had been 14 bytes under). `tests/skill-size.test.sh` re-argues the reason (rejected on (b): a leg is usually a child, so it is on the main path) and moves `argued_at` to 56655 with it. `touches:` was widened to cover that file. Whole suite green at `567b95e`, 51 files.
- **2026-12-01 (verify 0d05) — closing leg PASS.** Every AC re-checked; the AC12/AC13 mutation re-run red and two AC1–AC10 capture mutations re-run red (table under *QA evidence*). The skill-size red develop parked was a drafting-time red from the existing 0035 FR6 guard, not present in the committed build. The CHANGELOG entry develop wrote is the note, so the close carries no `--note`.
