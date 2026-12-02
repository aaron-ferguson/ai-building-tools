---
id: "0255"
title: Decide suite-check dedup and which per-agent overhead a sprint may absorb
type: chore
next: design
status: in-progress
qa_level: review
close_by: verify
size: m
created: 2026-11-29
source: user
parent: "0128"
blocked_by: []
relates: ["0240", "0253", "0254", "0149", "0128"]
expects:
claimed_by: "998f"
claimed_at: 2026-12-02T01:19:17Z
touches:
ac_digest: AC1=36388391 AC2=91e8b937 AC3=1147312f
---

## Problem

**Siblings under 0128, in its `## Progress` order:** 0240 (effort), 0253 (active and elapsed time), 0254 (Sonnet 5.5 and Haiku 5.5 pricing), 0255 (the overhead decision). The outcome they share, from 0240's Problem: every sprint's cost is priced for every model it ran on, attributed to effort and to real working time, and estimated from that record, and its avoidable per-session overhead is decided.

A sprint dispatches develop and verify as sequential sessions, each paying the full per-session
startup cost before doing any work. Three categories of redundancy are worth examining before
the sprint skill is considered finished:

**Suite-check redundancy.** `develop` Step 5 runs the project's whole test suite to leave the tree
green before handing off to verify. In a sprint, verify guarantees the tree is green when it
closes a ticket, so the *next* develop session's pre-handoff suite run is checking a tree whose
greenness is already guaranteed by the previous cycle. A sprint could run the suite once before
dispatching the first develop session and rely on the dev/verify invariant for every subsequent
one — but the mechanism for signalling develop to skip that check (and the risk if the invariant
does not hold) is an open design question.

**Per-agent overhead.** Each develop and verify session independently performs steps that are
either shared-cost across a gate (conventions loading, git fetch, staleness greps) or are
pre-conditions that a sprint could establish once. No catalogue of these steps against sprint's
dispatch model exists, so it is unknown how many are actually skippable without changing the
independence property the two-stage model relies on.

