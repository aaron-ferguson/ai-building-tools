# Sprint ledger — what each sprint was estimated to cost, against what it did

Every other cost figure in this repo is an **actual**. An estimate that is never scored against an
outcome cannot improve, so this file holds the other half: the estimate recorded **before** the
first dispatch, paired with the actual recorded at the end of the run, and read back to derive the
next sprint's estimate.

`tools/sprint-ledger.sh` writes and reads it. `skills/sprint/SKILL.md` is what calls it — at the
proposal, and again before the run ends.

**This is not the run log.** `.claude/backlog/runs/<run-id>.jsonl` is provenance and is deletable:
delete it and the next action does not change. Delete this file and every estimate goes back to
being a guess, permanently. That is the difference, and it is why one is committed and the other is
not.

## How to read a block

Each `## sprint` block carries one table and a few derived lines.

| Figure | What it is |
|---|---|
| `tickets` | how many tickets the sprint expected to work, against how many it actually touched |
| `wall_clock_min` | elapsed minutes, bracketed by the run log's own first and last UTC timestamps |
| `tokens` | context tokens over the run's own session ids — **summed per turn**, so cached context is counted once for every turn it survives. A sprint in the tens of millions is ordinary and is not a count of fresh input; `MEASUREMENT.md` prices it at USD 0.50 per million per turn survived |
| `usd` | spend over the same session ids |

- `GATE develop <n> ticket(s) …` pairs `config.yml`'s linear prediction — `base + per_extra × (n−1)`
  — with what the gate observably cost. The model was derived from means measured on
  **single-ticket** sessions and has never been checked against a large gate; a cap that fires
  partway through a stage leaves a held claim, a dirty tree and possibly a taken lock, so this line
  is load-bearing rather than tidy.
- `RATIO …` is written as **three** lines — the ratio, then a stamped numerator, then a stamped
  denominator.
- `DESIGN <id> session <prefix> <concurrency>: predicted … observed …` is one line per `design`
  session the sprint dispatched (`0134`), `MEASUREMENT.md`'s design mean beside what that one
  session cost. `concurrent` means its dispatch-to-outcome window overlapped a `develop` window,
  `sequential` that it did not; both are read from the run log, never from the supervisor.
  `concurrency not measured` is a session with no outcome, or one beside an unanswered develop
  window, and it belongs to neither population. The claim these lines check is that `concurrent`
  costs no more than `sequential`; read it as *consistent with* until at least 5 are `concurrent`.
- An observed figure on a `GATE`, `RATIO` or `DESIGN` line whose session ran turns on a model with
  no published rate reads `unpriced` when nothing was priced, or keeps its figure followed by
  `partial: <n> unpriced turn(s)`. It never reads `USD 0.00`, which is a measured zero (`0192`).
- `FINDINGS parked` and `RETRO consumed … produced …` are the yield figures that replace `0133`'s
  interim threshold and age limit once there is enough of them.

## Every figure carries a source and a stamp, and both sides of every ratio carry one

A pinned numerator over a live denominator decays **silently**: the arithmetic on the page stays
self-consistent and every citation still resolves. That is the defect `MEASUREMENT.md` shipped and
`0051` repaired, and it is why a ratio here is never one line.

**A figure with no prior is labelled `no prior`, never presented as derived.** As at 2026-09-10
wall-clock is exactly that figure — `MEASUREMENT.md` records no elapsed time at all — so the first
sprint's time estimate is an admission rather than a number, and it stays one until this file has a
recorded actual to derive from.

## Privacy

This file is committed to a **public** repo, and `tools/sprint-ledger.sh` reads full conversation
transcripts to produce it. Like `tools/harvest-usage.sh`, it emits only aggregate numbers, stage
names, session-id prefixes and paths it was given — never message text, file contents, or any path
it was not handed. `tests/sprint-ledger.test.sh` asserts that against a fixture transcript carrying
a sentinel string.

---

*No sprint has been recorded yet. The first `## sprint` block is appended by
`tools/sprint-ledger.sh record`.*

## sprint run-20260913T034946Z -- ended 2026-09-13T14:37:59Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 4 | 4 | confirmed scope @ 2026-09-13T15:10:05Z |
| wall_clock_min | no prior | unmeasured: 646 elapsed, mostly an account session-limit wait | MEASUREMENT.md per-skill table, recorded 2026-08-24; wall-clock: none -- MEASUREMENT.md records no elapsed time and LEDGER.md holds no recorded actual |
| tokens | 31985507 | 19112608 | MEASUREMENT.md per-skill table, recorded 2026-08-24; wall-clock: none -- MEASUREMENT.md records no elapsed time and LEDGER.md holds no recorded actual |
| usd | 30.63 | not an Opus prior: 9.80 at claude-sonnet-4-6 rates | MEASUREMENT.md per-skill table, recorded 2026-08-24; wall-clock: none -- MEASUREMENT.md records no elapsed time and LEDGER.md holds no recorded actual |

GATE develop 4 ticket(s) session 64921e84: predicted USD 18.14 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-09-13T15:10:05Z) observed USD 8.18 (harvest-usage.sh over 1 session id(s) @ 2026-09-13T15:10:05Z)
RATIO verify_usd_per_ticket batched session 433a37e3 = 0.41
  numerator USD 1.62 (harvest-usage.sh over 1 session id(s) @ 2026-09-13T15:10:05Z)
  denominator 4 ticket(s) (run-20260913T034946Z.jsonl outcome events @ 2026-09-13T15:10:05Z)
RATIO verify_usd_per_ticket batched session 00000000 = 0.00
  numerator USD 0.00 (harvest-usage.sh over 1 session id(s) @ 2026-09-13T15:10:05Z)
  denominator 4 ticket(s) (run-20260913T034946Z.jsonl outcome events @ 2026-09-13T15:10:05Z)
FINDINGS parked 0 (run-20260913T034946Z.jsonl outcome events @ 2026-09-13T15:10:05Z)
NOTE Re-recorded after 75bec41 priced sonnet-4-6; the first record read USD 0.00. Two actuals are
  written as text so read_ledger skips them rather than averaging them into a prior: wall-clock
  includes a ~10h session-limit wait (active time is not yet separable), and every stage ran on
  claude-sonnet-4-6, so its dollars understate an Opus run. Tokens stay a number. USD covers stage
  sessions only; the supervisor's own spend is not in it. The 00000000 session is the placeholder
  id verify returned in place of 433a37e3, not a real session. Develop's 8.18 spans both legs of
  session 64921e84, stopped by a session limit and resumed.

## sprint run-20260913T151122Z -- ended 2026-09-13T21:06:16Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 4 | not a per-ticket prior: 11 touched, 4 re-verified and 7 filed by queue | confirmed scope @ 2026-09-13T21:06:16Z |
| wall_clock_min | no prior | unmeasured: 354 elapsed, includes a session-limit wait | tokens: LEDGER.md 1 recorded sprint(s) over 4 ticket(s); usd: MEASUREMENT.md per-skill table, recorded 2026-08-24; wall-clock: none |
| tokens | 19112608 | 3226414 | tokens: LEDGER.md 1 recorded sprint(s) over 4 ticket(s); usd: MEASUREMENT.md per-skill table, recorded 2026-08-24; wall-clock: none |
| usd | 34.87 | 8.45 | tokens: LEDGER.md 1 recorded sprint(s) over 4 ticket(s); usd: MEASUREMENT.md per-skill table, recorded 2026-08-24; wall-clock: none |

RATIO verify_usd_per_ticket batched session 33d2edfe = 1.06
  numerator USD 4.23 (harvest-usage.sh over 1 session id(s) @ 2026-09-13T21:06:16Z)
  denominator 4 ticket(s) (run-20260913T151122Z.jsonl outcome events @ 2026-09-13T21:06:16Z)
FINDINGS parked 4 (run-20260913T151122Z.jsonl outcome events @ 2026-09-13T21:06:16Z)
NOTE A rerun, not a sprint: one queue session (restaged 0151-0154, filed 0158-0164) and one verify
  session on claude-opus-5 (0151 pass; 0152, 0153, 0154 fail). Tickets is written as text, which
  removes this whole block from the per-ticket priors: its 11 counts filed tickets, and a queue plus
  verify run has no develop cost to divide. Uncorrected, it pulled a three-ticket estimate to 97 min
  and USD 2.30. Wall-clock includes a session-limit stop of verify 33d2edfe, logged as limit_hit and
  resumed. USD is the harvest over every turn in both transcripts (19 distinct assistant messages in
  33d2edfe, no sidechain) and is a lower bound: the two verify legs self-reported 2.15 and 4.06
  against 4.23 harvested. The supervisor carried run-20260913T034946Z in context
  (supervisor_context), and its spend is not in these figures.

## sprint run-20260913T222409Z -- ended 2026-09-18T03:36:20Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 3 | 3 | confirmed scope @ 2026-09-18T03:36:20Z |
| wall_clock_min | no prior | unmeasured: 6072 elapsed over several days, nearly all of it idle between turns | tokens: LEDGER.md run-20260913T034946Z over 4 tickets; usd: MEASUREMENT.md per-skill table, recorded 2026-08-24; wall-clock: none |
| tokens | 14334456 | 11182501 | tokens: LEDGER.md run-20260913T034946Z over 4 tickets; usd: MEASUREMENT.md per-skill table, recorded 2026-08-24; wall-clock: none |
| usd | 22.98 | 17.81 | tokens: LEDGER.md run-20260913T034946Z over 4 tickets; usd: MEASUREMENT.md per-skill table, recorded 2026-08-24; wall-clock: none |

GATE develop 3 ticket(s) session b03e9ce0: predicted USD 14.11 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-09-18T03:36:20Z) observed USD 3.78 (harvest-usage.sh over 1 session id(s) @ 2026-09-18T03:36:20Z)
GATE develop 1 ticket(s) session eac85fd6: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-09-18T03:36:20Z) observed USD 1.10 (harvest-usage.sh over 1 session id(s) @ 2026-09-18T03:36:20Z)
GATE develop 1 ticket(s) session 4612f9bf: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-09-18T03:36:20Z) observed USD 1.24 (harvest-usage.sh over 1 session id(s) @ 2026-09-18T03:36:20Z)
RATIO verify_usd_per_ticket batched session 7d814a75 = 1.05
  numerator USD 3.15 (harvest-usage.sh over 1 session id(s) @ 2026-09-18T03:36:20Z)
  denominator 3 ticket(s) (run-20260913T222409Z.jsonl outcome events @ 2026-09-18T03:36:20Z)
RATIO verify_usd_per_ticket unbatched session 091e8968 = 1.00
  numerator USD 1.00 (harvest-usage.sh over 1 session id(s) @ 2026-09-18T03:36:20Z)
  denominator 1 ticket(s) (run-20260913T222409Z.jsonl outcome events @ 2026-09-18T03:36:20Z)
RATIO verify_usd_per_ticket unbatched session c8367270 = 1.75
  numerator USD 1.75 (harvest-usage.sh over 1 session id(s) @ 2026-09-18T03:36:20Z)
  denominator 1 ticket(s) (run-20260913T222409Z.jsonl outcome events @ 2026-09-18T03:36:20Z)
FINDINGS parked 8 (run-20260913T222409Z.jsonl outcome events @ 2026-09-18T03:36:20Z)
RETRO consumed 0 produced 0 (run-20260913T222409Z.jsonl outcome events @ 2026-09-18T03:36:20Z)
NOTE Three tickets (0152, 0153, 0154), all passing verify, on claude-opus-5 throughout: tokens and
  usd are a fair per-ticket prior and stay numeric. Wall-clock is written as text because the run
  spans several days of a person's working session, nearly all idle between turns, and the ledger
  cannot yet separate active time (0164). 0153 took four develop rounds and three verify rounds:
  three shape-by-shape grep tightenings of one AC, then a guard that executes the snippet, which is
  why the develop gates below are three rows rather than one. The verify rows split for the same
  reason — 7d814a75 batched three tickets, 091e8968 and c8367270 re-verified 0153 alone, and
  c8367270's 1.75 spans both legs of a host memory kill and its resume. The retro (e30dfa9d) and
  the queue sweep (7bc65dbf) are in these figures; RETRO consumed/produced reads 0 because neither
  tail stage returns per-ticket outcomes. Not in these figures: the supervisor's own spend, and the
  supervisor finishing the blocked sweep by hand (0165-0171, 9d30104) after the sweep session was
  refused every write under `.claude/`.

## sprint run-20260920T222013Z -- ended 2026-09-20T23:20:16Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 4 | 4 | confirmed scope @ 2026-09-20T23:20:25Z |
| wall_clock_min | no prior | 60 | LEDGER.md 3 recorded sprint(s) over 7 ticket(s) @ 2026-09-20T22:00:26Z |
| tokens | 17311491 | 21199117 | LEDGER.md 3 recorded sprint(s) over 7 ticket(s) @ 2026-09-20T22:00:26Z |
| usd | 23.75 | 15.21 | LEDGER.md 3 recorded sprint(s) over 7 ticket(s) @ 2026-09-20T22:00:26Z |

GATE develop 4 ticket(s) session 39c7c2e3: predicted USD 18.14 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-09-20T23:20:25Z) observed USD 15.21 (harvest-usage.sh over 1 session id(s) @ 2026-09-20T23:20:25Z)
GATE develop 4 ticket(s) session c2435e20: predicted USD 18.14 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-09-20T23:20:25Z) observed USD 0.00 (harvest-usage.sh over 1 session id(s) @ 2026-09-20T23:20:25Z)
FINDINGS parked 3 (run-20260920T222013Z.jsonl outcome events @ 2026-09-20T23:20:25Z)

### run-20260920T222013Z — completion of the block above

The block above was written when the run escalated after `develop`, and records only that leg. The
run then resumed across a date boundary and ran to a full tail. **Read the two together; do not
count them as two sprints.** One `sprint_ended` event exists, deliberately — see FINDINGS
2026-09-21 on what identifies a sprint across a suspension.

| Figure | Estimate | Actual (whole run) |
|---|---|---|
| tickets closed | 4 | 4 |
| wall_clock_min | no prior | see note — elapsed spans an overnight suspension and is not active time |
| usd | 23.75 | 36.81 |

Per stage, harvested by session id: develop 15.21 · verify 15.04 (one session, three resumes) ·
retro 3.47 (cap 7.50) · queue 3.09 (cap 12.72). Tail caps scaled x2 on a buffer of 9 against a
threshold of 8.

Cost per closed ticket: **USD 9.20** all stages, **USD 7.56** counting develop and verify only.
Neither includes the supervisor's own spend, which is attributed to no ticket.

Estimate was low by 55%, and the whole of the gap is interruption: the verify session was cut three
times (account session limit, the background wrapper's 600s ceiling, host sleep twice) and re-paid
its context floor on each resume. The estimate model has no term for this. Findings buffer 2 -> 9
-> 1 across the run.

## sprint run-20260922T022312Z -- ended 2026-09-22T02:44:42Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 1 | 1 | confirmed scope @ 2026-09-22T02:44:51Z |
| wall_clock_min | 15 | 9 | LEDGER.md 4 recorded sprint(s) over 11 ticket(s) @ 2026-09-22T02:23:48Z — superseded before dispatch: user redirected the run to a queue session |
| tokens | 4681293 | 3032114 | LEDGER.md 4 recorded sprint(s) over 11 ticket(s) @ 2026-09-22T02:23:48Z — superseded before dispatch: user redirected the run to a queue session |
| usd | 7.80 | 3.40 | LEDGER.md 4 recorded sprint(s) over 11 ticket(s) @ 2026-09-22T02:23:48Z — superseded before dispatch: user redirected the run to a queue session |

FINDINGS parked 1 (run-20260922T022312Z.jsonl outcome events @ 2026-09-22T02:44:51Z)

## sprint run-20260922T031109Z -- ended 2026-09-24T00:00:58Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 6 | 6 | confirmed scope @ 2026-09-24T00:00:58Z |
| wall_clock_min | 83 | 2689 | LEDGER.md 5 recorded sprint(s) over 12 ticket(s) @ 2026-09-22T03:11:22Z |
| tokens | 27263170 | 48376083 | LEDGER.md 5 recorded sprint(s) over 12 ticket(s) @ 2026-09-22T03:11:22Z — partial: 2 unpriced turn(s) |
| usd | 43.52 | 36.62 | LEDGER.md 5 recorded sprint(s) over 12 ticket(s) @ 2026-09-22T03:11:22Z — partial: 2 unpriced turn(s) |
| tail_tokens | no prior | 808361 | harvest-usage.sh over 1 session id(s) @ 2026-09-24T00:00:58Z — partial: 18 unpriced turn(s) |
| tail_usd | no prior | 1.22 | harvest-usage.sh over 1 session id(s) @ 2026-09-24T00:00:58Z — partial: 18 unpriced turn(s) |

GATE develop 6 ticket(s) session 540d0cb1: predicted USD 26.20 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-09-24T00:00:58Z) observed USD 22.18 (harvest-usage.sh over 1 session id(s) @ 2026-09-24T00:00:58Z)
GATE develop 1 ticket(s) session dda30e75: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-09-24T00:00:58Z) observed USD 3.42 (harvest-usage.sh over 1 session id(s) @ 2026-09-24T00:00:58Z)
RATIO verify_usd_per_ticket batched session e0cf784f = 1.84
  numerator USD 11.02 (harvest-usage.sh over 1 session id(s) @ 2026-09-24T00:00:58Z)
  denominator 6 ticket(s) (run-20260922T031109Z.jsonl outcome events @ 2026-09-24T00:00:58Z)
FINDINGS parked 2 (run-20260922T031109Z.jsonl outcome events @ 2026-09-24T00:00:58Z)

**CORRECTION to run-20260922T031109Z, added 2026-09-23 after the tail completed.** The `tail_tokens` and `tail_usd` figures above (808361 / 1.22) were recorded when the retro had run one leg, and they are NOT the tail's cost. The retro was then resumed twice and the queue sweep ran, and both later legs ran `claude-opus-5-5`, for which `harvest-usage.sh` has no rate. The queue session is absent from the harvest entirely and 50 of the retro's 91 turns are unpriced, so **the true tail cost cannot be computed from the transcripts** and must not be read as 1.22. Do not use this run's tail figures as a prior. Stage self-reports, for what they are worth: retro 1.22 + 2.48 + 3.60, queue 1.26. Parked as a finding 2026-09-23; see also 0162, which is why the gap was visible rather than silent.

## sprint run-20260924T050130Z -- ended 2026-09-25T19:46:56Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 6 | 9 | confirmed scope @ 2026-09-25T19:46:56Z |
| wall_clock_min | 1504 | 2323 | LEDGER.md 5 recorded sprint(s) over 18 ticket(s), 1 excluded (no ticket count), 4 predate the tail split |
| tokens | 34300808 | unpriced | LEDGER.md 5 recorded sprint(s) over 18 ticket(s), 1 excluded (no ticket count), 4 predate the tail split — unpriced: 492 turn(s) on a model with no published rate |
| usd | 40.56 | unpriced | LEDGER.md 5 recorded sprint(s) over 18 ticket(s), 1 excluded (no ticket count), 4 predate the tail split — unpriced: 492 turn(s) on a model with no published rate |
| tail_tokens | no prior | unpriced | harvest-usage.sh over 3 session id(s) @ 2026-09-25T19:46:56Z — unpriced: 70 turn(s) on a model with no published rate |
| tail_usd | no prior | unpriced | harvest-usage.sh over 3 session id(s) @ 2026-09-25T19:46:56Z — unpriced: 70 turn(s) on a model with no published rate |
NOTE (supervisor, hand-corrected): the harvest priced none of this run's 492 turns (claude-opus-5-5 has no rate, 0186), and `record` wrote each per-session figure as 0.00; those are rewritten above as unpriced, not measured zeros. Stage-reported spend, the sum of the outcome events' cost_usd in run-20260924T050130Z.jsonl, is USD 23.75, excluding the supervisor and the two direct sessions (98eec368, 5a1f13d6), which report no cost.

