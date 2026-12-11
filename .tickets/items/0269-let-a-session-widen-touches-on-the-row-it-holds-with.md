---
id: "0269"
title: Let a session widen touches: on the row it holds, with annotated paths kept whole
type: feature
next: verify
status: in-progress
qa_level: unit
close_by: verify
qa_manual:
size: m
created: 2026-12-09
source: agent (consuming project, via retro)
parent:
blocked_by: []
relates: []
expects:
  - skills/queue/templates/claim
  - tests/claim.test.sh
  - references/CONCURRENCY.md  # Lock every write to the backlog directory
  - skills/develop/SKILL.md  # Step 1, widen touches:
claimed_by: "67a0"
claimed_at: 2026-12-11T05:50:11Z
touches:
slice:
ac_digest: AC1=8f6a6907 AC2=b8bc9676 AC3=d3a9011e AC4=d0cbf321 AC5=b9e3928a
---

## Problem

From the retro hand-off `.tickets/runs/retro-to-queue-2026-12-09.md` in Traitors-and-Allies (sprint run-20261202T013757Z), two findings about the same command:

**U1** — sources: develop 0061 S4 in the consuming project (2026-12-03, widened by hand in 23a4221) and
develop 0265 in this repo (2026-12-02). Two sessions, two repos.

> `develop` Step 1 says to widen `touches:` the moment the work reaches further. `./claim <id>
> <token> --touches` refuses the session's own `in-progress` row ("not ready"), and
> `CONCURRENCY.md` *Lock every write to the backlog directory* does not list it among the by-hand
> writes, so the only route either session found is unsanctioned.

**U2** — source: 0061 (fixed by hand in 97ceb2c), 2026-12-03.

> `./claim <id> --touches 'path  # note'` — one argument, carrying the inline comment develop
> Step 1 asks for — became six `touches:` entries (`#`, `transient`, …). There is no supported way
> to annotate a `--touches` path.

In `skills/queue/templates/claim`, `--touches` arguments are joined into one space-separated string
(`TOUCHES_ARGS="$TOUCHES_ARGS $1"`), and the script prints "widen it in $item" — a hand edit.

## Functional requirements

- FR1 — `./claim <id> <token> --touches <path>...` on a row that is `in-progress` with `claimed_by:` equal
  to `<token>` rewrites `touches:` to exactly the given entries, under the backlog lock, in one commit of
  that item file only, and changes nothing else in the item or `QUEUE.md`. Any other token is refused as
  today.
- FR2 — Each `--touches` argument becomes exactly one `touches:` entry, verbatim: an argument carrying an
  inline comment (`'path  # note'`) is written as one list item with its comment.