**Model tiering.** The sprint supervisor's own work is routing: read an outcome, call `./next
--drive`, log an event, dispatch the next session. That is qualitatively different from the
thoughtful implementation work develop does. If the supervisor's sessions could run on a cheaper
model (haiku), and if any stage is mechanical enough that haiku handles it without quality loss,
the per-sprint token cost could fall without changing what the run produces. The mechanism
(a `--model` flag on the dispatch) and the cost differential are uncharacterised.

The user asked for this research before work on 0132–0135 finishes, so the findings can
inform whether any of those tickets need adjustment.



## Functional requirements

- FR1 *(was 0149 FR1)* — The design session must produce a documented decision on suite-check dedup: whether a
  sprint can run the suite once before the first dispatch and signal develop sessions to skip the
  baseline check within a sprint, including the mechanism for that signal and any conditions under
  which the guarantee would not hold.
- FR2 *(was 0149 FR2)* — The design session must produce a ranked list of per-agent overhead steps from develop
  and verify that a sprint could absorb or skip, with a token-cost estimate (or qualitative bound)
  for each candidate and a note on whether absorbing it would weaken the two-stage independence
  property.
- FR3 *(was 0149 FR3)* — The design session must produce a recommendation on model tiering: which tasks in the
  sprint supervisor and/or which full stage sessions (develop or verify) are candidates for haiku,
  the dispatch mechanism (`--model` in the `claude -p` call), and an estimated USD saving per
  sprint compared to all-opus, derived from `MEASUREMENT.md`'s per-session figures
  rather than invented.



## Non-functional requirements

| Dimension | Requirement for this item | How it would red | Convention |
|---|---|---|---|
| Documentation | Decisions and recommendations land in *Notes & decisions* before the handoff, in a form a cold session can act on without re-deriving the research | prose only — no artifact yet | `documentation-conventions.md` |

## Open design question  *(only while `next: design`)*

Three questions, any of which could produce a follow-on develop ticket:

- **Question 1 (suite-check):** Can sprint guarantee the tree is green between cycles well enough
  that develop sessions may skip the baseline suite run — and if so, what is the mechanism and
  what are the conditions that would make that guarantee fail?
- **Question 2 (per-agent overhead):** Which steps in develop and verify are genuine per-session
  requirements vs. shared pre-conditions a sprint could establish once, and how much token cost
  does each represent?
- **Question 3 (model tiering):** Which tasks in sprint or its dispatched sessions are suitable
  for haiku without quality loss, and what is the estimated cost saving?
- **Why they block specification:** the answers determine which implement tickets to write and
  what their FRs should say; writing implement tickets now would be building to guesses.
- **Settle it with:** `/design` — read the sprint, develop, and verify skills, check
  `MEASUREMENT.md` for per-session figures, and write the answers into *Notes &
  decisions*. Then adopt or replace AC1–AC3, set `next: develop` or close it as decided, and
  file any implement work as further siblings under 0128 (0256's rule), never as children of this one.


## Acceptance criteria

- [ ] AC1 — Given the design session completed, when this item's *Notes & decisions* is
  read, then it contains a go/no-go on suite-check dedup with: the mechanism (if go), the
  conditions under which the invariant fails (if any), and the estimated suite-run saving per
  sprint; Red: any of those three fields absent, or no explicit go/no-go.
- [ ] AC2 — Given the design session completed, when *Notes & decisions* is read, then it contains
  a ranked list of ≥ 3 per-agent overhead candidates, each with a token-cost estimate or explicit
  "not measurable from current data" and a verdict on whether absorbing it weakens stage
  independence; Red: fewer than 3 candidates, or any candidate missing both a cost note and an
  independence verdict.
- [ ] AC3 — Given the design session completed, when *Notes & decisions* is read, then it contains
  a haiku recommendation naming: (a) which tasks or stages are candidates, (b) the `--model` flag
  form needed in the `claude -p` dispatch, and (c) an estimated USD saving per sprint derived from
  `MEASUREMENT.md`; Red: recommendation absent, or any of (a), (b), (c) missing, or the saving
  figure is not traceable to `MEASUREMENT.md`.

## QA plan

- **Why review:** the output is documented decisions and recommendations; no runner can check
  whether a recommendation is complete, specific, and derived from current measurement data —
  that is a reading.
- **Specific checks:** per the `review: checklist:` in `config.yml`, applied to the *Notes &
  decisions* section against each AC above.



## Out of scope

- Implementing any of the identified changes (those go in follow-on develop tickets spawned by
  the design session).
- Changing `skills/sprint/SKILL.md`, `skills/develop/SKILL.md`, or `skills/verify/SKILL.md`
  — this ticket only produces decisions.
- Evaluating models other than haiku and opus (the two the user named).



## QA evidence  *(written by `verify`, never by `queue` or `develop`)*

## Notes & decisions

- **2026-11-29 (queue) — split out of 0240, at the person's direction.** The person's rule, verbatim (2026-11-29): *"For 240, we will do all of the work for a parent ticket at once. If one of the children needs to be split, then it's just two different children under the same parent that reference each other. The sprint skill should be able to be between sprint and queue. It should be fairly easy to order them in a way that we preserve context, have the right pointers in place, and get everything done. Everything should happen within the same sprint anyway, so we should split the ticket and then just be intentional about where we put the pieces."* This was 0240's S4, FR19–FR21, unspecified, with the three criteria 0149 proposed (0240's AC22–AC24), which 0240 had absorbed from 0149; its text is carried verbatim, with this ticket's FR and AC numbers renumbered from 0240's (the `was NNNN` tags still give the original ticket's numbers). It is a sibling of 0240 under 0128, not a grandchild, and `relates:` names the other siblings. 0240's *Notes & decisions* records the mapping and why 0128's Progress orders the siblings as it does.
- **The criteria are 0149's proposals, carried as AC1–AC3 so the ticket can be captured; `design` adopts or replaces them** and re-stamps `ac_digest:`. AC3 and FR3 (model tiering) are already answered in the 2026-11-26 note below; design confirms or revises that answer.
- **Routing: `design`**: the open question below blocks the implement work's criteria.
- **Ordered last among the siblings** because its questions are best answered against the effort, time and pricing figures 0240, 0253 and 0254 make measurable.

### Carried from 0149 (via 0240)

- **2026-09-13 — model tiering, from the run-20260913T034946Z sweep.** FR21's dispatch mechanism now exists: sprint Step 3 passes `--model opus` (commit `a666012`), after every stage of that run silently ran on claude-sonnet-4-6. The same run is the one recorded instance of a cheaper model degrading a stage: its verify session returned `conventions_resolved: null` and a placeholder `session_id` and still closed four tickets (0160). A haiku or sonnet recommendation for any stage should weigh that, not only the price differential.
- **2026-11-26 — model-tiering decision, from the user-requested toolkit efficiency review (queue).** Recorded here so FR21 is not re-derived; `design` still owns the ticket and its two other questions. **No stage moves off Opus**: develop, verify, queue, design and retro stay on the run's resolved Opus id. Sonnet 5.5 would at most halve a stage's spend (USD 2.00/10.00 against 4.00/20.00, claude-api skill table cached 2026-11-03): about USD 14 of run-20261118T074205Z's USD 28.04 develop+verify, if turn counts held. The one recorded downgrade (this file's 2026-09-13 note, 0160) closed four tickets on an untrusted pass, and four reopens plus re-verifies cost about that saving before the person's time. **The supervisor may run on Sonnet, but there is no reason to change it**: about USD 1 a sprint on Opus 5.5 at 3 turns per cycle (an estimate from sprint's cost model, not measured). Haiku is not a fit, because the proposal, briefs and recovery are judgement. **First levers, filed as 0240 (pin and log effort per dispatch; stages inherit `effortLevel` from the host's settings today) and 0241 (price Sonnet 5.5 and Haiku 5.5, which `RATES` lacks).** Then, gated on both: an effort trial (develop/verify at `high` against `medium`, scored on cost per closed ticket including bounces), and one Haiku subagent trial on bulky reading inside a stage, with queue's duplicate search the first candidate. Verify's evidence reading is never delegated.
- **2026-11-27 (queue `e782`).** `expects:` and the two prose mentions named `references/MEASUREMENT.md`,
  which exists nowhere; the file is `MEASUREMENT.md` at the repo root. Corrected here, as 0242 FR65
  left for `queue`, so 0242 S15's new `expects:` class does not escalate this row. No criterion changed.