GATE develop 1 ticket(s) session bb35f8a5: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-09-25T19:46:56Z) observed unpriced (harvest-usage.sh over 1 session id(s) @ 2026-09-25T19:46:56Z)
GATE develop 1 ticket(s) session c402c22c: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-09-25T19:46:56Z) observed unpriced (harvest-usage.sh over 1 session id(s) @ 2026-09-25T19:46:56Z)
GATE develop 1 ticket(s) session 0c9f365a: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-09-25T19:46:56Z) observed unpriced (harvest-usage.sh over 1 session id(s) @ 2026-09-25T19:46:56Z)
GATE develop 1 ticket(s) session bc985dbd: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-09-25T19:46:56Z) observed unpriced (harvest-usage.sh over 1 session id(s) @ 2026-09-25T19:46:56Z)
GATE develop 1 ticket(s) session c21b3775: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-09-25T19:46:56Z) observed unpriced (harvest-usage.sh over 1 session id(s) @ 2026-09-25T19:46:56Z)
GATE develop 1 ticket(s) session 20a3a642: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-09-25T19:46:56Z) observed unpriced (harvest-usage.sh over 1 session id(s) @ 2026-09-25T19:46:56Z)
RATIO verify_usd_per_ticket unbatched session d3e047e6 = unpriced
  numerator unpriced (harvest-usage.sh over 1 session id(s) @ 2026-09-25T19:46:56Z)
  denominator 1 ticket(s) (run-20260924T050130Z.jsonl outcome events @ 2026-09-25T19:46:56Z)
RATIO verify_usd_per_ticket unbatched session 1d3fb920 = unpriced
  numerator unpriced (harvest-usage.sh over 1 session id(s) @ 2026-09-25T19:46:56Z)
  denominator 1 ticket(s) (run-20260924T050130Z.jsonl outcome events @ 2026-09-25T19:46:56Z)
RATIO verify_usd_per_ticket unbatched session 5821ec05 = unpriced
  numerator unpriced (harvest-usage.sh over 1 session id(s) @ 2026-09-25T19:46:56Z)
  denominator 1 ticket(s) (run-20260924T050130Z.jsonl outcome events @ 2026-09-25T19:46:56Z)
RATIO verify_usd_per_ticket unbatched session 8eed6ca8 = unpriced
  numerator unpriced (harvest-usage.sh over 1 session id(s) @ 2026-09-25T19:46:56Z)
  denominator 1 ticket(s) (run-20260924T050130Z.jsonl outcome events @ 2026-09-25T19:46:56Z)
RATIO verify_usd_per_ticket unbatched session 57da099b = unpriced
  numerator unpriced (harvest-usage.sh over 1 session id(s) @ 2026-09-25T19:46:56Z)
  denominator 1 ticket(s) (run-20260924T050130Z.jsonl outcome events @ 2026-09-25T19:46:56Z)
RATIO verify_usd_per_ticket unbatched session 722b5bbe = unpriced
  numerator unpriced (harvest-usage.sh over 1 session id(s) @ 2026-09-25T19:46:56Z)
  denominator 1 ticket(s) (run-20260924T050130Z.jsonl outcome events @ 2026-09-25T19:46:56Z)
RATIO verify_usd_per_ticket unbatched session fa3ec517 = unpriced
  numerator unpriced (harvest-usage.sh over 1 session id(s) @ 2026-09-25T19:46:56Z)
  denominator 1 ticket(s) (run-20260924T050130Z.jsonl outcome events @ 2026-09-25T19:46:56Z)
DESIGN 0179 session d22459cb sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-09-25T19:46:56Z) observed unpriced (harvest-usage.sh over 1 session id(s) @ 2026-09-25T19:46:56Z)
DESIGN 0179 session 3177df94 sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-09-25T19:46:56Z) observed unpriced (harvest-usage.sh over 1 session id(s) @ 2026-09-25T19:46:56Z)
DESIGN 0180 session ee449922 sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-09-25T19:46:56Z) observed unpriced (harvest-usage.sh over 1 session id(s) @ 2026-09-25T19:46:56Z)
DESIGN 0185 session 4476cbc5 concurrent: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-09-25T19:46:56Z) observed unpriced (harvest-usage.sh over 1 session id(s) @ 2026-09-25T19:46:56Z)
DESIGN 0178 session a5c9a0fa sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-09-25T19:46:56Z) observed unpriced (harvest-usage.sh over 1 session id(s) @ 2026-09-25T19:46:56Z)
FINDINGS parked 6 (run-20260924T050130Z.jsonl outcome events @ 2026-09-25T19:46:56Z)
RETRO consumed 0 produced 0 (run-20260924T050130Z.jsonl outcome events @ 2026-09-25T19:46:56Z)

## sprint run-20260925T203345Z -- ended 2026-09-26T13:51:15Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 5 | 7 | confirmed scope @ 2026-09-26T13:51:15Z |
| wall_clock_min | 1270 | 566 | LEDGER.md 6 recorded sprint(s) over 27 ticket(s), 1 excluded (no ticket count), 5 predate the tail split |
| tokens | 28584006 | unpriced | LEDGER.md 6 recorded sprint(s) over 27 ticket(s), 1 excluded (no ticket count), 5 predate the tail split — unpriced: 301 turn(s) on a model with no published rate |
| usd | 33.80 | unpriced | LEDGER.md 6 recorded sprint(s) over 27 ticket(s), 1 excluded (no ticket count), 5 predate the tail split — unpriced: 301 turn(s) on a model with no published rate |
| tail_tokens | no prior | 0 | harvest-usage.sh over 0 session id(s) @ 2026-09-26T13:51:15Z |
| tail_usd | no prior | 0.00 | harvest-usage.sh over 0 session id(s) @ 2026-09-26T13:51:15Z |

GATE develop 1 ticket(s) session 7afba036: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-09-26T13:51:15Z) observed USD 0.00 (harvest-usage.sh over 1 session id(s) @ 2026-09-26T13:51:15Z)
GATE develop 1 ticket(s) session fa2fc40c: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-09-26T13:51:15Z) observed USD 0.00 (harvest-usage.sh over 1 session id(s) @ 2026-09-26T13:51:15Z)
GATE develop 2 ticket(s) session 96a22e87: predicted USD 10.08 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-09-26T13:51:15Z) observed USD 0.00 (harvest-usage.sh over 1 session id(s) @ 2026-09-26T13:51:15Z)
GATE develop 1 ticket(s) session 89ee7d04: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-09-26T13:51:15Z) observed USD 0.00 (harvest-usage.sh over 1 session id(s) @ 2026-09-26T13:51:15Z)
RATIO verify_usd_per_ticket unbatched session 1f47886d = 0.00
  numerator USD 0.00 (harvest-usage.sh over 1 session id(s) @ 2026-09-26T13:51:15Z)
  denominator 1 ticket(s) (run-20260925T203345Z.jsonl outcome events @ 2026-09-26T13:51:15Z)
RATIO verify_usd_per_ticket unbatched session 0208c94b = 0.00
  numerator USD 0.00 (harvest-usage.sh over 1 session id(s) @ 2026-09-26T13:51:15Z)
  denominator 1 ticket(s) (run-20260925T203345Z.jsonl outcome events @ 2026-09-26T13:51:15Z)
RATIO verify_usd_per_ticket unbatched session e38994b6 = 0.00
  numerator USD 0.00 (harvest-usage.sh over 1 session id(s) @ 2026-09-26T13:51:15Z)
  denominator 1 ticket(s) (run-20260925T203345Z.jsonl outcome events @ 2026-09-26T13:51:15Z)
RATIO verify_usd_per_ticket unbatched session 9c168ec0 = 0.00
  numerator USD 0.00 (harvest-usage.sh over 1 session id(s) @ 2026-09-26T13:51:15Z)
  denominator 1 ticket(s) (run-20260925T203345Z.jsonl outcome events @ 2026-09-26T13:51:15Z)
DESIGN 0187 session 6c7d50e2 concurrent: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-09-26T13:51:15Z) observed USD 0.00 (harvest-usage.sh over 1 session id(s) @ 2026-09-26T13:51:15Z)
DESIGN 0188 session ee037d50 concurrent: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-09-26T13:51:15Z) observed USD 0.00 (harvest-usage.sh over 1 session id(s) @ 2026-09-26T13:51:15Z)
FINDINGS parked 6 (run-20260925T203345Z.jsonl outcome events @ 2026-09-26T13:51:15Z)

## sprint run-20261004T232135Z -- ended 2026-10-07T04:36:27Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 5 | 5 | confirmed scope @ 2026-10-07T04:36:41Z |
| wall_clock_min | 1046 | 3183 | LEDGER.md 7 recorded sprint(s) over 34 ticket(s), 1 excluded (no ticket count), 5 predate the tail split @ 2026-10-04T23:27:36Z |
| tokens | 28584006 | unpriced | LEDGER.md 7 recorded sprint(s) over 34 ticket(s), 1 excluded (no ticket count), 5 predate the tail split @ 2026-10-04T23:27:36Z — unpriced: 384 turn(s) on a model with no published rate |
| usd | 33.80 | unpriced | LEDGER.md 7 recorded sprint(s) over 34 ticket(s), 1 excluded (no ticket count), 5 predate the tail split @ 2026-10-04T23:27:36Z — unpriced: 384 turn(s) on a model with no published rate |
| tail_tokens | no prior | unpriced | harvest-usage.sh over 2 session id(s) @ 2026-10-07T04:36:41Z — unpriced: 53 turn(s) on a model with no published rate |
| tail_usd | no prior | unpriced | harvest-usage.sh over 2 session id(s) @ 2026-10-07T04:36:41Z — unpriced: 53 turn(s) on a model with no published rate |

| Window | Stage | Elapsed min | Context tokens | USD |
|---|---|---|---|---|
| 4a8af893 | develop | unpriced | unpriced | unpriced |
| ef438b66 | verify | unpriced | unpriced | unpriced |
| ddf44e82 | queue | unpriced | unpriced | unpriced |
| 94fa35d3 | develop | unpriced | unpriced | unpriced |
| d0572e62 | verify | unpriced | unpriced | unpriced |
| 526d4ea6 | develop | unpriced | unpriced | unpriced |
| 5720f253 | verify | unpriced | unpriced | unpriced |
| 955b4491 | retro | unpriced | unpriced | unpriced |
WINDOWS elapsed is first to last turn per transcript and excludes start-up (harvest-usage.sh --by-session over 8 session id(s) @ 2026-10-07T04:36:41Z)
CLOSED 0187 0188 0174 0041 (run-20261004T232135Z.jsonl outcome events @ 2026-10-07T04:36:41Z)
TICKET 0187 verdict pass title Decide whether a sprint dispatch pins a concrete model or records the one that answered (run-20261004T232135Z.jsonl outcome events, DONE.md @ 2026-10-07T04:36:41Z)
TICKET 0188 verdict pass title Plan a sprint from a develop-ready head, and keep design one sprint ahead of develop (run-20261004T232135Z.jsonl outcome events, DONE.md @ 2026-10-07T04:36:41Z)
TICKET 0174 verdict pass title Say the findings gate is deferred until the run is out of work when no scope was confirmed (run-20261004T232135Z.jsonl outcome events, DONE.md @ 2026-10-07T04:36:41Z)
TICKET 0041 verdict pass title Write release notes for what a work session delivered (run-20261004T232135Z.jsonl outcome events, DONE.md @ 2026-10-07T04:36:41Z)

GATE develop 4 ticket(s) session 4a8af893: predicted USD 18.14 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-10-07T04:36:41Z) observed USD 0.00 (harvest-usage.sh over 1 session id(s) @ 2026-10-07T04:36:41Z)
GATE develop 1 ticket(s) session 94fa35d3: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-10-07T04:36:41Z) observed USD 0.00 (harvest-usage.sh over 1 session id(s) @ 2026-10-07T04:36:41Z)
GATE develop 1 ticket(s) session 526d4ea6: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-10-07T04:36:41Z) observed USD 0.00 (harvest-usage.sh over 1 session id(s) @ 2026-10-07T04:36:41Z)
RATIO verify_usd_per_ticket batched session ef438b66 = 0.00
  numerator USD 0.00 (harvest-usage.sh over 1 session id(s) @ 2026-10-07T04:36:41Z)
  denominator 4 ticket(s) (run-20261004T232135Z.jsonl outcome events @ 2026-10-07T04:36:41Z)
RATIO verify_usd_per_ticket unbatched session d0572e62 = 0.00
  numerator USD 0.00 (harvest-usage.sh over 1 session id(s) @ 2026-10-07T04:36:41Z)
  denominator 1 ticket(s) (run-20261004T232135Z.jsonl outcome events @ 2026-10-07T04:36:41Z)
RATIO verify_usd_per_ticket unbatched session 5720f253 = 0.00
  numerator USD 0.00 (harvest-usage.sh over 1 session id(s) @ 2026-10-07T04:36:41Z)
  denominator 1 ticket(s) (run-20261004T232135Z.jsonl outcome events @ 2026-10-07T04:36:41Z)
FINDINGS parked 7 (run-20261004T232135Z.jsonl outcome events @ 2026-10-07T04:36:41Z)
RETRO consumed 0 produced 0 (run-20261004T232135Z.jsonl outcome events @ 2026-10-07T04:36:41Z)

## sprint run-20261025T164527Z -- ended 2026-10-25T21:01:02Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 5 | 6 | confirmed scope @ 2026-10-25T21:01:32Z |
| wall_clock_min | 1380 | 250 | LEDGER.md 8 recorded sprint(s) over 39 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-10-25T16:46:04Z, actual from run-20261025T164527Z.jsonl event timestamps |
| tokens | 28584006 | 37011339 | LEDGER.md 8 recorded sprint(s) over 39 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-10-25T16:46:04Z — partial: 4 unpriced turn(s) |
| usd | 33.80 | 17.22 | LEDGER.md 8 recorded sprint(s) over 39 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-10-25T16:46:04Z — partial: 4 unpriced turn(s) |
| tail_tokens | no prior | 0 | harvest-usage.sh over 0 session id(s) @ 2026-10-25T21:01:32Z |
| tail_usd | no prior | 0.00 | harvest-usage.sh over 0 session id(s) @ 2026-10-25T21:01:32Z |

| Window | Stage | Elapsed min | Context tokens | USD |
|---|---|---|---|---|
| 910ad043 | design | 2.1 | 744974 | 0.93 |
| ae083246 | develop | 38.7 | 19842719 | 7.46 |
| 0a863faf | verify | 13.2 | 5792432 | 3.05 |
| 9285f1bd | develop | 173.7 | 8961356 | 4.61 |
| e685f1cd | verify | 15.7 | 1669858 | 1.16 |
| total | 5 window(s) | 243.4 | 37011339 | 17.21 |
| average | per window | 48.7 | 7402267 | 3.44 |
WINDOWS elapsed is first to last turn per transcript and excludes start-up (harvest-usage.sh --by-session over 5 session id(s) @ 2026-10-25T21:01:32Z)
CLOSED 0195 0216 0110 0169 0046 (run-20261025T164527Z.jsonl outcome events @ 2026-10-25T21:01:32Z)
TICKET 0195 verdict pass title Stop a criterion changing without its author by digesting it at write and checking it at close (run-20261025T164527Z.jsonl outcome events, DONE.md @ 2026-10-25T21:01:32Z)
TICKET 0216 verdict pass title Decide whether an unattended stage may fast-forward a clean checkout that is only behind (run-20261025T164527Z.jsonl outcome events, DONE.md @ 2026-10-25T21:01:32Z)
TICKET 0110 verdict pass title Decide the shape of a ticket whose first requirement can kill the rest (run-20261025T164527Z.jsonl outcome events, DONE.md @ 2026-10-25T21:01:32Z)
TICKET 0169 verdict closed title Make a test file announce an abort instead of exiting silently under set -eu (run-20261025T164527Z.jsonl outcome events, DONE.md @ 2026-10-25T21:01:32Z)
TICKET 0046 verdict pass title Make the README guard list provably complete (run-20261025T164527Z.jsonl outcome events, DONE.md @ 2026-10-25T21:01:32Z)
PER_TICKET whole-run USD 3.44, develop-and-verify USD 3.26 over 5 closed ticket(s), beside MEASUREMENT.md whole-run USD 5.71, develop-and-verify USD 4.23 as at 2026-08-30 (harvest-usage.sh over 5 session id(s), run-20261025T164527Z.jsonl outcome events, MEASUREMENT.md read @ 2026-10-25T21:01:32Z)

GATE develop 4 ticket(s) session ae083246: predicted USD 18.14 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-10-25T21:01:32Z) observed USD 7.46 (harvest-usage.sh over 1 session id(s) @ 2026-10-25T21:01:32Z)
GATE develop 2 ticket(s) session 9285f1bd: predicted USD 10.08 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-10-25T21:01:32Z) observed USD 4.61, partial: 4 unpriced turn(s) (harvest-usage.sh over 1 session id(s) @ 2026-10-25T21:01:32Z)
RATIO verify_usd_per_ticket batched session 0a863faf = 1.02
  numerator USD 3.05 (harvest-usage.sh over 1 session id(s) @ 2026-10-25T21:01:32Z)
  denominator 3 ticket(s) (run-20261025T164527Z.jsonl outcome events @ 2026-10-25T21:01:32Z)
RATIO verify_usd_per_ticket unbatched session e685f1cd = 1.16
  numerator USD 1.16 (harvest-usage.sh over 1 session id(s) @ 2026-10-25T21:01:32Z)
  denominator 1 ticket(s) (run-20261025T164527Z.jsonl outcome events @ 2026-10-25T21:01:32Z)
DESIGN 0216 session 910ad043 sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-10-25T21:01:32Z) observed USD 0.93 (harvest-usage.sh over 1 session id(s) @ 2026-10-25T21:01:32Z)
FINDINGS parked 3 (run-20261025T164527Z.jsonl outcome events @ 2026-10-25T21:01:32Z)

## sprint run-20261025T215324Z -- ended 2026-10-27T18:39:35Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 14 | 14 | confirmed scope @ 2026-10-27T18:39:35Z |
| wall_clock_min | 3345 | 2650 | LEDGER.md 9 recorded sprint(s) over 45 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-10-25T22:05:08Z, actual from run-20261025T215324Z.jsonl event timestamps |
| tokens | 81616361 | 104417592 | LEDGER.md 9 recorded sprint(s) over 45 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-10-25T22:05:08Z — partial: 4 unpriced turn(s) |
| usd | 78.30 | 58.91 | LEDGER.md 9 recorded sprint(s) over 45 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-10-25T22:05:08Z — partial: 4 unpriced turn(s) |
| tail_tokens | no prior | 4230011 | harvest-usage.sh over 5 session id(s) @ 2026-10-27T18:39:35Z |
| tail_usd | no prior | 4.21 | harvest-usage.sh over 5 session id(s) @ 2026-10-27T18:39:35Z |

| Window | Stage | Elapsed min | Context tokens | USD |
|---|---|---|---|---|
| b7890bf3 | design | 3.1 | 1012785 | 1.16 |
| 31dae04d | design | 2.0 | 835442 | 0.83 |
| 71025dda | design | 5.5 | 1544456 | 1.22 |
| fc9c4282 | design | 2.4 | 1031628 | 0.94 |
| 3246ed02 | design | 3.3 | 1319926 | 1.02 |
| a595272a | design | 3.0 | 1138439 | 1.07 |
| 3ae98a2b | design | 2.6 | 944731 | 0.92 |
| 837b66a2 | design | 5.7 | 1377393 | 1.18 |
| 3e6a9ab4 | develop | 13.7 | 1834578 | 1.19 |
| ca12cbab | verify | 9.4 | 492044 | 0.63 |
| e9c46949 | develop | 149.8 | 8939896 | 4.95 |
| 9e5960ec | queue | 1.3 | 659239 | 0.73 |
| 63d626e9 | verify | 10.5 | 1001807 | 0.89 |
| 0f5d5427 | verify | 10.6 | 872279 | 0.94 |
| 9b76190f | verify | 13.3 | 1320869 | 1.09 |
| f8d25097 | develop | 478.2 | 28155294 | 12.13 |
| 34118469 | queue | 1.0 | 608400 | 0.72 |
| b4f27c5f | verify | 60.0 | 7899330 | 3.58 |
| d54b1ea7 | develop | 34.7 | 10439517 | 4.46 |
| 9d4925e9 | verify | 37.4 | 5251958 | 2.85 |
| 0f9a5a51 | design | 1.8 | 856059 | 0.81 |
| 790ed256 | develop | 22.4 | 7785572 | 3.88 |
| 0cf64845 | verify | 109.0 | 1944614 | 1.73 |
| 9f31f4fe | verify | 12.8 | 1872260 | 1.31 |
| 41c56e5d | queue | 1.2 | 777878 | 0.77 |
| 2291072f | develop | 16.9 | 4974682 | 2.65 |
| 38f959df | verify | 16.2 | 2772796 | 1.78 |
| 8133f167 | develop | 8.8 | 3486500 | 1.89 |
| 3b4aaee2 | verify | 13.4 | 1475093 | 1.26 |
| fe882f49 | develop | 7.3 | 2526202 | 1.55 |
| ca99ee5f | verify | 6.6 | 1311442 | 1.02 |
| 14211325 | retro | 12.3 | 1599061 | 1.41 |
| 7d0d84ef | queue | 0.6 | 585433 | 0.58 |
| total | 33 window(s) | 1076.8 | 108647603 | 63.14 |
| average | per window | 32.6 | 3292351 | 1.91 |
WINDOWS elapsed is first to last turn per transcript and excludes start-up (harvest-usage.sh --by-session over 33 session id(s) @ 2026-10-27T18:39:35Z)
CLOSED none (run-20261025T215324Z.jsonl outcome events @ 2026-10-27T18:39:35Z)