- FR3 — Readers of `touches:` (`next`, `handoff`, `claim`'s overlap check) take an annotated entry's path as
  the text before ` #`, so the comment never reads as a path.
- FR4 — `references/CONCURRENCY.md` names this as the scripted route for widening, and `develop` Step 1
  and `claim`'s printed instruction name the command instead of a hand edit.

## Acceptance criteria

- [ ] AC1 — Given a row held by token `t1`, when `./claim <id> t1 --touches a b` runs, then `touches:` is
  exactly `a`, `b`, the status stays `in-progress`, and the one new commit touches only that item file
  (`tests/claim.test.sh`). Red: the `not ready` refusal left for the holder.
- [ ] AC2 — Given the same row, when `./claim <id> t2 --touches a` runs, then it exits non-zero and nothing
  changes (`tests/claim.test.sh`). Red: the holder check removed.
- [ ] AC3 — Given `./claim <id> --touches 'src/x.js  # transient' src/y.js` on a ready row, when it runs,
  then `touches:` holds exactly two entries, the first with its comment (`tests/claim.test.sh`). Red: the
  current space-joined `TOUCHES_ARGS` — it writes four or more.
- [ ] AC4 — Given an item whose `touches:` holds `src/x.js  # transient`, when another row expecting
  `src/x.js` is claimed, then the overlap check names `src/x.js` (`tests/claim.test.sh` or
  `tests/next.test.sh`). Red: a reader taking the whole line as the path.
- [ ] AC5 — Given the suite, when `for t in tests/*.test.sh; do "$t" || exit 1; done` runs, then it is green.

## QA plan

- **Specific checks:** the suite; each AC's red applied and reverted; FR4's prose read.

## Out of scope

- Narrowing semantics or `expects:` — unchanged.

## Notes & decisions

- 2026-12-09 — queue: **minted, U1 and U2 as one ticket** — both are the one outcome "the holder keeps
  `touches:` current by script, with the notes develop asks for", in the same script and test file.
  Filed, not held: observed in two repos. Amend-first: no open row names `claim` or `touches:`.
- 2026-12-09 — queue: **`next: develop`** — script behaviour with a right answer.
- 2026-12-11 — develop (ecf1): **built** in 71b2bb1 (script + tests), d957a77 (FR4 prose), 2680ddd
  (citation kept on one line). FR1: a holder branch in `skills/queue/templates/claim`, placed after the
  row/item are read under the lock and before the `ready` check: `--touches` + item `status:
  in-progress` + `claimed_by:` equal to the token → rewrite the `touches:` block only, commit the item
  alone as `Re-scope <id> [<token>]`, exit. Any other token falls through to the existing `not ready`
  refusal, which now also names the holder's command. **Decision (detail, not contract):** a holder
  whose item file is dirty is *refused* before anything is written, rather than its uncommitted notes
  being swept into the re-scope commit — AC1's "the one new commit touches only that item file" says
  nothing about the item's other bytes, and a silent carry is the shape *The git index is shared*
  forbids. FR2: `--touches` arguments are kept newline-separated and the seeding awk splits on `\n`;
  `expects:` is converted to one entry per line first (its entries hold no whitespace once read).
  FR3 needed no code: every `touches:` reader (`next`'s and `claim`'s `fm_list`, `handoff`'s
  `declared_touches`) already strips ` #…` via the shared `decomment`; AC4's test is the guard on it.
  FR4: `references/CONCURRENCY.md` (*Lock every write to the backlog directory* and the "Widen
  `touches:`" bullet), `skills/develop/SKILL.md` Step 1, and `claim`'s printed instructions/`--help`.
  `.tickets/claim` re-synced byte-identical to the template. Dogfooded: this item's own `touches:` was
  narrowed with `./claim 0269 ecf1 --touches …` (commit `Re-scope 0269 [ecf1]`).
- 2026-12-11 — develop (ecf1): **falsified, rewritten** — four `tests/claim.test.sh` asserts pinned the
  old hand-edit wording (`NARROW it in <item>`, `set it in`); rewritten to the command wording. Not a
  re-anchor of an unrelated guard: FR4 reverses exactly that instruction.
- 2026-12-11 — develop (ecf1): **named reds, all RUN** on the committed template, each restored by
  `git checkout`, control run 287/0 after: M1 holder branch disabled → AC1 8 FAIL; M2 `claimed_by`
  check replaced by `true` → AC2 4 FAIL; M3 each argument space-split (`tr ' ' '\n'`) → AC3 2 + AC4 2
  + AC1 annotated case FAIL; M4 `decomment`'s ` #` break removed in `claim` → AC4 2 FAIL.
- 2026-12-11 — develop (ecf1): **known limits, reasoned, not run** — the pre-lock `QUEUE.md`-dirty
  refusal still applies to a re-scope although the re-scope never commits `QUEUE.md`; and a re-scope
  reports no `COLLIDES` against other held rows (the fresh-claim overlap report reads `expects:`).
  Neither is in an FR; both are candidates if a consuming project hits them.
- 2026-12-11 — develop (ecf1): whole suite `for t in tests/*.test.sh` 52/52 green at 2680ddd, tree
  clean (first run red only on `tests/citations.test.sh`, a rule name this ticket's own comment wrapped
  across lines; fixed in 2680ddd).
- 2026-12-11 — verify (67a0): **PASS** — every AC's named red re-run by this pass, not taken from the
  build notes; one AC1 Given-qualifier mutation (M9) stays green and is recorded below as unguarded,
  not a gap: it changes no outcome an AC names.

## QA evidence

Conventions: ../ai-building-conventions
Level: `qa_level: unit` — `for t in tests/*.test.sh; do "$t" || true; done` (`commands.unit_by_file`,
the reporting form of `commands.unit`; no lint/typecheck configured). Tree at Step 2: clean
(`git status --porcelain` empty); HEAD 34f0870. Copy executed: the repo's
`skills/queue/templates/claim` (the suite copies it into each fixture); `.tickets/claim` is byte-identical.
`./next --ac-digest 0269 --check`: `0269: ac_digest matches`.

Suite: 52 files, each printing `N passed, 0 failed`; `tests/claim.test.sh` → `287 passed, 0 failed`.

Clause table and mutations (each applied to the committed `skills/queue/templates/claim`, diff
confirmed non-empty, `tests/claim.test.sh` run, restored by `git checkout -- skills/queue/templates/claim`;
control after all: `287 passed, 0 failed`):

| AC | Clause | Mutation | Result |
|---|---|---|---|
| AC1 | Given: a row held by token `t1` (in-progress, `claimed_by: t1`) | M1 holder branch disabled (AC1's named red: `not ready` left for the holder) | red, 279/8 |
| AC1 | Given qualifier: status `in-progress` | M9 `status = in-progress` test removed from the branch | **green 287/0 — unguarded qualifier**; changes behaviour only for a non-in-progress row whose `claimed_by:` equals the token, which no AC names |
| AC1 | then `touches:` exactly `a`, `b` | M7 entries appended instead of replacing | red, 285/2 |
| AC1 | the status stays `in-progress` | M5 re-scope writes `status: ready` | red, 282/5 |
| AC1 | one new commit | M8 commit skipped | red, 282/5 |
| AC1 | touches only that item file | M6 commit also carries `QUEUE.md` | red, 286/1 (`it touches only the item file`) |
| AC2 | other token `t2` exits non-zero, nothing changes | M2 holder token check replaced by `true` (AC2's named red) | red, 283/4 |
| AC3 | exactly two entries, first with its comment | M3 each argument space-split (AC3's named red) | red, 282/5 |
| AC4 | overlap check names `src/x.js` for an annotated entry | M4 `decomment`'s ` #` break removed (a reader taking the whole line) | red, 285/2 |
| AC5 | suite green | `unit_by_file` above | 52/52 files, 0 failed |

| Check | How | Result |
|---|---|---|
| FR3 other readers | `skills/queue/templates/handoff` and `skills/queue/templates/next` carry the declared `decomment` copy used by their `touches:` readers (read) | holds; `tests/declared-copies.test.sh` green |
| FR4 prose | read `references/CONCURRENCY.md` (*Lock every write…*, "Widen `touches:`" bullet), `skills/develop/SKILL.md` Step 1, `claim`'s printed instructions and `--help` | all name `./claim <id> <token> --touches <path>...`, none names a hand edit |
| NFRs | ticket declares none; always-on pass (`CONVENTIONS_CORE.md`): no secret, log field or egress added; commits carry the trailer | holds |

Evidence set: `skills/queue/templates/claim`, `.tickets/claim`, `tests/claim.test.sh`,
`skills/queue/templates/handoff`, `skills/queue/templates/next`, `references/CONCURRENCY.md`,
`skills/develop/SKILL.md`. Dirty set at Step 2: empty, so the intersection is empty — not advisory.
