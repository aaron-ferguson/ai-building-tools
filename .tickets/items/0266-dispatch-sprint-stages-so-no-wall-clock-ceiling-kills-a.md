---
id: "0266"
title: Make the sprint supervisor judge each stage against time and spend estimates instead of killing it at fixed limits
type: feature
next: develop
status: in-progress
qa_level: verify
close_by: verify
qa_manual:
size: l
created: 2026-12-09
source: user (2026-12-03 via a consuming project's retro; widened 2026-12-10)
parent:
blocked_by: []
relates: ["0244"]
expects:
  - skills/sprint/SKILL.md  # Step 3 dispatch + cap paragraph, proposal's projected-cap line, Step 6 tail caps, Step 7 waiting + cap-kill
  - tests/sprint.test.sh  # pins the old dispatch block; AC26 pins the cap-kill escalation
  - skills/queue/templates/config.yml  # stage_budget_usd and its comment — the shipped copy
  - .tickets/config.yml  # this repo's copy of the same block
  - tools/sprint-ledger.sh  # reads stage_budget_usd (base/per_extra_ticket, tail-cap); likely home of a spend reader
  - CHANGELOG.md
claimed_by: "d5db"
claimed_at: 2026-12-10T16:17:05Z
touches:
  - skills/sprint/SKILL.md
  - tests/sprint.test.sh
slice:
ac_digest: AC1=cc6f2518 AC2=f2556007 AC3=2307a9d1
---

## Outcome

A more autonomous sprint supervisor: no stage is killed at a fixed time or spend limit. Each stage runs
against a **time estimate and a spend estimate**, and when either is reached the supervisor reads the
stage's capture and decides: extend (still working), or diagnose and act on a real problem. Every such
decision is logged.

## Problem

**The person, 2026-12-03** (consuming project's sprint run-20261202T013757Z, retro hand-off
`.tickets/runs/retro-to-queue-2026-12-09.md` in Traitors-and-Allies, U7):

> `setsid nohup … &` (sprint Step 3) was reaped when its launching Bash call returned — the first
> queue stage died at ~25 s — so the supervisor ran every stage in a harness background task, whose
> 2-hour cap kills a develop stage that is only waiting on a long e2e or mutation run. `setsid -f`
> survives the call. The person's direction: no hard ceiling; when a waiter's limit is reached,
> re-arm it and judge from the stream (tool calls or test output advancing → let it run; no
> progress, a hung process or a dead PID with no outcome → diagnose, fix or resume, and log why).
> Suggested: Step 3 dispatch uses `setsid -f` with a pidfile; the waiter is always re-armable; Step
> 7 gains a "stalled vs still running" judgement read from the capture's last-event timestamp.
> Working shape: this project's `.tickets/runs/dispatch.sh` and `wait.sh`.

**The person, 2026-12-10**, widening it to spend (in this repo's sprint):

> "The spending cap should have the same guidelines as the timing cap, which is to say we should have
> an estimate in place, and when that is reached whether it be dollar spend or time spent then the
> sprint agent session should make an intelligent choice based on the actual circumstances of whether
> or not to grant more time and extend our budget or if it investigates and finds there's an actual
> problem then it can take action to address the problem, which was the point of adding in those
> limits in the first place."

And on scope: "Don't write them as separate tickets add it to the existing ticket. It's one outcome
make the sprint agent more autonomous."

Where the skill contradicts that today:

- `skills/sprint/SKILL.md` still dispatches with `setsid nohup claude -p \ …` (Step 3) and records `$!`.
- Step 3, *A stage's cap is a runaway catch, not a budget*: `--max-budget-usd` (`stage_budget_usd`) is
  a kill, and "A stage that hits its cap is stopped and assessed (Step 7), never retried higher."
- Step 7, *A stage killed by `--max-budget-usd`*: a cap kill routes as an escalation, the supervisor
  "starts nothing further", and "its remedy is the person's, never a raise-and-retry."
- The proposal's "projected cap … every runaway catch" line, Step 6's tail-cap scaling, and the
  `stage_budget_usd` comment in both `config.yml` copies, which already concedes "a cap that fires
  mid-work is strictly worse than no cap — it leaves a held claim, a dirty tree and possibly a taken lock".

**The mechanism fact that keeps this at design.** `--max-budget-usd` kills the process; it does not
pause it. Mid-stage, the stream-json capture carries per-message token `usage`
(`input_tokens`, `cache_creation_input_tokens`, `cache_read_input_tokens`, `output_tokens`) and no
USD; `total_cost_usd` appears only in the final `result` event (observed 2026-12-10 in
`.tickets/runs/run-20261210T152138Z.*.out` and its `.probe.out`). So a supervisor cannot read "USD spent
so far" from the stream as it stands.

## Open design question  *(only while `next: design`)*

- **Question:** How does the supervisor see a running stage's spend reach its estimate, and does any
  process-killing backstop remain? Candidates, not exhaustive: (a) sum the capture's `usage` and convert
  to USD from a price source the repo then keeps current; (b) state the spend estimate in tokens, so the
  stream is read directly and USD stays a reporting figure; (c) keep `--max-budget-usd` at the estimate
  as the checkpoint and `--resume` the session at a raised figure after judging — which kills mid-operation,
  the very thing the direction removes. Separately: does `--max-budget-usd` stay as a backstop far above
  the estimate (at what multiple, chosen how), or go? And where does each estimate come from —
  `stage_budget_usd` as now for spend, and for time, which `MEASUREMENT.md` does not record?
- **Why it blocks specification:** FR5's reader and an AC proving it (a fixture capture crossing the
  estimate is reported as crossed; one below it is not) cannot be written until the unit of the spend
  estimate and its source are fixed; FR6's backstop wording depends on whether a backstop exists.
  FR1–FR4, FR7 and AC1–AC3 do not depend on it.
- **Settle it with:** `/ai-building-tools:design` (returns a decision). On settling: add FR5's reader
  path and its AC, and the backstop's AC if one stays; reconsider `qa_level` (a reader script with a
  behaviour test is `unit`).