GATE develop 1 ticket(s) session 3e6a9ab4: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-10-27T18:39:35Z) observed USD 1.19 (harvest-usage.sh over 1 session id(s) @ 2026-10-27T18:39:35Z)
GATE develop 4 ticket(s) session e9c46949: predicted USD 18.14 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-10-27T18:39:35Z) observed USD 4.95, partial: 1 unpriced turn(s) (harvest-usage.sh over 1 session id(s) @ 2026-10-27T18:39:35Z)
GATE develop 2 ticket(s) session f8d25097: predicted USD 10.08 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-10-27T18:39:35Z) observed USD 12.13, partial: 1 unpriced turn(s) (harvest-usage.sh over 1 session id(s) @ 2026-10-27T18:39:35Z)
GATE develop 4 ticket(s) session d54b1ea7: predicted USD 18.14 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-10-27T18:39:35Z) observed USD 4.46 (harvest-usage.sh over 1 session id(s) @ 2026-10-27T18:39:35Z)
GATE develop 3 ticket(s) session 790ed256: predicted USD 14.11 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-10-27T18:39:35Z) observed USD 3.88 (harvest-usage.sh over 1 session id(s) @ 2026-10-27T18:39:35Z)
GATE develop 2 ticket(s) session 2291072f: predicted USD 10.08 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-10-27T18:39:35Z) observed USD 2.65 (harvest-usage.sh over 1 session id(s) @ 2026-10-27T18:39:35Z)
GATE develop 1 ticket(s) session 8133f167: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-10-27T18:39:35Z) observed USD 1.89 (harvest-usage.sh over 1 session id(s) @ 2026-10-27T18:39:35Z)
GATE develop 1 ticket(s) session fe882f49: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-10-27T18:39:35Z) observed USD 1.55 (harvest-usage.sh over 1 session id(s) @ 2026-10-27T18:39:35Z)
RATIO verify_usd_per_ticket unbatched session ca12cbab = 0.63
  numerator USD 0.63 (harvest-usage.sh over 1 session id(s) @ 2026-10-27T18:39:35Z)
  denominator 1 ticket(s) (run-20261025T215324Z.jsonl outcome events @ 2026-10-27T18:39:35Z)
RATIO verify_usd_per_ticket unbatched session 63d626e9 = 0.89
  numerator USD 0.89 (harvest-usage.sh over 1 session id(s) @ 2026-10-27T18:39:35Z)
  denominator 1 ticket(s) (run-20261025T215324Z.jsonl outcome events @ 2026-10-27T18:39:35Z)
RATIO verify_usd_per_ticket unbatched session 0f5d5427 = 0.94
  numerator USD 0.94 (harvest-usage.sh over 1 session id(s) @ 2026-10-27T18:39:35Z)
  denominator 1 ticket(s) (run-20261025T215324Z.jsonl outcome events @ 2026-10-27T18:39:35Z)
RATIO verify_usd_per_ticket unbatched session 9b76190f = 1.09
  numerator USD 1.09 (harvest-usage.sh over 1 session id(s) @ 2026-10-27T18:39:35Z)
  denominator 1 ticket(s) (run-20261025T215324Z.jsonl outcome events @ 2026-10-27T18:39:35Z)
RATIO verify_usd_per_ticket batched session b4f27c5f = 1.79, partial: 1 unpriced turn(s)
  numerator USD 3.58, partial: 1 unpriced turn(s) (harvest-usage.sh over 1 session id(s) @ 2026-10-27T18:39:35Z)
  denominator 2 ticket(s) (run-20261025T215324Z.jsonl outcome events @ 2026-10-27T18:39:35Z)
RATIO verify_usd_per_ticket batched session 9d4925e9 = 0.95
  numerator USD 2.85 (harvest-usage.sh over 1 session id(s) @ 2026-10-27T18:39:35Z)
  denominator 3 ticket(s) (run-20261025T215324Z.jsonl outcome events @ 2026-10-27T18:39:35Z)
RATIO verify_usd_per_ticket unbatched session 0cf64845 = 1.73, partial: 1 unpriced turn(s)
  numerator USD 1.73, partial: 1 unpriced turn(s) (harvest-usage.sh over 1 session id(s) @ 2026-10-27T18:39:35Z)
  denominator 1 ticket(s) (run-20261025T215324Z.jsonl outcome events @ 2026-10-27T18:39:35Z)
RATIO verify_usd_per_ticket unbatched session 9f31f4fe = 1.31
  numerator USD 1.31 (harvest-usage.sh over 1 session id(s) @ 2026-10-27T18:39:35Z)
  denominator 1 ticket(s) (run-20261025T215324Z.jsonl outcome events @ 2026-10-27T18:39:35Z)
RATIO verify_usd_per_ticket batched session 38f959df = 0.89
  numerator USD 1.78 (harvest-usage.sh over 1 session id(s) @ 2026-10-27T18:39:35Z)
  denominator 2 ticket(s) (run-20261025T215324Z.jsonl outcome events @ 2026-10-27T18:39:35Z)
RATIO verify_usd_per_ticket unbatched session 3b4aaee2 = 1.26
  numerator USD 1.26 (harvest-usage.sh over 1 session id(s) @ 2026-10-27T18:39:35Z)
  denominator 1 ticket(s) (run-20261025T215324Z.jsonl outcome events @ 2026-10-27T18:39:35Z)
RATIO verify_usd_per_ticket unbatched session ca99ee5f = 1.02
  numerator USD 1.02 (harvest-usage.sh over 1 session id(s) @ 2026-10-27T18:39:35Z)
  denominator 1 ticket(s) (run-20261025T215324Z.jsonl outcome events @ 2026-10-27T18:39:35Z)
DESIGN 0175 session b7890bf3 sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-10-27T18:39:35Z) observed USD 1.16 (harvest-usage.sh over 1 session id(s) @ 2026-10-27T18:39:35Z)
DESIGN 0172 session 31dae04d sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-10-27T18:39:35Z) observed USD 0.83 (harvest-usage.sh over 1 session id(s) @ 2026-10-27T18:39:35Z)
DESIGN 0182 session 71025dda sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-10-27T18:39:35Z) observed USD 1.22 (harvest-usage.sh over 1 session id(s) @ 2026-10-27T18:39:35Z)
DESIGN 0190 session fc9c4282 sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-10-27T18:39:35Z) observed USD 0.94 (harvest-usage.sh over 1 session id(s) @ 2026-10-27T18:39:35Z)
DESIGN 0183 session 3246ed02 sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-10-27T18:39:35Z) observed USD 1.02 (harvest-usage.sh over 1 session id(s) @ 2026-10-27T18:39:35Z)
DESIGN 0145 session a595272a sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-10-27T18:39:35Z) observed USD 1.07 (harvest-usage.sh over 1 session id(s) @ 2026-10-27T18:39:35Z)
DESIGN 0146 session 3ae98a2b sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-10-27T18:39:35Z) observed USD 0.92 (harvest-usage.sh over 1 session id(s) @ 2026-10-27T18:39:35Z)
DESIGN 0139 session 837b66a2 concurrent: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-10-27T18:39:35Z) observed USD 1.18 (harvest-usage.sh over 1 session id(s) @ 2026-10-27T18:39:35Z)
DESIGN 0146 session 0f9a5a51 sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-10-27T18:39:35Z) observed USD 0.81 (harvest-usage.sh over 1 session id(s) @ 2026-10-27T18:39:35Z)
FINDINGS parked 0 (run-20261025T215324Z.jsonl outcome events @ 2026-10-27T18:39:35Z)
RETRO consumed 0 produced 0 (run-20261025T215324Z.jsonl outcome events @ 2026-10-27T18:39:35Z)

## sprint run-20261027T185815Z -- ended 2026-10-28T03:15:39Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 5 | 9 | confirmed scope @ 2026-10-28T03:15:39Z |
| wall_clock_min | 1128 | 491 | LEDGER.md 10 recorded sprint(s) over 59 ticket(s), 1 excluded (no ticket count), 6 predate the tail split, actual from run-20261027T185815Z.jsonl event timestamps |
| tokens | 32148862 | 38464386 | LEDGER.md 10 recorded sprint(s) over 59 ticket(s), 1 excluded (no ticket count), 6 predate the tail split — partial: 1 unpriced turn(s) |
| usd | 25.11 | 21.92 | LEDGER.md 10 recorded sprint(s) over 59 ticket(s), 1 excluded (no ticket count), 6 predate the tail split — partial: 1 unpriced turn(s) |
| tail_tokens | no prior | 2361674 | harvest-usage.sh over 2 session id(s) @ 2026-10-28T03:15:39Z |
| tail_usd | no prior | 2.44 | harvest-usage.sh over 2 session id(s) @ 2026-10-28T03:15:39Z |

| Window | Stage | Elapsed min | Context tokens | USD |
|---|---|---|---|---|
| 31f09dd8 | queue | 2.5 | 1174143 | 1.13 |
| 5428f4af | develop | 14.3 | 2927649 | 1.77 |
| 768794fe | verify | 13.9 | 1407297 | 1.17 |
| 8006ac5e | design | 2.2 | 1278771 | 1.06 |
| 59c751b2 | develop | 197.2 | 12688425 | 6.67 |
| 478dc78f | verify | 8.7 | 3340460 | 2.15 |
| 0eeef68b | verify | 11.6 | 1127579 | 1.02 |
| c70f71f5 | queue | 7.8 | 1187531 | 1.30 |
| 2a89d45e | verify | 14.2 | 1650742 | 1.13 |
| 9daa289b | develop | 24.4 | 7896937 | 3.82 |
| 856d79b1 | verify | 20.8 | 6146526 | 3.12 |
| total | 11 window(s) | 317.6 | 40826060 | 24.34 |
| average | per window | 28.9 | 3711460 | 2.21 |
WINDOWS elapsed is first to last turn per transcript and excludes start-up (harvest-usage.sh --by-session over 11 session id(s) @ 2026-10-28T03:15:39Z)
CLOSED 0221 0189 0092 0065 0050 0089 (run-20261027T185815Z.jsonl outcome events @ 2026-10-28T03:15:39Z)
TICKET 0221 verdict pass title Make the 0182 release-note guard find its entry wherever a release moves it (run-20261027T185815Z.jsonl outcome events, DONE.md @ 2026-10-28T03:15:39Z)
TICKET 0189 verdict pass title outside the ledger character set, read DONE.md (run-20261027T185815Z.jsonl outcome events, DONE.md @ 2026-10-28T03:15:39Z)
TICKET 0092 verdict pass title Prove claim and close hold the lock through their commit (run-20261027T185815Z.jsonl outcome events, DONE.md @ 2026-10-28T03:15:39Z)
TICKET 0065 verdict pass title Name stream editors in the rule against rewriting QUEUE.md (run-20261027T185815Z.jsonl outcome events, DONE.md @ 2026-10-28T03:15:39Z)
TICKET 0050 verdict pass title Decide how file scope works when the prose files are the product (run-20261027T185815Z.jsonl outcome events, DONE.md @ 2026-10-28T03:15:39Z)
TICKET 0089 verdict pass title outside the ledger character set, read DONE.md (run-20261027T185815Z.jsonl outcome events, DONE.md @ 2026-10-28T03:15:39Z)
PER_TICKET whole-run USD 4.06, develop-and-verify USD 3.48 over 6 closed ticket(s), beside MEASUREMENT.md whole-run USD 5.71, develop-and-verify USD 4.23 as at 2026-08-30 (harvest-usage.sh over 11 session id(s), run-20261027T185815Z.jsonl outcome events, MEASUREMENT.md read @ 2026-10-28T03:15:39Z)

GATE develop 1 ticket(s) session 5428f4af: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-10-28T03:15:39Z) observed USD 1.77 (harvest-usage.sh over 1 session id(s) @ 2026-10-28T03:15:39Z)
GATE develop 5 ticket(s) session 59c751b2: predicted USD 22.17 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-10-28T03:15:39Z) observed USD 6.67, partial: 1 unpriced turn(s) (harvest-usage.sh over 1 session id(s) @ 2026-10-28T03:15:39Z)
GATE develop 3 ticket(s) session 9daa289b: predicted USD 14.11 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-10-28T03:15:39Z) observed USD 3.82 (harvest-usage.sh over 1 session id(s) @ 2026-10-28T03:15:39Z)
RATIO verify_usd_per_ticket unbatched session 768794fe = 1.17
  numerator USD 1.17 (harvest-usage.sh over 1 session id(s) @ 2026-10-28T03:15:39Z)
  denominator 1 ticket(s) (run-20261027T185815Z.jsonl outcome events @ 2026-10-28T03:15:39Z)
RATIO verify_usd_per_ticket batched session 478dc78f = 1.07
  numerator USD 2.15 (harvest-usage.sh over 1 session id(s) @ 2026-10-28T03:15:39Z)
  denominator 2 ticket(s) (run-20261027T185815Z.jsonl outcome events @ 2026-10-28T03:15:39Z)
RATIO verify_usd_per_ticket unbatched session 0eeef68b = 1.02
  numerator USD 1.02 (harvest-usage.sh over 1 session id(s) @ 2026-10-28T03:15:39Z)
  denominator 1 ticket(s) (run-20261027T185815Z.jsonl outcome events @ 2026-10-28T03:15:39Z)
RATIO verify_usd_per_ticket unbatched session 2a89d45e = 1.13
  numerator USD 1.13 (harvest-usage.sh over 1 session id(s) @ 2026-10-28T03:15:39Z)
  denominator 1 ticket(s) (run-20261027T185815Z.jsonl outcome events @ 2026-10-28T03:15:39Z)
RATIO verify_usd_per_ticket batched session 856d79b1 = 1.04
  numerator USD 3.12 (harvest-usage.sh over 1 session id(s) @ 2026-10-28T03:15:39Z)
  denominator 3 ticket(s) (run-20261027T185815Z.jsonl outcome events @ 2026-10-28T03:15:39Z)
DESIGN 0050 session 8006ac5e sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-10-28T03:15:39Z) observed USD 1.06 (harvest-usage.sh over 1 session id(s) @ 2026-10-28T03:15:39Z)
FINDINGS parked 4 (run-20261027T185815Z.jsonl outcome events @ 2026-10-28T03:15:39Z)

## sprint run-20261118T074205Z -- ended 2026-11-18T16:58:04Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 1 | 3 | confirmed scope @ 2026-11-18T16:58:04Z |
| wall_clock_min | 200 | 549 | LEDGER.md 11 recorded sprint(s) over 68 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-11-18T07:45:01Z, actual from run-20261118T074205Z.jsonl event timestamps |
| tokens | 6016931 | 48658380 | LEDGER.md 11 recorded sprint(s) over 68 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-11-18T07:45:01Z — partial: 1 unpriced turn(s) |
| usd | 4.48 | 28.05 | LEDGER.md 11 recorded sprint(s) over 68 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-11-18T07:45:01Z — partial: 1 unpriced turn(s) |
| tail_tokens | no prior | 4460847 | harvest-usage.sh over 3 session id(s) @ 2026-11-18T16:58:04Z |
| tail_usd | no prior | 3.30 | harvest-usage.sh over 3 session id(s) @ 2026-11-18T16:58:04Z |

| Window | Stage | Elapsed min | Context tokens | USD |
|---|---|---|---|---|
| 1dc79162 | queue | 3.5 | 1985626 | 1.48 |
| 5790a80f | develop | 13.5 | 1867054 | 1.07 |
| ce79c1df | verify | 9.7 | 1228546 | 0.94 |
| b43c2f1f | develop | 5.4 | 1139310 | 0.95 |
| f12043ca | verify | 7.7 | 839217 | 0.71 |
| a3e5d764 | verify | 8.2 | 2024998 | 1.32 |
| 7855eb85 | develop | 6.5 | 2974652 | 1.70 |
| b7816167 | verify | 6.7 | 1096399 | 0.83 |
| 4a4ceef7 | develop | 18.6 | 7300979 | 3.73 |
| e879fb46 | verify | 5.0 | 2734583 | 1.48 |
| d8d0de55 | develop | 10.4 | 3804401 | 2.29 |
| 764ebfb0 | verify | 5.9 | 2542199 | 1.50 |
| 93fb855d | develop | 18.2 | 4437686 | 2.45 |
| df9bd11e | verify | 12.4 | 1783414 | 1.32 |
| fff33352 | develop | 0.1 | 230099 | 0.36 |
| d6e52334 | develop | 4.3 | 974106 | 0.68 |
| 6460c170 | verify | 13.3 | 1552435 | 1.06 |
| 8b3a41a9 | develop | 11.0 | 7218581 | 3.21 |
| 5a33b034 | verify | 10.8 | 4909721 | 2.44 |
| 5753f16b | retro | 7.4 | 1944793 | 1.32 |
| e7f9e52f | queue | 0.7 | 530428 | 0.50 |
| total | 21 window(s) | 179.3 | 53119227 | 31.34 |
| average | per window | 8.5 | 2529487 | 1.49 |
WINDOWS elapsed is first to last turn per transcript and excludes start-up (harvest-usage.sh --by-session over 21 session id(s) @ 2026-11-18T16:58:04Z)
CLOSED none (run-20261118T074205Z.jsonl outcome events @ 2026-11-18T16:58:04Z)

GATE develop 1 ticket(s) session 5790a80f: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-18T16:58:04Z) observed USD 1.07, partial: 1 unpriced turn(s) (harvest-usage.sh over 1 session id(s) @ 2026-11-18T16:58:04Z)
GATE develop 1 ticket(s) session b43c2f1f: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-18T16:58:04Z) observed USD 0.95 (harvest-usage.sh over 1 session id(s) @ 2026-11-18T16:58:04Z)
GATE develop 1 ticket(s) session 7855eb85: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-18T16:58:04Z) observed USD 1.70 (harvest-usage.sh over 1 session id(s) @ 2026-11-18T16:58:04Z)
GATE develop 1 ticket(s) session 4a4ceef7: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-18T16:58:04Z) observed USD 3.73 (harvest-usage.sh over 1 session id(s) @ 2026-11-18T16:58:04Z)
GATE develop 1 ticket(s) session d8d0de55: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-18T16:58:04Z) observed USD 2.29 (harvest-usage.sh over 1 session id(s) @ 2026-11-18T16:58:04Z)
GATE develop 1 ticket(s) session 93fb855d: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-18T16:58:04Z) observed USD 2.45 (harvest-usage.sh over 1 session id(s) @ 2026-11-18T16:58:04Z)
GATE develop 1 ticket(s) session fff33352: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-18T16:58:04Z) observed USD 0.36 (harvest-usage.sh over 1 session id(s) @ 2026-11-18T16:58:04Z)
GATE develop 1 ticket(s) session d6e52334: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-18T16:58:04Z) observed USD 0.68 (harvest-usage.sh over 1 session id(s) @ 2026-11-18T16:58:04Z)
GATE develop 1 ticket(s) session 8b3a41a9: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-18T16:58:04Z) observed USD 3.21 (harvest-usage.sh over 1 session id(s) @ 2026-11-18T16:58:04Z)
RATIO verify_usd_per_ticket unbatched session ce79c1df = 0.94
  numerator USD 0.94 (harvest-usage.sh over 1 session id(s) @ 2026-11-18T16:58:04Z)
  denominator 1 ticket(s) (run-20261118T074205Z.jsonl outcome events @ 2026-11-18T16:58:04Z)
RATIO verify_usd_per_ticket unbatched session f12043ca = 0.71
  numerator USD 0.71 (harvest-usage.sh over 1 session id(s) @ 2026-11-18T16:58:04Z)
  denominator 1 ticket(s) (run-20261118T074205Z.jsonl outcome events @ 2026-11-18T16:58:04Z)
RATIO verify_usd_per_ticket unbatched session a3e5d764 = 1.32
  numerator USD 1.32 (harvest-usage.sh over 1 session id(s) @ 2026-11-18T16:58:04Z)
  denominator 1 ticket(s) (run-20261118T074205Z.jsonl outcome events @ 2026-11-18T16:58:04Z)
RATIO verify_usd_per_ticket unbatched session b7816167 = 0.83
  numerator USD 0.83 (harvest-usage.sh over 1 session id(s) @ 2026-11-18T16:58:04Z)
  denominator 1 ticket(s) (run-20261118T074205Z.jsonl outcome events @ 2026-11-18T16:58:04Z)
