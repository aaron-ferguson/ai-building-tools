---
id: "0270"
title: Decide where a close_by: develop guard citation lives so it leaves ac_digest alone
type: feature
next:
status: done
qa_level: unit
close_by: verify
qa_manual:
size: s
created: 2026-12-09
source: agent (consuming project, via retro)
parent:
blocked_by: []
relates: []
expects:
  - skills/queue/templates/close
  - skills/queue/templates/item.md
  - skills/queue/SKILL.md  # close_by: develop
  - tests/close-by.test.sh
  - skills/develop/SKILL.md  # close_by: develop ending
claimed_by:
claimed_at:
touches:
slice:
ac_digest: AC1=3c8dc7fc AC2=d879224c AC3=53f47ce5 AC4=c7f3298b
closed: 2026-12-11
---

## Problem

Develop 0090 in a consuming project, 2026-12-08, from the retro hand-off `.tickets/runs/retro-to-queue-2026-12-09.md` in Traitors-and-Allies (sprint run-20261202T013757Z) (U4):

> `close` refuses unless each AC cites its guard in backticks, but a citation on the AC's own line
> moves `ac_digest`. A capture that does not cite guards leaves only a column-0
> ``Guard: `path` `` line under each AC, which `close` folds into the bullet and the digest
> excludes. Either the capture template requires the citation, or `close` reads a `Guard:` line by
> design.

## Functional requirements

- FR1 — **The contract is both placements, with one owner each.** A criterion's guard citation is
  read from (i) the criterion's own text — its AC line or its indented continuation, which the digest
  covers — or (ii) one or more column-0 lines beginning `Guard:` placed directly below the criterion's
  last line, with no blank line between, which the digest excludes. `queue` cites on the AC line when
  it knows the guard's path at capture; a build session that writes or names the guard adds a
  `Guard:` line and never edits the criterion's text to cite it.
- FR2 — `close` reads the `Guard:` line by design: its criterion reader (`skills/queue/templates/close`,
  the fifth refusal's awk) recognises a column-0 `^Guard:` line following a criterion as that
  criterion's citation by name, with a comment stating the FR1 contract, instead of absorbing it as
  incidental wrapping. Its handling of other lines is unchanged.
- FR3 — `close`'s refusal for an uncited criterion says where to cite: on a `Guard:` line directly
  under the criterion (backticked path), so that the digest is not moved. Today it says "on the
  criterion's own line" (`skills/queue/templates/close`, the uncited message), which is the edit
  `--ac-digest --check` then refuses as drift.
- FR4 — `templates/item.md` (its `## Acceptance criteria` guidance) and `queue` Step 2's
  `close_by: develop` paragraph (`skills/queue/SKILL.md`, "named on the AC line") state FR1, and
  `develop`'s `close_by: develop` ending (`skills/develop/SKILL.md`, "refuses a criterion citing no
  committed guard") names the `Guard:` line as where it adds a citation. Prose, unguarded (CLAUDE.md,
  *Tests*).

## Acceptance criteria

- [x] AC1 — Given a `close_by: develop` fixture whose criteria carry no citation on the AC line,
  stamped with `./next --ac-digest` at capture, and then given a column-0 ``Guard: `tests/<guard>` ``
  line directly under each criterion naming a committed executable guard, when `./close` runs, then
  it neither refuses for a missing citation nor for digest drift (`tests/close-by.test.sh`). Red: the
  citation moved onto the AC line after the stamp, which refuses for digest drift.
- [x] AC2 — Given the AC1 fixture with one `Guard:` line separated from its criterion by a blank
  line, when `./close` runs, then it refuses, naming that criterion as citing no committed path
  (`tests/close-by.test.sh`). Red: `close` attaching a `Guard:` line across a blank line.
- [x] AC3 — Given a `close_by: develop` fixture whose criterion cites its guard on the AC line and
  was stamped after the citation, when `./close` runs, then it closes with no drift
  (`tests/close-by.test.sh`). Red: `close` reading citations only from `Guard:` lines.
- [x] AC4 — Given a `close_by: develop` fixture with an uncited criterion, when `./close` refuses,
  then its stderr names a `Guard:` line under the criterion as the place to cite
  (`tests/close-by.test.sh`). Red: the message still directing the citation onto the criterion's own
  line.

## QA plan

- **Specific checks:** the suite; each AC's named red, mutated by hand against `close`'s awk and message.

## Out of scope

