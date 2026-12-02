---
id: "0265"
title: Reword sprint's supervisor absolutes as soft defaults, keeping hard wording only for harmful actions
type: feature
next:
status: done
qa_level: verify
close_by: verify
qa_manual:
size: s
created: 2026-12-01
source: user (2026-11-30, after run-20261130T062412Z), via retro of run-20261201T175555Z
parent:
blocked_by: []
relates: []
expects:
  - skills/sprint/SKILL.md
claimed_by:
claimed_at:
touches:
slice:
ac_digest: AC1=2a60c44e AC2=914ee54a AC3=53caeeb7
closed: 2026-12-02
---

## Problem

The person said, after run-20261130T062412Z, that **the sprint supervisor is an autonomous agent
working within parameters, not a rulebook that forbids it from making changes.** Priority is
effective first, efficient second. `skills/sprint/SKILL.md` instead states several prohibitions as
absolutes that are not about harm — Step 8's *"It never writes to the backlog except to park
findings — … Every other backlog write belongs to a stage"* is the one the person named. An absolute
the supervisor must obey forces a whole stage dispatch for a change it could make in one call (the
person's example: removing a one-line config key after the tail, when no further turns are
expected), and every dispatch is paid for in startup cost.

The reason behind the default is real and stays: every action the supervisor takes enlarges the
context it re-sends on every later turn, so by default it hands work to stage sessions. That is a
cost rule, and a cost rule is a judgement, not a ban.

## Functional requirements

