---
id: "0277"
title: Resume a waiting row through a script once its person has answered
type: feature
next:
status: done
qa_level: unit
close_by: verify
qa_manual:
size: s
created: 2026-12-15
source: agent (consuming projects, via retro)
parent:
blocked_by: []
relates: ["0210"]
expects:
  - skills/queue/templates/claim
  - skills/queue/templates/reopen
  - .tickets/claim
  - .tickets/reopen
  - tests/claim.test.sh
  - tests/reopen.test.sh
claimed_by:
claimed_at:
touches:
slice:
ac_digest: AC1=e8c5c1db AC2=189e6703 AC3=94b83402 AC4=ebf32096
closed: 2026-12-27
---

## Problem

`./claim` refuses any row that is not `ready` (`<id> is 'waiting', not ready — pick another row`),
and no script or skill step moves an answered `waiting` row back to work. Every session that resumed
one hand-edited `status:` in the item and `QUEUE.md` under a by-hand lock, which
`CONCURRENCY.md` says never to do to `QUEUE.md`. This is 0210, withdrawn on 2026-10-28 as unconfirmed;
it is now confirmed by consuming projects six times over:

- verify resuming an answered `## Waiting on` (two projects, 2026-12-14 and an earlier 0060 resume);
- queue re-specifying a `waiting` row at `next: verify` back to `develop` after the person's answer
  changed the layout — `./capture --restamp` commits the item only, never the row (2026-12-13);
- queue answering a `waiting` row's brief, moving it to `blocked` with a `blocked_by:` (2026-12-07);
- queue's sibling-consequence path (a) on an unheld `waiting` sibling (2026-12-07);
- develop on a sliced ticket whose brief said "claim, then hand off" (2026-11-27).

0210's FRs and ACs (`claim --resume <id> "<answer>"`) are the starting specification; the instances
above add queue and design as resuming stages, and a resume that lands somewhere other than
`in-progress` (`blocked`, or a different `next:`).

## Functional requirements

- FR1 — `./claim`'s refusal of a `waiting` row names the way back: `./reopen <id> --resume [<stage>]`,
  with this row's id filled in. The refusals for every other status are unchanged.
- FR2 — `./reopen <id> --resume [<stage>] --answer "<text>"` appends the person's answer, dated,
  under the item's `## Waiting on`, in the same locked commit that moves the row. Without `--answer`
  the command behaves as it does today, because `design` and `verify` call it that way. An empty
  `--answer`, or one given for an item with no `## Waiting on` section, is refused and changes nothing.
- FR3 — `--resume` writes the status the graph derives: `blocked` in the row and the item when
  `blocked_by:` still names an open ticket, `ready` otherwise.
- FR4 — `reopen`'s usage header documents `--answer` and the blocked landing, and `.tickets/claim`
  and `.tickets/reopen` are re-copied from the templates in the same change.

## Acceptance criteria

- [x] AC1 — Given a fixture backlog with a `waiting` row whose item holds `## Waiting on`, when `./reopen <id> --resume --answer "<text>"` runs, then the row and item read `ready`, the dated answer is under `## Waiting on`, exactly one commit was made, and no lock remains. Asserted in `tests/reopen.test.sh`; red today, since `--answer` is not an argument.
- [x] AC2 — Given that row before it is resumed, when `./claim <id>` runs, then it exits non-zero, changes nothing, and its stderr contains `./reopen <id> --resume` with the row's own id; given an `in-progress` row, the refusal does not contain `--resume`. Asserted in `tests/claim.test.sh`; red under deleting the added line, and under printing it for every status.
- [x] AC3 — Given a `waiting` item whose `blocked_by:` names an open ticket, when it is resumed, then the row and item read `blocked` and `./next --drift` reports nothing for that row; given the named ticket is done, both read `ready`. Asserted in `tests/reopen.test.sh`; the first half is red today, where the row lands `ready` and `--drift` reports it.
- [x] AC4 — Given an empty `--answer`, or an item with no `## Waiting on`, when the resume runs with `--answer`, then it exits non-zero with the item and `QUEUE.md` byte-identical and no lock left. Asserted in `tests/reopen.test.sh`; red under dropping either check.

## QA plan

- **Why that level:** script behaviour over a fixture backlog.
- **Specific checks:** AC1-AC4 under their named mutations; the full `tests/*.test.sh` suite green.

## Out of scope