- Which paths count as a guard (`close`'s existing rule).

## Notes & decisions

- 2026-12-09 — queue: **minted, `next: design`** — the finding names two contracts and no basis to pick;
  choosing is trigger 1. Filed, not held: observed in a consuming project. Amend-first: no open row names
  `close_by` or `ac_digest`.
- 2026-12-11 — design 9191: **decided (b), with (a) kept readable — FR1.** The guard citation is
  build evidence, not part of the contract, and on a light ticket the guard is usually written by
  the build session (TDD), so requiring it on the AC line at capture (option a alone) means `queue`
  predicts a path `develop` must honour or else edit the criterion, which moves `ac_digest` and is
  refused at close. Worse, `close`'s own refusal text today directs exactly that edit (FR3). Rejected:
  **(a) only**, for that reason; **an indented citation line**, because indented lines are inside the
  digest (0242 FR50) and would drift it. Cost accepted: a guard named on a `Guard:` line is outside
  the digest, so a build session can swap which guard discharges a criterion without drift — `close`
  still requires the swap to name a committed assertion, which is the property the tier rests on.
  Observed 2026-12-11 with `skills/queue/templates/next` on a scratch item: a column-0 `Guard:` line
  under a wrapped criterion left `AC1=fb5c3496` unchanged; the same path on the criterion's line moved
  it to `AC1=464c227b`. `close`'s fifth-refusal awk folds every non-blank line after a bullet until a
  blank line or heading, so a `Guard:` line is read today only as wrapping (FR2 makes it by design).
  Accounting against the arrival shape: FR1 replaced by FR1–FR4; AC1 kept and sharpened to the
  stamp-then-add order; AC2–AC4 added. `qa_level: unit` and `close_by: verify` re-read and kept — the
  change is to `close` itself, so an independent pass closes it. `expects:` gains
  `skills/develop/SKILL.md` (FR4). `skills/queue/SKILL.md` is held by 0267 [db37] as an expects
  collision at claim time — a `develop` concern, not a sibling consequence.
- 2026-12-11 — develop 7483: **built in 7fecf05.** `close`'s fifth-refusal awk gains
  `cur != "" && /^Guard:/ { guard = guard " " $0; next }` with the FR1 contract in a comment above
  it; `emit()` takes tokens from `cur " " guard` and clears both, so a `Guard:` line after a blank
  line (which has already emitted) belongs to no criterion. The uncited message now says to cite on a
  `Guard:` line directly under the criterion (FR3). FR4 prose in `templates/item.md`, `queue`'s
  `close_by: develop` paragraph (the guarded phrase `named on the AC line` kept on its line) and
  `develop`'s `close_by: develop` ending. Backlog copies `.tickets/close` and `.tickets/item.md`
  re-synced (`tests/backlog-scripts-installed.test.sh` reds otherwise); `touches:` widened for them.
  Tests: new behaviour section at the end of `tests/close-by.test.sh`, running the template `close`
  with the template `next` on a fixture stamped BEFORE the citation is added. **AC1–AC3 were green
  before the change** — the old fold already carried a column-0 `Guard:` line, as design 9191
  observed — so only AC4's two checks were red first.
  **Mutations, run** (all restored, 82/0): M1 blank line no longer emits → AC2's three checks red;
  M2 tokens from `guard` only → AC3's two red; M3 old message → AC4's two red. **M4, removing the
  `Guard:` rule, survives, and no assertion can tell it apart**: without the rule the fold still puts
  the line into `cur`, so the tokens are identical; the only difference is that the rule keeps the
  `Guard:` text out of the 64-char criterion excerpt in the refusal. FR2's "by name" is therefore
  carried by the code and its comment, not by a test. AC1's red (the citation moved onto the AC line
  after the stamp) is a fixture case of its own and refuses through `next --ac-digest --check`.
  Suite green at 7fecf05, clean tree.
- 2026-12-11 — verify 5280: **PASS.** I re-ran develop's M4 as M5 below: removing the `Guard:` rule
  survives, as develop reported. Every AC's named outcome still holds against that mutation, because
  the fold still carries the line's tokens. So FR2's "by name" is a code-and-comment property with no
  behavioural guard, and is recorded here as unguarded. No assertion was invented to cover it.

## QA evidence

Conventions: ../ai-building-conventions
Command: `git status --porcelain; for t in tests/*.test.sh; do "$t" || true; done` (`commands.unit_by_file`)
at 927770c, tree clean. All 52 files reported, and none had a nonzero failed count.
`tests/close-by.test.sh`: `82 passed, 0 failed`. Copy executed: the template `skills/queue/templates/close`
and `next`, which the fixture copies in. `.tickets/close` is kept byte-equal by
`tests/backlog-scripts-installed.test.sh` (106/0). `ac_digest`: `0270: ac_digest matches`.

Mutations, each applied to the committed `skills/queue/templates/close`, then `tests/close-by.test.sh`
run, then the file restored by path (clean after each). Every fixture holds two criteria (AC1 wrapped, AC2 one line):

| AC | Mutation | Result |
|---|---|---|
| AC1 Guard: lines close, no citation or drift refusal | M1 tokens from `cur` only (Guard: not read) | red, 77/5: "close exits 0", "no missing-citation refusal", "the item is done" … |
| AC1 red: citation moved onto AC line → drift | M6 `--ac-digest --check` call → `false` | red, 80/2: "AC1-red close refuses", "AC1-red the item is not closed" |
| AC2 Guard: across a blank line is no citation | M2 blank line no longer emits | red, 79/3: "close refuses", "names AC2 as citing no committed path", "not closed" |
| AC3 citation on the AC line still closes | M3 tokens from `guard` only | red, 80/2: "close exits 0", "no digest-drift refusal" |
| AC4 refusal names a Guard: line | M4 old "on the criterion's own line" message | red, 80/2: both AC4 checks |
| FR2 Guard: read by name | M5 the `/^Guard:/` rule deleted | **green, 82/0: unguarded** (see Notes) |
| FR4 prose | read `skills/queue/templates/item.md`, `skills/queue/SKILL.md` (`close_by: develop`), `skills/develop/SKILL.md` (`close_by: develop` ending): each states the two placements and the Guard: line | pass (prose, unguarded by design) |
| NFRs | none declared. Always-on: no new reachable state. The reader accepts a citation in one more place, and still requires a committed assertion | pass |

Evidence set: `skills/queue/templates/close`, `skills/queue/templates/next`, `tests/close-by.test.sh`,
`skills/queue/templates/item.md`, `skills/queue/SKILL.md`, `skills/develop/SKILL.md`. Dirty set at
Step 2: empty. Final capture: empty. Intersection: empty, so not advisory.
