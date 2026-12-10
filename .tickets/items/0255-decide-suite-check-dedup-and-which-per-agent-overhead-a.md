---
id: "0255"
title: Decide suite-check dedup and which per-agent overhead a sprint may absorb
type: chore
next: queue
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
claimed_by: "ec04"
claimed_at: 2026-12-10T16:22:43Z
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

verify [b0c2], 2026-12-10, HEAD dc4deeb (branch claude/wonderful-thompson-cjgdac), sprint run-20261210T152138Z. Not performed: no `review:` block configured.

Conventions: ../ai-building-conventions
Command line: none ran — `qa_level: review` resolves to `config.yml`'s `review: checklist:`, and `.tickets/config.yml` has none (`grep -n review .tickets/config.yml` → no output).

| Check | How | Result |
|---|---|---|
| Step 2 tree | `git status --porcelain` at claim | clean; dirty set empty |
| AC digest | `.tickets/next --ac-digest 0255 --check` | `0255: ac_digest matches` |
| AC1 | review level, no `review:` checklist in `.tickets/config.yml` | not checked |
| AC2 | same | not checked |
| AC3 | same | not checked |
| NFR Documentation | same | not checked |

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

### Decision — 2026-12-02, design `998f` (sprint run-20261202T003646Z)

**Criteria accounting:** AC1–AC3 adopted unchanged, so `ac_digest:` stands; `qa_level: review` and `close_by: verify` re-read and confirmed — the decision is the whole deliverable and nothing is filed to build (below). All figures re-read 2026-12-02 from the cited lines; `MEASUREMENT.md`'s dollar figures are at the Opus 4.x rates it was priced on (`tools/harvest-usage.sh` `RATES`, input/output/cache-read 5.00/25.00/0.50), and every ratio below is rate-independent.

#### Q1 — suite-check dedup: **NO-GO**

- **The premise does not hold, re-read in the skills.** `develop` runs no pre-work baseline suite: its one whole-suite run (`skills/develop/SKILL.md:468`) is the post-change gate over its *own* diff, which no earlier cycle can have checked. The once-per-sprint baseline the question proposes **already exists**: `skills/sprint/SKILL.md:196` (Step 5) runs the suite at `HEAD` in a throwaway worktree once, and `:296`/`:597` carry its `baseline_red` case list and SHA into every dispatch prompt, which `develop` honours (`skills/develop/SKILL.md:512`). So there is nothing redundant on the develop side to remove.
- **The one real overlap is verify re-running the suite at the SHA develop just ran it at** (`skills/verify/SKILL.md:89-95`). Skipping it means verify accepts develop's tally — the exact self-certification the two-stage model exists to prevent (`skills/develop/SKILL.md:464-466`). Rejected on independence, not on cost.
- **Mechanism:** none (no-go). The rejected form would have been a `suite_green_at: <sha>` field in the dispatch prompt that verify trusts when `HEAD` matches.
- **Conditions under which the "green between cycles" invariant fails**, each observed in this repo: a shared working tree another session is mid-edit in (`skills/develop/SKILL.md:474-482`; `references/CONCURRENCY.md`, *The working tree is shared too*); commits landing outside the sprint on the shared branch; a verify that closes over a red attributed to another row (`skills/develop/SKILL.md:505-512`); a flaky case (1 failure in 6 at the baseline, `skills/develop/SKILL.md:544`); and a ticket whose change reds a runner its own QA level never starts (`skills/develop/SKILL.md:470-472`).
- **Estimated saving if it had been a go:** a suite run is about two turns (run with output redirected, then poll — `skills/sprint/SKILL.md:196` rule). At verify's USD 0.0946/turn (`skills/verify/SKILL.md:19`, from `MEASUREMENT.md`) that is ~USD 0.19 per verify session; over the measured run's 10 verify sessions (`MEASUREMENT.md` *Per stage*) **~USD 1.90 per sprint-sized run, ~2% of its develop+verify spend** (USD 84.66). Not worth an independence break.

#### Q2 — per-agent overhead a sprint could absorb, ranked by USD per session

Per-session figures derived from `MEASUREMENT.md` (*What a turn of each category costs*: 30 sessions, USD 114.27; *What the harness floor costs*: USD 23.68 per million floor tokens per session).