- A `claim --resume` that resumes and claims in one step (0210's design): `reopen --resume` exists,
  and a second exit from `waiting` would be two answers to one question.
- Checking that a person really answered. The scripts cannot know, and `--answer` records what the
  session was told.
- Skill prose: FR1 puts the command where a session meets the refusal.

## QA evidence

**PASS** — 2026-12-27, verify (ddd8), code at `bf9497a4` (built in `cf2ea3c4`, `9bc2a49c`).

Conventions: ../ai-building-conventions

- Command run: `tools/run-suite` (`commands.unit_by_file`, every `tests/*.test.sh` without the
  fail-fast): `59 files, 0 red, 5950 cases passed`. No lint or typecheck is configured.
- `./next --ac-digest 0277 --check`: `0277: ac_digest matches`.
- Tree clean before the suite and after the last check, so not advisory.
- The repo copy is what was verified. `.tickets/claim` and `.tickets/reopen` are byte-identical to it.
- Mutations ran in separate copies of `HEAD`, on `skills/queue/templates/{claim,reopen}`, the copies the
  tests run. Controls: claim `300 passed, 0 failed`, reopen `165 passed, 0 failed`.

| Row | Clause | How it was checked | Result |
|---|---|---|---|
| AC1 | row and item read `ready` | `tests/reopen.test.sh`; a done blocker counted as open reds the `ready` landing | pass |
| AC1 | dated answer, under `## Waiting on` | answer dropped; date dropped; section end ignored: each red | pass |
| AC1 | exactly one commit | an extra commit added: red | pass |
| AC1 | no lock remains | release dropped on the success path: red | pass |
| AC2 | exits non-zero | refusal made to exit 0: red | pass |
| AC2 | changes nothing | `HEAD` and tree compared before and after | pass |
| AC2 | names `./reopen <id> --resume` with the row's own id | line deleted: red; literal `<id>` printed: red | pass |
| AC2 | an `in-progress` refusal has no `--resume` | printed for every status: red | pass |
| AC3 | open blocker: row and item `blocked`, no drift | always `ready`; row only; item only: each red | pass |
| AC3 | done blocker: both `ready` | done counted as open: red | pass |
| AC4 | empty `--answer` refused, nothing changed | check removed: red | pass |
| AC4 | no `## Waiting on` refused, nothing changed | check removed: red | pass |
| AC4 | no lock left | release dropped on the refusal path: red | pass |
| FR4 | installed copies re-copied | `cmp` of all nine script pairs | pass |

- Also run by hand, in a throwaway repo with the template's own brief heading: a waiting slice with an
  open blocker, resumed to `design` with an answer holding a backslash, `&`, quotes and `$`. The answer
  was kept literally, the epic's row read `design | blocked`, and `--drift` was clean.
- **The choice left to judge: accepted.** On a `blocked` landing the section becomes `## Answered brief`.
  Keeping the heading reds "the person is not asked twice", since `close` reads `## Waiting on` as an
  open question (0271). The answer stays with its question, and no AC says otherwise.
- The item has no NFR table; no log, egress, auth or UI surface changed. `CONVENTIONS_CORE.md` read
  against the diff: nothing to report.

## Notes & decisions

- 2026-12-15 — filed by retro from six consuming-project findings in the tools buffer; supersedes
  withdrawn 0210, whose spec it reuses. next: queue to settle which stages may resume and where a
  resume may land.
- 2026-12-22 — queue (Traitors-and-Allies findings gate after retro 62b942ea), absorbing the work half
  of a 2026-12-22 tools-buffer entry: three queue passes (2026-12-16/18/20) resumed an answered
  waiting row with `./reopen <id> --resume queue` before `./claim`, and verify did the same. So the
  scripted resume this row asks for exists already (`templates/reopen` header, `--resume`, 0243
  FR22). The re-specify should first check which of the six instances above `--resume` already
  discharges. The candidate left is the discoverability gap: `./claim`'s refusal (`templates/claim`
  ~514, `is 'waiting', not ready — pick another row`) could name `./reopen <id> --resume`. The
  entry's skill-text lessons stay with retro (`[->0277]` in `FINDINGS.md`).
- 2026-12-27 — queue: re-specified. `reopen --resume` (0243 FR22) already discharges the row move for
  every instance in the Problem, including a different `next:`. Two gaps were left, both checked today
  in a fixture: `./claim` refuses a waiting row without naming the command, and resuming a row whose
  `blocked_by:` is open writes `ready` where the graph derives `blocked`, which `--drift` then reports.
  AC1 keeps its original outcome, with the answer recorded, through `--answer`. Any stage may resume.
  Discharges lesson 1 of 0283. Routed `develop`: no decision left.
- 2026-12-27 — develop [b77e]: built in cf2ea3c4. Conventions: `../ai-building-conventions`. Built in the
  same conversation that specified the ticket, so the verify pass is its first independent reading. 13
  new cases were red before the scripts changed.
  `tools/run-suite` at 9bc2a49c: 59 files, 5949 cases, one red, `citations`, because the README did not
  list the new test file. Fixed in README.md; `citations` and the other suites that read the README are
  green after it. The whole suite was not run again after that README-only change.
- 2026-12-27 — develop: **a choice FR2 and FR3 leave open, for verify to judge.** `close` frees a blocked
  item that still carries `## Waiting on` to `waiting` (0271), so a row resumed into `blocked` would
  have asked its person the same question again when the blocker closed. On that landing only, `reopen`
  renames the section `## Answered brief`, answer included. A row landing `ready` keeps `## Waiting on`,
  as AC1 says.
- 2026-12-27 — develop: line breaks in an answer become spaces, so an answer cannot open a section.
- 2026-12-27 — develop: mutations, all **run** in scratch copies of 9bc2a49c, each red: the refusal's
  line deleted (AC2); printed for every status (AC2); the answer dropped (AC1); the landing always
  `ready` (AC3); the brief's heading kept on a blocked landing; the empty check removed (AC4); the
  missing-section check removed (AC4).
