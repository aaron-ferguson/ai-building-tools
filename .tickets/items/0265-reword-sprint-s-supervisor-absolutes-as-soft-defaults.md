---
id: "0265"
title: Reword sprint's supervisor absolutes as soft defaults, keeping hard wording only for harmful actions
type: feature
next: develop
status: in-progress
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
claimed_by: "d495"
claimed_at: 2026-12-02T01:28:41Z
touches:
  - skills/sprint/SKILL.md
  - tests/sprint.test.sh
slice:
ac_digest: AC1=2a60c44e AC2=914ee54a AC3=53caeeb7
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

- [ ] AC1 — Step 8's backlog-write bullet reads as a default with the exception in FR1, and no
  sentence in `skills/sprint/SKILL.md` outside the FR2 set forbids the supervisor an action outright.
- [ ] AC2 — The FR2 harmful set is still stated as hard, and FR3's ask-after-the-sprint route is
  present.
- [ ] AC3 — `for t in tests/*.test.sh; do "$t" || exit 1; done` is green; a prose guard that reds on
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