1. **Harness floor — unused built-in tool definitions: 9,085 tokens, USD 0.215/session** (`MEASUREMENT.md` *What it is worth*). Already absorbed in this repo by `permissions.deny` and MCP disables (*Applied 2026-09-02*: floor 45,448 → 32,742, USD 0.30/session), but held in **user** config, so a fresh clone or another host does not inherit it. A sprint could pass the deny list on each dispatch. **Independence: not weakened** — tool definitions carry no state or judgement. **Not filed:** the deny list was justified by zero calls *in this repo*; other projects call some of those tools, so a sprint-wide list would be a per-project guess (`CLAUDE.md`, *Where toolkit work comes from*).
2. **Protocol turns — develop 12.8 × USD 0.0983 ≈ USD 1.26/session; verify 14.9 × 0.0983 ≈ USD 1.46/session** (`MEASUREMENT.md` *Per stage*). Largest by dollars, but the claim, lock, handoff and commit turns *are* the concurrency guarantee (`references/CONCURRENCY.md`); a supervisor taking a claim on a session's behalf leaves two writers on one token. **Independence: weakened if absorbed** — and which individual protocol steps could move is **not measurable from current data** (the classification is per bucket, not per step).
3. **Orientation — 175 turns, USD 15.98 / 30 ≈ USD 0.53/session** (conventions resolution and reading, skill references, item reading). Split verdict: *resolving* the conventions path is absorbable (the supervisor already reports `conventions_resolved`) and **does not weaken independence**, but it is a fraction of a turn; *reading* the conventions is the standard each stage judges against, and a supervisor-supplied digest would make verify's standard the supervisor's reading — **weakens independence, not absorbable**. Split between the two: not measurable from current data.
4. **git — 85 turns, USD 8.50 / 30 ≈ USD 0.28/session.** Only `develop` fetches (`skills/develop/SKILL.md:149`, `git fetch` then `git status -sb`, behind-the-remote stops the session); verify's `git status --porcelain` is already folded into its first level command (`skills/verify/SKILL.md:92`). A supervisor fetch before dispatch would be stale by the time a concurrent session pushes, and the status read must be the session's own. **Weakens the staleness guarantee; ~1 turn ≈ USD 0.10/develop session at most.**
5. **Personal skill listings — 5,101 floor tokens ≈ USD 0.12/session** (`MEASUREMENT.md` *What was deliberately left alone*; 5,101 × 23.68/M). No project-scoped setting reaches them, and no dispatch flag for them was verified this pass. **Independence: not weakened.** Mechanism: not established.

**Net:** the absorbable, independence-safe items (1, 5, and conventions *resolution*) total ≲ USD 0.35/session and the largest is already taken where it is evidenced. The expensive items (2, 3-reading) are the independence property itself. **No implement work is filed from Q2.**

#### Q3 — model tiering: **confirms the 2026-11-26 decision; no stage and not the supervisor moves to Haiku**

- **(a) Candidates.** *Stages* (develop, verify, queue, design, retro): none — the one recorded downgrade closed four tickets on an untrusted pass (0160; 2026-09-13 note above). *Supervisor*: candidate on price only; rejected because proposal, briefs, escalation and recovery are judgement (`skills/sprint/SKILL.md`, *The proposal*). *The one live candidate*: a Haiku **subagent** for bulky reading inside a stage, queue's duplicate search first, run as a trial gated on 0254 pricing Haiku 5.5. Verify's evidence reading is never delegated.
- **(b) Dispatch form.** `claude -p … --model claude-haiku-5-5` — the concrete id, never the `haiku` alias, the same rule sprint applies to `--model "$RUN_MODEL"` (`skills/sprint/SKILL.md:520,558`). A per-stage tier would need a `stage_model:` config resolved the way `stage_effort:` is (`:563-566`); not built, since no stage moves.
- **(c) USD saving per sprint, from `MEASUREMENT.md`.** Haiku 5.5 above a 100K prompt is USD 0.50/2.50 against Opus 5.5's 4.00/20.00 (0254 Problem, from the claude-api table cached 2026-11-03) — **1/8 the rate**; a stage's turns average 106,139 context tokens (`MEASUREMENT.md` *Verdict*), so the long-prompt tier applies. Assuming cache rates scale the same 1/8 (Haiku 5.5's cache rates are unpublished — 0254 FR3), the ceilings on the measured run's develop+verify (12 × 4.03 + 10 × 3.63 = **USD 84.66**, `MEASUREMENT.md` *Per stage*) are: **all develop+verify on Haiku saves ≤ USD 74.08 (7/8)** — rejected on quality; **supervisor on Haiku** saves ≤ 7/8 × (3 turns × 30 dispatches × USD 0.1028 all-bucket mean turn) **≈ USD 8.10** — an upper bound, since the supervisor's context is not in `MEASUREMENT.md` and its 3 turns/cycle is sprint's budget (`skills/sprint/SKILL.md:53`), not a measurement — rejected on judgement. **The recommended configuration saves USD 0 per sprint today**; the subagent trial's saving is **not measurable from current data** (no per-call figure exists for queue's duplicate search).
- **What would flip it:** a measured Haiku stage pass with no bounce and `conventions_resolved` non-null across a trial batch, scored on cost per closed ticket including reopens (the effort trial's method, 2026-11-26 note).

**Rejected alternatives, recorded so they are not re-opened:** a supervisor-asserted green tree (Q1); supervisor-held claims or conventions digests (Q2 items 2-3); Haiku or Sonnet stages (Q3). **Follow-on tickets: none filed** — the only candidate (Q2 item 1) is already applied where it is evidenced, and the Haiku subagent trial is already queued behind 0240 and 0254 by the 2026-11-26 note.

- 2026-12-10 — verify [b0c2] (run-20261210T152138Z): **not verified, handed to `queue`.** The frontmatter declares `qa_level: review`, and `.tickets/config.yml` has no `review:` block, so the level has no checklist to run. verify Step 2 says to stop rather than drop to a lower level, and it names `review` as not exempt. No AC was checked or ticked, and the design decision of 2026-12-02 is untouched. This is the constraint 0259 hit on 2026-12-01 and `FINDINGS-HELD.md` holds (2026-11-30): the declared `qa_level` must be one `.tickets/config.yml` configures. 0259's repair re-specified it at `qa_level: verify` with named QA-time checks. Which level a decision-only ticket uses here is `queue`'s call, not verify's. The AC digest matched at dc4deeb.