## Functional requirements

- FR1 — Step 3's dispatch block starts the stage with `setsid -f` (or an equivalent that survives the
  launching shell's exit) and writes the stage's PID to a pidfile beside its capture, which every later
  step reads instead of `$!`.
- FR2 — Step 7 separates the stage from its waiter: a waiter that stops (a harness limit, a supervisor
  turn ending) leaves the stage running, and the supervisor re-arms a waiter on the same pidfile and
  capture. No step imposes a wall-clock limit on a stage process itself.
- FR3 — Every dispatched stage has a **time estimate and a spend estimate**, recorded on its `dispatch`
  event, and the proposal shows both per planned session in place of the "projected cap". Neither is a
  limit; each is the point at which the supervisor judges.
- FR4 — Reaching either estimate, or a waiter stopping, is a checkpoint at which Step 7 states the
  judgement the person directed, read from the capture and the pidfile: events advancing (tool calls,
  test output) → **extend**: set a new estimate and log it; no new event over a stated quiet period, a
  hung process, a dead PID with no outcome, or spend climbing with no progress (repeated failing calls,
  a loop) → **diagnose and act**: resume with the diagnosis, re-route the ticket, or end the stage, and
  log which and why. One run-log event per checkpoint names the stage, ids, session_id, which estimate,
  from and to (on extend) or the action (on act), and the reason; it replaces `cap_raised`.
- FR5 — The way the supervisor sees spend reach the estimate (Open design question) is implemented in
  named, tested code that Step 7 calls, not described in prose alone. *Path and AC added by `design`.*
- FR6 — The runaway-cap language is replaced at every site where the sprint skill or a shipped config
  states it — the sites are found by `grep -n -i "max-budget-usd\|stage_budget_usd\|cap_raised\|runaway\|cap kill" skills/sprint/SKILL.md skills/queue/templates/config.yml .tickets/config.yml tools/sprint-ledger.sh`,
  and the rule governs every hit, not only those listed in *Problem*. A stage reaching its spend
  estimate is never "never retried higher" and its remedy is no longer "the person's" alone; Step 6's
  tail scaling scales the tail estimates. Any backstop that stays is described as a backstop, not the budget.
- FR7 — The sprint skill names no hard ceiling on a stage's duration or spend, and says why (the
  person's direction, 2026-12-03 and 2026-12-10). The existing rule that a sprint has no sprint-wide
  budget or deadline is unchanged.
