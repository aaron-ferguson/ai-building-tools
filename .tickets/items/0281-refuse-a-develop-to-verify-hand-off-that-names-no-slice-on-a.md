---
id: "0281"
title: Refuse a develop to verify hand-off that names no slice on a ticket with its own Progress
type: bug
next: develop
status: in-progress
qa_level: unit
close_by: develop
qa_manual:
size: s
created: 2026-12-22
source: agent
parent:
blocked_by: []
relates: ["0231"]
expects:
  - skills/queue/templates/handoff
  - tests/handoff.test.sh
  - .tickets/handoff
claimed_by: "b2b5"
claimed_at: 2026-12-26T23:13:16Z
touches:
  - skills/queue/templates/handoff
  - tests/handoff.test.sh
  - .tickets/handoff
ac_digest: AC1=ace68eb3 AC2=6fcca2f4
---

## Problem

Parked in this buffer 2026-12-20 from a consuming project's verify (Traitors-and-Allies 0099),
verbatim: "`./handoff <id> <tok> verify` accepted a develop -> verify hand-off without `--slice` on a
ticket whose `## Progress` holds one slice, leaving `slice:` empty; `./close` then refused the closing
verify ("ends at slice: <empty>, not at its last slice S1"), with every AC green. The refusal surfaces
one stage late and costs a develop session plus a second verify, because verify has no supported way
to set `slice:`; `handoff` could refuse develop -> verify without `--slice` on a sliced ticket, or
default it to the last slice when only one remains (pointer: templates/handoff, the develop -> verify
transition; templates/close, the seventh refusal)."

Still true at filing (2026-12-22): in `skills/queue/templates/handoff` every slice check sits inside
`if [ -n "$SLICE_GIVEN" ]` (~857); with no `--slice`, a develop -> verify hand-off on an item whose
own `## Progress` holds an unticked slice writes `next: verify` and leaves `slice:` as it was.
`close` reads `slice:` and refuses. The only stage that can repair it is develop, so one omitted flag
costs a develop session and a second verify.

## Functional requirements

- FR1 — `handoff` refuses a develop -> verify hand-off without `--slice` on an item that carries its
  own `## Progress` with at least one unticked slice, changing nothing. The refusal names the slices
  the leg could end at and the exact command, `./handoff <id> <token> verify --slice S<n>`, with
  `S<n>` the last unticked slice.
- FR2 — The refusal does not apply to an epic's child (no `## Progress` of its own), a ticket
  without `## Progress`, or a verify -> develop fail bounce, whose behaviour is unchanged.
- FR3 — `.tickets/handoff` in this repo is re-copied from the template in the same change.

## Acceptance criteria

- [ ] AC1 — Given a fixture backlog in `tests/handoff.test.sh` whose item has `## Progress` with one
  unticked slice S1 at `next: develop`, claimed, when `./handoff <id> <token> verify` runs without
  `--slice`, then it exits non-zero, its stderr contains `--slice S1`, and the item and `QUEUE.md`
  are byte-identical to before. Red under the mutation deleting the refusal.
- [ ] AC2 — Given the same fixture without `## Progress`, when the same command runs, then it exits 0
  and the item is at `next: verify`; and given the sliced fixture at `next: verify`, a `./handoff
  <id> <token> develop` without `--slice` still exits 0. Asserted in `tests/handoff.test.sh`; red
  under a mutation that applies the refusal to every develop -> verify hand-off.

## QA plan

- **Why that level:** a script's refusal over a fixture backlog.
- **Specific checks:** AC1, AC2 under their mutations; the full `tests/*.test.sh` suite green.

## Out of scope

- Defaulting `--slice` to the last slice: a guessed leg is the silent state this refusal exists to
  prevent.
- A verify-side way to set `slice:` (verify writes no frontmatter it does not own).

## Notes & decisions

- 2026-12-22 — queue (Traitors-and-Allies findings gate after retro 62b942ea): filed from a
  consuming project's finding, which is the confirmation this repo's rule asks for. Amend-first test:
  no open row covers handoff's slice arguments (0231, 0243 and 0256 are done). Chose refusal over the
  finding's default-to-last-slice alternative: refusing names the fix at the moment it is cheap, and
  a default would make a multi-slice leg's end a guess. Routed `develop`: a script change, no
  decision left. Ranked below 0274: both are defects in every using project, and 0274 recurred three
  times.