RATIO verify_usd_per_ticket unbatched session e879fb46 = 1.48
  numerator USD 1.48 (harvest-usage.sh over 1 session id(s) @ 2026-11-18T16:58:04Z)
  denominator 1 ticket(s) (run-20261118T074205Z.jsonl outcome events @ 2026-11-18T16:58:04Z)
RATIO verify_usd_per_ticket unbatched session 764ebfb0 = 1.50
  numerator USD 1.50 (harvest-usage.sh over 1 session id(s) @ 2026-11-18T16:58:04Z)
  denominator 1 ticket(s) (run-20261118T074205Z.jsonl outcome events @ 2026-11-18T16:58:04Z)
RATIO verify_usd_per_ticket unbatched session df9bd11e = 1.32
  numerator USD 1.32 (harvest-usage.sh over 1 session id(s) @ 2026-11-18T16:58:04Z)
  denominator 1 ticket(s) (run-20261118T074205Z.jsonl outcome events @ 2026-11-18T16:58:04Z)
RATIO verify_usd_per_ticket unbatched session 6460c170 = 1.06
  numerator USD 1.06 (harvest-usage.sh over 1 session id(s) @ 2026-11-18T16:58:04Z)
  denominator 1 ticket(s) (run-20261118T074205Z.jsonl outcome events @ 2026-11-18T16:58:04Z)
RATIO verify_usd_per_ticket unbatched session 5a33b034 = 2.44
  numerator USD 2.44 (harvest-usage.sh over 1 session id(s) @ 2026-11-18T16:58:04Z)
  denominator 1 ticket(s) (run-20261118T074205Z.jsonl outcome events @ 2026-11-18T16:58:04Z)
FINDINGS parked 3 (run-20261118T074205Z.jsonl outcome events @ 2026-11-18T16:58:04Z)
RETRO consumed 0 produced 0 (run-20261118T074205Z.jsonl outcome events @ 2026-11-18T16:58:04Z)

## sprint run-20261126T212112Z -- ended 2026-11-27T01:23:09Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 1 | 2 | confirmed scope @ 2026-11-27T01:23:31Z |
| wall_clock_min | 200 | 171 | LEDGER.md 12 recorded sprint(s) over 71 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-11-26T21:24:36Z, actual from run-20261126T212112Z.jsonl event timestamps |
| tokens | 6629082 | 39898063 | LEDGER.md 12 recorded sprint(s) over 71 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-11-26T21:24:36Z |
| usd | 4.80 | 22.30 | LEDGER.md 12 recorded sprint(s) over 71 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-11-26T21:24:36Z |
| tail_tokens | no prior | 1526888 | harvest-usage.sh over 3 session id(s) @ 2026-11-27T01:23:31Z |
| tail_usd | no prior | 1.67 | harvest-usage.sh over 3 session id(s) @ 2026-11-27T01:23:31Z |

| Window | Stage | Elapsed min | Context tokens | USD |
|---|---|---|---|---|
| a77b6e10 | queue | 0.4 | 351512 | 0.59 |
| a3928a1a | develop | 26.5 | 5378375 | 2.83 |
| 72343b56 | queue | 0.7 | 687103 | 0.55 |
| eb6315b3 | verify | 11.6 | 4552478 | 2.37 |
| 5605707d | develop | 10.5 | 2886238 | 2.09 |
| 9c8bf526 | verify | 10.9 | 2642795 | 1.66 |
| aa6c6ba7 | develop | 11.3 | 5669651 | 2.80 |
| a949e75c | verify | 11.0 | 1835026 | 1.23 |
| 661c0ee5 | develop | 12.8 | 3502592 | 1.91 |
| f0116e4c | verify | 10.2 | 1472147 | 0.96 |
| 225a7659 | develop | 1.0 | 957882 | 0.70 |
| f81be51a | queue | 0.7 | 488273 | 0.53 |
| 2baf9937 | design | 3.3 | 2081900 | 1.29 |
| d3396930 | develop | 16.0 | 4951459 | 2.41 |
| bd41753a | verify | 12.0 | 3967520 | 2.04 |
| total | 15 window(s) | 138.9 | 41424951 | 23.96 |
| average | per window | 9.3 | 2761663 | 1.60 |
WINDOWS elapsed is first to last turn per transcript and excludes start-up (harvest-usage.sh --by-session over 15 session id(s) @ 2026-11-27T01:23:31Z)
CLOSED 0234 (run-20261126T212112Z.jsonl outcome events @ 2026-11-27T01:23:31Z)
TICKET 0234 verdict pass title Drive a whole outcome ticket through a sprint unattended, routing whatever stage it needs (run-20261126T212112Z.jsonl outcome events, DONE.md @ 2026-11-27T01:23:31Z)
PER_TICKET whole-run USD 23.97, develop-and-verify USD 21.00 over 1 closed ticket(s), beside MEASUREMENT.md whole-run USD 5.71, develop-and-verify USD 4.23 as at 2026-08-30 (harvest-usage.sh over 15 session id(s), run-20261126T212112Z.jsonl outcome events, MEASUREMENT.md read @ 2026-11-27T01:23:31Z)

GATE develop 1 ticket(s) session a3928a1a: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T01:23:31Z) observed USD 2.83 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T01:23:31Z)
GATE develop 1 ticket(s) session 5605707d: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T01:23:31Z) observed USD 2.09 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T01:23:31Z)
GATE develop 1 ticket(s) session aa6c6ba7: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T01:23:31Z) observed USD 2.80 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T01:23:31Z)
GATE develop 1 ticket(s) session 661c0ee5: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T01:23:31Z) observed USD 1.91 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T01:23:31Z)
GATE develop 1 ticket(s) session 225a7659: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T01:23:31Z) observed USD 0.70 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T01:23:31Z)
GATE develop 1 ticket(s) session d3396930: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T01:23:31Z) observed USD 2.41 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T01:23:31Z)
RATIO verify_usd_per_ticket unbatched session eb6315b3 = 2.37
  numerator USD 2.37 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T01:23:31Z)
  denominator 1 ticket(s) (run-20261126T212112Z.jsonl outcome events @ 2026-11-27T01:23:31Z)
RATIO verify_usd_per_ticket unbatched session 9c8bf526 = 1.66
  numerator USD 1.66 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T01:23:31Z)
  denominator 1 ticket(s) (run-20261126T212112Z.jsonl outcome events @ 2026-11-27T01:23:31Z)
RATIO verify_usd_per_ticket unbatched session a949e75c = 1.23
  numerator USD 1.23 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T01:23:31Z)
  denominator 1 ticket(s) (run-20261126T212112Z.jsonl outcome events @ 2026-11-27T01:23:31Z)
RATIO verify_usd_per_ticket unbatched session f0116e4c = 0.96
  numerator USD 0.96 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T01:23:31Z)
  denominator 1 ticket(s) (run-20261126T212112Z.jsonl outcome events @ 2026-11-27T01:23:31Z)
RATIO verify_usd_per_ticket unbatched session bd41753a = 2.04
  numerator USD 2.04 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T01:23:31Z)
  denominator 1 ticket(s) (run-20261126T212112Z.jsonl outcome events @ 2026-11-27T01:23:31Z)
DESIGN 0234 session 2baf9937 sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-11-27T01:23:31Z) observed USD 1.29 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T01:23:31Z)
FINDINGS parked 3 (run-20261126T212112Z.jsonl outcome events @ 2026-11-27T01:23:31Z)

## sprint run-20261127T024025Z -- ended 2026-11-27T20:27:06Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 1 | 4 | confirmed scope @ 2026-11-27T20:31:13Z |
| wall_clock_min | 196 | 1066 | LEDGER.md 13 recorded sprint(s) over 73 ticket(s), 1 excluded (no ticket count), 6 predate the tail split, actual from run-20261127T024025Z.jsonl event timestamps |
| tokens | 7141388 | 133478673 | LEDGER.md 13 recorded sprint(s) over 73 ticket(s), 1 excluded (no ticket count), 6 predate the tail split — partial: 1 unpriced turn(s) |
| usd | 5.06 | 73.01 | LEDGER.md 13 recorded sprint(s) over 73 ticket(s), 1 excluded (no ticket count), 6 predate the tail split — partial: 1 unpriced turn(s) |
| tail_tokens | no prior | 10333135 | harvest-usage.sh over 3 session id(s) @ 2026-11-27T20:31:13Z |
| tail_usd | no prior | 5.96 | harvest-usage.sh over 3 session id(s) @ 2026-11-27T20:31:13Z |

| Window | Stage | Elapsed min | Context tokens | USD |
|---|---|---|---|---|
| bce6bb64 | develop | 20.6 | 8102563 | 3.93 |
| c73f9044 | verify | 13.1 | 2654755 | 1.67 |
| 5b57d4e8 | develop | 22.9 | 6198634 | 3.20 |
| d45bcbb6 | verify | 7.3 | 2929436 | 1.66 |
| daaf93a5 | develop | 4.8 | 1264249 | 0.80 |
| b3fa8d93 | verify | 6.3 | 1551970 | 1.01 |
| 2ffa9246 | develop | 23.2 | 5048733 | 2.61 |
| ba96af9b | verify | 14.1 | 2679535 | 1.55 |
| e93dcdf6 | develop | 9.6 | 5194144 | 2.45 |
| 3a3f6b28 | verify | 8.3 | 1823698 | 1.23 |
| 238e5745 | develop | 1.4 | 1064568 | 0.75 |
| fa398f22 | design | 4.5 | 2271470 | 1.56 |
| 0ad707cf | design | 4.1 | 2131238 | 1.53 |
| 94166569 | develop | 7.5 | 3581616 | 1.98 |
| 74d6aa8a | verify | 8.7 | 1565631 | 1.25 |
| 74694079 | develop | 7.1 | 2651897 | 1.56 |
| bfaea400 | verify | 9.4 | 1402635 | 0.96 |
| df4dcb40 | develop | 13.9 | 5247994 | 2.56 |
| 4b54f0aa | verify | 13.5 | 2557393 | 1.52 |
| 8839595f | develop | 17.0 | 7762308 | 3.74 |
| 08b1112a | verify | 10.1 | 1967535 | 1.28 |
| a703212f | develop | 12.6 | 4632548 | 2.66 |
| 33370629 | verify | 6.8 | 1332552 | 1.09 |
| 001e2745 | develop | 13.9 | 6254417 | 3.46 |
| 10c70912 | verify | 7.8 | 1865979 | 1.38 |
| bed653c9 | develop | 15.6 | 4673195 | 2.86 |
| 96628657 | verify | 11.2 | 2938776 | 1.58 |
| 6a8a1ec8 | develop | 1.3 | 900941 | 0.67 |
| 713c8819 | design | 6.5 | 3295387 | 1.97 |
| bb9bbdd8 | design | 4.2 | 2379489 | 1.65 |
| b51b59c9 | queue | 12.5 | 6041595 | 3.16 |
| c6d0a451 | develop | 12.3 | 3639859 | 1.75 |
| 042844cf | verify | 22.0 | 2424188 | 1.34 |
| 1b3992e9 | develop | 16.5 | 8906900 | 3.78 |
| ec623fb7 | verify | 6.2 | 2169614 | 1.36 |
| 0769b2c4 | develop | 29.6 | 6358490 | 2.81 |
| d124dd1e | verify | 35.2 | 3027821 | 1.66 |
| 9649a325 | develop | 21.2 | 5610048 | 2.49 |
| bd12baba | verify | 9.5 | 3416467 | 1.68 |
| fd4fec82 | retro | 6.8 | 2968383 | 1.67 |
| bd0a9e3c | queue | 1.6 | 1323157 | 1.13 |
| total | 41 window(s) | 480.7 | 143811808 | 78.95 |
| average | per window | 11.7 | 3507605 | 1.93 |
WINDOWS elapsed is first to last turn per transcript and excludes start-up (harvest-usage.sh --by-session over 41 session id(s) @ 2026-11-27T20:31:13Z)
CLOSED 0242 (run-20261127T024025Z.jsonl outcome events @ 2026-11-27T20:31:13Z)
TICKET 0242 verdict pass title Make every backlog write one script call, and make the scripts agree with each other (run-20261127T024025Z.jsonl outcome events, DONE.md @ 2026-11-27T20:31:13Z)
PER_TICKET whole-run USD 78.97, develop-and-verify USD 66.28 over 1 closed ticket(s), beside MEASUREMENT.md whole-run USD 5.71, develop-and-verify USD 4.23 as at 2026-08-30 (harvest-usage.sh over 41 session id(s), run-20261127T024025Z.jsonl outcome events, MEASUREMENT.md read @ 2026-11-27T20:31:13Z)

GATE develop 1 ticket(s) session bce6bb64: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T20:31:13Z) observed USD 3.93 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
GATE develop 1 ticket(s) session 5b57d4e8: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T20:31:13Z) observed USD 3.20 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
GATE develop 1 ticket(s) session daaf93a5: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T20:31:13Z) observed USD 0.80 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
GATE develop 1 ticket(s) session 2ffa9246: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T20:31:13Z) observed USD 2.61 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
GATE develop 1 ticket(s) session e93dcdf6: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T20:31:13Z) observed USD 2.45 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
GATE develop 1 ticket(s) session 238e5745: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T20:31:13Z) observed USD 0.75 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
GATE develop 1 ticket(s) session 94166569: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T20:31:13Z) observed USD 1.98 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
GATE develop 1 ticket(s) session 74694079: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T20:31:13Z) observed USD 1.56 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
GATE develop 1 ticket(s) session df4dcb40: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T20:31:13Z) observed USD 2.56 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
GATE develop 1 ticket(s) session 8839595f: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T20:31:13Z) observed USD 3.74 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
GATE develop 1 ticket(s) session a703212f: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T20:31:13Z) observed USD 2.66 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
GATE develop 1 ticket(s) session 001e2745: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T20:31:13Z) observed USD 3.46 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
GATE develop 1 ticket(s) session bed653c9: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T20:31:13Z) observed USD 2.86 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
GATE develop 1 ticket(s) session 6a8a1ec8: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T20:31:13Z) observed USD 0.67 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
GATE develop 1 ticket(s) session c6d0a451: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T20:31:13Z) observed USD 1.75 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
GATE develop 1 ticket(s) session 1b3992e9: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T20:31:13Z) observed USD 3.78 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
GATE develop 1 ticket(s) session 0769b2c4: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T20:31:13Z) observed USD 2.81 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
GATE develop 1 ticket(s) session 9649a325: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T20:31:13Z) observed USD 2.49, partial: 1 unpriced turn(s) (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
RATIO verify_usd_per_ticket unbatched session c73f9044 = 1.67
  numerator USD 1.67 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
  denominator 1 ticket(s) (run-20261127T024025Z.jsonl outcome events @ 2026-11-27T20:31:13Z)
RATIO verify_usd_per_ticket unbatched session d45bcbb6 = 1.66
  numerator USD 1.66 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
  denominator 1 ticket(s) (run-20261127T024025Z.jsonl outcome events @ 2026-11-27T20:31:13Z)
RATIO verify_usd_per_ticket unbatched session b3fa8d93 = 1.01
  numerator USD 1.01 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
  denominator 1 ticket(s) (run-20261127T024025Z.jsonl outcome events @ 2026-11-27T20:31:13Z)
RATIO verify_usd_per_ticket unbatched session ba96af9b = 1.55
  numerator USD 1.55 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
  denominator 1 ticket(s) (run-20261127T024025Z.jsonl outcome events @ 2026-11-27T20:31:13Z)
RATIO verify_usd_per_ticket unbatched session 3a3f6b28 = 1.23
  numerator USD 1.23 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
  denominator 1 ticket(s) (run-20261127T024025Z.jsonl outcome events @ 2026-11-27T20:31:13Z)
RATIO verify_usd_per_ticket unbatched session 74d6aa8a = 1.25
  numerator USD 1.25 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
  denominator 1 ticket(s) (run-20261127T024025Z.jsonl outcome events @ 2026-11-27T20:31:13Z)
RATIO verify_usd_per_ticket unbatched session bfaea400 = 0.96
  numerator USD 0.96 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
  denominator 1 ticket(s) (run-20261127T024025Z.jsonl outcome events @ 2026-11-27T20:31:13Z)
RATIO verify_usd_per_ticket unbatched session 4b54f0aa = 1.52
  numerator USD 1.52 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
  denominator 1 ticket(s) (run-20261127T024025Z.jsonl outcome events @ 2026-11-27T20:31:13Z)
RATIO verify_usd_per_ticket unbatched session 08b1112a = 1.28
  numerator USD 1.28 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
  denominator 1 ticket(s) (run-20261127T024025Z.jsonl outcome events @ 2026-11-27T20:31:13Z)
RATIO verify_usd_per_ticket unbatched session 33370629 = 1.09
  numerator USD 1.09 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
  denominator 1 ticket(s) (run-20261127T024025Z.jsonl outcome events @ 2026-11-27T20:31:13Z)
RATIO verify_usd_per_ticket unbatched session 10c70912 = 1.38
  numerator USD 1.38 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
  denominator 1 ticket(s) (run-20261127T024025Z.jsonl outcome events @ 2026-11-27T20:31:13Z)
RATIO verify_usd_per_ticket unbatched session 96628657 = 1.58
  numerator USD 1.58 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
  denominator 1 ticket(s) (run-20261127T024025Z.jsonl outcome events @ 2026-11-27T20:31:13Z)
RATIO verify_usd_per_ticket unbatched session 042844cf = 1.34
  numerator USD 1.34 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
  denominator 1 ticket(s) (run-20261127T024025Z.jsonl outcome events @ 2026-11-27T20:31:13Z)
RATIO verify_usd_per_ticket unbatched session ec623fb7 = 1.36
  numerator USD 1.36 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
  denominator 1 ticket(s) (run-20261127T024025Z.jsonl outcome events @ 2026-11-27T20:31:13Z)
RATIO verify_usd_per_ticket unbatched session d124dd1e = 1.66
  numerator USD 1.66 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
  denominator 1 ticket(s) (run-20261127T024025Z.jsonl outcome events @ 2026-11-27T20:31:13Z)
RATIO verify_usd_per_ticket unbatched session bd12baba = 1.68
  numerator USD 1.68 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
  denominator 1 ticket(s) (run-20261127T024025Z.jsonl outcome events @ 2026-11-27T20:31:13Z)
DESIGN 0242 session fa398f22 sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-11-27T20:31:13Z) observed USD 1.56 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
DESIGN 0242 session 0ad707cf sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-11-27T20:31:13Z) observed USD 1.53 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
DESIGN 0242 session 713c8819 sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-11-27T20:31:13Z) observed USD 1.97 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
DESIGN 0242 session bb9bbdd8 sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-11-27T20:31:13Z) observed USD 1.65 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T20:31:13Z)
FINDINGS parked 18 (run-20261127T024025Z.jsonl outcome events @ 2026-11-27T20:31:13Z)
RETRO consumed 0 produced 0 (run-20261127T024025Z.jsonl outcome events @ 2026-11-27T20:31:13Z)

## sprint run-20261127T205235Z -- ended 2026-11-27T22:56:22Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 2 | 4 | confirmed scope @ 2026-11-27T22:56:23Z |
| wall_clock_min | 400 | 115 | LEDGER.md 14 recorded sprint(s) over 77 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-11-27T21:01:49Z, actual from run-20261127T205235Z.jsonl event timestamps |
| tokens | 18029673 | 13395029 | LEDGER.md 14 recorded sprint(s) over 77 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-11-27T21:01:49Z |
| usd | 12.16 | 10.08 | LEDGER.md 14 recorded sprint(s) over 77 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-11-27T21:01:49Z |
| tail_tokens | no prior | 1154497 | harvest-usage.sh over 1 session id(s) @ 2026-11-27T22:56:23Z |
| tail_usd | no prior | 1.04 | harvest-usage.sh over 1 session id(s) @ 2026-11-27T22:56:23Z |

