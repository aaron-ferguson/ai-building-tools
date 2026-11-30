---
id: "0243"
title: Give each slice of an epic its own file, so claims, locks and revisits work per slice
type: feature
next:
status: done
qa_level: unit
close_by: verify
size: l
created: 2026-11-27
source: user
parent:
blocked_by: []
relates: ["0242", "0231", "0234", "0244"]
expects:
  - skills/queue/templates/item.md
  - skills/queue/templates/slice.md  # new — the slice-file template, if design keeps one
  - skills/queue/templates/next
  - skills/queue/templates/claim
  - skills/queue/templates/handoff
  - skills/queue/templates/close
  - skills/queue/templates/reopen
  - skills/queue/templates/capture
  - .tickets/next
  - .tickets/claim
  - .tickets/handoff
  - .tickets/close
  - .tickets/reopen
  - .tickets/capture
  - tests/next.test.sh
  - tests/claim.test.sh
  - tests/handoff.test.sh
  - tests/close.test.sh
  - tests/reopen.test.sh
  - tests/capture.test.sh
  - tests/backlog-scripts-installed.test.sh
  - references/CONCURRENCY.md
  - skills/queue/SKILL.md
  - skills/design/SKILL.md
  - skills/develop/SKILL.md
  - skills/verify/SKILL.md
  - skills/sprint/SKILL.md
  - CHANGELOG.md
claimed_by:
claimed_at:
touches:
slice: S4
ac_digest: AC1=17efa2a3 AC2=8fc3064d AC3=b068c01f AC4=5a85d7be AC5=38c21a6e AC6=11fcfb0d AC7=8c9edf6a AC8=32c3d92f AC9=4f596816 AC10=5a668450 AC11=c2ead87f AC12=bea9eaca AC13=63945aa0 AC14=5baec811
closed: 2026-11-29
---

## Outcome

In the person's words (answer 2, sprint run-20261127T024025Z, `.tickets/runs/s13-answer.md`):

> "I like having all of the context in one place, but also there's no reason we couldn't update the
> system to have a separate file per slice and then have our sessions pull in each slice file that it
> needs to be effective for its job that would also make it easier here to mark something as needing
> to be revisited because that slice would need to be revisited."

And the recommendation they approved ("Yes, go ahead with all three"):

> "Split each slice into its own file, with the epic file kept as the index (outcome, problem, NFRs,
> the slice list linking each slice file) and each slice file holding its FRs, ACs, digest, claim, QA
> evidence and notes, so claims and locks work per slice and "needs revisiting" is a slice status.
> Sessions load the epic plus the slice files their job needs."

Done means: two sessions can each hold a different slice of one epic at once, a slice can be marked
as needing revisiting without touching its siblings, and a session reads the epic index plus only the
slice files its job needs.

## Problem

The person, answer 2, verbatim:

> "We have essentially changed our build tools from focusing on traditional user stories to Epics and
> are focusing on the larger view and outcome, but because we have built it as Epics are the ticket and
> every story underneath it is part of the same file, our lock system is tricky. If something we find
> actually affects another ticket then we update that ticket and everything works smoothly, but if we
> are updating the same ticket for a different slice, that is where the complication happens."

Observed in this run on 0242, recorded in `.tickets/FINDINGS.md` and absorbed here (each entry marked
`[->0243]`):

- **2026-11-27, supervisor, at the user's request (`c9183cc`)** — "Merging an outcome into one sliced
  ticket serialises its design work behind its develop legs. 0242 absorbed 0217, 0219 and 0235 as its
  unspecified slices S5–S7. While S1's develop holds 0242's claim, a design session on those slices is
  blocked. `./claim` allows one holder per row, and `--drive` dispatches design per row, never per
  slice. When they were separate rows, design could run beside develop under the *Design beside other
  stages* rule. Per the user, designing an unspecified slice does not affect the work a running develop
  leg does on another slice, so it should be able to run in parallel."
- **2026-11-27, verify `e297`** — "A passed leg whose next slice is `unspecified` cannot go straight to
  `design`. … `./handoff` refuses `--slice` on verify → design … So verify must hand back
  `develop --slice S<n>`, and a whole develop session then exists only to forward the ticket to design.
  0242 S4 → S5 hit this."
- **2026-11-27, design `b7a4`** — "`design` Step 3's unattended rule has no correct answer when one
  ticket carries both a fact-decidable slice and an architecture slice. … The rule's only release is
  `./handoff <id> <token> design waiting`, which parks the specified S5 and S6 behind S7's answer, though
  develop could have built them meanwhile."

Cost of the shape, measured on 0242: one item file of 3,041 lines, which every stage session on any
slice reads whole, and one claim for fifteen slices.

0242 S13 (FR68, FR69) has design record a consequence for another slice of the item it holds by writing
that slice itself, and a consequence for another item in the held item's `### Sibling consequences`.
Those rules are stated against one file per ticket and must move with this change.

**Source.** Toolkit work the user asked for in sprint run-20261127T024025Z, so `CLAUDE.md`'s
held-finding rule (*Where toolkit work comes from*) does not apply: this is not a finding from this
repo's own sessions waiting for a consuming project to confirm it.

## Functional requirements

Fixed whatever the shape; design adds the rest and may sharpen these, never narrow them.

- FR1 — An epic is one file that holds the outcome, the problem, the NFRs and the ordered slice list;
  each slice line links that slice's file. Each slice file holds that slice's FRs, ACs, `ac_digest:`,
  claim, `## QA evidence` and notes.
- FR2 — A claim and the backlog lock are taken per slice: two sessions can hold two different slices of
  one epic at once, and no session writes a slice file it does not hold (`references/CONCURRENCY.md`,
  *A stage writes only the ticket it holds*, restated per slice there, not here).
- FR3 — "Needs revisiting" is a slice status, set on one slice without changing any other slice's
  state, and `./next` / `--drive` route it (to `queue` or `design`, as design decides).
- FR4 — A design session can take an unspecified slice while a develop session holds another slice of
  the same epic, and `--drive` can dispatch it beside that develop leg (the `c9183cc` finding).
