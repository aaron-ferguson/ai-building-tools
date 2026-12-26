---
id: "0069"
title: Add a live domain-model and decision-record discipline to design and develop
type: feature
next:
status: done
qa_level: verify
size: m
created: 2026-08-26
source: agent
parent:
blocked_by: []
relates: ["0070", "0071"]
ac_digest: AC1=0cb68499 AC2=5fe903b5 AC3=e4dcf79d AC4=a6aa671d AC5=b5c8fbe0
expects:
  - skills/design/SKILL.md
  - skills/develop/SKILL.md
claimed_by:
claimed_at:
touches:
closed: 2026-12-26
---

## Problem

Neither `/design` nor `/develop` maintains a running glossary of a project's own domain
vocabulary, or a log of why a hard-to-reverse decision was made a particular way. `/design`
Step 4 records the answer to one question in *Notes & decisions* on the ticket that asked it, but
that record lives inside one item file and is never cross-referenced from the next ticket that
touches the same concept — so a term gets redefined, or a rejected alternative gets proposed
again, with nobody noticing it already happened. `/develop` Step 4 says nothing about checking
whether the code it's about to write agrees with vocabulary the project already settled on.

A comparable external skill (`domain-modeling`, from a third-party skills repo surveyed
2026-08-26) keeps a single `CONTEXT.md` glossary per project (or a `CONTEXT-MAP.md` fanning out to
one per bounded context) and a `docs/adr/` folder, both updated inline the moment a term or
decision resolves, and offers an ADR only when a decision is **hard to reverse**, **surprising
without context**, and **the result of a real trade-off** — all three, or skip it. That three-part
test is worth adopting regardless of where the discipline ends up living, because it is what stops
every `/design` verdict from becoming a written record nobody needed, and every one that *did*
need it from staying only in a chat log.

## Functional requirements

Settled by design `c16e`, 2026-12-13 (*Notes & decisions*). No new skill: two existing skill files
change, and the decision-record rules stay in the conventions they already live in.

- FR1 — `skills/design/SKILL.md` Step 4 gains a **glossary** rule, placed beside *Standing* and
  outside the sibling-consequence hand-off: when a pass resolves what a project's own domain term
  means (or rejects a meaning for it), it adds or corrects that term's entry in `docs/glossary.md` in
  the same pass, before the release. One entry per term: the term, its meaning in one or two
  sentences, any rejected meaning or synonym, the date and the item id that resolved it. The file
  is created by the first resolved term and never scaffolded empty. It is committed by pathspec on
  its own, since several sessions may write it (`references/CONCURRENCY.md`, *The working tree is
  shared too*). This rule and the entry format are stated once, there, and nowhere else.
- FR2 — The decision-record threshold, location and format are **cited, not stated**: design Step 4's
  *Standing* paragraph names `documentation-conventions.md` → *Decision Records* (technical, under
  `docs/decisions/`) and *Business Decision Records* (product, under `bdr/`) as where the record goes
  and what earns one. The skill writes no ADR threshold of its own, including the three-part test.
- FR3 — `skills/develop/SKILL.md` Step 2, beside the sibling-staleness grep, gains a **vocabulary
  check**: when `docs/glossary.md` exists, read the entries for the terms the item names before
  building and use them in code and prose. A ticket using a term against its glossary meaning is a
  stale contract, handled as that step already handles one (say so and ask, or escalate
  unattended), and is not built literally. `develop` never writes the glossary. A term it has to
  coin is noted in the item's *Notes & decisions* for the next design pass.
- FR4 — Absent `docs/glossary.md`, nothing in either skill creates, requires or mentions-as-missing
  it: a project without resolved terms pays nothing.

## Non-functional requirements

| Dimension | Requirement for this item | Convention |
|---|---|---|
| Documentation | The glossary/ADR file format and location are specified once, in the skill(s), and not restated per project | `documentation-conventions.md` |

## Acceptance criteria

- [x] AC1 — Given a project with no `docs/glossary.md`, when a design pass resolves a domain term,
  then `skills/design/SKILL.md` Step 4 directs it to create the file at that point with that one
  entry, and no step in either skill creates it otherwise (FR1, FR4).
- [x] AC2 — Given `skills/design/SKILL.md`, when read, then the glossary rule and its entry format
  appear once, in Step 4 beside *Standing*, and the sibling-consequence paragraph is unchanged (FR1).
- [x] AC3 — Given `skills/design/SKILL.md` and `skills/develop/SKILL.md`, when read, then neither
  states an ADR threshold of its own, and design's *Standing* paragraph cites
  `documentation-conventions.md`'s *Decision Records* and *Business Decision Records* by name (FR2).