| Window | Stage | Elapsed min | Context tokens | USD |
|---|---|---|---|---|
| 550a8e7d | develop | 0.6 | 429154 | 0.47 |
| 3f7ca530 | develop | 0.1 | 112393 | 0.28 |
| 14ac3858 | develop | 9.2 | 1342775 | 0.96 |
| e2326425 | queue | 2.5 | 1154497 | 1.04 |
| 9a60f776 | verify | 12.6 | 1379453 | 0.90 |
| e064382a | verify | 15.1 | 2117881 | 1.43 |
| 5d2f8670 | develop | 7.5 | 2454803 | 1.46 |
| afceadd9 | verify | 9.8 | 818313 | 0.76 |
| a9ed89d5 | develop | 4.7 | 581901 | 0.54 |
| 560d6cad | verify | 9.2 | 597281 | 0.63 |
| 5ff27183 | develop | 13.5 | 1972577 | 1.49 |
| bdfc5d9a | verify | 11.0 | 1588498 | 1.16 |
| total | 12 window(s) | 95.8 | 14549526 | 11.12 |
| average | per window | 8.0 | 1212460 | 0.93 |
WINDOWS elapsed is first to last turn per transcript and excludes start-up (harvest-usage.sh --by-session over 12 session id(s) @ 2026-11-27T22:56:23Z)
CLOSED 0245 0192 0064 (run-20261127T205235Z.jsonl outcome events @ 2026-11-27T22:56:23Z)
TICKET 0245 verdict pass title Mint the claim token with od, so ./claim works on a host without xxd (run-20261127T205235Z.jsonl outcome events, DONE.md @ 2026-11-27T22:56:23Z)
TICKET 0192 verdict pass title Stop an unpriced session reading as free in the sprint ledger and the harvest (run-20261127T205235Z.jsonl outcome events, DONE.md @ 2026-11-27T22:56:23Z)
TICKET 0064 verdict pass title Make the copy of a skill that runs provably the released one (run-20261127T205235Z.jsonl outcome events, DONE.md @ 2026-11-27T22:56:23Z)
PER_TICKET whole-run USD 3.71, develop-and-verify USD 3.36 over 3 closed ticket(s), beside MEASUREMENT.md whole-run USD 5.71, develop-and-verify USD 4.23 as at 2026-08-30 (harvest-usage.sh over 12 session id(s), run-20261127T205235Z.jsonl outcome events, MEASUREMENT.md read @ 2026-11-27T22:56:23Z)

GATE develop 1 ticket(s) session 550a8e7d: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T22:56:23Z) observed USD 0.47 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T22:56:23Z)
GATE develop 1 ticket(s) session 3f7ca530: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T22:56:23Z) observed USD 0.28 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T22:56:23Z)
GATE develop 1 ticket(s) session 14ac3858: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T22:56:23Z) observed USD 0.96 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T22:56:23Z)
GATE develop 1 ticket(s) session 5d2f8670: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T22:56:23Z) observed USD 1.46 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T22:56:23Z)
GATE develop 1 ticket(s) session a9ed89d5: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T22:56:23Z) observed USD 0.54 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T22:56:23Z)
GATE develop 1 ticket(s) session 5ff27183: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-27T22:56:23Z) observed USD 1.49 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T22:56:23Z)
RATIO verify_usd_per_ticket unbatched session 9a60f776 = 0.90
  numerator USD 0.90 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T22:56:23Z)
  denominator 1 ticket(s) (run-20261127T205235Z.jsonl outcome events @ 2026-11-27T22:56:23Z)
RATIO verify_usd_per_ticket unbatched session e064382a = 1.43
  numerator USD 1.43 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T22:56:23Z)
  denominator 1 ticket(s) (run-20261127T205235Z.jsonl outcome events @ 2026-11-27T22:56:23Z)
RATIO verify_usd_per_ticket unbatched session afceadd9 = 0.76
  numerator USD 0.76 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T22:56:23Z)
  denominator 1 ticket(s) (run-20261127T205235Z.jsonl outcome events @ 2026-11-27T22:56:23Z)
RATIO verify_usd_per_ticket unbatched session 560d6cad = 0.63
  numerator USD 0.63 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T22:56:23Z)
  denominator 1 ticket(s) (run-20261127T205235Z.jsonl outcome events @ 2026-11-27T22:56:23Z)
RATIO verify_usd_per_ticket unbatched session bdfc5d9a = 1.16
  numerator USD 1.16 (harvest-usage.sh over 1 session id(s) @ 2026-11-27T22:56:23Z)
  denominator 1 ticket(s) (run-20261127T205235Z.jsonl outcome events @ 2026-11-27T22:56:23Z)
FINDINGS parked 1 (run-20261127T205235Z.jsonl outcome events @ 2026-11-27T22:56:23Z)

## sprint run-20261127T234238Z -- ended 2026-11-28T00:41:44Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 3 | 3 | confirmed scope @ 2026-11-28T00:45:25Z |
| wall_clock_min | 573 | 59 | LEDGER.md 15 recorded sprint(s) over 81 ticket(s), 1 excluded (no ticket count), 6 predate the tail split, actual from run-20261127T234238Z.jsonl event timestamps |
| tokens | 25911294 | 6476737 | LEDGER.md 15 recorded sprint(s) over 81 ticket(s), 1 excluded (no ticket count), 6 predate the tail split |
| usd | 17.47 | 4.17 | LEDGER.md 15 recorded sprint(s) over 81 ticket(s), 1 excluded (no ticket count), 6 predate the tail split |
| tail_tokens | no prior | 981347 | harvest-usage.sh over 1 session id(s) @ 2026-11-28T00:45:25Z |
| tail_usd | no prior | 1.01 | harvest-usage.sh over 1 session id(s) @ 2026-11-28T00:45:25Z |

| Window | Stage | Elapsed min | Context tokens | USD |
|---|---|---|---|---|
| aa200218 | queue | 1.9 | 981347 | 1.01 |
| 85aacd63 | design | 1.1 | 363201 | 0.49 |
| 5caff485 | design | 1.2 | 656874 | 0.56 |
| 73cc03cb | develop | 12.5 | 3211875 | 1.80 |
| dff686f2 | verify | 26.0 | 2244787 | 1.32 |
| total | 5 window(s) | 42.7 | 7458084 | 5.18 |
| average | per window | 8.5 | 1491616 | 1.04 |
WINDOWS elapsed is first to last turn per transcript and excludes start-up (harvest-usage.sh --by-session over 5 session id(s) @ 2026-11-28T00:45:25Z)
CLOSED 0247 (run-20261127T234238Z.jsonl outcome events @ 2026-11-28T00:45:25Z)
TICKET 0247 verdict pass title outside the ledger character set, read DONE.md (run-20261127T234238Z.jsonl outcome events, DONE.md @ 2026-11-28T00:45:25Z)
PER_TICKET whole-run USD 5.18, develop-and-verify USD 3.12 over 1 closed ticket(s), beside MEASUREMENT.md whole-run USD 5.71, develop-and-verify USD 4.23 as at 2026-08-30 (harvest-usage.sh over 5 session id(s), run-20261127T234238Z.jsonl outcome events, MEASUREMENT.md read @ 2026-11-28T00:45:25Z)

GATE develop 1 ticket(s) session 73cc03cb: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-28T00:45:25Z) observed USD 1.80 (harvest-usage.sh over 1 session id(s) @ 2026-11-28T00:45:25Z)
RATIO verify_usd_per_ticket unbatched session dff686f2 = 1.32
  numerator USD 1.32 (harvest-usage.sh over 1 session id(s) @ 2026-11-28T00:45:25Z)
  denominator 1 ticket(s) (run-20261127T234238Z.jsonl outcome events @ 2026-11-28T00:45:25Z)
DESIGN 0243 session 85aacd63 concurrent: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-11-28T00:45:25Z) observed USD 0.49 (harvest-usage.sh over 1 session id(s) @ 2026-11-28T00:45:25Z)
DESIGN 0244 session 5caff485 concurrent: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-11-28T00:45:25Z) observed USD 0.56 (harvest-usage.sh over 1 session id(s) @ 2026-11-28T00:45:25Z)
FINDINGS parked 3 (run-20261127T234238Z.jsonl outcome events @ 2026-11-28T00:45:25Z)

## sprint run-20261129T153938Z -- ended 2026-11-29T20:57:27Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 3 | 5 | confirmed scope @ 2026-11-29T20:57:27Z |
| wall_clock_min | 553 | 318 | LEDGER.md 16 recorded sprint(s) over 84 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-11-29T15:46:13Z, actual from run-20261129T153938Z.jsonl event timestamps |
| tokens | 24985839 | 59150486 | LEDGER.md 16 recorded sprint(s) over 84 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-11-29T15:46:13Z |
| usd | 16.79 | 32.08 | LEDGER.md 16 recorded sprint(s) over 84 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-11-29T15:46:13Z |
| tail_tokens | no prior | 2231765 | harvest-usage.sh over 3 session id(s) @ 2026-11-29T20:57:27Z |
| tail_usd | no prior | 2.10 | harvest-usage.sh over 3 session id(s) @ 2026-11-29T20:57:27Z |

| Window | Stage | Elapsed min | Context tokens | USD |
|---|---|---|---|---|
| 2d7d0d0f | develop | 50.3 | 7188093 | 3.78 |
| f5e326c1 | verify | 15.5 | 2716356 | 1.58 |
| e960d4a2 | develop | 48.4 | 8145382 | 4.13 |
| 67a99812 | verify | 11.9 | 2838831 | 1.76 |
| 89833371 | develop | 23.4 | 7821539 | 3.67 |
| 0be85248 | verify | 16.9 | 2222529 | 1.31 |
| 7854db22 | develop | 31.1 | 9778022 | 4.32 |
| 5988bbf6 | verify | 15.5 | 2151154 | 1.23 |
| bc2ff2df | develop | 13.7 | 3168700 | 2.15 |
| 26a46c15 | verify | 16.9 | 1186725 | 1.07 |
| c06447bc | queue | 2.5 | 983358 | 0.97 |
| 0b9f9124 | develop | 14.6 | 5188860 | 2.54 |
| eacdc47d | verify | 11.1 | 1782553 | 1.08 |
| a89f311d | develop | 17.3 | 3201842 | 2.15 |
| 34a10935 | verify | 13.6 | 1759900 | 1.30 |
| e16a9bb2 | retro | 1.1 | 720119 | 0.68 |
| c93d603a | queue | 0.6 | 528288 | 0.46 |
| total | 17 window(s) | 304.4 | 61382251 | 34.18 |
| average | per window | 17.9 | 3610720 | 2.01 |
WINDOWS elapsed is first to last turn per transcript and excludes start-up (harvest-usage.sh --by-session over 17 session id(s) @ 2026-11-29T20:57:27Z)
CLOSED 0243 0248 0249 0246 (run-20261129T153938Z.jsonl outcome events @ 2026-11-29T20:57:27Z)
TICKET 0243 verdict pass title Give each slice of an epic its own file, so claims, locks and revisits work per slice (run-20261129T153938Z.jsonl outcome events, DONE.md @ 2026-11-29T20:57:27Z)
TICKET 0248 verdict pass title outside the ledger character set, read DONE.md (run-20261129T153938Z.jsonl outcome events, DONE.md @ 2026-11-29T20:57:27Z)
TICKET 0249 verdict pass title outside the ledger character set, read DONE.md (run-20261129T153938Z.jsonl outcome events, DONE.md @ 2026-11-29T20:57:27Z)
TICKET 0246 verdict pass title Make sprint refuse to start on a stale main or a stale plugin (run-20261129T153938Z.jsonl outcome events, DONE.md @ 2026-11-29T20:57:27Z)
PER_TICKET whole-run USD 8.54, develop-and-verify USD 8.02 over 4 closed ticket(s), beside MEASUREMENT.md whole-run USD 5.71, develop-and-verify USD 4.23 as at 2026-08-30 (harvest-usage.sh over 17 session id(s), run-20261129T153938Z.jsonl outcome events, MEASUREMENT.md read @ 2026-11-29T20:57:27Z)

GATE develop 1 ticket(s) session 2d7d0d0f: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-29T20:57:27Z) observed USD 3.78 (harvest-usage.sh over 1 session id(s) @ 2026-11-29T20:57:27Z)
GATE develop 1 ticket(s) session e960d4a2: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-29T20:57:27Z) observed USD 4.13 (harvest-usage.sh over 1 session id(s) @ 2026-11-29T20:57:27Z)
GATE develop 1 ticket(s) session 89833371: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-29T20:57:27Z) observed USD 3.67 (harvest-usage.sh over 1 session id(s) @ 2026-11-29T20:57:27Z)
GATE develop 1 ticket(s) session 7854db22: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-29T20:57:27Z) observed USD 4.32 (harvest-usage.sh over 1 session id(s) @ 2026-11-29T20:57:27Z)
GATE develop 1 ticket(s) session bc2ff2df: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-29T20:57:27Z) observed USD 2.15 (harvest-usage.sh over 1 session id(s) @ 2026-11-29T20:57:27Z)
GATE develop 1 ticket(s) session 0b9f9124: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-29T20:57:27Z) observed USD 2.54 (harvest-usage.sh over 1 session id(s) @ 2026-11-29T20:57:27Z)
GATE develop 1 ticket(s) session a89f311d: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-29T20:57:27Z) observed USD 2.15 (harvest-usage.sh over 1 session id(s) @ 2026-11-29T20:57:27Z)
RATIO verify_usd_per_ticket unbatched session f5e326c1 = 1.58
  numerator USD 1.58 (harvest-usage.sh over 1 session id(s) @ 2026-11-29T20:57:27Z)
  denominator 1 ticket(s) (run-20261129T153938Z.jsonl outcome events @ 2026-11-29T20:57:27Z)
RATIO verify_usd_per_ticket unbatched session 67a99812 = 1.76
  numerator USD 1.76 (harvest-usage.sh over 1 session id(s) @ 2026-11-29T20:57:27Z)
  denominator 1 ticket(s) (run-20261129T153938Z.jsonl outcome events @ 2026-11-29T20:57:27Z)
RATIO verify_usd_per_ticket unbatched session 0be85248 = 1.31
  numerator USD 1.31 (harvest-usage.sh over 1 session id(s) @ 2026-11-29T20:57:27Z)
  denominator 1 ticket(s) (run-20261129T153938Z.jsonl outcome events @ 2026-11-29T20:57:27Z)
RATIO verify_usd_per_ticket unbatched session 5988bbf6 = 1.23
  numerator USD 1.23 (harvest-usage.sh over 1 session id(s) @ 2026-11-29T20:57:27Z)
  denominator 1 ticket(s) (run-20261129T153938Z.jsonl outcome events @ 2026-11-29T20:57:27Z)
RATIO verify_usd_per_ticket unbatched session 26a46c15 = 1.07
  numerator USD 1.07 (harvest-usage.sh over 1 session id(s) @ 2026-11-29T20:57:27Z)
  denominator 1 ticket(s) (run-20261129T153938Z.jsonl outcome events @ 2026-11-29T20:57:27Z)
RATIO verify_usd_per_ticket unbatched session eacdc47d = 1.08
  numerator USD 1.08 (harvest-usage.sh over 1 session id(s) @ 2026-11-29T20:57:27Z)
  denominator 1 ticket(s) (run-20261129T153938Z.jsonl outcome events @ 2026-11-29T20:57:27Z)
RATIO verify_usd_per_ticket unbatched session 34a10935 = 1.30
  numerator USD 1.30 (harvest-usage.sh over 1 session id(s) @ 2026-11-29T20:57:27Z)
  denominator 1 ticket(s) (run-20261129T153938Z.jsonl outcome events @ 2026-11-29T20:57:27Z)
FINDINGS parked 9 (run-20261129T153938Z.jsonl outcome events @ 2026-11-29T20:57:27Z)
RETRO consumed 0 produced 0 (run-20261129T153938Z.jsonl outcome events @ 2026-11-29T20:57:27Z)

## sprint run-20261130T062412Z -- ended 2026-11-30T08:25:48Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 2 | 7 | confirmed scope @ 2026-11-30T08:25:48Z |
| wall_clock_min | 354 | 121 | LEDGER.md 17 recorded sprint(s) over 89 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-11-30T06:29:22Z, actual from run-20261130T062412Z.jsonl event timestamps |
| tokens | 17172150 | 21463136 | LEDGER.md 17 recorded sprint(s) over 89 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-11-30T06:29:22Z |
| usd | 11.32 | 11.34 | LEDGER.md 17 recorded sprint(s) over 89 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-11-30T06:29:22Z |
| tail_tokens | no prior | 5830234 | harvest-usage.sh over 3 session id(s) @ 2026-11-30T08:25:48Z |
| tail_usd | no prior | 4.26 | harvest-usage.sh over 3 session id(s) @ 2026-11-30T08:25:48Z |

| Window | Stage | Elapsed min | Context tokens | USD | Effort |
|---|---|---|---|---|---|
| e7f5bd9e | queue | 2.3 | 1056402 | 1.17 | unrecorded |
| f53326fc | design | 1.4 | 492605 | 0.55 | unrecorded |
| bec92baf | develop | 0.0 | 56326 | 0.27 | unrecorded |
| beb5d52a | develop | 23.4 | 9482153 | 3.73 | unrecorded |
| f09a38fd | verify | 12.8 | 2966642 | 1.78 | unrecorded |
| 6440f538 | design | 2.4 | 1196088 | 0.85 | unrecorded |
| c229fca5 | develop | 22.7 | 5438920 | 2.86 | unrecorded |
| f8f80ed5 | verify | 25.4 | 1830402 | 1.31 | unrecorded |
| b1594e39 | retro | 8.6 | 2085704 | 1.37 | unrecorded |
| 62233437 | queue | 4.1 | 2688128 | 1.72 | unrecorded |
| total | 10 window(s) | 103.1 | 27293370 | 15.61 | |
| average | per window | 10.3 | 2729337 | 1.56 | |
WINDOWS elapsed is first to last turn per transcript and excludes start-up (harvest-usage.sh --by-session over 10 session id(s) @ 2026-11-30T08:25:48Z)
CLOSED 0252 0240 0257 (run-20261130T062412Z.jsonl outcome events @ 2026-11-30T08:25:48Z)
TICKET 0252 verdict pass title Make ./next --drive --scope step over out-of-scope develop and verify rows as it does design rows (run-20261130T062412Z.jsonl outcome events, DONE.md @ 2026-11-30T08:25:48Z)
TICKET 0240 verdict pass title outside the ledger character set, read DONE.md (run-20261130T062412Z.jsonl outcome events, DONE.md @ 2026-11-30T08:25:48Z)
TICKET 0257 verdict pass title Stop the shared-branch rule from forcing unpushed work or gated main pushes on feature-branch sessions (run-20261130T062412Z.jsonl outcome events, DONE.md @ 2026-11-30T08:25:48Z)
PER_TICKET whole-run USD 5.20, develop-and-verify USD 3.32 over 3 closed ticket(s), beside MEASUREMENT.md whole-run USD 5.71, develop-and-verify USD 4.23 as at 2026-08-30 (harvest-usage.sh over 10 session id(s), run-20261130T062412Z.jsonl outcome events, MEASUREMENT.md read @ 2026-11-30T08:25:48Z)

GATE develop 2 ticket(s) session bec92baf: predicted USD 10.08 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-30T08:25:48Z) observed USD 0.27 (harvest-usage.sh over 1 session id(s) @ 2026-11-30T08:25:48Z)
GATE develop 2 ticket(s) session beb5d52a: predicted USD 10.08 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-30T08:25:48Z) observed USD 3.73 (harvest-usage.sh over 1 session id(s) @ 2026-11-30T08:25:48Z)
GATE develop 1 ticket(s) session c229fca5: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-11-30T08:25:48Z) observed USD 2.86 (harvest-usage.sh over 1 session id(s) @ 2026-11-30T08:25:48Z)
RATIO verify_usd_per_ticket batched session f09a38fd = 0.89
  numerator USD 1.78 (harvest-usage.sh over 1 session id(s) @ 2026-11-30T08:25:48Z)
  denominator 2 ticket(s) (run-20261130T062412Z.jsonl outcome events @ 2026-11-30T08:25:48Z)
RATIO verify_usd_per_ticket unbatched session f8f80ed5 = 1.31
  numerator USD 1.31 (harvest-usage.sh over 1 session id(s) @ 2026-11-30T08:25:48Z)
  denominator 1 ticket(s) (run-20261130T062412Z.jsonl outcome events @ 2026-11-30T08:25:48Z)
DESIGN 0257 session f53326fc sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-11-30T08:25:48Z) observed USD 0.55 (harvest-usage.sh over 1 session id(s) @ 2026-11-30T08:25:48Z)
DESIGN 0257 session 6440f538 sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-11-30T08:25:48Z) observed USD 0.85 (harvest-usage.sh over 1 session id(s) @ 2026-11-30T08:25:48Z)
FINDINGS parked 8 (run-20261130T062412Z.jsonl outcome events @ 2026-11-30T08:25:48Z)
RETRO consumed 0 produced 0 (run-20261130T062412Z.jsonl outcome events @ 2026-11-30T08:25:48Z)

## sprint run-20261201T152824Z -- ended 2026-12-01T17:24:49Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 3 | 3 | confirmed scope @ 2026-12-01T17:24:49Z |
| wall_clock_min | 493 | 116 | LEDGER.md 18 recorded sprint(s) over 96 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-01T15:32:59Z, actual from run-20261201T152824Z.jsonl event timestamps |
| tokens | 24212650 | 24070456 | LEDGER.md 18 recorded sprint(s) over 96 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-01T15:32:59Z |
| usd | 15.79 | 14.23 | LEDGER.md 18 recorded sprint(s) over 96 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-01T15:32:59Z |
| tail_tokens | no prior | 757806 | harvest-usage.sh over 1 session id(s) @ 2026-12-01T17:24:49Z |
| tail_usd | no prior | 0.66 | harvest-usage.sh over 1 session id(s) @ 2026-12-01T17:24:49Z |

