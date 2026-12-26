---
id: "0138"
title: Decide whether idea capture is a lighter-weight skill than queue's Add, and what triggers it
type: chore
next:
status: done
qa_level: unit
close_by: verify
size: m
created: 2026-09-09
source: user
parent:
blocked_by: []
relates: ["0059", "0057", "0128"]
expects:
  - skills/queue/SKILL.md
  - skills/queue/templates/capture
  - skills/queue/templates/next
  - tests/capture.test.sh
  - tests/next.test.sh
  - CHANGELOG.md
ac_digest: AC1=aec276f1 AC2=23fbf736 AC3=6237742a AC4=889cc26f AC5=9ef57bc4 AC6=206a8305 AC7=842e75d7 AC8=43c70b83
claimed_by:
claimed_at:
touches:
closed: 2026-12-26
---

## Problem

Aaron asked how to adopt "intent.md" — a lightweight, pre-specification idea-capture convention —
against a toolkit that already turns a described idea into a fully specified, ranked ticket in one
`queue` pass. Two moments turn out to need different things from a capture step, and `queue`
currently serves only one of them well.

**A ready-to-build report and a not-yet-decided idea are not the same event.** `queue`'s Add writes
FRs, an NFR table, `qa_level`/`close_by`, and a rank in the same session the Problem section is
written, on the stated ground that "reading the source material is a shared cost paid once." That
is right when the reporter already knows what they want built. It is the wrong shape for an idea
someone wants to write down, sharpen, and possibly have reviewed *before* anyone commits to sizing
or ranking it — there, the FR/AC/`qa_level` machinery is work spent on a decision (build this at
all?) that has not been made yet.

**The cost of the heavier path is measured, not assumed.** `queue` records itself at **191,752
tokens/turn, 85% of cost in context handling**. Most of a `queue` session's ~620-line `SKILL.md` —
ranking tie-breakers, `qa_level`/`close_by` taxonomy, AC red/green heuristics, concurrency locking —
is irrelevant to writing down four sentences. A session that only wants to park an idea pays that
whole tax today; Step 5 already shows the alternative is possible (a Problem-only item, no FRs, no
rank, left out of `QUEUE.md`), but that path exists only for findings a session notices mid-work,
not as a front door for a freshly described idea.

**Whether splitting helps depends on an axis `queue` has not settled on itself.** `0059` shows the
"batch related work into one session" rationale currently argues for the *largest* batch available,
not for keeping capture and specification coupled per item — the condition and the reason disagree
today. This ticket's question is a different axis (splitting one item's capture from its
specification, not batching several items' verification), but the two are close enough that a
reader deciding one should see the other.

**The shape also has to answer "how big is this idea" before it can pick a template.** `0128`
demonstrates the project shape (parent, children carrying the stages) is already real and used
without waiting for `0057`'s formal template — so a captured idea that turns out to be a whole
workflow, not a single feature, needs to route to that shape rather than to a single task file.
Nothing today distinguishes those at the point of capture.

## Functional requirements

- FR1 — The captured idea is stored in the existing `items/` directory under the existing id
  sequence (`max(items on disk) + 1`, with `next_id` corrected to match): no second numbering
  scheme, no separate `intent/` folder.
- FR2 — The frontmatter a capture writes is a strict subset of `templates/item.md`'s fields (`id`,
  `title`, `next: queue`, `status: ready`, `created`, `source`); every other field stays blank for
  `queue` to fill at specification time, never invented early.
- FR3 — The promotion path (parked idea → specified, ranked ticket) is named in `queue` Step 1 as its
  own row, **Promote**: Step 2's specification, then Step 3's ranking walk run for the first time,
  then `./capture --promote` (FR7). The Re-specify row's "it already has a rank and keeps it" is
  limited to a `next: queue` ticket **that has a `QUEUE.md` row**, so the parked case no longer
  inherits that premise.
- FR4 — Every locking and commit mechanic the park and promote paths need is cited from
  `references/CONCURRENCY.md` (and carried by the scripts), never restated in `SKILL.md`.
- FR5 — **The shape is a mode of `queue`, not a new skill.** No `skills/*/SKILL.md` file is added.
  `queue` Step 1 gains a **Park** row whose trigger is the reporter stating outright that the idea is
  to be written down but not yet specified, sized or ranked ("just note it", "don't spec it yet");
  Add stays the default for an ambiguous intent, as Step 1 already says.
