---
id: "0263"
title: Assign each acceptance criterion only to a slice and a stage that can discharge it
type: bug
next: verify
status: in-progress
qa_level: verify
close_by: verify
qa_manual:
size: s
created: 2026-11-30
source: external:traitors-0060-retro-proposals
parent:
blocked_by: []
relates: []
expects:
  - skills/queue/SKILL.md
  - skills/verify/SKILL.md
claimed_by: "2c17"
claimed_at: 2026-12-01T18:42:29Z
touches:
slice:
ac_digest: AC1=03aa2b66 AC2=8675ffba AC3=0afbfb3b AC4=5dfcf3cd
---

## Problem

Two ways a consuming project's ticket carried an AC its assigned owner could not discharge. Quoted
from `.tickets/traitors-0060-retro-proposals.md`:

> §3 — Queue refuses a Progress line that assigns an AC to a slice when one of the AC's clauses
> can only come true in a later slice. Failing that, verify's leg rule says the clause is deferred to
> the closing verify and recorded in Notes. That is the decision this session made ad hoc.
> **Evidence.** 0060 S9 "discharges AC4", but AC4's client-supplied-outcome clause needed S11's
> contract drop (verify 4680).

> §6 — An AC that is discharged only by CI on a pushed throwaway branch, where pushing is reserved
> to the person, needs `qa_manual:` filled, or phrasing that gives the AC to the stage that may push.
> 0058 AC2 left both develop and verify unable to discharge it.

Checked at the sweep: verify's *A sliced ticket is verified once per leg* checks "that leg's ACs
literally" with no case for a clause that only a later slice can make true; queue's `qa_manual:`
paragraph covers a device or a person's eye, not an action reserved to a person.

## Functional requirements

- FR1 — `skills/queue/SKILL.md`, where it describes writing `## Progress`, says a slice line names an AC only when every clause of that AC can be true at the end of that slice; an AC with a later-slice clause is named on the later slice.
- FR2 — `skills/verify/SKILL.md`'s leg rule says that where a leg's AC still holds a clause only a later slice can make true, that clause is deferred to the closing verify and recorded in *Notes & decisions*, never failed on the leg and never ticked.
- FR3 — `skills/queue/SKILL.md`'s `qa_manual:` paragraph says an AC discharged only by an action reserved to a person (a push, a deploy, a release) is written to `qa_manual:` naming that person, or phrased so a stage that may take the action owns it.

## Non-functional requirements

No dimension row applies: a prose change to two skills. The always-on rules in `CONVENTIONS_CORE.md` apply.

## Acceptance criteria

- [ ] AC1 — Given `skills/queue/SKILL.md`, when the `## Progress` writing guidance is read, then it forbids naming an AC on a slice before the slice that makes its last clause true. Red if the rule is absent or sits only in verify.
- [ ] AC2 — Given `skills/verify/SKILL.md`'s leg rule, when read, then it defers a later-slice clause to the closing verify with a Notes record, and says the leg neither fails nor ticks on it. Red if any of the three is missing.
- [ ] AC3 — Given `skills/queue/SKILL.md`'s `qa_manual:` paragraph, when read, then it covers an AC needing an action reserved to a person, with both exits (`qa_manual:` naming the person, or phrasing for the stage that may act). Red if only the device case remains.
- [ ] AC4 — Given the change, when `for t in tests/*.test.sh; do "$t" || exit 1; done` runs, then it is green.

## QA plan

Mechanical, run at QA time and **not committed as a guard** (this repo's *No new guard greps prose*):
collapse newlines in each named file and grep a short phrase inside the named paragraph; then the full
suite. Whether each statement carries the AC is a reading, recorded in QA evidence.

## Out of scope

A `./capture` or `./handoff` refusal for a later-slice clause: telling which slice makes a clause
true is a reading, not something a script can parse.

## Notes & decisions

- 2026-11-30 queue (findings sweep, tail of run-20261130T062412Z) — Filed from the FINDINGS entry pointing at `.tickets/traitors-0060-retro-proposals.md`, items 3 and §6's `qa_manual:` bullet; consumer-confirmed. Clustered: both are an AC assigned to an owner (a slice, a stage) that cannot discharge it. Amend-first test: no open ticket carries AC assignment (0256 is how a child is split, not where an AC sits), so minted. Routed `develop`: no surface, no open decision. `qa_level: verify`: no `review:` block in `config.yml`.
- 2026-12-01 develop [020b] — Built in 8beb9e28. FR1: queue Step 2's *Amend first* paragraph, which is where `## Progress` slicing is described, gains a sentence directly after the "Slice Vertically and Thinly" citation — consistent with 0256's "every AC on exactly one line": the AC still sits on one line, the later one. FR2: verify's *A sliced ticket is verified once per leg* — after "tick no AC", defer to the closing verify, record in *Notes & decisions*, neither fails nor ticks. FR3: queue's `qa_manual:` paragraph, before "It does not replace `qa_level`", both exits. The consumer's own id for the push case (0058) was left out of the skill text: `tests/citations.test.sh` would resolve it against this repo's unrelated 0058. Sizes: queue 55,7xx (argued 54,095), verify 46,972 (argued 45,522 + 5,000 margin; ~3.5 KB left). Whole suite green. No guard committed. Mutation claims: none made.