| Window | Stage | Elapsed min | Context tokens | USD | Effort |
|---|---|---|---|---|---|
| f05a0123 | develop | 21.3 | 8532979 | 4.41 | unrecorded |
| 1f703fe1 | verify | 14.6 | 1802307 | 1.23 | unrecorded |
| 1ee34474 | develop | 0.4 | 519569 | 0.49 | unrecorded |
| 7d02404f | design | 1.2 | 900421 | 0.69 | unrecorded |
| 591ce8b6 | develop | 10.4 | 3470382 | 1.86 | unrecorded |
| 852b7423 | verify | 10.4 | 1341123 | 0.93 | unrecorded |
| 56615f4b | design | 2.3 | 1440700 | 1.03 | unrecorded |
| 719bb9c6 | queue | 1.0 | 757806 | 0.66 | unrecorded |
| a33e03ea | verify | 10.7 | 1336157 | 0.94 | unrecorded |
| c263b614 | develop | 13.4 | 3125076 | 1.57 | unrecorded |
| adc4f283 | verify | 13.6 | 1601742 | 1.07 | unrecorded |
| total | 11 window(s) | 99.3 | 24828262 | 14.88 | |
| average | per window | 9.0 | 2257114 | 1.35 | |
WINDOWS elapsed is first to last turn per transcript and excludes start-up (harvest-usage.sh --by-session over 11 session id(s) @ 2026-12-01T17:24:49Z)
CLOSED 0258 0259 0256 (run-20261201T152824Z.jsonl outcome events @ 2026-12-01T17:24:49Z)
TICKET 0258 verdict pass title outside the ledger character set, read DONE.md (run-20261201T152824Z.jsonl outcome events, DONE.md @ 2026-12-01T17:24:49Z)
TICKET 0259 verdict pass title outside the ledger character set, read DONE.md (run-20261201T152824Z.jsonl outcome events, DONE.md @ 2026-12-01T17:24:49Z)
TICKET 0256 verdict pass title Split a child into sibling children under the same parent, never a grandchild, and let a sprint route to queue to do it (run-20261201T152824Z.jsonl outcome events, DONE.md @ 2026-12-01T17:24:49Z)
PER_TICKET whole-run USD 4.96, develop-and-verify USD 4.17 over 3 closed ticket(s), beside MEASUREMENT.md whole-run USD 5.71, develop-and-verify USD 4.23 as at 2026-08-30 (harvest-usage.sh over 11 session id(s), run-20261201T152824Z.jsonl outcome events, MEASUREMENT.md read @ 2026-12-01T17:24:49Z)

GATE develop 1 ticket(s) session f05a0123: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-12-01T17:24:49Z) observed USD 4.41 (harvest-usage.sh over 1 session id(s) @ 2026-12-01T17:24:49Z)
GATE develop 1 ticket(s) session 1ee34474: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-12-01T17:24:49Z) observed USD 0.49 (harvest-usage.sh over 1 session id(s) @ 2026-12-01T17:24:49Z)
GATE develop 2 ticket(s) session 591ce8b6: predicted USD 10.08 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-12-01T17:24:49Z) observed USD 1.86 (harvest-usage.sh over 1 session id(s) @ 2026-12-01T17:24:49Z)
GATE develop 1 ticket(s) session c263b614: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-12-01T17:24:49Z) observed USD 1.57 (harvest-usage.sh over 1 session id(s) @ 2026-12-01T17:24:49Z)
RATIO verify_usd_per_ticket unbatched session 1f703fe1 = 1.23
  numerator USD 1.23 (harvest-usage.sh over 1 session id(s) @ 2026-12-01T17:24:49Z)
  denominator 1 ticket(s) (run-20261201T152824Z.jsonl outcome events @ 2026-12-01T17:24:49Z)
RATIO verify_usd_per_ticket batched session 852b7423 = 0.47
  numerator USD 0.93 (harvest-usage.sh over 1 session id(s) @ 2026-12-01T17:24:49Z)
  denominator 2 ticket(s) (run-20261201T152824Z.jsonl outcome events @ 2026-12-01T17:24:49Z)
RATIO verify_usd_per_ticket unbatched session a33e03ea = 0.94
  numerator USD 0.94 (harvest-usage.sh over 1 session id(s) @ 2026-12-01T17:24:49Z)
  denominator 1 ticket(s) (run-20261201T152824Z.jsonl outcome events @ 2026-12-01T17:24:49Z)
RATIO verify_usd_per_ticket unbatched session adc4f283 = 1.07
  numerator USD 1.07 (harvest-usage.sh over 1 session id(s) @ 2026-12-01T17:24:49Z)
  denominator 1 ticket(s) (run-20261201T152824Z.jsonl outcome events @ 2026-12-01T17:24:49Z)
DESIGN 0256 session 7d02404f sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-12-01T17:24:49Z) observed USD 0.69 (harvest-usage.sh over 1 session id(s) @ 2026-12-01T17:24:49Z)
DESIGN 0256 session 56615f4b sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-12-01T17:24:49Z) observed USD 1.03 (harvest-usage.sh over 1 session id(s) @ 2026-12-01T17:24:49Z)
FINDINGS parked 2 (run-20261201T152824Z.jsonl outcome events @ 2026-12-01T17:24:49Z)

## sprint run-20261201T175555Z -- ended 2026-12-01T19:17:46Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 3 | 4 | confirmed scope @ 2026-12-01T19:17:46Z |
| wall_clock_min | 481 | 82 | LEDGER.md 19 recorded sprint(s) over 99 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-01T18:01:34Z, actual from run-20261201T175555Z.jsonl event timestamps |
| tokens | 24207181 | 8549026 | LEDGER.md 19 recorded sprint(s) over 99 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-01T18:01:34Z |
| usd | 15.73 | 4.77 | LEDGER.md 19 recorded sprint(s) over 99 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-01T18:01:34Z |
| tail_tokens | no prior | 1122039 | harvest-usage.sh over 2 session id(s) @ 2026-12-01T19:17:46Z |
| tail_usd | no prior | 1.08 | harvest-usage.sh over 2 session id(s) @ 2026-12-01T19:17:46Z |

| Window | Stage | Elapsed min | Context tokens | USD | Effort |
|---|---|---|---|---|---|
| 2674719a | develop | 23.7 | 3688196 | 1.69 | medium |
| a1e8cdf3 | verify | 12.2 | 2457313 | 1.53 | medium |
| dc86aa62 | develop | 6.7 | 1168806 | 0.74 | medium |
| e4a5f3c4 | verify | 12.0 | 1234711 | 0.80 | medium |
| 0491c635 | retro | 1.2 | 828513 | 0.68 | medium |
| 6703ca35 | queue | 0.3 | 293526 | 0.40 | medium |
| total | 6 window(s) | 56.1 | 9671065 | 5.84 | |
| average | per window | 9.3 | 1611844 | 0.97 | |
WINDOWS elapsed is first to last turn per transcript and excludes start-up (harvest-usage.sh --by-session over 6 session id(s) @ 2026-12-01T19:17:46Z)
CLOSED 0262 0263 0261 (run-20261201T175555Z.jsonl outcome events @ 2026-12-01T19:17:46Z)
TICKET 0262 verdict pass title Settle a gap class in the verify round that first finds it, not one sample per round (run-20261201T175555Z.jsonl outcome events, DONE.md @ 2026-12-01T19:17:46Z)
TICKET 0263 verdict pass title Assign each acceptance criterion only to a slice and a stage that can discharge it (run-20261201T175555Z.jsonl outcome events, DONE.md @ 2026-12-01T19:17:46Z)
TICKET 0261 verdict pass title outside the ledger character set, read DONE.md (run-20261201T175555Z.jsonl outcome events, DONE.md @ 2026-12-01T19:17:46Z)
PER_TICKET whole-run USD 1.95, develop-and-verify USD 1.59 over 3 closed ticket(s), beside MEASUREMENT.md whole-run USD 5.71, develop-and-verify USD 4.23 as at 2026-08-30 (harvest-usage.sh over 6 session id(s), run-20261201T175555Z.jsonl outcome events, MEASUREMENT.md read @ 2026-12-01T19:17:46Z)

GATE develop 3 ticket(s) session 2674719a: predicted USD 14.11 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-12-01T19:17:46Z) observed USD 1.69 (harvest-usage.sh over 1 session id(s) @ 2026-12-01T19:17:46Z)
GATE develop 1 ticket(s) session dc86aa62: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-12-01T19:17:46Z) observed USD 0.74 (harvest-usage.sh over 1 session id(s) @ 2026-12-01T19:17:46Z)
RATIO verify_usd_per_ticket batched session a1e8cdf3 = 0.51
  numerator USD 1.53 (harvest-usage.sh over 1 session id(s) @ 2026-12-01T19:17:46Z)
  denominator 3 ticket(s) (run-20261201T175555Z.jsonl outcome events @ 2026-12-01T19:17:46Z)
RATIO verify_usd_per_ticket unbatched session e4a5f3c4 = 0.80
  numerator USD 0.80 (harvest-usage.sh over 1 session id(s) @ 2026-12-01T19:17:46Z)
  denominator 1 ticket(s) (run-20261201T175555Z.jsonl outcome events @ 2026-12-01T19:17:46Z)
FINDINGS parked 3 (run-20261201T175555Z.jsonl outcome events @ 2026-12-01T19:17:46Z)
RETRO consumed 0 produced 0 (run-20261201T175555Z.jsonl outcome events @ 2026-12-01T19:17:46Z)

## sprint run-20261202T003646Z -- ended 2026-12-02T02:28:29Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 2 | 3 | confirmed scope @ 2026-12-02T02:28:37Z |
| active_min | no prior | 112 | LEDGER.md 20 recorded sprint(s) over 103 ticket(s), 1 excluded (no ticket count), 6 predate the tail split; wall_clock estimate taken as elapsed, actual from run-20261202T003646Z.jsonl event timestamps |
| elapsed_min | 309 | 112 | LEDGER.md 20 recorded sprint(s) over 103 ticket(s), 1 excluded (no ticket count), 6 predate the tail split; wall_clock estimate taken as elapsed, actual from run-20261202T003646Z.jsonl event timestamps |
| interruptions | no prior | 0 | LEDGER.md 20 recorded sprint(s) over 103 ticket(s), 1 excluded (no ticket count), 6 predate the tail split; wall_clock estimate taken as elapsed, actual from run-20261202T003646Z.jsonl event timestamps |
| tokens | 15559408 | 13140214 | LEDGER.md 20 recorded sprint(s) over 103 ticket(s), 1 excluded (no ticket count), 6 predate the tail split; wall_clock estimate taken as elapsed |
| usd | 10.07 | 8.46 | LEDGER.md 20 recorded sprint(s) over 103 ticket(s), 1 excluded (no ticket count), 6 predate the tail split; wall_clock estimate taken as elapsed |
| tail_tokens | no prior | 439722 | harvest-usage.sh over 1 session id(s) @ 2026-12-02T02:28:37Z |
| tail_usd | no prior | 0.48 | harvest-usage.sh over 1 session id(s) @ 2026-12-02T02:28:37Z |

| Window | Stage | Elapsed min | Context tokens | USD | Effort |
|---|---|---|---|---|---|
| 8fa4725a | design | 2.0 | 1012478 | 1.01 | medium |
| 0c1c9462 | develop | 18.2 | 6703278 | 3.42 | medium |
| cc1f0c6b | queue | 0.5 | 439722 | 0.48 | medium |
| 1ca646fc | verify | 11.7 | 1085355 | 0.94 | medium |
| 8337af66 | develop | 5.6 | 1433013 | 0.88 | medium |
| a1b7652f | verify | 10.9 | 960320 | 0.73 | medium |
| 2d8fac0b | develop | 5.2 | 712781 | 0.57 | medium |
| 7246ccc8 | verify | 12.3 | 1232989 | 0.91 | medium |
| total | 8 window(s) | 66.4 | 13579936 | 8.94 | |
| average | per window | 8.3 | 1697492 | 1.12 | |
WINDOWS elapsed is first to last turn per transcript and excludes start-up (harvest-usage.sh --by-session over 8 session id(s) @ 2026-12-02T02:28:37Z)
CLOSED 0265 0253 (run-20261202T003646Z.jsonl outcome events @ 2026-12-02T02:28:37Z)
TICKET 0265 verdict pass title outside the ledger character set, read DONE.md (run-20261202T003646Z.jsonl outcome events, DONE.md @ 2026-12-02T02:28:37Z)
TICKET 0253 verdict pass title Record active and elapsed time and interruptions in the sprint ledger, and estimate them (run-20261202T003646Z.jsonl outcome events, DONE.md @ 2026-12-02T02:28:37Z)
PER_TICKET whole-run USD 4.47, develop-and-verify USD 3.72 over 2 closed ticket(s), beside MEASUREMENT.md whole-run USD 5.71, develop-and-verify USD 4.23 as at 2026-08-30 (harvest-usage.sh over 8 session id(s), run-20261202T003646Z.jsonl outcome events, MEASUREMENT.md read @ 2026-12-02T02:28:37Z)

GATE develop 2 ticket(s) session 0c1c9462: predicted USD 10.08 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-12-02T02:28:37Z) observed USD 3.42 (harvest-usage.sh over 1 session id(s) @ 2026-12-02T02:28:37Z)
GATE develop 1 ticket(s) session 8337af66: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-12-02T02:28:37Z) observed USD 0.88 (harvest-usage.sh over 1 session id(s) @ 2026-12-02T02:28:37Z)
GATE develop 1 ticket(s) session 2d8fac0b: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-12-02T02:28:37Z) observed USD 0.57 (harvest-usage.sh over 1 session id(s) @ 2026-12-02T02:28:37Z)
RATIO verify_usd_per_ticket unbatched session 1ca646fc = 0.94
  numerator USD 0.94 (harvest-usage.sh over 1 session id(s) @ 2026-12-02T02:28:37Z)
  denominator 1 ticket(s) (run-20261202T003646Z.jsonl outcome events @ 2026-12-02T02:28:37Z)
RATIO verify_usd_per_ticket unbatched session a1b7652f = 0.73
  numerator USD 0.73 (harvest-usage.sh over 1 session id(s) @ 2026-12-02T02:28:37Z)
  denominator 1 ticket(s) (run-20261202T003646Z.jsonl outcome events @ 2026-12-02T02:28:37Z)
RATIO verify_usd_per_ticket unbatched session 7246ccc8 = 0.91
  numerator USD 0.91 (harvest-usage.sh over 1 session id(s) @ 2026-12-02T02:28:37Z)
  denominator 1 ticket(s) (run-20261202T003646Z.jsonl outcome events @ 2026-12-02T02:28:37Z)
DESIGN 0255 session 8fa4725a concurrent: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-12-02T02:28:37Z) observed USD 1.01 (harvest-usage.sh over 1 session id(s) @ 2026-12-02T02:28:37Z)
FINDINGS parked 3 (run-20261202T003646Z.jsonl outcome events @ 2026-12-02T02:28:37Z)

## sprint run-20261202T033918Z -- ended 2026-12-02T04:14:57Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 1 | 1 | confirmed scope @ 2026-12-02T04:15:06Z |
| active_min | 37 | 35 | LEDGER.md 21 recorded sprint(s) over 106 ticket(s), 1 excluded (no ticket count), 6 predate the tail split, actual from run-20261202T033918Z.jsonl event timestamps |
| elapsed_min | 151 | 35 | LEDGER.md 21 recorded sprint(s) over 106 ticket(s), 1 excluded (no ticket count), 6 predate the tail split, actual from run-20261202T033918Z.jsonl event timestamps |
| interruptions | 0 | 0 | LEDGER.md 21 recorded sprint(s) over 106 ticket(s), 1 excluded (no ticket count), 6 predate the tail split, actual from run-20261202T033918Z.jsonl event timestamps |
| tokens | 7659717 | 6991958 | LEDGER.md 21 recorded sprint(s) over 106 ticket(s), 1 excluded (no ticket count), 6 predate the tail split |
| usd | 4.69 | 3.90 | LEDGER.md 21 recorded sprint(s) over 106 ticket(s), 1 excluded (no ticket count), 6 predate the tail split |
| tail_tokens | no prior | 0 | harvest-usage.sh over 0 session id(s) @ 2026-12-02T04:15:06Z |
| tail_usd | no prior | 0.00 | harvest-usage.sh over 0 session id(s) @ 2026-12-02T04:15:06Z |

| Window | Stage | Elapsed min | Context tokens | USD | Effort |
|---|---|---|---|---|---|
| e64f6356 | develop | 12.3 | 5878695 | 2.98 | medium |
| 062f611c | verify | 14.1 | 1113263 | 0.92 | medium |
| total | 2 window(s) | 26.4 | 6991958 | 3.90 | |
| average | per window | 13.2 | 3495979 | 1.95 | |
WINDOWS elapsed is first to last turn per transcript and excludes start-up (harvest-usage.sh --by-session over 2 session id(s) @ 2026-12-02T04:15:06Z)
CLOSED 0254 (run-20261202T033918Z.jsonl outcome events @ 2026-12-02T04:15:06Z)
TICKET 0254 verdict pass title Price Sonnet 5.5 and Haiku 5.5 turns in the harvest, Haiku at its long-prompt rate above 100K (run-20261202T033918Z.jsonl outcome events, DONE.md @ 2026-12-02T04:15:06Z)
PER_TICKET whole-run USD 3.90, develop-and-verify USD 3.90 over 1 closed ticket(s), beside MEASUREMENT.md whole-run USD 5.71, develop-and-verify USD 4.23 as at 2026-08-30 (harvest-usage.sh over 2 session id(s), run-20261202T033918Z.jsonl outcome events, MEASUREMENT.md read @ 2026-12-02T04:15:06Z)

GATE develop 1 ticket(s) session e64f6356: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-12-02T04:15:06Z) observed USD 2.98 (harvest-usage.sh over 1 session id(s) @ 2026-12-02T04:15:06Z)
RATIO verify_usd_per_ticket unbatched session 062f611c = 0.92
  numerator USD 0.92 (harvest-usage.sh over 1 session id(s) @ 2026-12-02T04:15:06Z)
  denominator 1 ticket(s) (run-20261202T033918Z.jsonl outcome events @ 2026-12-02T04:15:06Z)
FINDINGS parked 1 (run-20261202T033918Z.jsonl outcome events @ 2026-12-02T04:15:06Z)

## sprint run-20261210T152138Z -- ended 2026-12-10T17:08:22Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 2 | 2 | confirmed scope @ 2026-12-10T17:08:23Z |
| active_min | 74 | 107 | LEDGER.md 22 recorded sprint(s) over 107 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-10T15:21:57Z, actual from run-20261210T152138Z.jsonl event timestamps |
| elapsed_min | 299 | 107 | LEDGER.md 22 recorded sprint(s) over 107 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-10T15:21:57Z, actual from run-20261210T152138Z.jsonl event timestamps |
| interruptions | 0 | 0 | LEDGER.md 22 recorded sprint(s) over 107 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-10T15:21:57Z, actual from run-20261210T152138Z.jsonl event timestamps |
| tokens | 15303905 | 11216390 | LEDGER.md 22 recorded sprint(s) over 107 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-10T15:21:57Z |
| usd | 9.35 | 7.72 | LEDGER.md 22 recorded sprint(s) over 107 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-10T15:21:57Z |
| tail_tokens | no prior | 1898057 | harvest-usage.sh over 2 session id(s) @ 2026-12-10T17:08:23Z — partial: 1 unpriced turn(s) |
| tail_usd | no prior | 1.88 | harvest-usage.sh over 2 session id(s) @ 2026-12-10T17:08:23Z — partial: 1 unpriced turn(s) |