- FR6 — `./capture --park <draft>` writes a parked item: it accepts a draft whose `## Problem`
  section is non-empty and that carries no `- [ ] AC` line; mints the id per FR1; writes the item
  with FR2's frontmatter; writes **no** `QUEUE.md` row, **no** `RANKING.md` entry and **no**
  `ac_digest:`; commits by pathspec under the backlog lock; prints the id as the last line. It
  refuses, changing nothing and leaving no lock, a draft that carries an AC line, a non-empty
  `parent:`, `next:` other than `queue`, `status:` other than `ready`, a non-empty frontmatter field
  outside FR2's subset, or an empty or missing `## Problem`.
- FR7 — `./capture --promote <id> <top|above:<row-id>|below:<row-id>> [--ranking <file>]` gives a
  parked item its row: it stamps `ac_digest:` from `./next --ac-digest`, inserts the row at the
  position, appends the ranking reasoning to `RANKING.md`, and commits item, queue and ranking in one
  commit under the lock. It refuses, changing nothing, an id that already has a row, an item with a
  non-empty `parent:`, an item with no `- [ ] AC1 —` line, a claimed item, or an item whose `next:`
  is not `queue`.
- FR8 — `./next --parked` lists every parked item — `next: queue`, no `QUEUE.md` row, empty
  `parent:`, status neither `done` nor `withdrawn` — one per line as id and title, so a parked idea
  is findable for promotion without opening `items/`. With none, it prints nothing and exits 0.
- FR9 — `queue` Step 5's "If you cannot specify it, do not rank it" writes its Problem-only item
  through `./capture --park`, naming the script rather than describing a by-hand write.
- FR10 — Capture does not decide how big the idea is. Whether a promoted idea is one ticket or an
  outcome with slices (0243's two-level shape) is decided by Step 2 at promotion, exactly as for any
  Add; `--park` writes no `size:` and no `## Progress`.

## Non-functional requirements

| Dimension | Requirement for this item | Convention |
|---|---|---|
| Documentation | The Park and Promote rows are shipped prose read by every project installing this plugin, so they are written generically, not for this repo's instance | `documentation-conventions.md` |
| Progressive delivery | Ships to every machine on the next version bump and install; `CHANGELOG.md` `## Unreleased` carries the note | `progressive-delivery-conventions.md` |
| Maintainability | `skills/queue/SKILL.md` is over the size goal already; the two Step 1 rows are offset by FR9 shortening Step 5's parked-item text to a script citation, and any net growth is recorded per `tests/skill-size.test.sh` | `CONVENTIONS_CORE.md` |
| Testing | Every refusal and write in FR6–FR8 is a behaviour test asserting the resulting state; no new guard greps prose (`CLAUDE.md`, *Tests*) | `testing-conventions.md` |

## Acceptance criteria

- [x] AC1 — Given a fixture backlog and a draft with a non-empty `## Problem` and no AC line, when `./capture --park <draft>` runs, then `items/<max+1>-*.md` exists with `next: queue`, `status: ready` and FR2's fields set and every other frontmatter field blank, `next_id` is corrected, `QUEUE.md` and `RANKING.md` are byte-identical to before, exactly one commit was added, and the minted id is the last line printed (guard: `tests/capture.test.sh`).
- [x] AC2 — Given each of a draft with an AC line, with a non-empty `parent:`, with `next:` other than `queue`, with `status:` other than `ready`, with a non-empty field outside FR2's subset, and with an empty `## Problem`, when `./capture --park` runs on it, then it exits non-zero with a message naming that cause, the fixture is byte-identical and no lock remains (guard: `tests/capture.test.sh`).
- [x] AC3 — Given a parked item to which criteria have since been added, when `./capture --promote <id> top --ranking <file>` runs, then the item's row is the first row of `QUEUE.md`, its `ac_digest:` equals `./next --ac-digest <id>`, `RANKING.md` ends with the file's text, and item, queue and ranking changed in one commit (guard: `tests/capture.test.sh`).
- [x] AC4 — Given each of an id that already has a row, an item with a non-empty `parent:`, an item with no AC1, a claimed item, and an item whose `next:` is not `queue`, when `./capture --promote` runs on it, then it exits non-zero naming the cause and the fixture is byte-identical (guard: `tests/capture.test.sh`).
- [x] AC5 — Given a fixture holding one parked item, one ranked `next: queue` row, one child with a `parent:`, and one rowless `done` item, when `./next --parked` runs, then it prints exactly the parked item's id and title; and given a fixture with no parked item, it prints nothing and exits 0 (guard: `tests/next.test.sh`).
- [x] AC6 — Given `skills/queue/SKILL.md` Step 1, when a reader reads its table, then a Park row triggers on the reporter stating the idea is not yet to be specified, sized or ranked and names `./capture --park`, a Promote row for a rowless `next: queue` item names Step 2, then Step 3, then `./capture --promote`, and the Re-specify row's "already has a rank" applies only to a ticket with a `QUEUE.md` row.
- [x] AC7 — Given the change, when `skills/` and `skills/queue/SKILL.md` Step 5 are read, then no new `skills/*/SKILL.md` exists, Step 5's Problem-only item names `./capture --park`, and the park and promote paths cite `references/CONCURRENCY.md` for locking rather than restating it.
- [x] AC8 — Given the change, when `CHANGELOG.md` is read, then `## Unreleased` carries one note for the Park/Promote behaviour; and when `for t in tests/*.test.sh; do "$t" || exit 1; done` runs, it exits 0.

## QA plan

- **Level:** unit — FR6–FR8 are script behaviour, and this project's `unit` command is the whole
  `tests/*.test.sh` suite (`config.yml`, `commands.unit`).
- **Why this level:** AC1–AC5 are discharged by behaviour tests in `tests/capture.test.sh` and
  `tests/next.test.sh`; AC6 and AC7 are readings of shipped prose, which this repo deliberately does
  not guard with greps (`CLAUDE.md`, *Tests*) — hence `close_by: verify`, not `develop`.
- **Specific checks:** the two test files above red before green; `tests/skill-size.test.sh` and
  `tests/citations.test.sh` green after the `SKILL.md` edit; `ls skills` unchanged.

## Out of scope

- **Resolving `0059`'s batching question.** Settled (`0059` *Notes & decisions*, 2026-09-10: the two
  stages get different conditions); it is about batching verification across tickets and does not
  bear on splitting one item's capture from its specification.