- [x] AC4 — Given `skills/develop/SKILL.md` Step 2, when read, then it directs reading
  `docs/glossary.md` when present, treats a ticket term contradicting it as a stale contract, and
  never directs writing the glossary (FR3).
- [x] AC5 — Given the suite, when run after the change, then every `tests/*.test.sh` is green and no
  new test greps the added prose (`CLAUDE.md`, *Tests*).

## QA plan

- **Level:** verify — a reading of the two skill files against AC1–AC4, plus the suite for AC5.
- **Why this level:** the deliverable is skill prose; nothing executable is added, and a prose guard
  is forbidden here (`CLAUDE.md`, *Tests*).
- **Specific checks:** read design Step 4 and develop Step 2 against each AC; diff both files to
  confirm nothing outside those two steps changed; run the suite.

## Out of scope

- Building the glossary/ADR content for any specific project (including this one — `company:
  none` means this repo carries no domain to model beyond its own vocabulary).
- A cross-project search over multiple `CONTEXT.md` files.

## Notes & decisions

- Captured 2026-08-26 from a comparison against a third-party skills repo (`grill-with-docs` /
  `domain-modeling`, github.com/mattpocock/skills). Routed to `design` on trigger 1: which of two
  real shapes this takes changes the acceptance criteria, and neither shape can be ruled out from
  the SKILL.md files alone.
- Relates conceptually to 0071 (decision-map mode) and 0070 (diagnosing-bugs): the surveyed repo
  composes a `grilling` + `domain-modeling` pair from inside its bug-diagnosis and decision-map
  flows, so if 0071 or 0070 land first, revisit whether they should call into whatever this ticket
  produces rather than inventing their own vocabulary-recording step. Not a `blocked_by` — none of
  the three is gated on another's ticket closing, only on being aware of the others when their
  design questions are settled.
