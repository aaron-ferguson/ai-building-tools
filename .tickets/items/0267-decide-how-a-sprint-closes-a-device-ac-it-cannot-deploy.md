---
id: "0267"
title: Decide how a sprint closes a device AC it cannot deploy, observe whole, or reach production for
type: feature
next: design
status: in-progress
qa_level: verify
close_by: verify
qa_manual:
size: m
created: 2026-12-09
source: agent (consuming project, via retro)
parent:
blocked_by: []
relates: []
expects:
  - skills/verify/SKILL.md  # Step 3, Step 5
  - skills/queue/SKILL.md  # qa_manual
  - skills/sprint/SKILL.md
claimed_by: "db37"
claimed_at: 2026-12-11T03:48:56Z
touches:
slice:
ac_digest: AC1=d9d8fe48
---

## Problem

Three verify passes in a consuming project's sprint, 2026-12-08 (verify 0070: 5cd9, e4de, c7a0; verify 0082: b112), from the retro hand-off `.tickets/runs/retro-to-queue-2026-12-09.md` in Traitors-and-Allies (sprint run-20261202T013757Z) (U6):

> (a) verify Step 5's "the deploy belongs to this branch" assumes a deploy separate from a push;
> here a preview is built only by pushing the branch, and a driven dispatch says "do not push", so
> two passes handed off a device AC with no surface carrying the change. (b) A `qa_manual` AC naming
> four platforms closed on one observed plus the owner's acceptance of the rest; verify Step 3 ("an
> AC you cannot verify is a fail") and Step 5's waiting branch do not name partial observation with
> explicit acceptance. (c) An AC whose Given names production (0082 AC6) cannot close in a sprint
> confined to a `shared_branch`; the device check landed on the staging preview and was read as
> closing evidence.

## Open design question

The retro marked this the person's call, not a write:

1. Is "one platform observed plus the owner's explicit acceptance of the rest" a legitimate close for a
   `qa_manual` AC, or does it owe a re-spec narrowing the AC first (`queue` Step 1, narrowing)?
2. Should `queue` state, per device AC, the environment it can be checked in during a sprint (branch
   preview, staging, production), so an AC whose Given names production is not written into a sprint
   that cannot reach it?
3. Where a preview exists only after a push, may a driven `verify` push the branch to build it (a sync
   push under `git-conventions.md` *Pushing*), or does the dispatch hand the AC off as `waiting`?

## Functional requirements

- FR1 — The skills say what `verify` does in each of (a), (b) and (c), per the decision recorded in
  *Notes & decisions*. (Design writes the concrete FRs.)

## Acceptance criteria

- [ ] AC1 — Given a device AC in each of situations (a), (b) and (c), when a reviewer follows the changed
  skills, then each reaches exactly one outcome — close, fail, waiting, or re-spec — and it is the one the
  recorded decision names. Red: any situation with two readings, or none.

## QA plan

- **Specific checks:** design replaces AC1 with per-situation criteria; verify then walks each situation
  through the changed text.

## Out of scope

- Building any deploy or preview mechanism; this is about what a stage may conclude.

## Notes & decisions

- 2026-12-09 — queue: **minted, `next: design`** — the retro marked it a decision for the person, and
  trigger 1 applies (a decision blocks writing the criteria). Filed, not held: observed in three passes in
  a consuming project. Amend-first: no open row covers device ACs or `qa_manual` close rules.