- **Shipping `0057`'s project template.** `0057` is withdrawn; 0243's outcome/slice shape is the live
  precedent, and FR10 leaves that choice to promotion.
- **Any change to how `queue` ranks or specifies a ticket once it already has a row.** FR3 only
  narrows the Re-specify row's wording to the case it was always true of.
- **A separate idea-capture skill.** Rejected below.

## Notes & decisions


- Routed to `design` on trigger 1: which shape wins (new skill vs. mode of `queue`) is a real
  decision with incompatible downstream ACs, not a detail discoverable by reading code.
- Checked for overlap before filing: no existing item names idea/intent capture, a lightweight front
  door, or the id/name field question — the latter needed no ticket, since `templates/item.md`
  already separates `id` from `title` and this ticket's own shape just follows that precedent.
- `relates`: `0059` (the batching axis this is adjacent to but distinct from), `0057` (the project
  template this depends on for the workflow-vs-feature split), `0128` (live evidence the project
  shape already works informally, ahead of `0057` landing).

### 2026-12-13 — Design decision (design 1f6e): a Park mode of `queue`, not a new skill

**Answer: candidate (b).** Idea capture is a documented mode of `queue`: a Step 1 **Park** row, which
`./capture --park` writes, and a **Promote** row, which runs Step 2, then Step 3, then
`./capture --promote`. The trigger is the reporter stating outright that the idea is not yet to be
specified, sized or ranked. Add stays the default.

**What decided it was fact, not taste.** Each was re-read on 2026-12-13:

- **The cost premise for a separate skill is mis-attributed and small.** The Problem quotes "191,752
  tokens/turn, 85% of cost in context handling" as `queue`'s. It is the session-wide one-skill-per-
  session measurement, and the same sentence opens both `skills/queue/SKILL.md:23-24` and
  `skills/design/SKILL.md:22-23`. It is not a price of capture. What a capture actually pays extra
  for loading `queue` is its `SKILL.md`: 58,988 bytes ≈ 14,600 tokens at 4.038 bytes/token, so
  ≈ USD 0.09 once at USD 6.25/MTok cache write plus ≈ USD 0.007 a turn at USD 0.50/MTok read. The
  constants are from `tests/skill-size.test.sh:26-35`. That is a few cents per idea.
