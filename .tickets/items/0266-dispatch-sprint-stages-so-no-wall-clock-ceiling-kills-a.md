---
id: "0266"
title: Make the sprint supervisor judge each stage against time and spend estimates instead of killing it at fixed limits
type: feature
next: verify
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
  - tests/sprint-ledger.test.sh  # AC4–AC6 behaviour test for the spend reader
  - CHANGELOG.md
claimed_by: "ccc3"
claimed_at: 2026-12-10T16:57:12Z
touches:
slice:
ac_digest: AC1=cc6f2518 AC2=f2556007 AC3=2307a9d1 AC4=16e82dda AC5=e0d9e6d2 AC6=48bb2224 AC7=9a96d28e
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
- FR5 — Spend is read by `tools/sprint-ledger.sh spend <capture> --estimate <usd> [--runs <dir>]`, which
  Step 7 calls at each check. It prints one `key=value` line: `spent_usd`, `estimate_usd`, `crossed`
  (`yes`/`no`/`unknown`), `basis`, `tokens`, `quiet_s`, `open_tool`. **Spend:** if the capture holds a
  `result` event, `spent_usd` is its `total_cost_usd` and `basis=final`. Otherwise it sums `usage` over
  `assistant` events **once per `message.id`** (the stream repeats a message's usage per content block),
  weighs the classes input 1, cache read 0.1, cache creation 1.25, output 5, and multiplies by a rate
  calibrated from the completed captures (`*.out` with a `result`) in `--runs` (default `.tickets/runs`)
  for the same model: Σ `modelUsage[model].costUSD` ÷ Σ the same weighting of that model's
  `modelUsage` tokens; `basis=calibrated:<n>` names how many captures. No completed capture for the
  model → `spent_usd=unknown`, `crossed=unknown`, `basis=uncalibrated`, exit 0. **Liveness:** `quiet_s`
  is seconds since the capture's mtime; `open_tool` is the name of the last `tool_use` with no matching
  `tool_result`, or `-`. A missing or unreadable capture exits 2 with a message. No price table is kept.
- FR6 — The runaway-cap language is replaced at every site where the sprint skill or a shipped config
  states it — the sites are found by `grep -n -i "max-budget-usd\|stage_budget_usd\|cap_raised\|runaway\|cap kill" skills/sprint/SKILL.md skills/queue/templates/config.yml .tickets/config.yml tools/sprint-ledger.sh`,
  and the rule governs every hit, not only those listed in *Problem*. A stage reaching its spend
  estimate is never "never retried higher" and its remedy is no longer "the person's" alone; Step 6's
  tail scaling scales the tail estimates. Any backstop that stays is described as a backstop, not the budget.
- FR7 — The sprint skill names no hard ceiling on a stage's duration or spend, and says why (the
  person's direction, 2026-12-03 and 2026-12-10). The existing rule that a sprint has no sprint-wide
  budget or deadline is unchanged.
- FR8 — `CHANGELOG.md` `## Unreleased` names each behaviour a session now sees differently.
- FR9 — **No process-killing backstop remains.** The dispatch block passes no `--max-budget-usd`, and no
  step names a figure at which a stage is killed. The spend estimate is `stage_budget_usd` (key kept,
  so consuming configs need no migration; its comment in both `config.yml` copies is rewritten to call
  it an estimate). The time estimate is a new `stage_time_estimate_min` block beside it, same shape
  (per stage, `per_extra_ticket` for develop and verify), in both copies, seeded from the
  dispatch→outcome windows of this repo's `.tickets/runs/*` logs (`windows_of`) with the figures and
  the date in its comment; Step 6's tail scaling applies to both.
- FR10 — Step 7's stalled signals use FR5's fields: `quiet_s` past a quiet period of **10 minutes with
  `open_tool=-`** is stalled; quiet with a tool open is a long call, judged by whether that call's
  child processes are alive under the pidfile's PID, not by the quiet time alone. `crossed=unknown` is
  logged as the checkpoint's reason and judged on events and time alone.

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
- [ ] AC4 — Given a fixture capture with no `result` event whose deduplicated, weighted usage at the
  fixture runs directory's calibrated rate exceeds `--estimate`, when `spend` reads it, then it prints
  `crossed=yes` and `basis=calibrated:1`; and a fixture below it prints `crossed=no`. Red: summing usage
  per event rather than per `message.id`, which a fixture repeating one message's usage three times
  pushes across the estimate.
- [ ] AC5 — Given a capture holding a `result` event, when `spend` reads it, then `spent_usd` equals its
  `total_cost_usd` and `basis=final`; given a runs directory with no completed capture for the model,
  then `crossed=unknown` and `basis=uncalibrated`, exit 0; given a missing capture, exit 2.
- [ ] AC6 — Given a fixture whose last `tool_use` has no `tool_result`, when `spend` reads it, then
  `open_tool` names that tool; with every `tool_use` answered, `open_tool=-`.
- [ ] AC7 — Given the rewritten Step 3 and both `config.yml` copies, when a reviewer reads them, then the
  dispatch passes no `--max-budget-usd`, `stage_budget_usd` is described as an estimate, and
  `stage_time_estimate_min` exists in both copies with seeded figures and their source dated. Red: any
  backstop multiple, or a `stage_budget_usd` comment still calling it a cap.

## QA plan

- **Specific checks:** AC1 run as written (a scripted check at QA time, not a committed prose guard);
  AC4–AC6 as the behaviour test `tests/sprint-ledger.test.sh` carries; AC7 read; AC2 read against `grep -n -i "setsid\|timeout\|ceiling\|re-arm\|estimate\|max-budget-usd\|cap" skills/sprint/SKILL.md`
  and FR6's grep over the config copies; the suite; `tests/sprint-ledger.test.sh` green.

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
- 2026-12-10 — design (sprint run-20261210T152138Z, token edba): **decided within the person's direction
  (no hard ceiling; estimates are judgement points).** Re-verified 2026-12-10 on
  `.tickets/runs/run-20261210T152138Z.59b3aab3-….out`: 454 events, 9 assistant messages each emitted up
  to 3× with the same `usage` (so a sum must dedupe on `message.id`); `system/init` and every message
  name the model; only `result` carries USD (`total_cost_usd`, and `modelUsage[model].costUSD` with that
  model's four token counts).
  **Spend:** a calibrated reader (FR5) — USD estimate kept, live spend = weighted deduped tokens × a rate
  calibrated from the project's own completed captures for the same model; exact once `result` lands.
  Rejected: (a) a price table — prices are a fact this repo would have to keep current, and the
  published structural ratios applied to the capture above give an implied input price of ~3.44e-6/token,
  not a list price, so the table would be wrong in a way nothing reds on; calibration absorbs that. (b)
  a token-unit estimate — `stage_budget_usd`, `MEASUREMENT.md` and the person's own words are in USD, and
  raw tokens differ ~50× in cost between cache read and output. (c) `--max-budget-usd` at the estimate
  plus `--resume` — kills mid-operation, which the direction removes. The cost accepted: the live figure
  is approximate (mix differences between stages), and the first stage on a model with no completed
  capture has no spend figure — acceptable because crossing triggers a judgement, never a kill.
  **Backstop: none** (FR9). A far-above-estimate `--max-budget-usd` is still a hard ceiling, only a later
  one, and keeps the held-claim/dirty-tree/taken-lock cost the config comment already concedes. Cost
  accepted: a stage whose supervisor has also died runs unbounded until it ends on its own.
  **Time estimate:** a `stage_time_estimate_min` config block seeded from the run logs' dispatch→outcome
  windows, since `MEASUREMENT.md` records no time. **Quiet period:** 10 minutes with no open tool call
  (FR10) — a long e2e run sits inside one open Bash `tool_use`, so quiet alone is not a stall.
  **Criteria accounting:** FR1–FR4, FR6–FR8 and AC1–AC3 confirmed unchanged; FR5 changed (path and
  contract filled in); FR9, FR10, AC4–AC7 added. `qa_level: verify` kept: AC2 and AC7 are reviewer reads,
  and AC4–AC6 run in the suite AC3 requires green. `close_by: verify` kept. No sibling consequence.
- 2026-12-10 — develop (sprint run-20261210T152138Z, token 1e40): **built** in `3168f68` (FR5 reader +
  AC4–AC6 tests) and `14a455d` (skill, both configs, CHANGELOG, guards). What verify needs:
  - **FR9 seed source substituted (run).** `.tickets/runs/` is gitignored; on 2026-12-10 it held one run
    log (this run) with 2 design, 2 queue, 2 verify windows and no develop or retro. Seeded instead from
    LEDGER.md's `WINDOWS` rows (harvest-usage `--by-session`, first-to-last turn): develop n=73 median
    13.7 p75 22.5; verify 73, 11.9/14.1; design 23, 2.4/4.1; queue 22, 1.2/2.5; retro 6, 7.1/9.5.
    Base = p75 rounded up, floored at 5 (WINDOWS excludes start-up); `per_extra_ticket` = median. The
    comment in `.tickets/config.yml` says so, dated. AC7 names no source, so no criterion moves.
  - **The template ships time figures** although it ships no `stage_budget_usd` figure: AC7 requires
    "seeded figures" in both copies. Its comment labels them another project's and says re-seed. The
    block sits *above* `stage_budget_usd` so sprint.test.sh's instruction-only guard (digits between
    that key and the next top-level key) still reads the spend key alone.
  - **Dispatch form.** `PIDFILE=… setsid -f sh -c 'echo $$ > "$PIDFILE"; exec "$@"' sh claude -p …`:
    the inner shell writes its own PID then execs the CLI, so the pidfile names the stage. A `$1` form
    was rejected by `tests/money-in-skill-prose.test.sh` (the harness substitutes `$<digit>`).
    **AC1 run** with `sleep 120` in place of `claude -p`, from a returning Bash call: pid alive at 64 s;
    the `setsid nohup … &` form, run beside it, was dead at the same check.
  - **Probe flag removed too.** Step 1's probe no longer passes `--max-budget-usd 1.00`; the
    startup-floor paragraph became a sentence on estimates under the floor.
  - **Run-log names chosen:** `dispatch` carries `estimate_usd` and `estimate_min`; the checkpoint
    event is `checkpoint` with `estimate` = `time|spend|waiter`, `from`/`to` or `action`, `reason`.
    `resumed`'s existing `cap`/`cap_basis` fields and harvest-usage's `--stage-cap` flag keep their
    names (interfaces outside touches); the prose calls the figure an estimate.
  - **Dirty dead stage:** now resumed with the diagnosis (its own claim and tree, no takeover); escalates
    naming the claim token, dirty paths and lock state only when it cannot be resumed (FR4's "resume").
  - **Guards deleted, not re-anchored (AC3):** sprint.test.sh AC26 `not read as a crash`, `starts
    nothing further`; sprint-ledger.test.sh 0192 AC5 `resume at the full stage cap`; `--max-budget-usd`
    dropped from the AC19 per-dispatch flag loop. `STEP7` heading variable updated to the new heading.
  - **Mutations (run, on committed `3168f68`):** per-event usage sum → AC4 both cases red (1.50/1.60);
    `open_tool` never set → AC6 red; calibration ignoring model → FR5 other-model case red.
  - **Size re-argued:** `skills/sprint/SKILL.md` 82396 bytes; `tests/skill-size.test.sh` argued-at and
    reason updated (touches widened to it).
  - FR6 grep after the build: remaining hits are the estimate's own description, the history of the
    removal, and `tail-cap` (mode name kept; comment says the figure is an estimate).
  - Suite: 52 files green at `14a455d`.

## QA evidence

verify (sprint run-20261210T152138Z, token ccc3), 2026-12-10 — **PASS**, at `14a455d` + build notes `454ea9d`.

Conventions: ../ai-building-conventions
Level: `qa_level: verify` (frontmatter; no prose disagreement). Commands as configured in `.tickets/config.yml`:
`for t in tests/*.test.sh; do "$t" || exit 1; done` (output redirected to a file and polled). lint/typecheck: none configured.
Copy executed: the **checkout** is the authority. `diff -rq skills/` against the installed 0.9.58 copy shows
`skills/sprint/SKILL.md` and `skills/queue/templates/config.yml` differ, as expected for unreleased work.
`./next --ac-digest 0266 --check`: `0266: ac_digest matches`.
Dirty set at Step 2: empty. Fresh capture at verdict: empty. Intersection: empty, so the verdict is not advisory.

| AC / NFR | How checked | Evidence paths | Result |
|---|---|---|---|
| AC1 | Ran Step 3's block as written with `sleep 120` in place of `claude -p`, from a Bash call that returned immediately; pidfile PID 10658 checked at 62 s. Red control: `setsid nohup sleep 121 &` with `$!` recorded, run beside it | `skills/sprint/SKILL.md` Step 3 block | **pass**: pidfile PID `ALIVE` at 62 s; the old form's `$!` (11405) was `DEAD` at the same check. Note: in this harness the old form's `sleep` itself survived (setsid forked away from `$!`), so the red reproduced as "the recorded PID is dead" rather than as the ~25 s reaping the item cites. Either way, the old form's recorded PID cannot name the stage |
| AC2 | Read Steps 3, 6 and 7 and the proposal against FR2–FR4 and FR6–FR7, using the QA plan grep `setsid\|timeout\|ceiling\|re-arm\|estimate\|max-budget-usd\|cap` and a further grep for `retried\|kill\|ceiling\|hours\|minutes` | `skills/sprint/SKILL.md` (proposal "two estimates" bullet; Step 3 dispatch, *The waiter is not the stage*, *No stage has a hard ceiling*; Step 6 *Scale the tail estimates*; Step 7 checkpoint, extend/act, `checkpoint` event) | **pass**: names the re-arm, a time and a spend estimate per stage, extend and diagnose/act with the stalled signals (10 min quiet with `open_tool=-`, open tool judged by `pgrep -P`, dead PID with no outcome, spend climbing with no progress), and one `checkpoint` event before the action. No sentence sets a kill figure or says "never retried higher". The only remaining `ceiling` at line 178 is about the supervisor's own wrapper, not a stage. Reviewer read; no automated guard, per the QA plan |
| AC3 | The full suite as configured | `tests/*.test.sh` | **pass**: `EXIT=0`, 52 files, each `passed, 0 failed`; `tests/sprint-ledger.test.sh` printed `381 passed, 0 failed`. The deleted guards (sprint.test.sh AC26 `not read as a crash` / `starts nothing further`, sprint-ledger.test.sh 0192 AC5 `full stage cap`, `--max-budget-usd` in the AC19 loop) were deleted, not re-anchored (`git show 14a455d -- tests/`) |
| AC4 | `tests/sprint-ledger.test.sh` 0266 AC4 cases. Mutations on committed `tools/sprint-ledger.sh`, each restored by path, control green | `tools/sprint-ledger.sh` `spend`, `tests/sprint-ledger.test.sh` | **pass**. M1 drops the per-`message.id` dedupe: red, `378 passed, 3 failed` (below fixture `spent_usd=1.5000 … crossed=yes`). M2 inverts `crossed`: red, 3 failed. M3 changes the basis count to `calibrated:2`: red, 2 failed |
| AC5 | 0266 AC5 cases plus mutations | same | **pass**. M4 ignores `result`: red (`basis=uncalibrated` on the final fixture). M5 makes uncalibrated exit 1: red, 2 failed. M6 makes a missing capture exit 1: red, `a missing capture exited 1` |
| AC6 | 0266 AC6 cases plus mutations | same | **pass**. M7 never sets `open_tool`: red. M8 names the *first* unanswered tool: **green** (`381 passed, 0 failed`), because the fixture has one unanswered tool, so first and last coincide. AC6's literal outcome still holds on its fixture. Recorded as an **unguarded FR5 detail**, and no guard is invented for it. Probed the real code by hand: two unanswered tools (`Bash`, `Grep`) gives `open_tool=Grep`, the last |
| AC7 | Read Step 3 and both `config.yml` copies | `skills/sprint/SKILL.md` Step 3 block, `.tickets/config.yml`, `skills/queue/templates/config.yml` | **pass**: the dispatch and Step 1 probe pass no `--max-budget-usd`. Both comments call `stage_budget_usd` an ESTIMATE, "NOT A CAP". `stage_time_estimate_min` is in both copies with seeded figures, "SEEDED 2026-12-10 from LEDGER.md's WINDOWS". No backstop multiple. Drift from FR9's wording: the seed source is the ledger's WINDOWS, not the run logs, as develop recorded (runs/ held no develop window). AC7 names no source, so this is not a fail |
| FR5 weights | Probed by hand (not an AC) | `tools/sprint-ledger.sh` | holds: 1000 cache-read + 100 cache-creation at rate 0.001 gives `spent_usd=0.2250` (0.1×1000 + 1.25×100). **Unguarded**: the suite fixtures carry no cache tokens |
| NFR Observability | Read Step 7: "Every checkpoint writes one `checkpoint` event before the action it records", with stage, ids, session_id, estimate, from/to or action, reason | `skills/sprint/SKILL.md` Step 7 | holds; **unguarded** (prose, reviewed under AC2 as the row says) |
| NFR Documentation | Read `CHANGELOG.md` `## Unreleased` | `CHANGELOG.md` | holds: five 0266 entries (no ceiling, `setsid -f` + pidfile, dirty dead stage resumed, `spend` reader, template time estimate). Guarded only against an empty section, by `tools/release` |
| Always-on | `CONVENTIONS_CORE.md` pass over the diff | diff `3168f68`, `14a455d` | no new egress or log field leaving the machine (the `spend` reader reads local captures). No secrets. Paths in the shipped copies are repo-relative |

Release note: develop already wrote it under `## Unreleased`, so the close passes no `--note`.