| Window | Stage | Elapsed min | Context tokens | USD | Effort |
|---|---|---|---|---|---|
| ee738814 | queue | 3.0 | 1247454 | 1.19 | medium |
| 59b3aab3 | verify | 0.5 | 476376 | 0.52 | medium |
| d9887a26 | design | 1.7 | 371637 | 0.60 | medium |
| bde17e8f | queue | 1.0 | 650603 | 0.69 | medium |
| 85f7cd76 | verify | 1.9 | 547855 | 0.78 | medium |
| 156e7359 | design | 0.6 | 296957 | 0.44 | medium |
| 47a131ab | develop | 22.1 | 6497366 | 3.17 | medium |
| adf1310f | verify | 7.3 | 628539 | 0.75 | medium |
| fb85b462 | verify | 10.5 | 2397660 | 1.45 | medium |
| total | 9 window(s) | 48.6 | 13114447 | 9.59 | |
| average | per window | 5.4 | 1457160 | 1.07 | |
WINDOWS elapsed is first to last turn per transcript and excludes start-up (harvest-usage.sh --by-session over 9 session id(s) @ 2026-12-10T17:08:23Z)
CLOSED 0255 0266 (run-20261210T152138Z.jsonl outcome events @ 2026-12-10T17:08:23Z)
TICKET 0255 verdict pass title Decide suite-check dedup and which per-agent overhead a sprint may absorb (run-20261210T152138Z.jsonl outcome events, DONE.md @ 2026-12-10T17:08:23Z)
TICKET 0266 verdict pass title Make the sprint supervisor judge each stage against time and spend estimates instead of killing it at fixed limits (run-20261210T152138Z.jsonl outcome events, DONE.md @ 2026-12-10T17:08:23Z)
PER_TICKET whole-run USD 4.80, develop-and-verify USD 3.33 over 2 closed ticket(s), beside MEASUREMENT.md whole-run USD 5.71, develop-and-verify USD 4.23 as at 2026-08-30 (harvest-usage.sh over 9 session id(s), run-20261210T152138Z.jsonl outcome events, MEASUREMENT.md read @ 2026-12-10T17:08:23Z)

GATE develop 1 ticket(s) session 47a131ab: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-12-10T17:08:23Z) observed USD 3.17 (harvest-usage.sh over 1 session id(s) @ 2026-12-10T17:08:23Z)
RATIO verify_usd_per_ticket unbatched session 59b3aab3 = 0.52
  numerator USD 0.52 (harvest-usage.sh over 1 session id(s) @ 2026-12-10T17:08:23Z)
  denominator 1 ticket(s) (run-20261210T152138Z.jsonl outcome events @ 2026-12-10T17:08:23Z)
RATIO verify_usd_per_ticket unbatched session 85f7cd76 = 0.78
  numerator USD 0.78 (harvest-usage.sh over 1 session id(s) @ 2026-12-10T17:08:23Z)
  denominator 1 ticket(s) (run-20261210T152138Z.jsonl outcome events @ 2026-12-10T17:08:23Z)
RATIO verify_usd_per_ticket unbatched session adf1310f = 0.75
  numerator USD 0.75 (harvest-usage.sh over 1 session id(s) @ 2026-12-10T17:08:23Z)
  denominator 1 ticket(s) (run-20261210T152138Z.jsonl outcome events @ 2026-12-10T17:08:23Z)
RATIO verify_usd_per_ticket unbatched session fb85b462 = 1.45
  numerator USD 1.45 (harvest-usage.sh over 1 session id(s) @ 2026-12-10T17:08:23Z)
  denominator 1 ticket(s) (run-20261210T152138Z.jsonl outcome events @ 2026-12-10T17:08:23Z)
DESIGN 0266 session d9887a26 sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-12-10T17:08:23Z) observed USD 0.60 (harvest-usage.sh over 1 session id(s) @ 2026-12-10T17:08:23Z)
DESIGN 0255 session 156e7359 concurrent: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-12-10T17:08:23Z) observed USD 0.44 (harvest-usage.sh over 1 session id(s) @ 2026-12-10T17:08:23Z)
FINDINGS parked 2 (run-20261210T152138Z.jsonl outcome events @ 2026-12-10T17:08:23Z)

## sprint run-20261211T030439Z -- ended 2026-12-11T07:03:39Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 7 | 8 | confirmed scope @ 2026-12-11T07:03:39Z |
| active_min | 296 | 239 | LEDGER.md 23 recorded sprint(s) over 109 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-11T03:10:07Z, actual from run-20261211T030439Z.jsonl event timestamps |
| elapsed_min | 1034 | 239 | LEDGER.md 23 recorded sprint(s) over 109 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-11T03:10:07Z, actual from run-20261211T030439Z.jsonl event timestamps |
| interruptions | 0 | 0 | LEDGER.md 23 recorded sprint(s) over 109 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-11T03:10:07Z, actual from run-20261211T030439Z.jsonl event timestamps |
| tokens | 53238523 | 25493160 | LEDGER.md 23 recorded sprint(s) over 109 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-11T03:10:07Z |
| usd | 32.60 | 16.11 | LEDGER.md 23 recorded sprint(s) over 109 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-11T03:10:07Z |
| tail_tokens | no prior | 707740 | harvest-usage.sh over 1 session id(s) @ 2026-12-11T07:03:39Z |
| tail_usd | no prior | 0.62 | harvest-usage.sh over 1 session id(s) @ 2026-12-11T07:03:39Z |

| Window | Stage | Elapsed min | Context tokens | USD | Effort |
|---|---|---|---|---|---|
| ff99c434 | design | 1.5 | 442212 | 0.66 | medium |
| 48620f5c | design | 1.4 | 588140 | 0.62 | medium |
| 23e66d47 | design | 1.4 | 855843 | 0.71 | medium |
| 001f4ee9 | design | 1.1 | 426500 | 0.51 | medium |
| 7e84f7fa | develop | 53.5 | 10262867 | 4.49 | medium |
| 5940fd3a | verify | 23.3 | 3618534 | 2.04 | medium |
| 846f8b1a | develop | 5.8 | 657448 | 0.61 | medium |
| f843493e | verify | 13.1 | 824867 | 0.71 | medium |
| 35c7b77c | develop | 20.1 | 3000796 | 1.87 | medium |
| 80202bdc | verify | 17.1 | 1051258 | 0.91 | medium |
| 599d78e6 | develop | 10.1 | 1248810 | 0.90 | medium |
| 688a919b | verify | 13.0 | 801767 | 0.71 | medium |
| b3e0ee1b | develop | 6.2 | 1011507 | 0.73 | medium |
| a653a965 | verify | 17.0 | 702611 | 0.66 | medium |
| 6f5998bb | retro | 6.7 | 707740 | 0.62 | medium |
| total | 15 window(s) | 191.3 | 26200900 | 16.75 | |
| average | per window | 12.8 | 1746726 | 1.12 | |
WINDOWS elapsed is first to last turn per transcript and excludes start-up (harvest-usage.sh --by-session over 15 session id(s) @ 2026-12-11T07:03:39Z)
CLOSED 0268 0270 0271 0267 0269 0272 0273 (run-20261211T030439Z.jsonl outcome events @ 2026-12-11T07:03:39Z)
TICKET 0268 verdict pass title outside the ledger character set, read DONE.md (run-20261211T030439Z.jsonl outcome events, DONE.md @ 2026-12-11T07:03:39Z)
TICKET 0270 verdict pass title Decide where a close_by: develop guard citation lives so it leaves ac_digest alone (run-20261211T030439Z.jsonl outcome events, DONE.md @ 2026-12-11T07:03:39Z)
TICKET 0271 verdict pass title outside the ledger character set, read DONE.md (run-20261211T030439Z.jsonl outcome events, DONE.md @ 2026-12-11T07:03:39Z)
TICKET 0267 verdict pass title Decide how a sprint closes a device AC it cannot deploy, observe whole, or reach production for (run-20261211T030439Z.jsonl outcome events, DONE.md @ 2026-12-11T07:03:39Z)
TICKET 0269 verdict pass title Let a session widen touches: on the row it holds, with annotated paths kept whole (run-20261211T030439Z.jsonl outcome events, DONE.md @ 2026-12-11T07:03:39Z)
TICKET 0272 verdict pass title outside the ledger character set, read DONE.md (run-20261211T030439Z.jsonl outcome events, DONE.md @ 2026-12-11T07:03:39Z)
TICKET 0273 verdict pass title Decide how an unattended design session treats an external fact it cannot check (run-20261211T030439Z.jsonl outcome events, DONE.md @ 2026-12-11T07:03:39Z)
PER_TICKET whole-run USD 2.39, develop-and-verify USD 1.95 over 7 closed ticket(s), beside MEASUREMENT.md whole-run USD 5.71, develop-and-verify USD 4.23 as at 2026-08-30 (harvest-usage.sh over 15 session id(s), run-20261211T030439Z.jsonl outcome events, MEASUREMENT.md read @ 2026-12-11T07:03:39Z)

GATE develop 4 ticket(s) session 7e84f7fa: predicted USD 18.14 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-12-11T07:03:39Z) observed USD 4.49 (harvest-usage.sh over 1 session id(s) @ 2026-12-11T07:03:39Z)
GATE develop 1 ticket(s) session 846f8b1a: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-12-11T07:03:39Z) observed USD 0.61 (harvest-usage.sh over 1 session id(s) @ 2026-12-11T07:03:39Z)
GATE develop 1 ticket(s) session 35c7b77c: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-12-11T07:03:39Z) observed USD 1.87 (harvest-usage.sh over 1 session id(s) @ 2026-12-11T07:03:39Z)
GATE develop 1 ticket(s) session 599d78e6: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-12-11T07:03:39Z) observed USD 0.90 (harvest-usage.sh over 1 session id(s) @ 2026-12-11T07:03:39Z)
GATE develop 1 ticket(s) session b3e0ee1b: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-12-11T07:03:39Z) observed USD 0.73 (harvest-usage.sh over 1 session id(s) @ 2026-12-11T07:03:39Z)
RATIO verify_usd_per_ticket batched session 5940fd3a = 0.51
  numerator USD 2.04 (harvest-usage.sh over 1 session id(s) @ 2026-12-11T07:03:39Z)
  denominator 4 ticket(s) (run-20261211T030439Z.jsonl outcome events @ 2026-12-11T07:03:39Z)
RATIO verify_usd_per_ticket unbatched session f843493e = 0.71
  numerator USD 0.71 (harvest-usage.sh over 1 session id(s) @ 2026-12-11T07:03:39Z)
  denominator 1 ticket(s) (run-20261211T030439Z.jsonl outcome events @ 2026-12-11T07:03:39Z)
RATIO verify_usd_per_ticket unbatched session 80202bdc = 0.91
  numerator USD 0.91 (harvest-usage.sh over 1 session id(s) @ 2026-12-11T07:03:39Z)
  denominator 1 ticket(s) (run-20261211T030439Z.jsonl outcome events @ 2026-12-11T07:03:39Z)
RATIO verify_usd_per_ticket unbatched session 688a919b = 0.71
  numerator USD 0.71 (harvest-usage.sh over 1 session id(s) @ 2026-12-11T07:03:39Z)
  denominator 1 ticket(s) (run-20261211T030439Z.jsonl outcome events @ 2026-12-11T07:03:39Z)
RATIO verify_usd_per_ticket unbatched session a653a965 = 0.66
  numerator USD 0.66 (harvest-usage.sh over 1 session id(s) @ 2026-12-11T07:03:39Z)
  denominator 1 ticket(s) (run-20261211T030439Z.jsonl outcome events @ 2026-12-11T07:03:39Z)
DESIGN 0267 session ff99c434 sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-12-11T07:03:39Z) observed USD 0.66 (harvest-usage.sh over 1 session id(s) @ 2026-12-11T07:03:39Z)
DESIGN 0270 session 48620f5c sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-12-11T07:03:39Z) observed USD 0.62 (harvest-usage.sh over 1 session id(s) @ 2026-12-11T07:03:39Z)
DESIGN 0271 session 23e66d47 sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-12-11T07:03:39Z) observed USD 0.71 (harvest-usage.sh over 1 session id(s) @ 2026-12-11T07:03:39Z)
DESIGN 0273 session 001f4ee9 sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-12-11T07:03:39Z) observed USD 0.51 (harvest-usage.sh over 1 session id(s) @ 2026-12-11T07:03:39Z)
FINDINGS parked 4 (run-20261211T030439Z.jsonl outcome events @ 2026-12-11T07:03:39Z)
RETRO consumed 0 produced 0 (run-20261211T030439Z.jsonl outcome events @ 2026-12-11T07:03:39Z)

## sprint run-20261213T182210Z -- ended 2026-12-13T19:56:52Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 1 | 8 | confirmed scope @ 2026-12-13T19:56:56Z |
| active_min | 35 | 95 | LEDGER.md 24 recorded sprint(s) over 117 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-13T18:28:20Z, actual from run-20261213T182210Z.jsonl event timestamps |
| elapsed_min | 139 | 95 | LEDGER.md 24 recorded sprint(s) over 117 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-13T18:28:20Z, actual from run-20261213T182210Z.jsonl event timestamps |
| interruptions | 0 | 0 | LEDGER.md 24 recorded sprint(s) over 117 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-13T18:28:20Z, actual from run-20261213T182210Z.jsonl event timestamps |
| tokens | 7237265 | 12255845 | LEDGER.md 24 recorded sprint(s) over 117 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-13T18:28:20Z |
| usd | 4.43 | 10.03 | LEDGER.md 24 recorded sprint(s) over 117 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-13T18:28:20Z |
| tail_tokens | no prior | 5424915 | harvest-usage.sh over 3 session id(s) @ 2026-12-13T19:56:56Z |
| tail_usd | no prior | 3.33 | harvest-usage.sh over 3 session id(s) @ 2026-12-13T19:56:56Z |

| Window | Stage | Elapsed min | Context tokens | USD | Effort |
|---|---|---|---|---|---|
| 9cf46cec | design | 1.3 | 686921 | 0.77 | medium |
| 9f3c91d8 | design | 1.9 | 1089641 | 0.85 | medium |
| 04611325 | design | 2.0 | 1345350 | 1.00 | medium |
| 932f283f | design | 2.9 | 1025427 | 1.08 | medium |
| 4259d4ba | design | 1.8 | 648407 | 0.74 | medium |
| f7dec9aa | design | 7.7 | 854117 | 0.84 | medium |
| 204ec9e3 | queue | 7.6 | 1828031 | 1.18 | medium |
| 4707f677 | design | 3.1 | 1350616 | 1.17 | medium |
| 81fe5ee7 | design | 3.6 | 690769 | 0.72 | medium |
| 46067a9f | develop | 12.4 | 2486019 | 1.53 | medium |
| b2861ab5 | verify | 21.4 | 2078578 | 1.32 | medium |
| 2396936b | retro | 9.9 | 3299045 | 1.73 | medium |
| 3df420fd | queue | 0.3 | 297839 | 0.41 | medium |
| total | 13 window(s) | 75.9 | 17680760 | 13.34 | |
| average | per window | 5.8 | 1360058 | 1.03 | |
WINDOWS elapsed is first to last turn per transcript and excludes start-up (harvest-usage.sh --by-session over 13 session id(s) @ 2026-12-13T19:56:56Z)
CLOSED 0260 (run-20261213T182210Z.jsonl outcome events @ 2026-12-13T19:56:56Z)
TICKET 0260 verdict pass title Let sprint-ledger record actuals when the run logged no estimate (run-20261213T182210Z.jsonl outcome events, DONE.md @ 2026-12-13T19:56:56Z)
PER_TICKET whole-run USD 13.36, develop-and-verify USD 2.85 over 1 closed ticket(s), beside MEASUREMENT.md whole-run USD 5.71, develop-and-verify USD 4.23 as at 2026-08-30 (harvest-usage.sh over 13 session id(s), run-20261213T182210Z.jsonl outcome events, MEASUREMENT.md read @ 2026-12-13T19:56:56Z)

GATE develop 1 ticket(s) session 46067a9f: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-12-13T19:56:56Z) observed USD 1.53 (harvest-usage.sh over 1 session id(s) @ 2026-12-13T19:56:56Z)
RATIO verify_usd_per_ticket unbatched session b2861ab5 = 1.32
  numerator USD 1.32 (harvest-usage.sh over 1 session id(s) @ 2026-12-13T19:56:56Z)
  denominator 1 ticket(s) (run-20261213T182210Z.jsonl outcome events @ 2026-12-13T19:56:56Z)
DESIGN 0260 session 9cf46cec sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-12-13T19:56:56Z) observed USD 0.77 (harvest-usage.sh over 1 session id(s) @ 2026-12-13T19:56:56Z)
DESIGN 0250 session 9f3c91d8 sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-12-13T19:56:56Z) observed USD 0.85 (harvest-usage.sh over 1 session id(s) @ 2026-12-13T19:56:56Z)
DESIGN 0251 session 04611325 sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-12-13T19:56:56Z) observed USD 1.00 (harvest-usage.sh over 1 session id(s) @ 2026-12-13T19:56:56Z)
DESIGN 0214 session 932f283f sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-12-13T19:56:56Z) observed USD 1.08 (harvest-usage.sh over 1 session id(s) @ 2026-12-13T19:56:56Z)
DESIGN 0069 session 4259d4ba sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-12-13T19:56:56Z) observed USD 0.74 (harvest-usage.sh over 1 session id(s) @ 2026-12-13T19:56:56Z)
DESIGN 0070 session f7dec9aa sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-12-13T19:56:56Z) observed USD 0.84 (harvest-usage.sh over 1 session id(s) @ 2026-12-13T19:56:56Z)
DESIGN 0138 session 4707f677 sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-12-13T19:56:56Z) observed USD 1.17 (harvest-usage.sh over 1 session id(s) @ 2026-12-13T19:56:56Z)
DESIGN 0264 session 81fe5ee7 sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-12-13T19:56:56Z) observed USD 0.72 (harvest-usage.sh over 1 session id(s) @ 2026-12-13T19:56:56Z)
FINDINGS parked 0 (run-20261213T182210Z.jsonl outcome events @ 2026-12-13T19:56:56Z)
RETRO consumed 0 produced 0 (run-20261213T182210Z.jsonl outcome events @ 2026-12-13T19:56:56Z)

## sprint run-20261213T205406Z -- ended 2026-12-13T21:22:34Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 1 | 1 | confirmed scope @ 2026-12-13T21:22:34Z |
| active_min | 27 | 28 | LEDGER.md 25 recorded sprint(s) over 125 ticket(s), 1 excluded (no ticket count), 6 predate the tail split, actual from run-20261213T205406Z.jsonl event timestamps |
| elapsed_min | 131 | 28 | LEDGER.md 25 recorded sprint(s) over 125 ticket(s), 1 excluded (no ticket count), 6 predate the tail split, actual from run-20261213T205406Z.jsonl event timestamps |
| interruptions | 0 | 0 | LEDGER.md 25 recorded sprint(s) over 125 ticket(s), 1 excluded (no ticket count), 6 predate the tail split, actual from run-20261213T205406Z.jsonl event timestamps |
| tokens | 6798397 | 4389721 | LEDGER.md 25 recorded sprint(s) over 125 ticket(s), 1 excluded (no ticket count), 6 predate the tail split |
| usd | 4.17 | 3.26 | LEDGER.md 25 recorded sprint(s) over 125 ticket(s), 1 excluded (no ticket count), 6 predate the tail split |
| tail_tokens | no prior | 0 | harvest-usage.sh over 0 session id(s) @ 2026-12-13T21:22:34Z |
| tail_usd | no prior | 0.00 | harvest-usage.sh over 0 session id(s) @ 2026-12-13T21:22:34Z |

| Window | Stage | Elapsed min | Context tokens | USD | Effort |
|---|---|---|---|---|---|
| 6aa570d1 | design | 2.4 | 1298646 | 1.16 | medium |
| 8b80669a | develop | 6.8 | 2343451 | 1.33 | medium |
| ad5dde22 | verify | 11.6 | 747624 | 0.78 | medium |
| total | 3 window(s) | 20.8 | 4389721 | 3.27 | |
| average | per window | 6.9 | 1463240 | 1.09 | |
WINDOWS elapsed is first to last turn per transcript and excludes start-up (harvest-usage.sh --by-session over 3 session id(s) @ 2026-12-13T21:22:34Z)
CLOSED 0275 (run-20261213T205406Z.jsonl outcome events @ 2026-12-13T21:22:34Z)
TICKET 0275 verdict pass title Decide how verify and sprint choose which test levels to run, and when (run-20261213T205406Z.jsonl outcome events, DONE.md @ 2026-12-13T21:22:34Z)
PER_TICKET whole-run USD 3.26, develop-and-verify USD 2.11 over 1 closed ticket(s), beside MEASUREMENT.md whole-run USD 5.71, develop-and-verify USD 4.23 as at 2026-08-30 (harvest-usage.sh over 3 session id(s), run-20261213T205406Z.jsonl outcome events, MEASUREMENT.md read @ 2026-12-13T21:22:34Z)

GATE develop 1 ticket(s) session 8b80669a: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-12-13T21:22:34Z) observed USD 1.33 (harvest-usage.sh over 1 session id(s) @ 2026-12-13T21:22:34Z)
RATIO verify_usd_per_ticket unbatched session ad5dde22 = 0.78
  numerator USD 0.78 (harvest-usage.sh over 1 session id(s) @ 2026-12-13T21:22:34Z)
  denominator 1 ticket(s) (run-20261213T205406Z.jsonl outcome events @ 2026-12-13T21:22:34Z)
