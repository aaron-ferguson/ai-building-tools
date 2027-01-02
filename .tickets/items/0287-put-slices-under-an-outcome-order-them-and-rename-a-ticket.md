---
id: "0287"
title: Put slices under an outcome, order them and rename a ticket by script, with no backlog file edited by hand
type: feature
next: develop
status: ready
qa_level: unit
close_by: verify
qa_manual:
size: m
created: 2026-12-30
source: agent
parent:
blocked_by: []
relates: ["0242", "0243", "0246", "0256", "0266"]
expects:
  - skills/queue/templates/capture
  - skills/queue/templates/rank
  - skills/queue/templates/handoff
  - skills/queue/templates/next
  - .tickets/capture
  - .tickets/rank
  - .tickets/handoff
  - .tickets/next
  - tests/capture.test.sh
  - tests/rank.test.sh
  - tests/handoff.test.sh
  - tests/next-outcomes.test.sh
  - tests/declared-copies.test.sh
  - references/CONCURRENCY.md
  - skills/queue/SKILL.md
  - CHANGELOG.md
claimed_by:
claimed_at:
touches:
slice:
ac_digest: AC1=acd701e5 AC2=10aa97eb AC3=de4dbc4f AC4=11d1f63d AC5=1de9aeca AC6=3bdc3c85
---

## Outcome

**Whoever shapes a backlog says what they mean in one command**: this is an outcome, these are its slices, in this order, under this name. The files then agree, and nobody edits them by hand to get there.

## Problem

`queue`'s rule is that every write to the backlog is a script call. A using project met four things no script does, and did each by hand or by a detour.

- **An outcome with its slices cannot be captured as one.** `./capture` refuses a draft with no AC1, and an outcome may hold no criterion. So each of five merges took a throwaway draft with one slice, `--split`, the child's file overwritten and `--restamp`. Seen 2026-12-23, and again since.
- **A new slice can only go last.** `./capture` appends it to the outcome's `## Progress` and refuses a position. `./rank` moves rows, not slices. A slice that costs whole test runs stood after seven that do not, and moving it was a hand edit of the parent. Seen 2026-12-27.
- **No script changes a ticket's title in its `QUEUE.md` row.** `./handoff` rewrites that row's stage and status and `./capture --restamp` rewrites the item alone, so a ticket that is renamed as it is specified again keeps its old name in the list. Seen in this repository on 2026-11-29 and 2026-12-10 (0246, 0266; two entries in `FINDINGS-HELD.md`), and twice in the using project, on 2026-12-23 and 12-24.
- **A figure in `config.yml` that has gone stale has no named way to be put right.** `CONCURRENCY.md` lists the writes a by-hand lock is for, and in that file it names the `artifact_gates:` rewrite alone. A retro correcting a suite's running time had to take the lock on its own reading of the rule.

## Functional requirements

- FR1 — **`./capture <draft> <position>` accepts an outcome with no slices yet**: `status: active`, an empty `next:`, an `## Outcome` with text under it, and no criterion. It writes the item and its row, which reads `queue` and `ready` until the first child is captured with `parent:`. A draft that has a criterion, a `next:` or a `parent:` beside `status: active` is refused. `./next --drift` accepts the state, and `./next` and `--drive` name it as an outcome with no slice instead of offering or dispatching it.
- FR2 — **`./capture --adopt <id> <parent>` puts an existing open ticket under an outcome**, in one commit: its `parent:` is set, its row goes, and a line for it is added to the outcome's `## Progress`. Its criteria and its `ac_digest:` are not touched. It refuses a ticket that is held, closed, already a slice or itself an outcome with slices; and an outcome that is held, closed, a slice, or has its slices in one file.
- FR3 — **A slice has a place, given by script.** `./capture <draft with parent>` takes an optional `top`, `above:<slice id>` or `below:<slice id>`, among its sisters. `./rank <slice id> <the same>` moves its line. The order of the lines is the order of the work, and each line keeps its `S<n>`, which other files cite. No slice goes above one that is ticked or in progress. The outcome's row then shows its first open slice, as it does today.
- FR4 — **A row's title follows its item.** `./handoff` and `./capture --restamp` write the Title cell from the item's `title:`. For a slice, the outcome's row keeps the outcome's own title. Both refuse a title with a `|` in it, before anything is written. `./next --drift` reports a row whose title differs from its item's and names `./capture --restamp <id>` as the cure. It does not report an item that is held, since its own hand-off cures it.
- FR5 — **`CONCURRENCY.md`'s list of by-hand writes names a figure or comment of `config.yml` that the project owns**: under the lock, committed by pathspec, with its new source beside it.
- FR6 — `queue`'s Step 1 and Step 2 name the new forms where they now describe the detour, and the scripts' own headers describe them.

## Non-functional requirements