- **FR1** — Each prohibition in `skills/sprint/SKILL.md` whose breach is not harmful is reworded as a
  default with its reason (the supervisor's context cost) and the exception: a change small enough,
  or one made at the end of a sprint when no more turns are expected, the supervisor makes itself;
  a change that would bloat its context or is large is handed to a stage.
- **FR2** — Hard wording ("never", "refuses", "forbidden") is kept only for the harmful set: a gated
  push (to `main` or any deploying branch), a release / version bump / install / restart, and
  deleting work. Each kept absolute is left as it is.
- **FR3** — The skill says what the supervisor does when unsure whether a change is its own to make:
  do the sprint's work and park a finding asking the person after the sprint, so the toolkit is
  refined with them.

## Acceptance criteria

- [x] AC1 — Step 8's backlog-write bullet reads as a default with the exception in FR1, and no
  sentence in `skills/sprint/SKILL.md` outside the FR2 set forbids the supervisor an action outright.
- [x] AC2 — The FR2 harmful set is still stated as hard, and FR3's ask-after-the-sprint route is
  present.
- [x] AC3 — `for t in tests/*.test.sh; do "$t" || exit 1; done` is green; a prose guard that reds on
  the correct rewording is deleted, not re-anchored (CLAUDE.md, *Tests*).

## QA plan

- **Level:** verify. A reviewer reads every `never`/`must not`/`forbid` in `skills/sprint/SKILL.md`
  (`grep -n -i -E 'never|must not|forbid|refuse'` at QA time, not a committed guard — *No new guard
  greps prose*) and classifies each as FR2-harmful or reworded; then runs the suite.

## Out of scope

- The other stage skills' absolutes. This is the supervisor's latitude only.
- Changing what the supervisor escalates (design questions, narrowed contracts stay escalations).

## Notes & decisions

- 2026-12-01 (retro, run-20261201T175555Z) — Filed, not held: user-requested (FINDINGS.md entry
  2026-11-30). `tests/sprint.test.sh` pins sprint prose in places (held finding 2026-11-27, develop
  0064), so expect AC3 to touch a prose guard.

### Build, 2026-12-02 (develop, run-20261202T003646Z, `382be5a`)

- **What was reworded.** Step 8 is now *What it hands off, and what it never does*: an opening
  paragraph with the person's framing, the reason (context re-sent every later turn) and FR1's
  exception verbatim in spirit (a change small enough for one call, or made at the end of a sprint
  when no more turns are expected, it makes itself; large or context-bloating goes to a stage);
  then the hard set; then the defaults, each with its reason; then FR3's *When it is unsure*
  paragraph (do the sprint's work, `./park` a finding asking the person after the sprint). The
  backlog-write bullet (AC1) reads *Backlog writes go to a stage by default, and parking findings is
  always its own*, with the person's one-line-config-key example as the exception. Outside Step 8:
  Step 1's *What is forbidden is appearing to drive…* became *The one wrong answer is…*; Step 5's
  *may not keep this fact anywhere else … Step 7 forbids it the lock* became a default pointing at
  Step 8; Step 7's *never takes it and never breaks it* became *never breaks a lock* (hard) plus
  *takes it only for a backlog write of its own (Step 8)*.
- **How "harmful" was read (FR2), and the one judgement in this build.** FR2's set is kept verbatim
  (gated push; version bump / install / restart). *Deleting work* is stated as its own hard bullet
  and **read to include breaking a lock and taking over another session's claim**, because each
  destroys a working session's in-flight work; discarding uncommitted changes in the shared tree and
  removing a tree it did not create are named with them. If `verify` reads *deleting work* more
  narrowly, those two are the sentences to revisit (Step 7 *never breaks a lock*; Step 5 *never a row
  to take over*).
- **How AC1's "forbids the supervisor an action outright" was read.** FR1 rewords a prohibition
  *as a default with its reason, the supervisor's context cost* — a template that only fits rules
  about whether the supervisor does work itself or hands it to a stage. Those are all reworded.
  The remaining `never`/`refuse`/`forbid` hits (88 after the build, by the QA plan's grep) fall in
  four classes, none of which forbids the supervisor a change on context-cost grounds:
  - **FR2 hard set** — 949, 1025-1030, 833 (claim takeover = deleting work), 197/200 (baseline
    worktree: never the shared tree).
  - **Escalations, out of scope by the item's *Out of scope*** — 12, 356 (never dispatch past a
    design session's outcome), 410, 1008-1010 (cap kill remedy is the person's), 1040-1051 (design
    questions answered by `design`, never by the supervisor).
  - **Mechanism correctness, where a breach yields a wrong result rather than a costlier one** —
    e.g. 204 (never pipe a timed-out capture), 354 (route on the exit code), 480 (DISPATCH never
    trimmed), 548 (a live PID is never re-dispatched), 558/572 (never the model alias / bare stage
    name), 678 (never parse the whole capture), 748 (session id never read from stdout), 953, 978,
    988, 920/922; and 557 (never downgrade a stage's model for cost — the person's effectiveness-first
    rule itself).
  - **Statements of fact, not prohibitions** — e.g. 45, 54, 62, 72, 75, 168, 173-174 (the script
    refuses), 232, 250, 286, 321-324, 371, 380, 402, 428-434, 455-456, 462, 471, 484, 487, 536,
    606-614, 654, 663, 681, 722, 796 (`runs/` never committed: unfiltered output in a public repo),
    816-855, 1038, 1060, 1112-1136.
  `verify`'s grep is the authority on line numbers; these are as at `382be5a`.
- **AC3.** Whole suite green at `382be5a`. Three prose guards in `tests/sprint.test.sh` reddened on
  the rewording and were **deleted, not re-anchored**, each with a comment naming 0265: AC15
  (`never (claims a row|mints)`), AC25's `never takes it and never breaks it` (the executable lock
  checks after it still run), and 0180 AC4's `or writes a ticket`. No new guard was added (*No new
  guard greps prose*; the QA plan asks for none).
- No `CHANGELOG.md` `## Unreleased` note was written: it is outside this ticket's `expects:`, and a
  behaviour note for the next release is still owed for both 0265 and 0253's flag rename.

### Verify, 2026-12-02 (run-20261202T003646Z, at `6aef520`) — FAIL, back to develop

