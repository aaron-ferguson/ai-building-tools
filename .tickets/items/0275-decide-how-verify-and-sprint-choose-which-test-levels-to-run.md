---
id: "0275"
title: Decide how verify and sprint choose which test levels to run, and when
type: feature
next: design
status: in-progress
qa_level: verify
close_by: verify
qa_manual:
size: l
created: 2026-12-13
source: user
parent:
blocked_by: []
relates: []
expects:
  - skills/verify/SKILL.md
  - skills/sprint/SKILL.md
claimed_by: "ccd3"
claimed_at: 2026-12-13T21:00:08Z
touches:
slice:
ac_digest: AC1=7ecbb8b7
---

## Problem

Asked for by the person, 2026-12-12, during Traitors-and-Allies sprint run-20261212T073909Z. Every
suite there can run unattended in a cloud session (unit, types, schema, integration, realtime and 78
e2e specs all passed), but the slow ones take minutes (e2e about five). The project said e2e is never
auto-run and verify asks first, so a sprint-dispatched verify of its 0104 (`qa_level: e2e`) could ask
nobody and left the ticket `waiting` with no code owed.

Wanted: the sprint supervisor and verify decide per ticket and per sprint when each level earns its
time — run a slow suite, or one spec of it, where it covers what a faster test cannot (a real
database, a change signal, browser layout, a multi-device flow). In a multi-ticket sprint it may be
right to defer the full suite and run it once over all the changes before the branch goes to main, and
sometimes right to run part of it sooner (a ticket whose risk only e2e sees, or one a later ticket
builds on). That project requires its full suite before any push to main, which deploys production,
and its pre-push hook enforces it.

Today neither skill says this: verify's level is fixed by `qa_level`, and sprint has no sprint-end
full-suite gate.

## Open design question

- **Question:** does `qa_level` stay the floor verify must discharge per ticket while verify and sprint
  may choose a narrower slice of a slow level (one spec) per ticket plus a sprint-end full run of it,
  or does a sprint-end full run discharge the slow level for every ticket in the sprint?
- **Why it blocks specification:** whether verify may close a `qa_level: e2e` ticket before the e2e
  suite has run in full decides every AC, and the close rule in `.tickets/close`.
- **Settle it with:** `/ai-building-tools:design`.

## Acceptance criteria

- [ ] AC1 — Given the design answer, when this row is re-specified, then its ACs replace this line.

## Notes & decisions

- 2026-12-13 — retro: **filed** from `.tickets/FINDINGS.md` (2026-12-12). Filed, not held: the person
  asked for it and it was observed in a consuming project. `next: design`: the semantics of `qa_level`
  under a sprint are a decision before they are FRs.
