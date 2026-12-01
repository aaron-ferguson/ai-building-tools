---
id: "0256"
title: Split a child into sibling children under the same parent, never a grandchild, and let a sprint route to queue to do it
type: feature
next: design
status: in-progress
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
  - skills/queue/templates/next
  - .tickets/next
  - tests/next.test.sh
  - skills/queue/templates/item.md
  - .tickets/item.md
  - skills/queue/SKILL.md
  - skills/sprint/SKILL.md
  - tests/sprint.test.sh
  - CHANGELOG.md
claimed_by: "f8f8"
claimed_at: 2026-12-01T16:38:16Z
touches:
ac_digest: AC1=8cb61941 AC2=c8ed870b AC3=1a6a0928 AC4=238e6af1 AC5=4ad47cc8 AC6=2b39692f AC7=58dbb3c6 AC8=79970de2 AC9=984ea79b AC10=cdc43071 AC11=5812e265
slice: S3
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
- FR9 — *(unspecified, S4)* A sprint may route between itself and `queue` mid-run to split a ticket
  and order the pieces, so the parent's whole work is finished in the same sprint. See the open
  question below.
- FR10 — `CHANGELOG.md` `## Unreleased` gains one entry per behaviour: `--split` on a child, the
  legacy-parent conversion, and (with S4) the sprint route.

## Non-functional requirements

| Dimension | Requirement for this item | How it would red | Convention |
|---|---|---|---|
| Migration / schema | A legacy parent's existing children stay reachable and drift-clean after the conversion, and no closed child's record is rewritten | AC7: skip the history lines and `--drift` prints the `does not list it` line; AC8: a closed child's file differs | `migration-conventions.md` |
| Observability | A split never loses a criterion: every stamped AC lands in exactly one piece with its pre-split digest | AC3: drop one AC from the move and the read-back refuses | `observability-conventions.md` |
| Documentation | The rule lives in the template comment and queue's Step 1, and the CHANGELOG names each behaviour | AC10 and AC11 are readings | `documentation-conventions.md` |

## Waiting on