- **The shape already exists in `queue`, and only its write path is missing.** Step 5 item 2 already
  defines the Problem-only, rowless item at `next: queue`, and Step 8 already has the
  `PARKED — next: queue, status: ready` hand-off line. But `./capture` refuses any draft with no
  `- [ ] AC1 —` line (`skills/queue/templates/capture:405`), and Step 2 says never to mint by hand
  (`skills/queue/SKILL.md:271`). So no sanctioned write produces that shape today. On 2026-12-13 no
  item on disk had `next: queue` and no `QUEUE.md` row. Making it reachable takes a mode flag. It
  does not take a skill.
- **A parked item cannot be claimed or found.** `./claim` refuses an id with no row unless the id is
  an epic's child (`skills/queue/templates/claim:455`). `./next --drive` reports such an item only as a
  `NOTE` (`skills/queue/templates/next:2385`). That is why promotion is a script that works on the
  unclaimed item, the way `--restamp` does (FR7), and why `--parked` lists parked items (FR8).

**Rejected — (a) a new skill.** It adds an eighth slash command and an entry in every session's skill
listing. It would also have to restate or cite Add's rules on id minting, the template and locking,
when FR4 asks for one owner of each. The natural name, `/capture`, is already the personal-knowledge-
base skill that `queue`'s own description sends commitments to, so a second meaning would collide.
All of that buys about USD 0.09 per capture. For (a) to win, captures would need to be frequent
enough that the per-capture load mattered, or the Park row would need to pull in enough of `queue` to
make the skill's load the real cost. Neither holds.

**Rejected — leave it as it is** (the Step 5 shape with no front door). The shape is unwritable, as
shown above. A parked idea is also invisible once written, and the Re-specify row would skip ranking
it.

**Trade-off accepted:** a person parking one idea still loads all of `queue`, about 14.6k tokens. That
is cents, and it is paid in exchange for one owner of the capture rules.

**Criteria accounting (the ticket arrived partly specified):**
- FR1, FR2 and FR4 are confirmed unchanged in substance.
- FR3 is confirmed and made concrete. It names a Promote row, and it narrows the Re-specify row to
  tickets that have a row.
- FR5–FR10 are added.
- AC1–AC8 are added. There were none before.
- `qa_level` changes from `verify` to `unit`, because the deliverable is now script behaviour with
  tests.
- `close_by` is `verify`, because AC6 and AC7 are readings.
- `size` stays `m`.

The FINDINGS entry that FR3 cites was absorbed into `0057` (since withdrawn), and that defect is still
at `skills/queue/SKILL.md:162`.

**The 0128 question in the Problem ("how big is this idea") is deferred to promotion (FR10).** Since
0243, an outcome with slices is an ordinary Add result, so nothing about size has to be known at
capture.

**Checked:** no external fact is involved. There is no sibling consequence: `0057` is withdrawn,
`0059` and `0128` are done, and this pass wrote nothing outside this item.
- **2026-12-26 — built (develop `27ae`), ca3a99ef and a test pin after it.** `./capture --park`, `./capture
  --promote`, `./next --parked`, and the Park, Promote and Re-specify rows in `queue` Step 1.
  - **A promoted row stands at `next: queue`, because FR7 stamps and ranks and moves no stage.** So the
    Promote row ends with `./claim` and `./handoff <id> <token> <stage>`, the ordinary way off `queue`.
    Without that sentence a promoted ticket is ranked and nothing ever takes it. Walked through once in a
    throwaway repo, park to `./next develop` offering the row, `--drift` clean at both ends.
  - **A parked item carries every blank field a later stage needs**, whether or not the draft had them:
    `./handoff` refuses an item with no `claimed_by:`, `claimed_at:` or `touches:` key. `created:` defaults
    to today and `source:` to `user`; `[]` counts as blank.
  - **An artifact gate's field (0214) with a value is refused by `--park` too**, being outside FR2's subset.
    Its question is asked at promotion, in Step 2, and an item at `queue` has left no stage.
  - The two commit subjects open with `Capture`, a prefix `close` and `handoff` already read as scripted.
  - Minting, the row and the position check were moved into functions that all three modes call; every
    earlier `capture` case passes with its expectation unchanged.
  - **Mutations, all run, each in a throwaway copy of the commit, controls green (357 and 7):**

    | Clause | Mutation | Result |
    |---|---|---|
    | AC1 | blank keys not written / `next_id` left / stamp left in / dirty `config.yml` carried | red, 3 / 3 / 1 / 3 |
    | AC2 | AC line, parent, `next:`, `status:`, extra field, block list, empty Problem each let through | red, 18 / 1 / 2 / 11 / 16 / 7 / 8 |
    | AC3 | not stamped / reasoning not appended / position ignored | red, 2 / 2 / 1 |
    | AC4 | row, parent, no AC1, claim, `next:`, dirty `QUEUE.md` each let through | red, 1 / 3 / 1 / 3 / 3 / 3 |
    | AC5 | ranked, slice, done, withdrawn, other-stage item listed; empty `items/` | red, 2 / 1 / 1 / 1 / 1 / 2 |

    AC2's parent row was green at first: a second check also catches a `parent:`, so the case now pins the
    message that says to capture a slice rather than park it.
  - AC6 and AC7 are verify's reading; `ls skills` is unchanged. AC8: the note is already under
    `## Unreleased`, so the close takes no `--note`.