- FR8 — `CHANGELOG.md` `## Unreleased` names each behaviour a session now sees differently.

## Non-functional requirements

| Dimension | Requirement for this item | How it would red | Convention |
|---|---|---|---|
| Observability | Every checkpoint (extend or act) writes exactly one run-log event carrying the fields FR4 names, before the action it records | A Step 7 path that extends or acts with no event named; reviewed under AC2 | `observability-conventions.md` |
| Documentation | `CHANGELOG.md` `## Unreleased` carries the behaviour change, per this repo's release rule | `tools/release` refuses a bump on an empty `## Unreleased` | `documentation-conventions.md` |

## Acceptance criteria

- [ ] AC1 — Given Step 3's dispatch block with `claude -p …` replaced by `sleep 120`, when it is run from a
  Bash call that returns immediately, then 60 s later the pidfile's PID is still alive. Red: the
  `setsid nohup … &` form, which the 2026-12-02 run measured reaped at ~25 s.
- [ ] AC2 — Given Steps 3, 6 and 7 and the proposal as rewritten, when a reviewer reads them against
  FR2–FR4 and FR6–FR7, then they name the re-arm, a time and a spend estimate per stage, the extend
  and act outcomes with the stalled signals, and the run-log event for each; and no sentence sets a
  wall-clock or spend figure at which a working stage is killed, or says a stage at its spend
  estimate is never retried higher. Red: restoring the current Step 3 paragraph *A stage's cap is a
  runaway catch, not a budget*, or a stage timeout.
- [ ] AC3 — Given the suite, when `for t in tests/*.test.sh; do "$t" || exit 1; done` runs, then it is
  green; a prose guard that reds on the correct rewording (e.g. `tests/sprint.test.sh` AC26's cap-kill
  escalation checks) is deleted, not re-anchored (CLAUDE.md, *Tests*).

## QA plan

- **Specific checks:** AC1 run as written (a scripted check at QA time, not a committed prose guard);
  AC2 read against `grep -n -i "setsid\|timeout\|ceiling\|re-arm\|estimate\|max-budget-usd\|cap" skills/sprint/SKILL.md`
  and FR6's grep over the config copies; the suite; FR5's behaviour test once `design` names it.

## Out of scope

- Shipping `dispatch.sh`/`wait.sh` as plugin scripts — the skill's blocks are the contract; a script is a
  later ticket if the prose proves too long. (FR5's spend reader is not this: it is code because a
  mechanism needs one.)
- Sprint-wide budgets or deadlines — already none, and unchanged.
- `bounce_max` and loop judgement across stages — 0244's, done.

## Notes & decisions

- 2026-12-09 — queue: **minted.** Filed, not held: observed in a consuming project and directed by the
  person (CLAUDE.md, *Where toolkit work comes from*). Amend-first: 0128 (sprint reshape) is at `verify`
  and owns slice planning, not dispatch mechanics; no other open row names dispatch or wait.
- 2026-12-09 — queue: **`next: develop`.** The person gave the direction; the mechanism has a right answer.
  `qa_level: verify` (prose, with AC1 as a scripted check).
- 2026-12-10 — queue (sprint dispatch, token d5db): **amended, widened to spend, at the person's
  direction.** The first instruction was a new ticket; the person replaced it: one outcome, so this
  ticket carries it (amend-first test: the outcome "the supervisor judges stages rather than a fixed
  limit killing them" is the same). Retitled to the single outcome; old FR2's "`stage_budget_usd` stays
  the spend bound" and the Out-of-scope line "`stage_budget_usd` and the headroom gate" are reversed
  by the person's words, not narrowed. Added FR3–FR8, the Outcome and the NFR table; AC1 and AC3 keep
  their outcomes, AC2 widened to spend; all unticked. `size` m → l (needs a design decision first,
  more sites). `relates: 0244` (loop judgement, the same autonomy, done).
- 2026-12-10 — queue: **`next: design`, not develop.** The time half has a right answer, but the spend
  half does not: the stream carries tokens, not USD, until the final `result`, and the CLI's cap kills
  rather than pauses, so how spend is seen reaching its estimate and whether a backstop stays are real
  choices with costs (a price table to maintain vs. a token-unit estimate vs. a kill-and-resume that
  contradicts the direction). Guessing would build to a contract nobody agreed to. Rank kept.