- **AC1 fails on three sentences the QA plan's grep cannot see**, because they say "do not" or
  "never automatic", not one of the four grep words. Each forbids the supervisor an action outright.
  Each gives the supervisor's own cost as its reason, not harm. So each falls in FR1's class (a
  non-harmful prohibition whose reason is context cost), lies outside the FR2 set, and was not
  reworded:
  - `skills/sprint/SKILL.md:53-54`: *"The report turn is conditional on a state change, never
    automatic."* (reason: turns times floor).
  - `skills/sprint/SKILL.md:436`: *"Stay answerable while a stage runs, and do not poll."* (reason:
    "a turn … costs a full floor").
  - `skills/sprint/SKILL.md:615`: *"Do not re-probe these"* (reason: three probes already
    recorded, so a re-probe only spends).
  **The constraint:** each of the three becomes a default with its reason and FR1's exception, the
  way Step 8's defaults are written. AC1 says "no sentence", so the sweep is every prohibition form,
  not the QA plan's four words. Re-run a wider grep (`do not|don't|may not|never|must not|forbid|refuse`)
  before handing back. No other sentence failed, under the reading below.
- **How AC1 was read, so the next pass does not re-divide it.** FR1 scopes the rewording to a
  prohibition whose breach is not harmful, reworded "with its reason (the supervisor's context
  cost)". Rules whose reason is correctness (a wrong dispatch, a lost capture, an inferred verdict,
  routing on rank, the gate's independence at 430) or effectiveness (557, never downgrade a model)
  are not that class. Neither are escalations (*Out of scope*). I agree with develop's classification
  of every grep hit, and I add 344, 430, 471, 484, 702, 936 and 1119 (concurrency, correctness or
  escalation) as checked and not FR1's class. *Deleting work* read to cover breaking a lock and taking
  over a claim (develop's one judgement) is accepted: both destroy a live session's in-flight work.
- AC2 and AC3 passed and are not the reason for the hand-back. They are re-checked on re-entry,
  because a tick is never carried over.

### Re-develop, 2026-12-02 (develop, run-20261202T003646Z, `4e478a8`)

- **The three sentences verify named are now defaults with reason and exception**, written the way
  Step 8's are: the report turn (now ~line 53) is conditional on a state change *by default*, since a
  no-change report still costs a floor, with the exception a report the person asked for or one at
  the end of a sprint; Step 3's *Stay answerable* (~line 438) waits on the stage's return *by
  default*, with one check its own call when it would learn what the return cannot (a stage far past
  its usual time); the re-probe ruling (~line 620) is a default, with one re-probe its own call when
  what the probes rested on changed (a new CLI version), parking what it finds.
- **Wider grep re-run as verify asked** (`do not|don't|may not|must not|never|forbid|refuse`): the
  only prohibition-form hits left outside FR2 are verify's already-classified 82 (fact), 346, 432,
  710, 944, 1127 (correctness, concurrency or escalation; line numbers shifted +2 by this build).
  Run, not reasoned.
- **AC3.** Two prose guards in `tests/sprint.test.sh` asserted the prohibitions themselves and were
  **deleted, not re-anchored**, each with a comment naming 0265: AC12 (`do not poll|never poll`) and
  0176 AC3 (`Do not re-probe these`). Whole suite green at `4e478a8`, every file exit 0, tree clean.

### Re-verify, 2026-12-02 (run-20261202T003646Z, at `74e7094`) — PASS

- The three sentences the last FAIL named are now defaults with reason and FR1's exception, read at
  `skills/sprint/SKILL.md:53-56` (report turn), `:438-444` (*Stay answerable*, wait on the return by
  default) and `:620-624` (re-probe). The wider prohibition grep finds no other cost-reasoned
  outright prohibition outside the FR2 set; the remaining hits are the classes the first verify and
  develop already listed, re-classified here from this pass's own grep, not carried over.

## QA evidence

Conventions: ../ai-building-conventions (resolved from `.tickets/config.yml` `conventions.path`)
Level: `verify` (frontmatter; the QA plan agrees). Commands run verbatim:
`grep -n -i -E 'never|must not|forbid|refuse' skills/sprint/SKILL.md`, a wider
`grep -n -i -E "may not|…|do not|don't|…" skills/sprint/SKILL.md`, and
`for t in tests/*.test.sh; do "$t" || true; done` (`unit_by_file`, every file reports).
AC digest: `./next --ac-digest 0265 --check` → `0265: ac_digest matches`.
Tree: `git status --porcelain` was empty at Step 2 and again after the last check. Dirty set: empty,
so this verdict is not advisory.