| Dimension | Requirement for this item | How it would red | Convention |
|---|---|---|---|
| Migration / schema | A backlog whose rows already differ from their items' titles is told which command cures each one, and a sprint is not stopped with no way on. | AC5: the report without the command. | `migration-conventions.md` |
| Documentation | `CHANGELOG.md` names the new forms, and the new line `--drift` may print after an update. | Read at verify: either missing. | `documentation-conventions.md` |

## Acceptance criteria

Each runs in a fixture backlog, as a case in the test file named.

- [ ] AC1 — Given a draft with `status: active`, an `## Outcome` and no criterion, when `./capture` runs with a position, then the item and a row reading `queue`, `ready` exist in one commit, `--drift` exits 0, and `--drive` neither dispatches it nor reports the run complete without naming it; when a child is captured with that `parent:`, then the row shows the child's stage and status. Given the same draft with an AC1, with a `next:`, with a `parent:` or with no text under `## Outcome`, then each is refused by name and nothing has changed (`tests/capture.test.sh`, `tests/next-outcomes.test.sh`). Red: today's refusal for want of AC1.
- [ ] AC2 — Given a ranked open ticket and an outcome, when `./capture --adopt` runs, then the ticket's row is gone, the outcome lists it once, its `ac_digest:` and every line of its criteria are byte for byte as they were, and `--drift` exits 0; given each refusal in FR2, then nothing has changed and no lock is left (`tests/capture.test.sh`). Red: a digest written again, or a row left behind.
- [ ] AC3 — Given an outcome with one ticked slice and three open ones, when a fourth is captured with `above:<the second open one>`, and then `./rank` moves it to the top, then after each call the lines stand in that order with every `S<n>` as it was, `./next develop` offers the first open one, and the row shows it; given `above:` the ticked one, or above one in progress, then it is refused (`tests/capture.test.sh`, `tests/rank.test.sh`). Red: lines renumbered; the row left showing the slice that was first before.
- [ ] AC4 — Given an item whose title was changed, when `./capture --restamp` runs on it unheld, and when `./handoff` runs on it held, then its row's Title cell reads the new title and no other row has changed; given a slice, then the outcome's row keeps the outcome's title; given a title with a `|`, then both refuse and nothing has changed (`tests/capture.test.sh`, `tests/handoff.test.sh`). Red: today's scripts, which leave the cell.
- [ ] AC5 — Given a row whose title differs from its item's, when `./next --drift` runs, then it exits other than 0 and its line names the row and `./capture --restamp <id>`; run as printed, that clears it; given the same with the item held, then nothing is reported (`tests/next-outcomes.test.sh`). Red: a difference nobody is told of; one reported with no cure.
- [ ] AC6 — Given `CONCURRENCY.md`, `skills/queue/SKILL.md` and the headers of the three scripts, when they are read, then FR5's case is in the list of by-hand writes, every new form is in the header of its script, and no sentence still sends a reader round by `--split` to make an outcome. Red: any of the three missing.

## QA plan

- **Why that level:** four shell scripts with behaviour tests, and prose that is read.
- **Specific checks:** the test files the criteria name, `tests/backlog-scripts-installed.test.sh`, `tests/declared-copies.test.sh`, `tests/by-hand-lock.test.sh`; then `tools/run-suite`.

## Out of scope

- Renumbering slices, and moving one from one outcome to another.
- A script that edits `config.yml`.
- A third level under a slice.

## QA evidence

## Notes & decisions

- 2026-12-30 — **One ticket from four entries of `FINDINGS.md`**, all of 2026-12-30 and each met by a using project. The person asked for few rows, and the four are one complaint: the backlog says something its scripts cannot write. The two held entries on titles (2026-11-29, 2026-12-10) are the same defect; this sweep does not read or empty that file, so they are left for the next retro, which can drop them as filed here.
- 2026-12-30 — **To `develop`:** no surface, and the shape of the first and the third was worked out in the findings. **Chosen here, NOT yet the person's decision:** a slice moved keeps its number, so `S7` may stand before `S3`. Other tickets and commits cite the numbers, and a number that changes its meaning misleads where one out of order only looks odd.
- 2027-01-02 — **Retro: FR4's title defect was met a third time in the using project**, on 2026-12-31: a re-specify whose decision reversed what the title said edited `QUEUE.md` by hand and let `./handoff` commit it. The two held entries on titles (2026-11-29, 2026-12-10) are dropped from `FINDINGS-HELD.md` as filed here.
- 2027-01-02 — **Retro: a held entry touches the same script.** `./capture --restamp` refuses a slice whose criteria do not start at AC1, which `--split` makes (`has_ac1` in the restamp branch). It was seen only in this repository, so it is in `FINDINGS-HELD.md` (2026-12-30) and not in this ticket's criteria. But FR4 sends a reader to `--restamp <id>` as the cure for a title, and such a slice cannot take it: whoever builds FR4 should know.