DESIGN 0275 session 6aa570d1 sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-12-13T21:22:34Z) observed USD 1.16 (harvest-usage.sh over 1 session id(s) @ 2026-12-13T21:22:34Z)
FINDINGS parked 0 (run-20261213T205406Z.jsonl outcome events @ 2026-12-13T21:22:34Z)

## sprint run-20261226T133920Z -- ended 2026-12-26T15:12:45Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 7 | 7 | confirmed scope @ 2026-12-26T16:35:15Z |
| active_min | 187 | 93 | LEDGER.md 26 recorded sprint(s) over 126 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-26T13:52:21Z, actual from run-20261226T133920Z.jsonl event timestamps |
| elapsed_min | 908 | 93 | LEDGER.md 26 recorded sprint(s) over 126 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-26T13:52:21Z, actual from run-20261226T133920Z.jsonl event timestamps |
| interruptions | 0 | 0 | LEDGER.md 26 recorded sprint(s) over 126 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-26T13:52:21Z, actual from run-20261226T133920Z.jsonl event timestamps |
| tokens | 47428201 | 28209771 | LEDGER.md 26 recorded sprint(s) over 126 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-26T13:52:21Z |
| usd | 29.15 | 21.61 | LEDGER.md 26 recorded sprint(s) over 126 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-26T13:52:21Z |
| tail_tokens | no prior | 0 | harvest-usage.sh over 0 session id(s) @ 2026-12-26T16:35:15Z |
| tail_usd | no prior | 0.00 | harvest-usage.sh over 0 session id(s) @ 2026-12-26T16:35:15Z |

| Window | Stage | Elapsed min | Context tokens | USD | Effort |
|---|---|---|---|---|---|
| 5cd88429 | design | 3.4 | 1215663 | 1.47 | medium |
| 291736f1 | design | 3.1 | 1015352 | 1.51 | medium |
| d58da5e8 | develop | 32.0 | 13963284 | 7.95 | medium |
| c471f2c6 | verify | 10.6 | 4421662 | 3.07 | medium |
| 2cfb81b6 | develop | 7.0 | 1319071 | 1.62 | medium |
| 6b7be1b8 | verify | 7.8 | 784743 | 1.08 | medium |
| 13a58432 | develop | 8.4 | 3524993 | 3.16 | medium |
| aca2fda6 | verify | 7.2 | 1965003 | 1.75 | medium |
| total | 8 window(s) | 79.5 | 28209771 | 21.61 | |
| average | per window | 9.9 | 3526221 | 2.70 | |
WINDOWS elapsed is first to last turn per transcript and excludes start-up (harvest-usage.sh --by-session over 8 session id(s) @ 2026-12-26T16:35:15Z)
CLOSED 0274 0214 0069 0070 0138 0282 0276 (run-20261226T133920Z.jsonl outcome events @ 2026-12-26T16:35:15Z)
TICKET 0274 verdict pass title Hold the findings gate off while an in-scope row is re-entering queue (run-20261226T133920Z.jsonl outcome events, DONE.md @ 2026-12-26T16:35:15Z)
TICKET 0214 verdict pass title Add a profile-declared gate that a stage refuses to pass without its artifact (run-20261226T133920Z.jsonl outcome events, DONE.md @ 2026-12-26T16:35:15Z)
TICKET 0069 verdict pass title Add a live domain-model and decision-record discipline to design and develop (run-20261226T133920Z.jsonl outcome events, DONE.md @ 2026-12-26T16:35:15Z)
TICKET 0070 verdict pass title Add a structured, feedback-loop-first debugging discipline (run-20261226T133920Z.jsonl outcome events, DONE.md @ 2026-12-26T16:35:15Z)
TICKET 0138 verdict pass title outside the ledger character set, read DONE.md (run-20261226T133920Z.jsonl outcome events, DONE.md @ 2026-12-26T16:35:15Z)
TICKET 0282 verdict pass title Decide how a criteria contradiction found mid-slice reaches queue without re-dispatching develop (run-20261226T133920Z.jsonl outcome events, DONE.md @ 2026-12-26T16:35:15Z)
TICKET 0276 verdict pass title outside the ledger character set, read DONE.md (run-20261226T133920Z.jsonl outcome events, DONE.md @ 2026-12-26T16:35:15Z)
PER_TICKET whole-run USD 3.09, develop-and-verify USD 2.66 over 7 closed ticket(s), beside MEASUREMENT.md whole-run USD 5.71, develop-and-verify USD 4.23 as at 2026-08-30 (harvest-usage.sh over 8 session id(s), run-20261226T133920Z.jsonl outcome events, MEASUREMENT.md read @ 2026-12-26T16:35:15Z)

GATE develop 5 ticket(s) session d58da5e8: predicted USD 22.17 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-12-26T16:35:15Z) observed USD 7.95 (harvest-usage.sh over 1 session id(s) @ 2026-12-26T16:35:15Z)
GATE develop 1 ticket(s) session 2cfb81b6: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-12-26T16:35:15Z) observed USD 1.62 (harvest-usage.sh over 1 session id(s) @ 2026-12-26T16:35:15Z)
GATE develop 1 ticket(s) session 13a58432: predicted USD 6.05 (config.yml stage_budget_usd, as at 2026-08-30 @ 2026-12-26T16:35:15Z) observed USD 3.16 (harvest-usage.sh over 1 session id(s) @ 2026-12-26T16:35:15Z)
RATIO verify_usd_per_ticket batched session c471f2c6 = 0.61
  numerator USD 3.07 (harvest-usage.sh over 1 session id(s) @ 2026-12-26T16:35:15Z)
  denominator 5 ticket(s) (run-20261226T133920Z.jsonl outcome events @ 2026-12-26T16:35:15Z)
RATIO verify_usd_per_ticket unbatched session 6b7be1b8 = 1.08
  numerator USD 1.08 (harvest-usage.sh over 1 session id(s) @ 2026-12-26T16:35:15Z)
  denominator 1 ticket(s) (run-20261226T133920Z.jsonl outcome events @ 2026-12-26T16:35:15Z)
RATIO verify_usd_per_ticket unbatched session aca2fda6 = 1.75
  numerator USD 1.75 (harvest-usage.sh over 1 session id(s) @ 2026-12-26T16:35:15Z)
  denominator 1 ticket(s) (run-20261226T133920Z.jsonl outcome events @ 2026-12-26T16:35:15Z)
DESIGN 0282 session 5cd88429 sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-12-26T16:35:15Z) observed USD 1.47 (harvest-usage.sh over 1 session id(s) @ 2026-12-26T16:35:15Z)
DESIGN 0276 session 291736f1 sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-12-26T16:35:15Z) observed USD 1.51 (harvest-usage.sh over 1 session id(s) @ 2026-12-26T16:35:15Z)
FINDINGS parked 5 (run-20261226T133920Z.jsonl outcome events @ 2026-12-26T16:35:15Z)

## sprint run-20261226T230511Z -- ended 2026-12-26T23:57:04Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 3 | 3 | confirmed scope @ 2026-12-26T23:57:05Z |
| active_min | 71 | 52 | LEDGER.md 27 recorded sprint(s) over 133 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-26T23:05:23Z, actual from run-20261226T230511Z.jsonl event timestamps |
| elapsed_min | 370 | 52 | LEDGER.md 27 recorded sprint(s) over 133 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-26T23:05:23Z, actual from run-20261226T230511Z.jsonl event timestamps |
| interruptions | 0 | 0 | LEDGER.md 27 recorded sprint(s) over 133 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-26T23:05:23Z, actual from run-20261226T230511Z.jsonl event timestamps |
| tokens | 19811592 | 6974835 | LEDGER.md 27 recorded sprint(s) over 133 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-26T23:05:23Z |
| usd | 12.28 | 8.68 | LEDGER.md 27 recorded sprint(s) over 133 ticket(s), 1 excluded (no ticket count), 6 predate the tail split @ 2026-12-26T23:05:23Z |
| tail_tokens | no prior | 0 | harvest-usage.sh over 0 session id(s) @ 2026-12-26T23:57:05Z |
| tail_usd | no prior | 0.00 | harvest-usage.sh over 0 session id(s) @ 2026-12-26T23:57:05Z |

| Window | Stage | Elapsed min | Context tokens | USD | Effort |
|---|---|---|---|---|---|
| 38454ab6 | design | 2.0 | 784537 | 1.52 | medium |
| 47da602e | develop | 8.7 | 1501224 | 1.50 | medium |
| a2987859 | develop | 10.9 | 2144395 | 2.32 | medium |
| 70fdeca1 | verify | 8.4 | 605981 | 1.10 | medium |
| 3b9374d5 | develop | 7.2 | 1220804 | 1.26 | medium |
| 70b4c504 | verify | 7.0 | 717894 | 0.98 | medium |
| total | 6 window(s) | 44.2 | 6974835 | 8.68 | |
| average | per window | 7.4 | 1162472 | 1.45 | |
WINDOWS elapsed is first to last turn per transcript and excludes start-up (harvest-usage.sh --by-session over 6 session id(s) @ 2026-12-26T23:57:05Z)
CLOSED 0281 0279 0250 (run-20261226T230511Z.jsonl outcome events @ 2026-12-26T23:57:05Z)
TICKET 0281 verdict closed title Refuse a develop to verify hand-off that names no slice on a ticket with its own Progress (run-20261226T230511Z.jsonl outcome events, DONE.md @ 2026-12-26T23:57:05Z)
TICKET 0279 verdict pass title Decide where ./park --repo commits when the tools checkout sits on a main only a release may push (run-20261226T230511Z.jsonl outcome events, DONE.md @ 2026-12-26T23:57:05Z)
TICKET 0250 verdict pass title outside the ledger character set, read DONE.md (run-20261226T230511Z.jsonl outcome events, DONE.md @ 2026-12-26T23:57:05Z)
PER_TICKET whole-run USD 2.89, develop-and-verify USD 2.39 over 3 closed ticket(s), beside MEASUREMENT.md whole-run USD 5.71, develop-and-verify USD 4.23 as at 2026-08-30 (harvest-usage.sh over 6 session id(s), run-20261226T230511Z.jsonl outcome events, MEASUREMENT.md read @ 2026-12-26T23:57:05Z)

GATE develop 1 ticket(s) session 47da602e: predicted USD 3.59 (config.yml stage_budget_usd, as at 2026-12-26 @ 2026-12-26T23:57:05Z) observed USD 1.50 (harvest-usage.sh over 1 session id(s) @ 2026-12-26T23:57:05Z)
GATE develop 1 ticket(s) session a2987859: predicted USD 3.59 (config.yml stage_budget_usd, as at 2026-12-26 @ 2026-12-26T23:57:05Z) observed USD 2.32 (harvest-usage.sh over 1 session id(s) @ 2026-12-26T23:57:05Z)
GATE develop 1 ticket(s) session 3b9374d5: predicted USD 3.59 (config.yml stage_budget_usd, as at 2026-12-26 @ 2026-12-26T23:57:05Z) observed USD 1.26 (harvest-usage.sh over 1 session id(s) @ 2026-12-26T23:57:05Z)
RATIO verify_usd_per_ticket unbatched session 70fdeca1 = 1.10
  numerator USD 1.10 (harvest-usage.sh over 1 session id(s) @ 2026-12-26T23:57:05Z)
  denominator 1 ticket(s) (run-20261226T230511Z.jsonl outcome events @ 2026-12-26T23:57:05Z)
RATIO verify_usd_per_ticket unbatched session 70b4c504 = 0.98
  numerator USD 0.98 (harvest-usage.sh over 1 session id(s) @ 2026-12-26T23:57:05Z)
  denominator 1 ticket(s) (run-20261226T230511Z.jsonl outcome events @ 2026-12-26T23:57:05Z)
DESIGN 0279 session 38454ab6 sequential: predicted USD 2.32 (MEASUREMENT.md per-skill table, recorded 2026-08-24 @ 2026-12-26T23:57:05Z) observed USD 1.52 (harvest-usage.sh over 1 session id(s) @ 2026-12-26T23:57:05Z)
FINDINGS parked 1 (run-20261226T230511Z.jsonl outcome events @ 2026-12-26T23:57:05Z)

## sprint run-20261227T050720Z -- ended 2026-12-27T05:47:59Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 6 | 6 | confirmed scope @ 2026-12-27T05:47:59Z |
| active_min | 138 | 68 | LEDGER.md 28 recorded sprint(s) over 136 ticket(s), 1 excluded (no ticket count), 6 predate the tail split, actual from run-20261227T050720Z.jsonl event timestamps |
| elapsed_min | 725 | 68 | LEDGER.md 28 recorded sprint(s) over 136 ticket(s), 1 excluded (no ticket count), 6 predate the tail split, actual from run-20261227T050720Z.jsonl event timestamps |
| interruptions | 0 | 0 | LEDGER.md 28 recorded sprint(s) over 136 ticket(s), 1 excluded (no ticket count), 6 predate the tail split, actual from run-20261227T050720Z.jsonl event timestamps |
| tokens | 38953441 | 10273931 | LEDGER.md 28 recorded sprint(s) over 136 ticket(s), 1 excluded (no ticket count), 6 predate the tail split |
| usd | 24.37 | 7.94 | LEDGER.md 28 recorded sprint(s) over 136 ticket(s), 1 excluded (no ticket count), 6 predate the tail split |
| tail_tokens | no prior | 0 | harvest-usage.sh over 0 session id(s) @ 2026-12-27T05:47:59Z |
| tail_usd | no prior | 0.00 | harvest-usage.sh over 0 session id(s) @ 2026-12-27T05:47:59Z |

| Window | Stage | Elapsed min | Context tokens | USD | Effort |
|---|---|---|---|---|---|
| 9f23eb1e | verify | 12.2 | 1680467 | 1.68 | medium |
| e2102df2 | develop | 18.8 | 6208262 | 4.23 | medium |
| d36a8c9f | verify | 7.8 | 2385202 | 2.03 | medium |
| total | 3 window(s) | 38.8 | 10273931 | 7.94 | |
| average | per window | 12.9 | 3424643 | 2.65 | |
WINDOWS elapsed is first to last turn per transcript and excludes start-up (harvest-usage.sh --by-session over 3 session id(s) @ 2026-12-27T05:47:59Z)
CLOSED 0277 0278 0280 0283 0251 0264 (run-20261227T050720Z.jsonl outcome events @ 2026-12-27T05:47:59Z)
TICKET 0277 verdict pass title Resume a waiting row through a script once its person has answered (run-20261227T050720Z.jsonl outcome events, DONE.md @ 2026-12-27T05:47:59Z)
TICKET 0278 verdict pass title Release the backlog lock when a backlog script dies writing to a closed pipe (run-20261227T050720Z.jsonl outcome events, DONE.md @ 2026-12-27T05:47:59Z)
TICKET 0280 verdict pass title outside the ledger character set, read DONE.md (run-20261227T050720Z.jsonl outcome events, DONE.md @ 2026-12-27T05:47:59Z)
TICKET 0283 verdict pass title Make room in queue, prototype and design, then land eight lessons a using project confirmed (run-20261227T050720Z.jsonl outcome events, DONE.md @ 2026-12-27T05:47:59Z)
TICKET 0251 verdict pass title the level-2 template keeps focus and plays enter animations once (0208) (run-20261227T050720Z.jsonl outcome events, DONE.md @ 2026-12-27T05:47:59Z)
TICKET 0264 verdict pass title Decide whether conventions resolution gains a rung for a named working directory (run-20261227T050720Z.jsonl outcome events, DONE.md @ 2026-12-27T05:47:59Z)
PER_TICKET whole-run USD 1.32, develop-and-verify USD 1.32 over 6 closed ticket(s), beside MEASUREMENT.md whole-run USD 5.71, develop-and-verify USD 4.23 as at 2026-08-30 (harvest-usage.sh over 3 session id(s), run-20261227T050720Z.jsonl outcome events, MEASUREMENT.md read @ 2026-12-27T05:47:59Z)

GATE develop 4 ticket(s) session e2102df2: predicted USD 7.76 (config.yml stage_budget_usd, as at 2026-12-26 @ 2026-12-27T05:47:59Z) observed USD 4.23 (harvest-usage.sh over 1 session id(s) @ 2026-12-27T05:47:59Z)
RATIO verify_usd_per_ticket batched session 9f23eb1e = 0.84
  numerator USD 1.68 (harvest-usage.sh over 1 session id(s) @ 2026-12-27T05:47:59Z)
  denominator 2 ticket(s) (run-20261227T050720Z.jsonl outcome events @ 2026-12-27T05:47:59Z)
RATIO verify_usd_per_ticket batched session d36a8c9f = 0.51
  numerator USD 2.03 (harvest-usage.sh over 1 session id(s) @ 2026-12-27T05:47:59Z)
  denominator 4 ticket(s) (run-20261227T050720Z.jsonl outcome events @ 2026-12-27T05:47:59Z)
FINDINGS parked 2 (run-20261227T050720Z.jsonl outcome events @ 2026-12-27T05:47:59Z)

## sprint run-20261227T145028Z -- ended 2026-12-27T15:03:35Z

| Figure | Estimate | Actual | Estimate source |
|---|---|---|---|
| tickets | 1 | 1 | confirmed scope @ 2026-12-27T17:32:00Z |
| active_min | 21 | 556 | LEDGER.md 29 recorded sprint(s) over 142 ticket(s), 1 excluded (no ticket count), 6 predate the tail split, actual from run-20261227T145028Z.jsonl event timestamps |
| elapsed_min | 116 | 556 | LEDGER.md 29 recorded sprint(s) over 142 ticket(s), 1 excluded (no ticket count), 6 predate the tail split, actual from run-20261227T145028Z.jsonl event timestamps |
| interruptions | 0 | 0 | LEDGER.md 29 recorded sprint(s) over 142 ticket(s), 1 excluded (no ticket count), 6 predate the tail split, actual from run-20261227T145028Z.jsonl event timestamps |
| tokens | 6255219 | 1510165 | LEDGER.md 29 recorded sprint(s) over 142 ticket(s), 1 excluded (no ticket count), 6 predate the tail split |
| usd | 3.92 | 2.03 | LEDGER.md 29 recorded sprint(s) over 142 ticket(s), 1 excluded (no ticket count), 6 predate the tail split |
| tail_tokens | no prior | 0 | harvest-usage.sh over 0 session id(s) @ 2026-12-27T17:32:00Z |
| tail_usd | no prior | 0.00 | harvest-usage.sh over 0 session id(s) @ 2026-12-27T17:32:00Z |

| Window | Stage | Elapsed min | Context tokens | USD | Effort |
|---|---|---|---|---|---|
| c8221b69 | develop | 5.0 | 697815 | 1.08 | medium |
| 08264dcc | verify | 7.4 | 812350 | 0.96 | medium |
| total | 2 window(s) | 12.4 | 1510165 | 2.04 | |
| average | per window | 6.2 | 755082 | 1.02 | |
WINDOWS elapsed is first to last turn per transcript and excludes start-up (harvest-usage.sh --by-session over 2 session id(s) @ 2026-12-27T17:32:00Z)
CLOSED 0285 (run-20261227T145028Z.jsonl outcome events @ 2026-12-27T17:32:00Z)
TICKET 0285 verdict pass title outside the ledger character set, read DONE.md (run-20261227T145028Z.jsonl outcome events, DONE.md @ 2026-12-27T17:32:00Z)
PER_TICKET whole-run USD 2.03, develop-and-verify USD 2.04 over 1 closed ticket(s), beside MEASUREMENT.md whole-run USD 5.71, develop-and-verify USD 4.23 as at 2026-08-30 (harvest-usage.sh over 2 session id(s), run-20261227T145028Z.jsonl outcome events, MEASUREMENT.md read @ 2026-12-27T17:32:00Z)

GATE develop 1 ticket(s) session c8221b69: predicted USD 3.59 (config.yml stage_budget_usd, as at 2026-12-26 @ 2026-12-27T17:32:00Z) observed USD 1.08 (harvest-usage.sh over 1 session id(s) @ 2026-12-27T17:32:00Z)
RATIO verify_usd_per_ticket unbatched session 08264dcc = 0.96
  numerator USD 0.96 (harvest-usage.sh over 1 session id(s) @ 2026-12-27T17:32:00Z)
  denominator 1 ticket(s) (run-20261227T145028Z.jsonl outcome events @ 2026-12-27T17:32:00Z)
FINDINGS parked 1 (run-20261227T145028Z.jsonl outcome events @ 2026-12-27T17:32:00Z)