- **2026-11-27 (queue `e782`, resolving 0242's *Sibling consequences — 2026-11-27, design `213b`*).**
  Two things the design pass on this ticket must read, neither changing a criterion here yet.
  (1) 0242 S13 (FR67, FR68, FR70) rewrites `skills/design/SKILL.md` Step 4, the step this ticket also
  extends: a decision that changes another item is recorded in the held item under
  `### Sibling consequences` and handed to `queue`, and design writes no other item. This ticket's
  records go to project-level files, not to items, so the two do not contradict; place the record
  step beside that hand-off, not inside it, and build against Step 4 as 0242 leaves it. (2) The QA plan's
  *scoped greps for the three-part ADR test* and AC3's "appears verbatim, once" are prose guards,
  which `CLAUDE.md`, *Tests*, forbids ("No new guard greps prose"); the design pass chooses a check
  that is a reading or a script, and `qa_level` with it.
- **2026-12-13 — design `c16e`: decision.** *Fold the discipline into the two existing skills; add no
  third skill.* Rejected, a standalone `domain-modeling` skill called from `design` and `develop`:
  the suite has no skill that invokes another, shared rules live in `references/*.md` and the
  conventions, and a called skill loads its whole instruction file into the caller's turn, the cost
  *One skill per session* exists to avoid (queue's file was measured at 5,699 tokens and USD 0.67 for
  one use, design SKILL.md *Step 4* preamble). The added prose is a few sentences per skill, so a
  separate file would cost more than the rule it carries. That alternative wins only if a third flow
  (0070, or a revived 0071) needs the same write step, and then the rule moves to a
  `references/` file, still not a skill.
- **FR3 of the original (does a convention govern decision records?) is answered "yes, already".**
  Re-read 2026-12-13: `documentation-conventions.md` → *Decision Records* sets location
  (`docs/decisions/NNN-short-title.md`), format and threshold ("expensive to reverse **or** was
  genuinely debated"), and *Business Decision Records* covers product decisions under `bdr/`. Design
  Step 4 *Standing* already writes there. So the toolkit adds no ADR mechanism, and the original FR2,
  "the skill states the three-part test", is **changed**: design states no standards of its own
  (its preamble), and a skill threshold stricter than the convention's would contradict it. The
  three-part test (hard to reverse **and** surprising **and** a real trade-off) is offered to the
  conventions repo as a finding instead, parked there 2026-12-13.
- **No convention governs a glossary** (grep of the conventions repo, 2026-12-13), so this toolkit's
  rule is the first one, which the original FR3 allowed. Location `docs/glossary.md`, not the
  surveyed repo's root `CONTEXT.md`: prior art puts on-demand records under `docs/`
  (`docs/decisions/`), and `documentation-conventions.md` *Where Knowledge Lives* keeps
  always-loaded files lean. `develop` reads it and does not write it, so one stage owns the file's
  content and a build cannot redefine a term mid-implementation.
- **Criteria accounting.** AC1 kept, re-pathed to `docs/glossary.md`. AC2 (do not offer an ADR that
  fails a test) dropped: the threshold is the convention's, not this skill's. AC3 ("appears
  verbatim, once" by scoped grep) replaced by a reading (new AC2, AC3), per 0242's 2026-11-27 note and
  `CLAUDE.md` *Tests*. AC4 and AC5 added. `qa_level: verify` confirmed; no `close_by` needed.
- **Placement**, per the 2026-11-27 note: 0242 is `done`, so Step 4 is built against as it stands;
  the glossary rule sits beside *Standing*, not inside the sibling-consequence hand-off.
- **Sibling state observed 2026-12-13:** 0070 `next: design`, unheld (no criterion here changes it);
  0071 withdrawn; 0214 holds `skills/develop/SKILL.md` in `expects` under claim `1727`, so `develop`
  on this row waits for or coordinates with that hold. No sibling consequence.
- **2026-12-26 — built (develop `27ae`), 6c2a99c4.** The glossary rule sits in design Step 4 directly above
  *Standing*, so *Neither* still reads as the alternative to the cases before it; the sibling-consequence
  paragraph is byte-identical. The vocabulary check sits in develop Step 2 directly after the
  sibling-staleness paragraph.
  - *Standing* used to list what a record holds ("the question, the answer, what was rejected and why, and
    the date"). FR2 says the format is cited, so that list is gone and the two sections are named instead.
  - `skills/design/SKILL.md` was 22 bytes under the size goal, so the rule took it over. FR1 fixes where
    the rule lives, so a reason is recorded in `tests/skill-size.test.sh` rather than the rule moved. That
    is a third file, not in `expects:`. It is an entry in an existing guard and greps none of the new prose.
  - AC5: the whole suite, 53 files, 5411 passed, 0 failed. AC1 to AC4 are verify's reading.

## QA evidence

**PASS**, 2026-12-26, verify `91c3`. Checked the committed tree at 8f2f7c22, in a detached worktree.

Conventions: ../ai-building-conventions
Command: `.tickets/runs/suite.sh .tickets/runs/ver2/base .tickets/runs/ver2/suite-out 3`, which runs every `tests/*.test.sh` three at a time: `files 53, red 0, cases passed 5539`. No lint or typecheck is configured.
`./next --ac-digest 0069 --check`: `ac_digest matches`.

AC1 to AC4 are readings of prose, as the QA plan sets; no guard greps it, so there is no mutation to run.

| AC / clause | How it was checked | Result |
|---|---|---|
| AC1 a resolved term creates the file, at that point, with that entry | design Step 4: "add or correct that term's entry in `docs/glossary.md` in the same pass"; "The first resolved term creates the file; never scaffold it empty" | pass |
| AC1 no step in either skill creates it otherwise | `git grep glossary -- skills references`: three lines, one in design Step 4 and two in develop Step 2, which reads and never writes | pass |
| AC2 the rule and entry format appear once, in Step 4 beside *Standing* | same grep; the paragraph sits directly above *Standing* | pass |
| AC2 the sibling-consequence paragraph is unchanged | sha1 of the paragraph before and after 6c2a99c4: identical | pass |
| AC3 neither skill states an ADR threshold | read, and searched for the three-part test and the convention's own wording: no match. *Standing* says the cited sections "say what earns a record" | pass |
| AC3 *Standing* cites both sections by name | *Decision Records* and *Business Decision Records*; both headings exist in `documentation-conventions.md` | pass |
| AC4 develop Step 2 reads the glossary when present, treats a contradicting term as a stale contract, never writes it | "Where `docs/glossary.md` exists, read its entries"; "is a stale contract: say so and ask, or escalate unattended"; "This stage never writes the glossary" | pass |
| AC5 suite green, no new test greps the prose | the command above; the only test file changed is `tests/skill-size.test.sh`, a recorded size argument | pass |
| NFR Documentation | the format and location are stated in design Step 4 only | holds; a reading, unguarded: the row names no check |

- The diff of both skill files touches design Step 4 and develop Step 2 and nothing else.
- Evidence set: `skills/design/SKILL.md`, `skills/develop/SKILL.md`, `tests/skill-size.test.sh`. The tree was clean at both captures, so the verdict is not advisory.
