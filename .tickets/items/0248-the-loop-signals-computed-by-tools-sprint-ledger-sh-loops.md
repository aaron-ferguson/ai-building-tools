---
id: "0248"
title: the loop signals, computed by `tools/sprint-ledger.sh loops` from the run log and the items at each outcome's commits; additive, so `--drive` still counts until S2 (FR7–FR13, FR6's S1 line)
type: feature
next: develop
status: in-progress
qa_level: unit
close_by: verify
size:
created: 2026-11-29
source: split
parent: "0244"
blocked_by: []
relates: []
expects:
claimed_by: "ec42"
claimed_at: 2026-11-29T19:22:59Z
touches:
  - tools/sprint-ledger.sh
  - tests/sprint-ledger.test.sh
  - CHANGELOG.md
ac_digest: AC2=83a7a2ba AC6=1e44df79 AC7=ca21624e AC8=c972eec3 AC9=93ec846d AC10=fb878eed
---

## Outcome

Slice S1 of 0244. The outcome, the problem and the NFRs belong to the outcome: [items/0244-make-sprint-judge-loops-and-likely-loops-itself-instead-of.md](0244-make-sprint-judge-loops-and-likely-loops-itself-instead-of.md).

## Functional requirements

- FR13 — `loops` keeps the ledger's privacy invariant (the file's header): it prints ids, stage names,
  verdict-derived words, `detail` pointers, timestamps and sums, and no other field of any event.


## Acceptance criteria

- [ ] AC2 — Given a `tests/sprint-ledger.test.sh` fixture (a scratch git repo with an item, plus a run
  log) in which ticket 0901 has two consecutive `stage: verify` outcomes to `next: develop`, a develop
  outcome between them that changes neither `ac_digest:` nor a ticked slice, and distinct `detail`
  pointers, when `tools/sprint-ledger.sh loops --run <log> --repo <fixture>` runs, then it exits 0 and
  prints `LIKELY-LOOP 0901 from verify to next: develop x2` naming both `detail` pointers in order. Red:
  no `loops` subcommand.
- [ ] AC6 — Given AC2's fixture with progress between the two verify outcomes, run once per kind (the
  develop outcome's commit ticks `S2`; queue restamps `ac_digest:`; an `escalation_answered` event
  naming 0901 sits between them), when `loops` runs, then it prints no `LIKELY-LOOP` for 0901, and its
  `PROGRESS 0901` line names that kind. Red: a loop reported across real progress.
- [ ] AC7 — Given AC2's fixture followed by a verify `pass` outcome for 0901 and then one more verify →
  develop re-entry, when `loops` runs, then 0901's `TICKET` line reads `reentries=1` and
  `window=pass`, and it has no `LIKELY-LOOP` line. Red: counts carried across a pass.
- [ ] AC8 — Given a fixture with three re-entries for one ticket, each with progress, and `bounce_max: 2`
  in `--config`, when `loops` runs, then it exits 0 with `REVIEW <id> reentries 3 > bounce_max 2` and no
  `LIKELY-LOOP`. With `bounce_max: 0` and one re-entry it prints `REVIEW`. With `bounce_max: x` it exits
  1 naming `bounce_max`. Red: `REVIEW` absent, or a malformed value accepted.
- [ ] AC9 — Given a log with a `loop_addressed` event naming 0901, when `loops` runs, then it prints
  `ADDRESSED 0901 <ts> <action>`. A log with no re-entries prints `NO-LOOPS`. A malformed log line exits
  1, `--repo` at a non-git directory exits 1, and a missing `--run` exits 2.
- [ ] AC10 — Given a fixture log whose events carry a sentinel string in a field FR13 does not list
  (e.g. an `escalation` sentence or a `prompt`), when `loops` runs, then the sentinel is absent from its
  output. Red: an event echoed whole.


## Notes & decisions

- Split from 0244 on 2026-11-29 (`./capture --split`). Its notes and QA evidence from before the split stay in the outcome.

## QA evidence