| Item | How checked | Evidence set | Result |
|---|---|---|---|
| AC1 (Step 8 backlog-write bullet is a default with FR1's exception) | read Step 8, lines 1014-1070 | `skills/sprint/SKILL.md` | pass: lines 1062-1067 |
| AC1 (no sentence outside FR2 forbids the supervisor an action outright) | QA plan grep (88 hits) plus a wider prohibition grep, each hit classified | `skills/sprint/SKILL.md` | **FAIL**: lines 54, 436, 615 are cost-reasoned outright prohibitions, not reworded |
| AC2 (FR2 harmful set still hard) | read | `skills/sprint/SKILL.md:1025-1032` | pass: gated push, bump/install/restart and deleting work, all "never" |
| AC2 (FR3 ask-after-the-sprint route) | read | `skills/sprint/SKILL.md:1068-1070` | pass |
| AC3 (suite green) | `unit_by_file` over all files | `tests/*.test.sh` | pass: 52 of 52 files exit 0 |
| AC3 (suite can go red) | mutation: `once per run` → `ONCE-PER-RUN-MUTATED` in `skills/sprint/SKILL.md`, ran `tests/sprint.test.sh`, restored by path | `tests/sprint.test.sh` | red, exit 1 (`FAIL AC6 — … fires once per run`); control after restore `388 passed, 0 failed, 0 skipped` |
| AC3 (prose guard deleted, not re-anchored) | read `382be5a`'s diff to `tests/sprint.test.sh` | `tests/sprint.test.sh` | pass: three guards deleted, each with a comment naming 0265, no replacement |
| AC1/AC2 guarding | by design no committed guard (*No new guard greps prose*) | — | judged by a reviewer, unguarded on purpose |
| NFRs | the item declares none. Always-on: the change is prose only, adds no log field, egress, auth or UI | `skills/sprint/SKILL.md` | n/a |

Copy executed: the repo copy is the authority. This session ran the installed verify 0.9.56, and the
change under test is the repo's sprint skill, which nothing here executed.

### Re-verify QA evidence, 2026-12-02 (run-20261202T003646Z, at `74e7094`) — PASS

Conventions: ../ai-building-conventions (resolved from `.tickets/config.yml` `conventions.path`)
Level: `verify` (frontmatter; the QA plan agrees). Commands run verbatim:
`grep -n -i -E "do not|don't|may not|must not|never|forbid|refuse|cannot|not allowed|no longer" skills/sprint/SKILL.md`
(106 hits; `do not|don't|may not|must not|not allowed` alone: lines 82, 346, 432, 710, 944, 1127),
`grep -n -i -E "never|forbid|refuse|cannot" skills/sprint/SKILL.md`, and
`for t in tests/*.test.sh; do "$t" || …; done` (every file reports).
AC digest: `./next --ac-digest 0265 --check` → `0265: ac_digest matches`.
Tree: `git status --porcelain` empty at Step 2 and after the last check. Dirty set empty: not advisory.

| Item | How checked | Evidence set | Result |
|---|---|---|---|
| AC1 (Step 8 backlog-write bullet is a default with FR1's exception) | read Step 8 | `skills/sprint/SKILL.md:1022-1072` | pass: opening paragraph states the cost reason and exception; bullet *Backlog writes go to a stage by default, and parking findings is always its own* with the small-write exception |
| AC1 (no sentence outside FR2 forbids an action outright) | wider grep above, every hit classified | `skills/sprint/SKILL.md` | pass: the three prior failures (old 54, 436, 615) now read *By default … ; … it makes anyway/itself*; remaining hits are FR2 (957, 1033-1040), escalations (12, 358, 1018, 1058-1059), mechanism or correctness (82, 206, 301, 346, 356, 432, 485, 553, 562-577, 686, 710, 756, 944, 1127) or statements of fact |
| AC2 (FR2 harmful set hard) | read | `skills/sprint/SKILL.md:1031-1040` | pass: gated push, version bump/install/restart, deleting work, all *never* |
| AC2 (FR3 ask-after-the-sprint route) | read | `skills/sprint/SKILL.md` Step 8, *When it is unsure* | pass |
| AC3 (suite green) | every file, each reporting | `tests/*.test.sh` | pass: `files=52 red=0` |
| AC3 (suite can go red) | mutation `once per run` → `ONCE-PER-RUN-MUTATED` (3 occurrences, diff non-empty), ran `tests/sprint.test.sh`, restored by path | `tests/sprint.test.sh`, `skills/sprint/SKILL.md` | red, exit 1 (`FAIL AC6 — the skill does not state that the findings gate fires once per run`); control after restore `386 passed, 0 failed, 0 skipped` |
| AC3 (prose guards deleted, not re-anchored) | read `4e478a8`'s and `382be5a`'s diffs to `tests/sprint.test.sh` | `tests/sprint.test.sh` | pass: AC12 and 0176 AC3 guards deleted this round (three earlier), each replaced by a comment naming 0265, no new guard |
| AC1/AC2 guarding | by design no committed guard (*No new guard greps prose*) | — | judged by a reviewer, unguarded on purpose |
| NFRs | none declared; always-on: prose only, no log field, egress, auth or UI | `skills/sprint/SKILL.md` | n/a |

Copy executed: the repo copy is the authority; this session ran the installed verify 0.9.56, and
nothing here executed the sprint skill under test.