## QA evidence

**PASS**, 2026-12-26, verify `1579`. Checked the committed tree at 8f2f7c22, in a detached worktree.

Conventions: ../ai-building-conventions
Command: `.tickets/runs/suite.sh .tickets/runs/ver2/base .tickets/runs/ver2/suite-out 3`, which runs every `tests/*.test.sh` three at a time: `files 53, red 0, cases passed 5539`. No lint or typecheck is configured.
`./next --ac-digest 0138 --check`: `ac_digest matches`.

Clause table and mutations. Each mutant ran in its own scratch copy, over the 0138 sections of `tests/capture.test.sh` (control 121 passed, 0 failed) or `tests/next.test.sh` (control 7 passed, 0 failed); both whole files are green in the suite run.

| AC / clause | Mutation | Result |
|---|---|---|
| AC1 item at max+1 | minted one higher | red, 35 and an abort |
| AC1 every other field blank | blank keys not written / stamp left in | red, 3 / 1 |
| AC1 `next_id` corrected | left as it was | red, 3 |
| AC1 `QUEUE.md` / `RANKING.md` byte-identical | park writes to each | red, 18 / 2 |
| AC1 id printed last | a line after it | red, 1 |
| AC2 AC line / non-subset field / `status:` / empty Problem | each let through | red, 18 / 16 / 11 / 8 |
| AC2 `parent:` / `next:` | each let through | red, 1 / 2, on the named cause; a later check still refuses |
| AC3 first row | row put second / position ignored | red, 1 / 7 |
| AC3 `ac_digest:` equals `--ac-digest` | not stamped | red, 2 |
| AC3 `RANKING.md` ends with the text; one commit | not appended / left out of the commit | red, 2 / 2 |
| AC4 parent / claimed / `next:` | each let through | red, 3 / 3 / 3 |
| AC4 an id with a row / no AC1 | each let through | red, 1 / 1, on the named cause; a later check still refuses |
| AC5 exactly the parked item's id and title | ranked, slice, done item listed; title dropped | red, 2 / 1 / 1 / 1 |
| AC5 nothing printed when none is parked | a line printed | red, 2 |

- **AC6, a reading:** `queue` Step 1 has the Park row, triggered by the reporter saying so outright and naming `./capture --park`; the Promote row naming Step 2, Step 3, then `./capture --promote`; and the Re-specify row now opens "a ticket with a `QUEUE.md` row".
- **AC7, a reading:** the skill directories are unchanged; Step 5 names `./capture --park`; the Promote row cites `CONCURRENCY.md` for the lock, and Step 5 and the Park row restate none of it.
- **AC8:** `## Unreleased` carries one note for the behaviour, written by `develop`; the suite is green.
- **Walk-through in a throwaway repo:** park, `--parked`, criteria added, `--promote`, claim, hand off to develop. `./next develop` then offered the row, and `--drift` was clean after the park and at the end.

| NFR | How it was checked | Result |
|---|---|---|
| Documentation | the two rows read: generic, naming no project | holds; a reading, unguarded |
| Progressive delivery | the `## Unreleased` note | holds; a reading, unguarded |
| Maintainability | `tests/skill-size.test.sh` green; Step 5's text shortened to the script citation | holds, guarded |
| Testing | every refusal and write in FR6 to FR8 has a case asserting the state; no new guard greps prose | holds |

- **Observed, not a gap:** a `## Problem` holding only an HTML comment counts as text and parks. AC2 asks for an empty section, and that is refused.
- Evidence set: `skills/queue/templates/capture`, `skills/queue/templates/next`, `skills/queue/SKILL.md`, `tests/capture.test.sh`, `tests/next.test.sh`, `CHANGELOG.md`. The tree was clean at both captures, so the verdict is not advisory.