- FR5 — A passed leg whose next slice is unspecified reaches `design` in one hand-off, with no develop
  session that exists only to forward it (verify `e297`'s finding).
- FR6 — A slice waiting on a person does not park its specified siblings: they stay takeable
  (design `b7a4`'s finding).
- FR7 — A session loads the epic index plus only the slice files its job names; each stage skill says
  which (`queue`, `design`, `develop`, `verify`, `sprint`).
- FR8 — 0242 S13's rules move to slice files: FR68's own-slice case and `### Sibling consequences`, and
  FR69's fold-in, name the slice file they write. `references/CONCURRENCY.md` and `skills/design/SKILL.md`
  / `skills/queue/SKILL.md` are amended to match.
- FR9 — Every script that reads or writes a sliced item (`next`, `claim`, `handoff`, `close`, `reopen`,
  `capture`) implements FR1–FR6, from `skills/queue/templates/`, byte-synced to `.tickets/` (0242 FR4).
- FR10 — Sliced items already on disk are migrated, or keep reading correctly until they are, per the
  Migration row; an unsliced ticket reads and behaves exactly as before.
- FR11 — `CHANGELOG.md` `## Unreleased` names the new layout and what a consuming project does on
  upgrade.

Added by design `5945` (Option A, 2026-11-28). In FR1–FR10, a "slice file" is the slice's own item
file: a slice is a child ticket.

**S1 — layout and readers**
- FR12 — A slice is a child ticket: its own four-digit id and item file `items/NNNN-<slug>.md`, with
  `parent: "<epic>"`. It carries its own `next:`, `status:`, claim, FRs, ACs, `ac_digest:`,
  `## QA evidence` and `## Notes & decisions`. AC numbers stay unique across the epic, so an AC keeps
  its number, and therefore its digest, when it moves between the epic and a child.
- FR13 — The epic's `## Progress` is the only record of slice order. Each line is
  `- [ ] S<n> — <child id> — <what lands>`. A child stores no ordinal, so there is no second place
  for the order to go stale (the same reasoning as `item.md`'s derived children). The epic carries
  `status: active` and an empty `next:`. It holds the outcome, the problem, the NFRs and any FR that
  several slices share, and no AC of its own.
- FR14 — The hierarchy is inverted so that only outcomes are ranked. A ticket with no `parent:` is
  an outcome. It has a `QUEUE.md` row, and it stays the same ticket in the same place when it gains
  children. A ticket with a `parent:` is a slice. It has no row, and it is reached only through its
  parent. The depth is two levels: `capture` refuses a draft whose parent itself has a parent.
  `item.md`'s `parent:` comment and `QUEUE.md`'s header say this. Their current wording (children
  ranked, the project's row leaves) is the task-oriented system the person rejected.
- FR15 — An epic's `QUEUE.md` row shows, in its Next and Status cells, the `next:`/`status:` of its
  first open child in `## Progress` order. Every script that writes a child's state rewrites that
  row in the same locked commit.
- FR16 — `./next` and `./next <stage>` take from a ranked outcome as follows. For an epic, the
  candidate is its first child in `## Progress` order that is `ready`, unclaimed, at the asked stage
  (if one was given), and not excluded by FR23. An unsliced outcome is taken exactly as today.
- FR17 — `./next --drift` reports these cases: a child whose `parent:` names an epic that does not
  list it in `## Progress`; a `## Progress` id whose item is missing or names another parent; a child
  that holds a `QUEUE.md` row; and a third level. It reports nothing on a well-formed epic.

**S2 — claim, lock and release per child**
- FR18 — `claim`, `handoff`, `close` and `reopen` act on a child by its id, exactly as on a ticket.
  The claim on one child never refuses a claim on a sibling or on the epic. Where a script writes a
  row, a child's row is its epic's (FR15).
- FR19 — Only `queue` writes an epic file (its outcome, NFRs and `## Progress`). It does so under
  `./claim <epic>`, which accepts `status: active` and holds the epic file only. A hand-off releases
  that claim, restoring `status: active` and an empty `next:`. No child's session writes the epic.
  `capture` and `close` (FR20, FR29) are the exceptions: they are scripts writing the epic under the
  lock, in the way `close` already reconciles every ticket that names a closed one in `blocked_by:`.
- FR20 — `close <child>` ticks the child's `## Progress` line in the same commit. When it ticks the
  last open line, it also closes the epic and moves the epic's row to `DONE.md`.
- FR29 — For a draft with a `parent:`, `capture` takes no rank position and refuses one. It appends
  `- [ ] S<n> — <id> — <title>` to the epic's `## Progress` in the minting commit and writes no row.
- FR21 — "Needs revisiting" is a hand-off, not a new status. `./reopen <child> <queue|design> <reason>`
  sends one child, open or done, to the stage the reopener names. It takes no rank position. It
  unticks that child's line, and if the epic is `done` it reopens the epic too. No sibling's file
  changes.

**S3 — waiting, and `--drive` per child in slice order**
- FR22 — A `waiting` item has a scripted exit: `./reopen <id> --resume [<stage>]` sets it `ready`
  at its current `next:`, or at the stage given, under the lock in one commit. It refuses an item
  that is not `waiting`. This applies to any ticket, not only a child.
- FR23 — One outcome builds one slice at a time. A child at `next: develop` or `verify` is not
  takeable while a sibling is at `develop` or `verify` with status `ready` or `in-progress`. A child
  at `design` or `queue` is takeable beside one. A `waiting` or `blocked` child is skipped and parks
  no sibling (FR6). Order is a preference, not a gate: one slice that depends on another says so in
  `blocked_by:`, as any ticket does.
- FR24 — `--drive` dispatches per child, never per epic. Beside a running develop or verify leg it
  may dispatch design or queue on a sibling (FR4). Its next build leg for an outcome is always FR16's
  first takeable child, so legs advance the outcome in slice order and never alternate between
  siblings. A `parent:`-joined gate batch is one session, so it stays within FR23.
- FR25 — A child's stage is its own `next:`. A child that is not yet specified sits at
  `next: design`, so no slice kind is parsed from free text. When verify passes a child, the next
  dispatch for that outcome is the next child by its own `next:`, and that is design if it is
  unspecified (FR5). For a child, `handoff --slice` is refused as meaningless.

**S4 — migration, prose and changelog**
- FR26 — `./capture --split <id>` migrates one open single-file sliced item in one commit. It mints a
  child per `## Progress` line, in order. Each child gets the ACs its line's `discharges` list names,
  with their digest entries copied from the epic's stamp. An FR moves to the one child whose moved ACs
  cite it. An FR cited by several children, or by none, stays in the epic. A ticked slice becomes a
  `done` child with a `DONE.md` row. An unticked `unspecified` slice becomes `next: design`, and an
  unticked specified one becomes `next: develop`, `ready`. The epic's `## Progress` is rewritten to
  FR13's form, it becomes `status: active` with an empty `next:`, and its `ac_digest:` is cleared.
  Notes and QA evidence stay in the epic as its history, and each child's Notes open with
  `Split from <epic> on <date>`. It refuses, changing nothing, in these cases: the item or the
  backlog lock is held; `./next --ac-digest <id> --check` fails; or a stamped AC sits on no slice
  line or on two.
- FR27 — The legacy shape keeps reading. An item whose `## Progress` lines carry no child id is read,
  and handed off with `--slice`, exactly as today until it is split. A closed sliced item is never
  split: it is a record. S4 splits the open sliced items on disk, except 0243 itself, which finishes
  in the shape it was built in. It runs only when nothing is held (`CONCURRENCY.md`, *A change that
  touches every file takes an exclusive claim*).
- FR28 — The prose states the child model. `CONCURRENCY.md` and the `queue`, `design`, `develop`,
  `verify` and `sprint` SKILL.md files say a session loads the epic plus the one child it holds, and
  any sibling a `### Sibling consequences` entry names (FR7). Under that model 0242 S13's FR68
  "own-slice" case becomes the sibling case, because another slice is another item. `### Sibling
  consequences` entries name child ids, and `queue`'s FR69 fold-in writes those children (FR8).
  `sprint` states the person's constraint: a sprint is outcome-oriented, ranks and drives only
  outcomes, and never returns to a task-ranked queue.

## Non-functional requirements

| Dimension | Requirement for this item | How it would red | Convention |
|---|---|---|---|
| Migration | The file layout changes under live backlogs here and in consuming projects. The old single-file sliced shape keeps reading (or is migrated by a script, in one commit, with every AC's digest unchanged) — never a flag day where an un-migrated item stops resolving | AC4's fixture: a pre-split sliced item that `./next`, `claim` or `--drift` misreads, or whose migrated ACs re-digest | `migration-conventions.md` |

## Acceptance criteria

Outcome-level and fixed regardless of the shape; design sharpens their fixtures and adds the rest.

- [x] AC1 — Given a fixture outcome 0010 whose `## Progress` lists `S1 — 0011` and `S2 — 0012`,
  with 0011 claimed at develop by token A and 0012 at `next: design`, `ready`, when `./claim 0012`
  runs, then it succeeds, and 0011's item file and claim are byte-unchanged. Red: a claim refused
  because a sibling or the epic is held, or 0011's file changed.
- [x] AC2 — Given the AC1 fixture, when `./next --drive` runs after 0011's develop dispatch, then it
  dispatches design on 0012 beside the running develop leg rather than waiting. Red: `--drive`
  dispatching per epic, or waiting on 0011.
- [x] AC3 — Given a fixture outcome 0010 with children 0011 and 0012, both at develop and `ready`,
  when `./reopen 0012 design "<reason>"` runs, then 0012 is at `next: design` and its `## Progress`
  line is unticked, and 0011's item file is byte-unchanged and `./next develop` offers 0011. Red: a
  status written to the epic or to 0011, or reopen demanding a rank position for a child.
- [x] AC4 — Given a fixture single-file sliced item with three slices (one ticked, one specified,
  one `unspecified`) and a matching `ac_digest:`, when `./capture --split <id>` runs, then the
  following hold. Every stamped AC lands in exactly one child, and each child's `./next --ac-digest
  <child>` entries equal the item's pre-split entries for those ACs. The children are done, at
  develop `ready`, and at design, in that order. The epic's `## Progress` lists their ids in FR13's
  form. It is all one commit. Red: an AC lost, duplicated or re-digested, or more than one commit.
- [x] AC5 — Given a fixture outcome whose child 0011 is claimed at verify and whose next child 0012
  is at `next: design`, when verify passes 0011 (`close_by: verify`), then the next `./next --drive`
  dispatch for that outcome is design on 0012, with no develop session between. Red: a develop
  dispatch that only forwards, or `handoff`'s verify → design `--slice` refusal.
- [x] AC6 — Given the tree after the change, when `for t in tests/*.test.sh; do "$t" || exit 1; done`
  runs, then it exits 0. Red: any script or fixture left on the single-file assumption.
- [x] AC7 — Given the AC3 fixture with 0011 at develop `ready` and 0012 at design `ready`, and
  `QUEUE.md` holding only 0010's row, when `./next` runs, then it prints 0011, and `./next design`
  prints 0012. Red: no candidate, because neither child has a row, or 0010 itself offered.
- [x] AC8 — Given the AC7 fixture plus a child 0013 with `parent: "0010"` that is absent from
  0010's `## Progress`, when `./next --drift` runs, then it names 0013 and exits non-zero. On the
  AC7 fixture alone it reports nothing about 0010–0012. Red: an unlisted child that goes unreported,
  or a false report on a well-formed epic.
- [x] AC9 — Given the AC7 fixture, when `./capture` runs on a draft with `parent: "0011"`, then it
  exits non-zero, names the two-level cap, and mints no id. When it runs on a draft with
  `parent: "0010"` and no rank position, it mints the child, appends its `S3` line to 0010's
  `## Progress`, and adds no `QUEUE.md` row, all in one commit. Red: a grandchild minted, or a child
  ranked.
- [x] AC10 — Given the AC1 fixture with 0011 held, when `./claim 0010` runs, then it succeeds and
  holds only 0010, and `./claim 0012` still succeeds after it. Red: an `active` epic refused as
  "not ready", or the epic's claim refusing a child's.
- [x] AC11 — Given an outcome whose children are all `done` except 0012, held at verify, when
  `./close 0012 <token>` runs, then 0012's line is ticked, the epic is `done`, and the epic's row
  has moved to `DONE.md`, all in one commit. With a second child still open, the epic stays
  `active`. Red: an epic left open with every child done, or closed early.
- [x] AC12 — Given an outcome whose child 0011 is `waiting` at design and whose child 0012 is at
  develop `ready`, when `./next develop` runs, then it offers 0012. When `./reopen 0011 --resume`
  runs, 0011 is at `next: design`, `ready`, in one commit. The same command on a `ready` item exits
  non-zero and changes nothing. Red: a waiting child parking its sibling, or a `waiting` row that
  only a hand edit can clear.
- [x] AC13 — Given an outcome whose child 0011 is at `next: verify`, `ready`, and whose child 0012
  is at develop `ready`, when `./next develop` and `./next --drive --propose` run, then neither offers
  0012 until 0011 is `done`, or is at `queue` or `design`. Red: two build legs of one outcome open at
  once.
- [x] AC14 — Given AC4's fixture, when `./capture --split <id>` runs with the item claimed, or with
  its `ac_digest:` not matching `./next --ac-digest <id>`, or with a stamped AC named on no slice
  line, then it exits non-zero, names the cause, and leaves the backlog's tree and history unchanged.
  Red: a partial split, or a split that re-digests silently.

## Progress

**One outcome is one ticket, even across many sessions**; its slices are worked in order, each about
one develop session's work (`product-definition-conventions.md` → "Slice Vertically and Thinly").

- [x] S1 — a slice is a child ticket, and the readers: `next` takes an outcome's first takeable child, `QUEUE.md` ranks only outcomes, `--drift` and `capture` know the two-level shape, and an unsliced ticket is unchanged (FR12–FR17, FR29) — discharges AC7, AC8, AC9
- [x] S2 — claim, lock and release per child, an epic claim for `queue`, `close` ticking and closing the epic, and reopen as the revisit (FR18–FR21) — discharges AC1, AC3, AC10, AC11
- [x] S3 — the waiting exit, one build leg per outcome, and `--drive` per child in slice order with design beside develop (FR22–FR25) — discharges AC2, AC5, AC12, AC13
- [x] S4 — `capture --split` and the migration of the open sliced items, the legacy shape still reading, the skills, `CONCURRENCY.md` and 0242 S13's rules on the child model, and the CHANGELOG (FR26–FR28, FR8, FR11) — discharges AC4, AC6, AC14

## QA plan

Fixture backlogs in `tests/*.test.sh`, at `qa_level: unit` (the scripts are the mechanism); the skill
and reference prose is checked by reading, not by a guard (`CLAUDE.md`, *Tests*). Design names the
cases per slice: they are the ACs named on each `## Progress` line, each a fixture backlog in the
script's own `tests/<script>.test.sh`.

## Out of scope

- Changing how an unsliced ticket is stored.
- Sprint's loop judgement and `bounce_max` (0244).
- Any change to 0242's criteria before 0242 closes; 0242's S13 rules move in FR8, after it lands.

## Notes & decisions

- **2026-11-27 (queue `e782`, sprint run-20261127T024025Z).** Captured on the person's approval of the
  supervisor's recommendation on answer 2; the outcome is quoted in their words. Minted, not amended:
  the open outcome nearest it is 0242's (one script call per backlog write, scripts agreeing), and this
  changes the storage those scripts act on, which is an outcome of its own. It is not folded into 0242
  because 0242 is rewriting the same scripts now (the approved recommendation says so).
- **Routed to `design`** on trigger 1: the layout, the claim's unit and the status vocabulary decide every
  criterion's form, and the choice is concurrency architecture. The ACs above are the outcome's, fixed
  regardless; design sharpens them and restamps.
- **Ranked directly below 0242** (tier 2, compounding: every new sliced epic is written in the shape this
  changes, and each must be migrated). Not `blocked_by` 0242, so design can run while 0242 is built;
  develop on it should start after 0242 closes, since both rewrite `next`, `claim` and `handoff`.
- Absorbs three `FINDINGS.md` entries dated 2026-11-27 (`c9183cc`; verify `e297`; design `b7a4`), each
  marked `[->0243]` there and discharged by FR4, FR5 and FR6.

- **2026-11-27 (retro, sprint run-20261127T024025Z tail) — six more `FINDINGS.md` entries absorbed
  here, each a design input for the open question, not yet a criterion; re-verify on claim.** All
  were observed on 0242 in this run except the first (0234 S1, 2026-11-26).
  - *Which leg is under test is not recorded on a path through `queue`.* `slice:` is written only by
    develop → verify `--slice`; 0234 S1 went develop → queue (an AC repair) → verify, arrived with
    `slice:` empty, and the passing `./handoff --slice S<n>` refused until verify set `slice: S1` by
    hand. FR5's in-sprint queue repair makes that path routine. Bears on (2) and (3): a slice file
    that carries its own stage makes the leg under test a fact rather than a field one path forgets.
  - *A slice kind is parsed from free text and defaults silently.* `progress_slices` (`handoff`,
    `next`) takes the kind from the text after the last ` — ` and reads anything unrecognised as `ac`,
    so `— unspecified; waiting on a person` made an undesignable slice look buildable (design `56a2`,
    S13). Bears on (1) and (3): the kind belongs in a field a reader can refuse when unknown.
  - *An answered `waiting` row has no scripted way back to `ready`.* Twice on 0242 in this run
    (design `3708`, design `213b`): `./claim` refused `0242 is 'waiting', not ready`, and each pass
    hand-edited row and item `status:` under the lock (`Resume 0242`). `handoff` takes `waiting` as a
    destination and nothing takes a row out of it. Bears on (3): whatever the slice-status vocabulary
    is, each state needs a scripted exit, and `waiting` is the one observed missing.
  - *Start from the existing `parent:` model, inverted so that only outcomes are ranked* (supervisor,
    at the user's request). `skills/queue/templates/item.md`'s `parent:` comment already gives children
    their own files and derives them by grep, but a project's row leaves `QUEUE.md` and its tasks are
    ranked and claimed; the user wants `QUEUE.md` to show only outcomes, with children reached through
    pointers and never worked as rows of their own. The design should cover: why 0242 chose one file
    over `parent:` (its Notes record the user's instruction to work an outcome as one ticket with
    ordered slices) and what parent/child lacked — slice order, one place to read the context; how
    `QUEUE.md`, `./next`'s take and the gate join change when only parents are ranked; a ticket that is
    both parent and child (rank only the top ancestor, or cap at two levels and refuse a third at
    capture); slice order and a "needs revisiting" status on a child. Bears on (1) and (4).
  - *A ticket with no parent and no children is an outcome* (supervisor, at the user's request): it is
    ranked and worked directly, and stays the same ticket in the same place when it later gains
    children. `item.md`'s `parent:` comment says the opposite ("a ticket with no children is a TASK"),
    and that line inverts with the ranking. Bears on (4) and (6).
- **2026-11-28 (queue, dispatched after sprint run-20261127T234238Z) — the person answered the
  `## Waiting on` brief: Option A.** Verbatim:
  > "Option A. We had a system like this before but it was oriented to tasks (children) instead of
  > projects (parents). We just need to make sure that we stay outcome oriented with our sprints so
  > we don't keep going back and forth."

  Resumed to `next: design`, `status: ready` by hand under the lock (no script takes a row out of
  `waiting`: the gap the Notes above record). **For the design pass:** record Option A as the decision,
  write the slice FRs/ACs and the `## Progress` slices, and delete `## Waiting on` and
  `## Open design question`. **Carry the person's constraint as a design input, not a criterion yet:**
  sprints stay outcome-oriented. Only outcomes (parents) are ranked and driven. A child slice is
  reached through its parent and never worked as a free-standing row, and the design must not swing
  back to a task-ranked queue, which is the earlier system this answer rejects. "No back and forth"
  also bears on `--drive`: legs of one outcome advance it in slice order, they do not bounce between
  siblings or stages (see 0244, answered the same day). No FR or AC was changed in this pass and
  `ac_digest` was not restamped. The design pass restamps when it writes criteria.

- **2026-11-28 (design `5945`, dispatched by a sprint supervisor) — decided: Option A, slices are
  child tickets, and only outcomes are ranked.** The decision is the person's (the answer quoted
  above). This pass worked out what that answer implies and wrote it as FR12–FR28 and AC7–AC14.
  - *Rejected:* B, slice files under `items/<id>/` with a `<id>/S<n>` address. It would add a second
    addressing scheme to all six scripts. C, a claim per `## Progress` line, fails FR1 and FR7.
  - *Departed from the brief, on fact:* the brief gave a child an ordinal `slice: S<n>`. This design
    stores none, and the epic's `## Progress` line order is the only order (FR13). An ordinal stored
    in the child is a second place to update, the reason `item.md` derives children rather than
    storing them. `slice:` keeps its leg meaning on legacy items. The brief's "`waiting` gets a
    scripted exit" is FR22, `reopen --resume`.
  - *The person's constraint, carried:* "stay outcome oriented with our sprints so we don't keep
    going back and forth". Only outcomes are ranked or driven (FR14, FR24). The build legs of one
    outcome run one at a time, in slice order (FR23, FR24). Design or queue on a sibling may run
    beside them, which is what FR4 asked for. That stops the alternation between siblings. 0244 owns
    the loop judgement and `bounce_max`.
  - *Accounting against the criteria queue wrote:* FR1–FR11 are confirmed. FR1's "slice file" reads
    as the child's item file. FR3 is settled as FR21 (revisit is a reopen to a named stage, not a new
    status). FR8 changes in substance, not in wording: under A, another slice is another item, so
    0242 S13's own-slice case folds into `### Sibling consequences` (FR28). AC1, AC3, AC4 and AC5
    are re-fixtured in the child form, with their outcomes unchanged. AC2 and AC6 are unchanged in
    substance. AC7–AC14 are added.
  - *Facts re-read today (2026-11-28) in `skills/queue/templates/`:*
    - `item_for` globs `items/<id>-*.md` (`next:729`). A child has its own id, so nothing collides.
    - `claim` holds one claim per id and refuses a status that is not `ready` (`claim:287`). That
      is why FR19 opens `active` for an epic.
    - The `--ac-digest` entries are keyed by AC number over the AC's text (`next:546`), so a moved
      AC keeps its digest (AC4).
    - `gate_from` joins a batch on a shared `parent:` (`next:1557`). Every sibling now shares one,
      so FR24 bounds that batch to one session.
    - `handoff`'s `--slice` path (`handoff:709`) stays for legacy items (FR27).
  - *`qa_level: unit` and `close_by: verify` re-read against these criteria, and both are kept:*
    every AC is a fixture-backlog script test, and the prose (FR28) is checked by reading.
    `size: l` stands at four slices.
  - *No sibling consequence.* 0242 is not written. FR8 and FR28 move its S13 rules in this item's
    own S4, after 0242 closes (Out of scope).

- **2026-11-29 (develop `9970`) — S1 built, `bc5c0a7`.** FR12–FR17 and FR29; discharges AC7, AC8, AC9.
  - *What `next` now does.* `scope_compute` tags every row once per call: `R` an outcome with no
    children, `E` an epic (an item with at least one `- [ ] S<n> — <4-digit id> —` line under
    `## Progress`), `C` each unticked child under it. `candidate_ids` (the take loops, bare `./next`'s
    TAKEABLE) replaces an epic by its open children, which are read by their item's `next:`/`status:`
    (`cand_next`/`cand_status`/`cand_title`), because a child has no row. `owned_ids` (CLAIMED FILES,
    collisions, the exclusive-claim wait) adds the epics, so a held child is scope. Bare `./next`
    prints an epic row 1 as `— not takeable: an outcome, taken through its slices` and the TAKEABLE
    line under it names the child. FR16's "not excluded by FR23" is S3's and not built here.
  - *`--drift`.* Classes 3–6 read an epic's row against its first open child (FR15), and an epic
    with every line ticked still holding a row is reported. Classes 10–13 (FR17) are one awk pass
    over `items/` (`family_report`) plus a row check per child: three reads per item had cost the
    live `--drift` 2.6 s (1.7 s → 4.3 s, run); one pass brings it to 1.8 s (run). **Only an epic's
    family is judged**: this repo holds a legacy `parent:` tree (0002 onward) of ranked children,
    and reporting it would stop `--drive` on every backlog written before FR14 — the case at the
    end of AC8's block asserts it stays quiet.
  - *`capture`.* A draft with `parent:` takes no position and refuses one; its parent must exist,
    must have no `parent:` (the two-level cap), and must not hold legacy single-file slice lines
    (refused, naming `./capture --split`, which is S4's). The `S<n>` line goes after the parent's
    last slice line, or ends the section, or opens a `## Progress` at end of file. When the new
    child is the first open slice the parent's row takes its Next/Status (FR15), else QUEUE.md is
    unchanged and left out of the commit's diff. A bare outcome draft with no position is still
    refused.
  - *Prose.* `item.md`'s `parent:` comment and the `QUEUE.md` template header state the outcome/slice
    rule. `tests/graph-fields.test.sh` asserted the task/project wording FR14 names as rejected;
    three of its four FR2 assertions are deleted, not re-anchored (`CLAUDE.md`, *Tests*), and
    "holds the outcome" kept. That file was edited outside the declared `touches:`; recorded here.
    The live `.tickets/QUEUE.md` header still carries the old paragraph: it is a backlog file, and
    `queue` re-syncs it (not hand-edited under this claim).
  - *Quote guard.* `tests/backlog-scripts-installed.test.sh` reads ` #` inside any single-quoted
    string as an awk comment, so a printf message may not say `## Progress`; the drift messages say
    `Progress`.
  - *Left for later slices, noticed here.* `--drive` still walks rows: an epic row would be
    dispatched by its own id, and its "became a project" NOTE (`next`, the `lrow` branch) now
    describes the rejected model — both S3 (FR24). `claim`/`handoff`/`close` do not yet write the
    epic row on a child's change — S2 (FR15, FR18).
  - *Mutation sweep, each RUN against the template at `bc5c0a7`, restored by `git checkout`; control run green after (capture 87/87, next 834/834):*

    | AC clause | Mutation | Result |
    |---|---|---|
    | AC7 "`./next` … prints 0011" | children dropped from candidates | red |
    | AC7 "Red: … 0010 itself offered" | epic kept as a candidate | red |
    | AC7 "`./next design` prints 0012" | stage filter removed from the take loop | red |
    | AC8 "names 0013 and exits non-zero" | `unlisted` never printed | red |
    | AC8 "reports nothing about 0010–0012" | epic row read against the epic's own `next:` | red |
    | FR17 third level | `third` never printed | red |
    | FR16 held child is scope | children left out of `owned_ids` | red |
    | AC9 "names the two-level cap … mints no id" | cap refusal disabled | red |
    | AC9 "no rank position" (FR29 refuses one) | position refusal disabled | red |
    | AC9 "appends its `S3` line" | append removed | red |
    | AC9 "adds no `QUEUE.md` row" | row inserted for a child | red |
    | FR15 row shows first open child | row rewrite disabled | red |
    | AC9 "all in one commit" | asserted on `rev-list --count` (`before + 1`), not mutated | reasoned |

- **2026-11-29 (develop `a30f`) — S2 built, `090d769` and `92998ef`.** FR18–FR21; discharges AC1, AC3,
  AC10, AC11. Tests: the `0243 S2` blocks at the end of `tests/{claim,handoff,close,reopen}.test.sh`,
  one shared fixture (`sl_fixture`: outcome 0010, slices 0011/0012 with no row, an unsliced 0020).
  - *Shared code.* Two new declared copies: `progress-children` (now `next` and the four scripts;
    `next`'s own definition was wrapped, unchanged) and `epic-of` (`epic_of`, `epic_row_state`,
    `set_row_cells`) in claim/handoff/close/reopen. `claim` gains the `fm-value` copy.
    `tests/declared-copies.test.sh` pinned `fm-value: 6 copies` as a literal; re-anchored to 7 and the
    two new blocks added. That file was outside the declared `touches:`; recorded here.
  - *What a slice is, to the writers.* An item whose `parent:` names an item whose `## Progress` lists
    its id (`epic_of`). A legacy `parent:` child its parent does not list keeps its row and is acted
    on as before. A slice's row is its epic's, written only while it is the epic's **first open
    child**; a later slice's claim/hand-off leaves the row alone (FR15).
  - *Epic claim (FR19).* `claim <epic>` reads the epic's own `status:` (the row shows a child's), maps
    `active` to claimable, takes `stage=queue` so no build scope is seeded and the develop rule does not
    apply, and writes no row. `handoff <epic> <tok> queue` is the only accepted release (any other
    stage or `waiting` is refused) and writes `next:` empty, `status: active`.
  - *One develop session (0234) with slices.* An epic row whose Next reads `develop` is skipped in the
    row loop (its token is `queue`'s); a held develop slice is read from its item (`status: in-progress`,
    `next: develop`, `epic_of` non-empty).
  - *close (FR20).* A slice gets its own DONE.md row (title from its item). The last open slice
    closing closes the epic and moves its row; that close **refuses if the epic is held** (queue's
    claim), rather than writing a held file. Otherwise the epic's row takes its next open child's state.
  - *reopen (FR21).* `./reopen <slice> <queue|design> <reason>`: open or done, refused while held or while
    the epic is held (unless the epic is done). Dependents are re-blocked only for a done slice.
    **Decision, not in the FRs:** a done epic reopened by its slice comes back at the **bottom** of
    QUEUE.md, and the output says queue should re-rank it — FR21 gives a slice no rank position and
    says nothing about where the epic's row goes. `queue` may want to revisit that.
  - *Left for S3, noticed here.* `--resume` (FR22) and FR23's one-build-leg rule are not built; `claim`
    does not yet refuse a develop slice while a sibling is at verify. `./handoff`'s epic release prints
    `handed off 0010:  -> queue, status active` (an empty from-stage); cosmetic.
  - *Mutation sweep, each RUN in a detached worktree at `090d769` (shared tree never mutated), the
    affected test file run per mutation:*

    | AC clause | Mutation | Result |
    |---|---|---|
    | AC1 "`./claim 0012` … succeeds" | slice never detected (`epic_of` skipped) | red (abort, "no row") |
    | AC1 "0011's item file and claim are byte-unchanged" / FR15 | later slice writes the epic row | red |
    | AC10 "succeeds" (Red: "`active` epic refused as not ready") | `active` not mapped to claimable | red, 3 |
    | AC10 "holds only 0010" | epic claim writes its row | **green**, then red after `92998ef` added the no-slice-held case |
    | AC10 "`./claim 0012` still succeeds after it" | covered by the AC1 detection mutation | red |
    | FR18 develop rule reads slices | children loop disabled | red |
    | FR18 handoff by id / FR15 | later slice's hand-off writes the epic row | red, 3 |
    | FR19 release restores active | `active` override removed | red |
    | FR25 `--slice` refused on a slice | refusal disabled | **green** (the legacy path also refuses), red after `92998ef` asserts the message |
    | AC11 "0012's line is ticked" | tick disabled | red, 7 |
    | AC11 "the epic is done … moved to DONE.md" | epic never closes | red, 4 |
    | AC11 "With a second child still open, the epic stays active" | epic always closes | red, 3 |
    | AC11 "row has moved to DONE.md" | DONE insert skipped | red |
    | AC11 "all in one commit" | asserted on `rev-list --count` and the commit's file list | reasoned |
    | AC3 "`./reopen 0012 design` … at next: design" | `queue|design` position removed | red, 10 |
    | AC3 "line is unticked" | untick disabled | red, 7 |
    | AC3 "Red: reopen demanding a rank position for a child" | same as the position mutation | red |
    | AC3 "0011's item file is byte-unchanged and `./next develop` offers 0011" | not mutated: no write path reaches 0011 | reasoned |
    | FR21 non-slice given a stage is refused | refusal disabled | **green** (fails later), red after `92998ef` asserts message and no commit |
    | FR21 done epic reopens | epic reopen disabled | red, 7 |

    Disabling the non-slice refusal makes `fm_value ""` read stdin, so that run hung until stdin was
    closed; the tests now run that case with `< /dev/null`.

- **2026-11-29 (develop `7b4f`) — S3 built, `f82bed6` and `b983891`.** FR22–FR25; discharges AC2, AC5,
  AC12, AC13. Tests: the `0243 S3` block at the end of `tests/next.test.sh` (`s3_fixture`, built on S1's
  `epic_fixture`) and the `0243 S3` block at the end of `tests/reopen.test.sh` (S2's `sl_fixture`).
  - *A defect S1 left, fixed here.* S1's child table was the global `SCOPE`. `--drive` resets
    `SCOPE=""` for `--scope`, so inside `--drive` the functions `candidate_ids` and `owned_ids`, and
    `--drift`'s epic-family pass, read nothing. Renamed `FAMILY`. Mutation M8 below restores the bug
    and gets 253 reds.
  - *FR23, `lane_holder` (`next`).* A child at develop or verify is held back by a sibling at develop
    or verify that is `in-progress`. It is also held back by such a sibling that is `ready`/`blocked`,
    has no open blocker, **and comes earlier in `## Progress`**. The rule is "earlier", not "any": read
    literally, FR23 has two `ready` build siblings exclude each other, and AC3 needs `./next develop`
    to offer 0011 when both are at develop. A `waiting` sibling holds nothing (FR6). The check is
    applied in five places: the `./next <stage>` take loop (a `SKIP … one build leg per outcome`
    line), bare `./next`'s TAKEABLE reason, `--drive`'s walk, `takeable_develop` and
    `started_verify_pool`.
  - *Not done, decided here:* `claim` does not refuse a lane-held slice named by explicit id. FR23
    says "takeable", which is `next`'s word, and AC13 names only `./next develop` and
    `--drive --propose`. `queue` may want the claim-side refusal as its own row.
  - *FR24/FR25, `--drive` per child.* Its readers walk `candidate_ids`, which lists children in place
    of epics. They read rows through `crow_for`, which builds an open child's row from its item's
    `next:`/`status:`/`title:` in the table's own column positions, so the walk and every helper read
    a child as a row. A done child gets no synthesised row, so `--completed verify:<child>` reaches
    the existing DONE.md note and then the walk (AC5). A `--scope` that names an epic gains its open
    children. A waiting child is stepped over even with no scope. It is remembered in `WAITED` and
    escalated only if nothing else is dispatched. This carries FR6 into `--drive`: without it, AC12's
    sibling was takeable in `./next` but parked in `--drive`. FR25's `handoff --slice` refusal on a
    child was built in S2 and is unchanged.
  - *FR22, `./reopen <id> --resume [<stage>]`.* Works on any ticket. It refuses an item that is not
    `waiting`, a held one, and a stage that is not one. It writes `next:`, `status: ready` and the
    row in one commit of the item and QUEUE.md (a slice's row is its epic's, via `epic_row_state`).
    `## Waiting on` is left in place as the record. No reason is required, because the commit message
    names the resume.
  - *Prose guard deleted, not re-anchored* (`CLAUDE.md`, *Tests*): in `tests/next.test.sh`, 0038 AC9
    asserted the word `project` in the NOTE printed for an id with an item but no row. That NOTE now
    reads "…is no open slice of an outcome", because the "became a project" model is the one FR14
    rejects.
  - *Clause table and mutation sweep.* Each mutation was **run** in a detached worktree at `f82bed6`
    (M4 again at `b983891`), so the shared tree was never mutated, and each needle matched once. The
    runs went in parallel. Under that load, two unrelated findings-buffer cases in `tests/next.test.sh`
    went red in most runs ("counts both buffers — 2 + 3", "exits 5 — the findings gate"). They are
    excluded below. They pass in the sequential control. That is parked in FINDINGS.md.

    | AC clause | Mutation | Result |
    |---|---|---|
    | AC13 Given 0011 at `next: verify`, `ready`, and 0012 at develop `ready` | fixture `s3_fixture verify ready develop ready` | — |
    | AC13 "`./next develop` … neither offers 0012" | M1 `lane_holder` always answers 1 | red |
    | AC13, the same, in the take loop only | M3 take-loop lane check off | red, 5 |
    | AC13 "`./next --drive --propose` … neither offers 0012" | M5 walk lane check off | red ("--drive keeps 0012 out of the gate") |
    | AC13, the same, in the develop pool | M4 `takeable_develop` lane check off | **green** at `f82bed6`; red after `b983891` ("and 0012 does not join it") |
    | AC13 "until 0011 is `done`, or is at `queue` or `design`" | asserted positively: three "0012 is offered" cases | run (green on the unmutated code) |
    | AC13 Red: two build legs open at once, and AC3's "first is takeable" | M2 "earlier" condition dropped | red ("of two ready build slices, the first is takeable", "verify 0011") |
    | AC2 "dispatches design on 0012 beside the running develop leg" | M9 `crow_for` returns the bare row | red ("design on 0012, not a wait on 0011") |
    | AC2 Red: "`--drive` dispatching per epic" | M8 `SCOPE`/`FAMILY` collision restored | red, 253 |
    | AC2 under a scope naming the outcome | M7 scope expansion off | red |
    | AC5 "the next … dispatch … is design on 0012, with no develop session between" | M9 | red ("exits 0 — a dispatch") |
    | AC12 "`./next develop` … offers 0012" (0011 waiting at design) | not mutated: the lane never reads a child at design | reasoned |
    | FR6 in `--drive` | M6 waiting-slice branch off | red ("develop 0012 is dispatched past the waiting 0011") |
    | FR22 resumes at the stage given | R3 given stage ignored | red, 2 (unsliced case) |
    | AC12 "in one commit" | R4 extra commit before the resume | red ("in one commit") |
    | AC12 "on a `ready` item exits non-zero and changes nothing" | R1 waiting check off | red ("and says why") |
    | AC12 "0011 is at `next: design`, `ready`", and the row (FR15) | R2 row write off | red, 3 |

    Control: `next` 861/0 and `reopen` 131/0 at `b983891`. The whole suite (50 files) is green on the
    clean shared tree at `b983891`.

- **2026-11-29 (verify `d977`) — S3 leg PASS.** AC2, AC5, AC12 and AC13 were checked literally through the real scripts, with ten mutations, all red, and the whole suite green at `79553dc`; see `## QA evidence`, *S3 leg*. Handed back `develop --slice S3` for S4. For queue: `./claim` does not refuse a lane-held slice by explicit id (develop's decision; no AC covers it).

- **2026-11-29 (develop `b64b`) — S4 built: `4f8c207`, `7cff6ff`, `205a855`, `7a68741`, `6554e52` (capture
  `--split` and its tests), `e08fabb` (prose and CHANGELOG); migration commits `675643a` (0244) and
  `1396a42` (0238).** FR26–FR28, FR8, FR11; discharges AC4, AC6, AC14. Tests: the `0243 S4` block at the
  end of `tests/capture.test.sh` (`split_fresh`).
  - *How `--split` reads a slice line.* The text after the line's last ` — ` decides the child's
    stage (`unspecified` → design, else develop) and carries the `discharges` AC labels. The text
    before it is the child's title (a `|` becomes `/`, since `next` builds a child's row from it). An
    AC moves with its new-mode extent (label line plus blank or indented lines). A column-0 note under
    it stays in the epic. A child's stamp is its own `--ac-digest`, read back equal to the epic's
    pre-split entries for those keys. It is not a copy of the stamp: a legacy-form stamp would not
    check against the moved text.
  - *Decided here, not in the FRs.* A child gets `size:` empty (the epic's size is the outcome's, not
    a slice's), `expects:` empty, `source: split`, and the epic's `type`, `qa_level` and `close_by`. A
    `done` child gets `closed:` with the split date and a DONE.md row of that date. An item whose
    slices are all ticked is refused ("close it rather than split it"). An item with criteria and no
    stamp is refused ("restamp it first"). An item with no criteria and no stamp splits, which is
    0238's shape. The epic's `slice:` is cleared with `ac_digest:`.
  - *Migration (FR27).* Nothing else was held (`./next`: only 0243 [b64b]). 0244 became 0248 and 0249, both
    at develop, and 0238 became 0250 and 0251, both at design. `--drift` is clean after both. **0240 was
    not split.** It has `parent: "0128"`, and 0128 is `active`, a legacy project parent, so its slices
    would be a third level. `--split` refuses it under the two-level cap, and it keeps the legacy shape
    (FR27). **For queue:** decide whether 0240 should leave 0128 (clear `parent:`) and then be split,
    or stay legacy until it closes. Both are contract changes, so this session did neither.
  - *Two defects the fixture could not see, found by a dry run on a clone of this backlog, each with a
    regression case now.* (1) `$(( 0247 + 1 ))` is octal in sh (168), so the first child id collided.
    The fixture's highest id was 0007, which reads the same either way. (2) An item with no criteria
    compared `" "` with `""` in the every-AC-once readback.
  - *Quote guard.* `tests/backlog-scripts-installed.test.sh` needs a multi-line awk program's closing
    quote first on its line, followed by nothing, a `)` or a double-quoted argument. So `print out }'
    >> "$rows"` was reshaped, and so was the `outcome'"'"'s` printf.
  - *Prose* (no guard, per `CLAUDE.md` *Tests*): a new bullet in `CONCURRENCY.md` *A stage writes only
    the ticket it holds*; design Step 4's own-slice sentence now makes another slice a sibling
    consequence naming the child id (FR8, FR28); two `queue` routing rows (they were trimmed to fit
    the `skill-size` margin, 53504 of 53538 bytes); and a paragraph each in develop (the sliced
    section), verify Step 1 and sprint Step 2, which carries the person's outcome-oriented constraint.
  - *Clause table and mutation sweep.* Each mutation was **run** in a detached worktree at `6554e52`, with
    the shared tree never mutated. Each needle matched once. Control: capture 160/0.

    | AC clause | Mutation | Result |
    |---|---|---|
    | AC4 Given a single-file sliced item with three slices (one ticked, one specified, one `unspecified`) and a matching `ac_digest:` | fixture `split_fresh` | — |
    | AC4 "Every stamped AC lands in exactly one child" | M1 moved AC lines also kept in the epic | red, 33 |
    | AC4 "each child's `./next --ac-digest <child>` entries equal the item's pre-split entries" | M2 indented continuation lines not moved | red, 33 |
    | AC4 "The children are done, at develop `ready`, and at design, in that order" | M3 stage always develop | red, 5 |
    | AC4 "The epic's `## Progress` lists their ids in FR13's form" | M4 Progress lines left as they were | red, 35 |
    | AC4 "It is all one commit" | M5 DONE.md committed separately first | red, 2 |
    | FR15 the row shows the first open child | M10 last open child taken | red, 3 |
    | AC14 "with the item claimed" | M6 claim check off | red, 4 |
    | AC14 "with its `ac_digest:` not matching" | M7 `--check` result ignored | red, 4 |
    | AC14 "with a stamped AC named on no slice line" | M8 check off | red, 1 (the readback still refuses, so only "names the cause" reds) |
    | FR26 "or on two" | M9 check off | red, 1 (same) |
    | AC14 "exits non-zero, names the cause, and leaves the backlog's tree and history unchanged" | asserted per case: fingerprint and HEAD | run (green unmutated) |
    | AC14 the backlog lock held | not mutated: the lock loop is shared with capture, and 0242 FR1's cases cover it | reasoned |
    | AC6 the whole suite exits 0 | 50 files, every one green, at the prose tree before `e08fabb` | run |

    The test helper `child()` returns `/dev/null` for a missing child. A refused split mints none, and
    awk given an empty name read stdin: the first sweep hung on M1, the same hang S2 recorded.

- **2026-11-29 (verify `1767`) — S4, the closing leg: PASS.** AC1–AC14 were checked on the whole tree at `576e809`. The suite was green (50 files), and AC4, AC14 and AC9 were re-mutated against the current `capture`, every mutation red. See `## QA evidence`, *S4 closing leg*. The release notes are develop's, under `## Unreleased`, so the close carries no `--note`. Still open for queue (develop's note): whether 0240 should leave 0128 and then be split.

## QA evidence

### S1 leg — verify `b985`, 2026-11-29 — PASS (leg; no AC ticked)

Conventions: ../ai-building-conventions (CONVENTIONS_CORE.md, via CLAUDE.md `@../ai-building-conventions/CONVENTIONS_CORE.md`)
Level: `qa_level: unit`. Command, as configured: `for t in tests/*.test.sh; do "$t" || exit 1; done` → exit 0.
Attribution run, `unit_by_file` form: 50 files, 50 tallies, none with a non-zero failed count, no `ABORTED`;
`tests/next.test.sh` "834 passed, 0 failed", `tests/capture.test.sh` "capture: 87 passed, 0 failed".
Copy executed: the repo templates at `00ef800` (tests copy `skills/queue/templates/{next,capture}` into
fixtures); `.tickets/next` and `.tickets/capture` are byte-identical to them (`cmp`). The installed 0.9.52
plugin differs in `next`, `capture`, `item.md` and `QUEUE.md`, as expected before a release.
`./next --ac-digest 0243 --check`: "0243: ac_digest matches".
Tree: `git status --porcelain` empty at Step 2 and after the last run, so the dirty set is empty and the
intersection with the evidence set is empty: not advisory.

Evidence set: `skills/queue/templates/next`, `skills/queue/templates/capture`, `.tickets/next`,
`.tickets/capture`, `tests/next.test.sh` (0243 S1 block), `tests/capture.test.sh` (0243 AC9 and FR15/FR29
blocks).

**Clause table (leg ACs)**

| AC | Clause | Kind |
|---|---|---|
| AC7 | Given the AC3 fixture with 0011 at develop `ready` and 0012 at design `ready`, and `QUEUE.md` holding only 0010's row | Given |
| AC7 | `./next` runs … prints 0011 | predicate/object |
| AC7 | `./next design` prints 0012 | predicate/object |
| AC7 | Red: no candidate, because neither child has a row | red |
| AC7 | Red: 0010 itself offered | red |
| AC8 | Given the AC7 fixture plus a child 0013 with `parent: "0010"` that is absent from 0010's `## Progress` | Given |
| AC8 | `./next --drift` names 0013 and exits non-zero | predicate/object |
| AC8 | On the AC7 fixture alone it reports nothing about 0010–0012 | predicate |
| AC9 | Given the AC7 fixture | Given |
| AC9 | draft with `parent: "0011"`: exits non-zero, names the two-level cap, mints no id | predicate ×3 |
| AC9 | draft with `parent: "0010"` and no rank position: mints the child | qualifier/predicate |
| AC9 | appends its `S3` line to 0010's `## Progress` | predicate/object |
| AC9 | adds no `QUEUE.md` row | predicate |
| AC9 | all in one commit | qualifier |

**Literal fixture.** The test fixtures for AC7 and AC9 hold extra unsliced rows (0020; 0001/0003) beyond
"QUEUE.md holding only 0010's row". So the Given was also built verbatim in a scratch backlog (only 0010's row,
the HEAD templates) and run:
`./next` → `TAKEABLE:  0011 | Slice 0011 | develop | ready`, with row 1 `0010 … not takeable: an outcome, taken
through its slices`; `./next design` → `TAKE      0012`; `./next --drift` → "no drift", rc 0; plus 0013 →
`DRIFT     0013 | parent: 0010, whose Progress does not list it …`, rc 1; capture of a `parent: "0011"`
draft → rc 1 "the hierarchy is two levels", no item, no commit, `next_id` unchanged; capture of a
`parent: "0010"` draft with no position → rc 0, one commit touching only `items/0010-outcome.md` and
`items/0013-third-slice.md`, `- [ ] S3 — 0013 — Third slice` appended, QUEUE.md still one row.

**Mutations, each re-run by this pass in a detached worktree at HEAD (the shared tree was never mutated);
each diff confirmed non-empty, each run tallied:**

| Clause | Mutation (template) | Result |
|---|---|---|
| AC7 prints 0011 / no candidate | `candidate_ids` keeps only `R` (children dropped) | red, 831/3: "bare ./next offers the first open child", "./next develop takes 0011", "./next design takes 0012" |
| AC7 0010 itself offered | `candidate_ids` keeps the epic | red, 829/5: "not the outcome", "./next develop takes 0011" |
| AC7 `./next design` prints 0012 | take loop's stage filter removed | red, 829/5: "./next design takes 0012 …" |
| AC8 names 0013, non-zero | `unlisted` never printed | red, 832/2: "an unlisted child exits non-zero", "and is named" |
| AC8 reports nothing on a well-formed epic | every child reported as unlisted | red, 832/2: "a well-formed epic is no drift", "nothing about 0010-0012" |
| AC9 names the cap, mints no id | grandparent refusal disabled | red, 77/10: "a draft whose parent has a parent exits non-zero", "names the two-level cap", "mints no id …" |
| AC9 no rank position | position refusal disabled | red, 81/6: "a slice draft given a rank position exits non-zero" |
| AC9 appends S3 | append removed from the Progress awk | red, 79/8: "its S3 line is appended …" (read-back also refuses) |
| AC9 adds no row | row appended for the child | red, 79/8 (read-back refuses the capture) |
| AC9 adds no row, read-back also off | row appended and `QUEUE.no-row` check disabled | red, 85/2: "and no QUEUE.md row is added" |
| AC9 all in one commit | an extra empty commit after the capture commit | red, 77/10, including "all in one commit" in the 0243 block |

Control: the unmutated suite above is that run's green.

**NFR — Migration** (`migration-conventions.md`): for this leg, the legacy single-file shape keeps reading. The
live backlog holds 0243 itself in that shape: `.tickets/next` offers its row normally (no "outcome, taken
through its slices"), and `.tickets/next --drift` reports "no drift" over this repo's legacy `parent:` tree,
which the test "a legacy parent: tree with no epic in it is left alone" pins. `capture --split` and the
migration are S4's.

**Always-on (CONVENTIONS_CORE.md):** refusals are loud and change nothing; no secret, egress or log field
added; no UI. Nothing to flag.

**Leg verdict:** S1 passes AC7, AC8 and AC9 and the whole suite. ACs are not ticked on a leg (verify Step 5);
handed back `develop --slice S1` for S2.

### S2 leg — verify `5a26`, 2026-11-29 — PASS (leg; no AC ticked)

Conventions: ../ai-building-conventions (CONVENTIONS_CORE.md, via CLAUDE.md `@../ai-building-conventions/CONVENTIONS_CORE.md`)
Level: `qa_level: unit`. Command run, `commands.unit_by_file` form (attribution): `for t in tests/*.test.sh; do "$t" || true; done`
→ 50 files, 50 tallies, none with a non-zero failed count, no `ABORTED`; so the configured fail-fast
`for t in tests/*.test.sh; do "$t" || exit 1; done` exits 0 on the same tree. Pasted tallies: `claim` "238 passed, 0 failed",
`close` "348 passed, 0 failed", `handoff` "295 passed, 0 failed", `reopen` "reopen: 117 passed, 0 failed",
`next` "834 passed, 0 failed", `capture` "capture: 87 passed, 0 failed".
Copy executed: the repo templates at `16ef9d3` (the tests copy `skills/queue/templates/*` into fixtures);
`.tickets/{next,claim,handoff,close,reopen,capture}` are byte-identical to them (`cmp`). Not the installed 0.9.52 plugin.
`./next --ac-digest 0243 --check`: "0243: ac_digest matches".
Tree: `git status --porcelain` empty at Step 2 and after the last run; dirty set empty, intersection empty: not advisory.

Evidence set: `skills/queue/templates/{claim,handoff,close,reopen,next}`, `.tickets/{claim,handoff,close,reopen,next}`,
`tests/{claim,handoff,close,reopen}.test.sh` (the `0243 S2` blocks, shared `sl_fixture`).

**Clause table (leg ACs)**

| AC | Clause | Kind | Guard |
|---|---|---|---|
| AC1 | Given outcome 0010 listing `S1 — 0011`, `S2 — 0012`, 0011 claimed at develop by token A, 0012 at `next: design`, `ready` | Given | `sl_fixture develop design` + `claim 0011` |
| AC1 | `./claim 0012` succeeds | predicate | "./claim 0012 succeeds beside 0011's claim" |
| AC1 | 0011's item file byte-unchanged | object | "0011's item file is byte-unchanged" (cksum) |
| AC1 | 0011's claim byte-unchanged | object | "0011's claim is unchanged" |
| AC1 | Red: claim refused because a sibling or the epic is held | red | M C1, M C4 |
| AC3 | Given children 0011 and 0012, both at develop, `ready` | Given | `sl_fixture develop develop` |
| AC3 | `./reopen 0012 design "<reason>"` → 0012 at `next: design` | predicate/object | "0012 is at next: design, ready" |
| AC3 | its `## Progress` line is unticked | object | "its Progress line is unticked" (holds trivially for an open slice; the untick itself is pinned by the FR21 done case) |
| AC3 | 0011's item file byte-unchanged | object | "0011's item file is byte-unchanged" |
| AC3 | `./next develop` offers 0011 | predicate | "./next develop offers 0011" |
| AC3 | Red: status written to the epic or to 0011 | red | M R3, M R4 |
| AC3 | Red: reopen demanding a rank position for a child | red | M R1 |
| AC10 | Given the AC1 fixture with 0011 held | Given | fixture + `claim 0011` |
| AC10 | `./claim 0010` succeeds | predicate | "./claim 0010 succeeds on status: active" |
| AC10 | holds only 0010 | qualifier | "the epic's claim writes no row", "only the epic's item is in the claim commit", no-slice-held variant |
| AC10 | `./claim 0012` still succeeds after it | predicate | "./claim 0012 still succeeds after it" |
| AC11 | Given all children done except 0012, held at verify | Given | `sl_fixture verify verify`, close 0011, claim 0012 |
| AC11 | 0012's line ticked | object | "its line is ticked" |
| AC11 | the epic is `done` | object | "the epic is done" |
| AC11 | the epic's row moved to `DONE.md` | object | "the epic's row has left QUEUE.md", "and is in DONE.md" |
| AC11 | all in one commit | qualifier | "all in one commit" + commit's file list |
| AC11 | with a second child still open, the epic stays `active` | qualifier | "with a second slice open, the epic stays active" |

**Mutations, each run by this pass in a detached worktree at `16ef9d3` (the shared tree was never mutated);
each needle matched exactly once, each diff non-empty, the affected test file run per mutation, restored by path:**

| Clause | Mutation (template) | Result |
|---|---|---|
| AC1 Red: refused because a sibling is held | `claim` refuses a slice while any sibling is in-progress | red, 235/3: "./claim 0012 succeeds beside 0011's claim", "0012 is held", "./claim 0012 still succeeds after it" |
| AC1 0011's file unchanged | `claim` of a slice appends to each sibling's file | red, 237/1: "0011's item file is byte-unchanged" |
| AC10 succeeds (Red: `active` refused) | `active` → claimable mapping removed | red, ABORTED 232/3: "./claim 0010 succeeds on status: active" |
| AC10 / AC1 Red: epic's claim refuses a child's | slice claim refuses while the epic holds a token | red, 237/1: "./claim 0012 still succeeds after it" |
| AC10 holds only 0010 | epic claim falls through to the row write | red, 237/1: "with no slice held, the epic's claim still writes no row" |
| AC11 line ticked | tick disabled | red, 341/7: "its line in the epic is ticked", "its line is ticked", "the epic is done" |
| AC11 Red: epic left open | `EPIC_CLOSES` never set | red, 344/4: "the epic is done", "the epic's row has left QUEUE.md", "and is in DONE.md" |
| AC11 Red: closed early | epic always closes | red, 345/3: "with a second slice open, the epic stays active" |
| AC11 all in one commit | epic dropped from the close commit's pathspec | red, 347/1: "which carries the epic, the slice and both tables" |
| AC11 row moved to DONE.md | epic's DONE.md insert skipped | red, 347/1: "and is in DONE.md" |
| AC3 Red: rank position demanded | `queue\|design` stage form removed | red, 106/11: "./reopen 0012 design succeeds", "0012 is at next: design, ready" |
| AC3 line unticked | untick disabled | red, 110/7 (FR21 done case: "its line is unticked, its sibling's is not") |
| AC3 Red: status written to the epic | reopen writes `status: revisit` to the epic | red, 116/1: "no status is written to the epic" |
| AC3 Red: status written to 0011 | reopen rewrites siblings' `status:` | red, 115/2: "0011's item file is byte-unchanged", "./next develop offers 0011" |

Control: after the restores, the worktree read clean and `claim` 238/0, `close` 348/0, `reopen` 117/0.
No clause mutation stayed green, so no gap under the gap test.

**NFR — Migration** (`migration-conventions.md`): for this leg, the legacy single-file shape keeps working
through the writers: this pass claimed 0243 (legacy shape) with `.tickets/claim` and hands it off with
`--slice S2` through `.tickets/handoff`, both at the S2 code. `capture --split` is S4's.

**Always-on (CONVENTIONS_CORE.md):** refusals are loud and change nothing (the epic-held close refusal, the
non-slice reopen refusal, `--slice` on a slice); no secret, egress or log field; no UI. Nothing to flag.
**Not in the FRs, noted for queue:** develop's decision that a done epic reopened by a slice returns at the
bottom of QUEUE.md (FR21 is silent); it is announced in the script's output and is not an AC question.

**Leg verdict:** S2 passes AC1, AC3, AC10 and AC11 and the whole suite. ACs are not ticked on a leg (verify
Step 5); handed back `develop --slice S2` for S3.

### S3 leg — verify `d977`, 2026-11-29 — PASS (leg; no AC ticked)

Conventions: ../ai-building-conventions (CONVENTIONS_CORE.md, via CLAUDE.md `@../ai-building-conventions/CONVENTIONS_CORE.md`)
Level: `qa_level: unit`. Command run, `commands.unit_by_file` form (attribution): `for t in tests/*.test.sh; do "$t" || true; done`
→ 50 files, 50 tallies, every one `0 failed`, no `ABORTED`. So the configured fail-fast
`for t in tests/*.test.sh; do "$t" || exit 1; done` exits 0 on the same tree. Pasted tallies: `next` "861 passed, 0 failed",
`reopen` "reopen: 131 passed, 0 failed".
Copy executed: the repo templates at `79553dc` (the tests copy `skills/queue/templates/*` into fixtures).
`.tickets/{next,claim,handoff,close,reopen,capture}` are byte-identical to them (`cmp`). Not the installed 0.9.52 plugin.
`./next --ac-digest 0243 --check`: "0243: ac_digest matches".
Tree: `git status --porcelain` was empty at Step 2 (fused with the suite start) and again after the last mutation run.
The dirty set is empty, so its intersection with the evidence set is empty: not advisory.

Evidence set: `skills/queue/templates/{next,reopen,claim,close}`, `.tickets/{next,reopen}`, `tests/next.test.sh`
(the `0243 S3` block, `s3_fixture`), `tests/reopen.test.sh` (the `0243 S3` block, `sl_fixture`).

**Clause table (leg ACs)**

| AC | Clause | Kind | Guard |
|---|---|---|---|
| AC2 | Given the AC1 fixture: 0010 listing `S1 — 0011`, `S2 — 0012`, 0011 claimed at develop by token A, 0012 at `next: design`, `ready` | Given | `s3_fixture develop in-progress design ready` + `s3_hold 0011` |
| AC2 | when `./next --drive` runs after 0011's develop dispatch | qualifier | `--started 0011` |
| AC2 | dispatches design on 0012 | predicate/object | "design on 0012, not a wait on 0011" |
| AC2 | beside the running develop leg rather than waiting | qualifier | same; "exits 0 — a dispatch" |
| AC2 | Red: `--drive` dispatching per epic | red | "and never the epic by its own id" |
| AC2 | Red: waiting on 0011 | red | "exits 0 — a dispatch" |
| AC5 | Given child 0011 claimed at verify and next child 0012 at `next: design` | Given | `s3_fixture verify ready design ready` |
| AC5 | when verify passes 0011 (`close_by: verify`) | predicate | test simulates the close (`s3_done`). The literal run below uses the real `./close` |
| AC5 | the next `./next --drive` dispatch for that outcome is design on 0012 | predicate/object | "the next dispatch is design on 0012" |
| AC5 | with no develop session between | qualifier | "with no develop session between" |
| AC5 | Red: `handoff`'s verify → design `--slice` refusal | red | not reached: a child closes, it is never handed off with `--slice` (FR25) |
| AC12 | Given child 0011 `waiting` at design and child 0012 at develop `ready` | Given | `sl_fixture design develop` + waiting edit |
| AC12 | `./next develop` offers 0012 | predicate/object | "./next develop offers 0012 beside the waiting 0011" |
| AC12 | `./reopen 0011 --resume` → 0011 at `next: design`, `ready` | predicate/object | "0011 is at next: design, ready", "the epic's row shows it" |
| AC12 | in one commit | qualifier | "in one commit" |
| AC12 | the same command on a `ready` item exits non-zero | predicate | "the same command on a ready item exits non-zero" |
| AC12 | and changes nothing | object | "and changes nothing" |
| AC12 | Red: a waiting child parking its sibling | red | M N5, N6 |
| AC13 | Given child 0011 at `next: verify`, `ready`, and child 0012 at develop `ready` | Given | `s3_fixture verify ready develop ready` |
| AC13 | `./next develop` does not offer 0012 | predicate | "./next develop does not offer 0012" |
| AC13 | `./next --drive --propose` does not offer 0012 | predicate | "--drive --propose dispatches no develop of 0012", "and names 0012 in no proposed gate" |
| AC13 | until 0011 is `done`, or is at `queue` or `design` | qualifier | "with 0011 done / at design / at queue, 0012 is offered" |
| AC13 | Red: two build legs of one outcome open at once | red | M N1–N3 |

**Literal run.** The test fixtures for AC2 and AC5 set state with `sed` rather than through the scripts. So each leg AC was
also built verbatim in a scratch backlog (only 0010's row, the HEAD templates) and driven by the real scripts:
- AC2: `./claim 0011` (token issued) at develop, then `./next --drive --started 0011` → `DISPATCH  design 0012`, rc 0.
- AC5: `./claim 0011` at verify, then `./close 0011 <token>`, then `./next --drive --completed verify:0011` → `DISPATCH  design 0012`, rc 0, with no develop line.
- AC12: `./next develop` → `TAKE      0012`. `./reopen 0011 --resume` → "resumed 0011: next design, status ready (its row is 0010's)", rc 0, `next: design`/`status: ready`, +1 commit, row `| 0010 | Outcome | design | ready |`. Run again → "refusing to resume 0011: … only a waiting item is resumed", rc 1, HEAD and tree unchanged.
- AC13: `./next develop` → `SKIP      0012 | one build leg per outcome, and 0011 holds it (0243 FR23)`. `--drive --propose` → `DISPATCH  verify 0011`, with no 0012. With 0011 at design → `TAKE      0012`. With 0011 closed through `./close` → `TAKE      0012` and `DISPATCH  develop 0012`.

**Mutations.** This pass ran each one itself, each in its own detached worktree at `79553dc`, so the shared tree was never
mutated. Each needle matched exactly once, each diff was non-empty, and the affected test file was run per mutation:

| Clause | Mutation (template) | Result |
|---|---|---|
| AC13 `./next develop` does not offer 0012 | N1: take-loop `lane_holder` check off | red, 856/5: "./next develop does not offer 0012", "and says which slice holds the lane", "nor while 0011 is held at verify", … |
| AC13 `--drive --propose` does not offer 0012 | N2: walk's `lane_holder` check off | red, 859/2: "and --drive keeps 0012 out of the gate", "a gate formed for another outcome leaves 0012 out …" |
| AC13, the develop gate pool | N3: `takeable_develop` lane check removed | red, 860/1: "and 0012 does not join it" |
| AC2 design on 0012 / Red: waiting on 0011. AC5 design on 0012 | N4: `crow_for` returns the bare (empty) row for a child | red, 852/9: "design on 0012, not a wait on 0011", "a scope naming the outcome brings its slices", "the next dispatch is design on 0012", "exits 0 — a dispatch" ×2, … |
| AC12 Red: a waiting child parking its sibling (`./next develop`) | N5: an epic offers only its first open child | red, reopen 130/1: "./next develop offers 0012 beside the waiting 0011" |
| FR6 in `--drive` | N6: waiting-slice branch off | red, 860/1: "develop 0012 is dispatched past the waiting 0011" |
| AC12 on a `ready` item exits non-zero and changes nothing | R1: waiting check off | red, reopen 130/1: "and says why". The outcome still held under the mutation, because resuming a `ready` item at its own stage writes identical bytes and the empty commit fails, so rc≠0 and nothing changes. The message assertion is what catches it. Not a gap under the gap test |
| AC12 0011 is at `next: design`, `ready` | R3: status written as `waiting` (read-back adjusted) | red, reopen 127/4: "0011 is at next: design, ready", … |
| AC12 the row (FR15) | R2: QUEUE.md write dropped | red, reopen 128/3: "the epic's row shows it", "and its own row shows it", … |
| AC12 in one commit | R4: QUEUE.md and the item committed separately | red, reopen 129/2: "in one commit", "which carries the item and QUEUE.md only" |

Control: the unmutated whole-suite run above (`next` 861/0, `reopen` 131/0). After the runs, `git worktree list` shows only the
main checkout and `git status --porcelain` is empty. No clause mutation stayed green, so there is no gap under the gap test.

**NFR — Migration** (`migration-conventions.md`), for this leg: the legacy single-file shape keeps working through the
writers. This pass claimed 0243 (legacy shape) with `.tickets/claim` at the S3 code and hands it off with `--slice S3`.
`capture --split` belongs to S4.

**Always-on (CONVENTIONS_CORE.md):** refusals are loud and change nothing (`--resume` on a non-waiting, held or
stage-less item). No secret, egress or log field was added, and there is no UI. Nothing to flag.
**Newly reachable:** `--drive` now dispatches design on a sibling beside a held develop leg. The two files collide only
where the 0188 file-overlap rule already applies; the fixture gives 0012 a separate file for this reason.
**Not in the ACs, noted for queue:** develop decided that `./claim` does not refuse a lane-held slice named by explicit id.
FR23 says "takeable" and AC13 names only `./next develop` and `--drive --propose`, so this is not an AC question.

**Leg verdict:** S3 passes AC2, AC5, AC12 and AC13 and the whole suite. ACs are not ticked on a leg (verify Step 5).
Handed back `develop --slice S3` for S4.

### S4 closing leg — verify `1767`, 2026-11-29 — PASS (closing verify: every AC)

Conventions: ../ai-building-conventions (CONVENTIONS_CORE.md, via CLAUDE.md `@../ai-building-conventions/CONVENTIONS_CORE.md`)
Level: `qa_level: unit`. The command run was the `commands.unit_by_file` form, for attribution: `for t in tests/*.test.sh; do "$t" || true; done`.
It reported 50 files and 50 tallies, every one `0 failed`, with no `ABORTED`. So the configured fail-fast
`for t in tests/*.test.sh; do "$t" || exit 1; done` exits 0 on the same tree. Pasted tallies: `capture: 160 passed, 0 failed`, `close` "348 passed, 0 failed", `next` "861 passed, 0 failed".
Copy executed: the repo templates at `576e809`, which the tests copy into fixtures. `.tickets/{next,claim,handoff,close,reopen,capture}` are byte-identical to them (`cmp`). This was not the installed 0.9.52 plugin.
`./next --ac-digest 0243 --check`: "0243: ac_digest matches".
Tree: `git status --porcelain` was empty at Step 2 (fused with the suite run) and again after the last mutation run. So the dirty set is empty, and its intersection with the evidence set is empty: not advisory.

Evidence set: `skills/queue/templates/capture`, `tests/capture.test.sh` (the `0243 S4` block, `split_fresh`, and the 0243 AC9 block), and the S1–S3 evidence sets above. The live migration: `.tickets/items/{0244,0248,0249,0238,0250,0251,0240}-*.md`, commits `675643a` and `1396a42`. The prose and `CHANGELOG.md` are from `e08fabb`.

**Why S1–S3's ACs stand at the closing leg.** Since the S3 verify (`79553dc`), only `skills/queue/templates/capture` and `tests/capture.test.sh` changed among the scripts and tests (`git diff --stat 79553dc HEAD -- skills/queue/templates tests`). The guards and code those legs' mutations reddened for AC1, AC2, AC3, AC5, AC7, AC8 and AC10–AC13 are byte-identical, and green in this run. AC9 lives in `capture`, which did change, so two of its mutations were re-run here (below).

**Clause table (S4's ACs; S1–S3's tables are above and reused)**

| AC | Clause | Kind | Guard |
|---|---|---|---|
| AC4 | Given a single-file sliced item with three slices (one ticked, one specified, one `unspecified`) and a matching `ac_digest:` | Given | `split_fresh` (S1 ticked, S2 specified, S3 unspecified, stamp from `--ac-digest`) |
| AC4 | `./capture --split <id>` runs | predicate | `run --split 0003`, "exits 0" |
| AC4 | Every stamped AC lands in exactly one child | predicate/quantifier (3 ACs, 2 children) | "AC1/AC2 sits in exactly one item file", per-child entries |
| AC4 | each child's `./next --ac-digest <child>` entries equal the item's pre-split entries for those ACs | object/quantifier | "S1's child carries AC1 …", "S2's child carries AC2 and AC3 …", "stamp checks (matches)" |
| AC4 | The children are done, at develop `ready`, and at design, in that order | object | "the children are done, at develop ready, and at design ready, in that order" |
| AC4 | The epic's `## Progress` lists their ids in FR13's form | object | "the outcome's Progress lists them in FR13's form" |
| AC4 | It is all one commit | qualifier | "makes exactly one commit", the commit's file list |
| AC6 | the whole suite exits 0 | predicate | the run above |
| AC14 | Given AC4's fixture | Given | `split_fresh` per case |
| AC14 | with the item claimed | qualifier | "the item claimed: …" |
| AC14 | with its `ac_digest:` not matching `./next --ac-digest <id>` | qualifier | "ac_digest not matching: …" |
| AC14 | with a stamped AC named on no slice line | qualifier | "a stamped AC on no slice line: …" |
| AC14 | exits non-zero, names the cause | predicate ×2 | per case |
| AC14 | leaves the backlog's tree and history unchanged | object ×2 | per case: fingerprint and HEAD |

**Mutations.** This pass ran every one itself, in detached worktrees at `576e809`, so the shared tree was never mutated. Each needle matched exactly once, each diff was non-empty, and each mutation was restored by path:

| Clause | Mutation (`capture`) | Result |
|---|---|---|
| AC4 every stamped AC in exactly one child | X1: a moved AC line is also printed to the outcome | red, 127/33 (the split's read-back refuses: "exits 0", "makes exactly one commit", …) |
| AC4 each child's entries equal the pre-split entries | X2: the child's stamp is not written | red, 158/2: "0008's stamp checks (matches)", "0009's …" |
| AC4 done, develop, design, in that order | X3: a ticked slice's child is not done | red, 154/6: "… in that order", "the ticked slice's child has a DONE.md row", … |
| AC4 same, the `unspecified` → design | X4: the stage is always develop | red, 155/5: "… in that order", "./next design now takes the outcome through its child 0010", … |
| AC4 Progress in FR13's form | X5: Progress lines are left as they were, with the read-back's Progress check also off | red, 156/4: "the outcome's Progress lists them in FR13's form", … |
| AC4 all one commit | X6: an extra commit of config.yml before the split commit | red, 158/2: "makes exactly one commit", "the commit carries …" |
| AC14 with the item claimed | X7: the claim check is off | red, 156/4: all four "the item claimed: …" |
| AC14 `ac_digest:` not matching | X8: the `--check` result is ignored | red, 156/4: all four "ac_digest not matching: …" |
| AC14 a stamped AC on no slice line | X9: the no-slice-line check is off | red, 159/1: "names the cause". The refusal and the unchanged tree still held, because the read-back refuses, so the message assertion is what catches it. Not a gap under the gap test |
| AC9 names the two-level cap, mints no id (re-run: `capture` changed) | the grandparent refusal is off | red: "a draft whose parent has a parent exits non-zero", "names the two-level cap", "mints no id and changes nothing", … |
| AC9 appends its S3 line (re-run) | the new line is not printed in the append branch | red: "its S3 line is appended to the outcome's ## Progress", "all in one commit", … |

A first AC9 append mutation hit the no-`## Progress` branch. The AC9 fixture never reaches that branch, so the mutation stayed green (160/0). It tested the wrong branch, not the guard, and was retargeted (row above).
Control: `capture: 160 passed, 0 failed` in the worktree after the restores. The worktrees were then removed: `git worktree list` shows only the main checkout.

**NFR — Migration** (`migration-conventions.md`): holds, and is guarded. The old single-file shape still reads: 0240 (legacy, under 0128) and 0243 itself are offered and handed off as before, and the S1–S3 legs pin this. The migration was done by script, one commit each: `675643a` (0244 → 0248, 0249) and `1396a42` (0238 → 0250, 0251). 0244's pre-split stamp `AC1…AC10` is exactly the union of 0248's `AC2 AC6–AC10` and 0249's `AC1 AC3–AC5`, each digest unchanged, and `--check` matches on both. 0238 had no criteria, so its children are stampless (`absent`), which is its shape. `./next --drift`: "no drift", rc 0. AC4's fixture and the split's own read-back are what would red.

**Prose (FR8, FR11, FR28), checked by reading** (no guard, per `CLAUDE.md` *Tests*): `e08fabb` states the child model in `references/CONCURRENCY.md` (*A stage writes only the ticket it holds*) and in design, develop, verify, queue and sprint. Design's own-slice rule is now a sibling consequence naming the child id, with the legacy exception kept. Verify names how a slice closes. The text agrees with the scripts' behaviour shown above. The `CHANGELOG.md` `## Unreleased` entries (seven, written by develop) describe the behaviour this pass checked, including the upgrade step for `--split`. So the close adds no `--note`.

**Always-on (CONVENTIONS_CORE.md):** refusals are loud and change nothing (AC14). No secret, egress or log field was added, and there is no UI. The repo stays company-agnostic. Nothing to flag. **Newly reachable:** `--split` writes several items in one commit, under the backlog lock and only while nothing is held. AC14's held case and the lock case pin this.

**Verdict:** PASS on AC1–AC14 and the Migration NFR. Closed by `./close`.
