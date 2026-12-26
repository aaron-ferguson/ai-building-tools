---
id: "0279"
title: Decide where ./park --repo commits when the tools checkout sits on a main only a release may push
type: bug
next: design
status: in-progress
qa_level: unit
close_by: verify
qa_manual:
size: s
created: 2026-12-15
source: agent (consuming project, via retro)
parent:
blocked_by: []
relates: []
expects:
  - skills/queue/templates/park
  - references/CONVENTIONS.md
claimed_by: "c876"
claimed_at: 2026-12-26T23:10:37Z
touches:
slice:
ac_digest: AC1=091eb93d
---

## Problem

A consuming project's session routes a finding about the tools with `./park "<entry>" --repo
../ai-building-tools`, which commits on whatever branch that checkout has, normally `main`. This
repo's `main` is pushed only through `tools/release` or the person's approval, so those commits stay
local and the checkout diverges from `origin/main` with every park. On 2026-12-14 a sprint retro found
it 7 ahead / 66 behind and had to treat the tools repo as unavailable (`retro` Step 3), leaving 13 of
the 25 entries its findings gate counted undrainable. On 2026-12-15 it was 4 ahead again, all four
of them parks.

Candidates from the finding: `./park --repo` refuses or warns on a target behind its remote; or the
sprint findings gate counts only buffers in repos the retro can reach. A third: parks into another
repo land on a branch that repo's rules let the parking session push.

## Acceptance criteria

- [ ] AC1 — A consuming project's `./park --repo <tools checkout>` cannot leave that checkout in a
  state where an unattended retro must treat it as unavailable without saying so at park time.

## Notes & decisions

- 2026-12-15 — filed by retro from a consuming project's 2026-12-14 sprint-retro finding, re-observed
  2026-12-15; next: design because the choice is which branch a cross-repo park belongs on.
- 2026-12-15 — retro, same pass: a consuming project's retro draining this buffer commits here too, one commit per `./drain`. This pass left `main` 42 ahead of `origin/main` with nobody to approve the push, so the divergence this row describes is produced by retro as well as by `./park --repo`; the design should cover both writers.