### Outcome
A sprint finishes a parent's whole work in one run. When a ticket turns out to need splitting
mid-run, the run splits it (S1–S3's `./capture --split`) and carries on through the pieces instead of
stopping (the person's rule, *Problem*).

### Where it stands
S1–S3 are built and passed verify (3aa9). S4 (FR9) is `unspecified`. Prepared by design a92b on
2026-12-01 in unattended sprint run-20261201T152824Z. The trigger was not decided: it changes what an
unattended supervisor may cause to be written, which is an architecture and authority choice
(`coding-conventions.md` → *What Not to Delegate to AI*; `design` Step 3). Nothing else in this ticket
waits on it.

Facts re-read on 2026-12-01, all repo-relative:
- **Today a split is an escalation.** `skills/sprint/SKILL.md:1008-1009` lists "a ticket that needs
  splitting" with the escalations: name what must be decided, and stop.
- **The route already exists for a contract repair.** `skills/sprint/SKILL.md:370-377` and `./next
  --help` (*Every RE-ENTRY is routed*): an in-scope row that verify, develop or design hands to `next:
  queue` gets `DISPATCH  queue <id>`, and `--completed queue:<id>` resumes the run.
- **New siblings are in scope with no new code.** `skills/queue/templates/next:1641-1648`: an epic
  named in `--scope` adds its open `## Progress` children to the scope. `FAMILY` is recomputed on
  every call, and the sprint passes the whole scope on every call (`--help`). Siblings minted under
  an in-scope epic are therefore taken on the next `--drive`.
- **Develop already notices the need.** `skills/develop/SKILL.md:603` lets develop re-split or
  re-order unticked slices with a dated note. `skills/develop/SKILL.md:310-313` says "ask before
  splitting them out; only `queue` writes the row".
- **A split narrows nothing.** `./capture --split` keeps every stamped AC and its pre-split digest,
  and refuses if the read-back fails (AC3, verified red by 3aa9). Queue's unattended bar covers only a
  narrowing (`skills/queue/SKILL.md:174-182`).

### What needs you
Choose the S4 trigger: should a stage's hand-off to `next: queue` let an unattended sprint split a
ticket and carry on, with no person confirming? A sprint today escalates every split
(`skills/sprint/SKILL.md:1008`). Lifting that widens what a supervisor causes to be written without a
person, so it is an architecture and authority call, not a fact.

### Options
#### Option A — The stage asks, `--drive` routes it like a contract repair, and no confirmation
Develop (or design) finds that the slice it holds is more than one leg. It writes that slice's
`## Progress` lines (which develop may already do, `skills/develop/SKILL.md:603`) and adds a dated
*Notes & decisions* line `split requested: <why>`. It then releases with `./handoff <id> <token>
queue`. `--drive` already prints `DISPATCH  queue <id>` for an in-scope row. The queue pass runs
`./capture --split <id>` and hands the child back to `develop`. The siblings come in through the
epic's scope expansion. The sprint's escalation list drops "a ticket that needs splitting" for an
in-scope ticket. An out-of-scope one stays an escalation.
Pros: it reuses the re-entry route with no new `--drive` state. The stage that saw the size problem
is the one that says so. Every AC is kept, so nothing the person confirmed is lost.
Cons: the supervisor no longer stops for a split. A split the person would have shaped differently
(piece order, piece boundaries) lands unseen until the run ends, and undoing it means editing by hand.
Would have to be true: the person accepts "a split narrows nothing" as enough to write unattended,
in the same way queue's repair rule already does.

#### Option B — As A, but each unattended split waits for a person
The same signal and route. The queue pass writes the split plan (which slice becomes which piece)
into `## Waiting on` and hands off `waiting` instead of running `--split`. `--drive` steps over the
row while other in-scope work is takeable (`./next --help`, the waiting step-over).
Pros: no structure is written without a person. The plan is ready to approve in one line.
Cons: the run stalls on that ticket until the person checks in. That is what the person's rule asks
to avoid ("everything should happen within the same sprint").
Would have to be true: the person wants splits reviewed more than they want the run to finish
unattended.

#### Option C — The supervisor splits at scope confirmation, from the ticket's size
At `--propose`, a ticket whose open slices exceed one leg is split before the first dispatch, and
the person approves it with the scope.
Pros: confirmed up front, with nothing mid-run.
Cons: it is blind to the case that needs it. 0240 outgrew its leg only once it was being built, and
`size` is a prediction made before any criteria existed (`design` Step 4). It also has the
supervisor judging a contract, which it is barred from doing (`skills/sprint/SKILL.md:1003`).
Would have to be true: the splits that matter are visible from the backlog before any work starts.

### Recommendation
**Option A, with the split confined to the confirmed scope.** It is the only option that meets the
person's rule of a parent's work done in one sprint. It needs no new `--drive` route: the trigger is
an existing hand-off, and the siblings join the scope through an existing expansion. Its one risk is
that a split lands unseen. That is the same risk an unattended contract repair already carries, and
it is bounded the same way: every AC is kept, and `--split` refuses rather than lose one. On A, S4's
criteria would name (1) the develop and design hand-off with its `split requested:` note, (2) queue
Step 1's row that runs `--split` on that note and hands the child to `develop`, (3) the sprint's
escalation list without in-scope splits, and (4) a `tests/next.test.sh` fixture showing that siblings
minted under an in-scope epic are dispatched on the next `--drive` call.

### What to do
Reply with "S4: A", "S4: B" or "S4: C", or with a variation. Then run `/ai-building-tools:design 0256`,
which records the choice and writes S4's FRs and ACs. First set `status: ready`, which `./next
--waiting` will show is still pending until then.

### If no answer
S4 waits, and nothing else does. S1–S3 are built and verified, so the ticket cannot close until S4
is settled. A sprint keeps escalating any ticket that needs splitting, as `skills/sprint/SKILL.md:1008`
says today, and the person runs `./capture --split` by hand.

## Acceptance criteria

- [ ] AC1 — Given a fixture epic 0010 whose `## Progress` lists child 0011, and 0011 holds `## Progress`
  lines S1 (discharges AC1) and S2 (discharges AC2), when `./capture --split 0011` runs, then it exits
  0, 0011 still exists with `parent: "0010"` and holds AC1 only, and a new item holds AC2 with
  `parent: "0010"`, not `parent: "0011"`. Red: restore the two-level refusal, and it exits non-zero.
  (`tests/capture.test.sh`)
- [ ] AC2 — Given AC1's fixture with 0010's Progress reading `S1 — 0011`, `S2 — 0012`, when the split
  runs, then 0010's Progress reads `S1 — 0011`, `S2 — <new id>`, `S3 — 0012`, in that order. Red:
  append the new line at the end of the section. (`tests/capture.test.sh`)
- [ ] AC3 — Given AC1's fixture, when the split runs, then `./next --ac-digest` over 0011 and the new
  item together prints the same `AC1=` and `AC2=` values 0011 printed before, and `--check` passes on
  both. Red: renumber the moved AC to its own `AC1`. (`tests/capture.test.sh`)
- [ ] AC4 — Given AC1's fixture, when the split runs, then 0011's `relates:` names the new id and the
  new item's names 0011, and 0011 has no `## Progress` section. Red: skip the `relates:` write.
  (`tests/capture.test.sh`)
- [ ] AC5 — Given AC1's fixture with 0011 claimed, when `--split 0011` runs, then it exits non-zero
  naming the claim, and `git status --porcelain` is empty. Red: drop the hold check.
  (`tests/capture.test.sh`)
- [ ] AC6 — Given child 0011 with a single unticked slice line, when `--split 0011` runs, then it
  refuses naming the slice count. Red: accept one slice. (`tests/capture.test.sh`)
- [ ] AC7 — Given a rowless legacy parent 0020 with closed child 0021, withdrawn child 0022, and open
  child 0023 holding a `QUEUE.md` row and two slice lines, when `--split 0023` runs, then `QUEUE.md`
  holds a 0020 row where 0023's row was and no 0023 row, and 0020's Progress lists 0021 and 0022
  ticked before 0023 and the new sibling. `./next --drift` prints no `does not list it` line. Red:
  skip the history lines. (`tests/capture.test.sh`)
- [ ] AC8 — Given AC7's fixture, when the split runs, then the files of 0021 and 0022 are
  byte-identical to before. Red: write a Progress note into a closed child. (`tests/capture.test.sh`)
- [ ] AC9 — Given AC7's fixture plus a second open child 0024 with its own row, when `--split 0023`
  runs, then it refuses naming 0024 and changes nothing. Red: convert the parent anyway.
  (`tests/capture.test.sh`)
- [ ] AC10 — Given a rowless legacy parent 0030 with no child holding a row, when `./capture <draft
  with parent: "0030">` runs, then it refuses asking for a position, and no Progress line is written.
  Red: today's behaviour, a Progress line on a rowless parent. (`tests/capture.test.sh`)
- [ ] AC11 — Given `skills/queue/templates/item.md`, `skills/queue/SKILL.md` and `CHANGELOG.md`, when
  read, then the `parent:` comment states the sibling rule, Step 1 says `--split` works on a child,
  and `## Unreleased` names both script behaviours. A reading (`CLAUDE.md`, *Tests*). Red: any of
  the three absent.

## Progress

**One outcome is one ticket, even across many sessions**; its slices are worked in order, each about
one develop session's work (`product-definition-conventions.md` → "Slice Vertically and Thinly").

- [x] S1 — `./capture --split` on a child yields siblings under the same parent, related and ordered (FR1–FR5) — discharges AC1, AC2, AC3, AC4, AC5, AC6
- [x] S2 — a rowless legacy parent is converted into a ranked epic, not left unreachable (FR6, FR7) — discharges AC7, AC8, AC9, AC10
- [x] S3 — the rule in the item template and queue Step 1, and the CHANGELOG (FR8, FR10) — discharges AC11
- [ ] S4 — a sprint routes to `queue` mid-run to split a ticket and order the pieces (FR9) — unspecified

## QA plan

- **Why that level:** `./capture` and `./next` are fixture-tested shell scripts; `tests/capture.test.sh`
  already builds outcome fixtures for `--split` (0243 S4), and the child case extends them.
- **Specific checks:** AC1–AC10 in `tests/capture.test.sh`, each named mutation applied once; the whole
  `tests/*.test.sh` suite, since `tests/backlog-scripts-installed.test.sh` compares the template and
  installed copies; AC11 read from the files.

## Out of scope

- Splitting an outcome (an item with no `parent:`), which `--split` already does (0243 FR26).
- Converting every legacy parent in a backlog at once; FR6 converts the one a split or capture names.
- Choosing where a split's pieces go beyond "directly after the child, in slice order". Any other
  order is a person's or `queue`'s re-rank of unticked lines.
- `--drive --scope`'s step-over for out-of-scope rows, which is 0252.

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

### Open design question for S4

This is for S4. The ticket goes to `design` when S4 is next, and S1–S3 are buildable now.

- **Question:** what signals mid-run that a ticket needs splitting, and how does `--drive` route
  it? The candidates: a develop or design hand-off to `next: queue` with a split request in the
  outcome, which `--drive` dispatches as a `queue` pass like a contract repair; a supervisor
  judgement from the size of the ticket at confirmation; or `verify`. After the split, are the new
  siblings in scope automatically? An epic in `--scope` already expands to its children (`next`,
  the `--scope` loop). Must a person confirm a split made unattended, given that a split narrows
  nothing (every AC is kept) and queue's unattended rule bars only a narrowing?
- **Why it blocks specification:** the criteria for S4 name a hand-off shape, a `--drive` output line
  and a sprint Step, and none can be written until the trigger is chosen.
- **Settle it with:** `/ai-building-tools:design`. Read `skills/sprint/SKILL.md` (Step 2's routing,
  the re-entry paragraph), `./next --help`'s re-entry block, and queue's Step 1 re-specify rules.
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
