---
id: "0262"
title: Settle a gap class in the verify round that first finds it, not one sample per round
type: bug
next:
status: done
qa_level: verify
close_by: verify
qa_manual:
size: m
created: 2026-11-30
source: external:traitors-0060-retro-proposals
parent:
blocked_by: []
relates: []
expects:
  - skills/verify/SKILL.md
  - skills/develop/SKILL.md
  - skills/queue/SKILL.md
claimed_by:
claimed_at:
touches:
slice:
ac_digest: AC1=5b18c76e AC2=ab18852a AC3=30acaeff AC4=b423711b AC5=373b141a
closed: 2026-12-01
---

## Problem

A consuming project (Traitors-and-Allies) paid for one gap class several verify rounds over. Quoted
from `.tickets/traitors-0060-retro-proposals.md` §1, *Evidence*:

> 0060 S9 took five verifies (4680, 7f92, d72b, 44e3, 10b2) and S3 four or more (88d7,
> fd6b, 8667, da33, 9757, 9aed), each adding gaps of the same class, about USD 34 on S3 alone. d72b's
> whole-surface sweep (33 mutations) found four guards no earlier round had listed. A rule-plus-list
> constraint was built as the list only, and `isHostStale()` and `roleFromRealtime` were missed. A
> "no route to a collision" carve-out was taken twice and then broken by the next-game name confirm.
> A per-entry sweep of AC16's 66 registry entries found nine mapped guards that never drove their
> site. A develop "already has by-name assertions" claim was false for `resolve_vote_at_deadline`
> `caller:`.

The proposal's parts 1, 3, 4 and 5 are carried here. Checked against the tree at the sweep: verify
Step 3 has *Where the AC is a quantifier, named mutations sample it and only a sweep settles it*, but
the clause table it builds first (*Before any clause mutation, enumerate every AC into a clause
table*) says nothing of a quantifier over a code surface, so the sweep rule fires late — reach, not a
missing rule. Neither develop nor queue says anything about registries, rule-plus-list constraints or
carve-outs.

## Functional requirements

- FR1 — `skills/verify/SKILL.md` Step 3's clause-table paragraph says that where an AC quantifies over a code surface (*every caller*, *each site*), every guard in that surface is a row of the round-one table, found mechanically, and points at the existing quantifier-sweep rule rather than restating it. (part 1)
- FR2 — `skills/queue/SKILL.md` Step 2 says a constraint that states a rule and then a list says which is the contract: either the list is examples and the rule governs, or the list is every site, with the grep that found them named in the ticket. (part 3)
- FR3 — `skills/develop/SKILL.md` and `skills/verify/SKILL.md` each say a carve-out from a categorical constraint ("no route to X", "cannot reach Y") is taken only with a recorded probe that tried the route; a reasoned absence is not evidence. (part 4)
- FR4 — `skills/develop/SKILL.md` Step 5 says that where the change maps sites to guards (a registry, a table of call sites), develop runs a per-entry mutation sweep over the whole map before every hand-off and records the tally, and that a claim a site "already has" an assertion is proved by mutating that site, never by reading. (part 5)

## Non-functional requirements

No dimension row applies: a prose change to three skills, with no data, UI, schema or dependency.
The always-on rules in `CONVENTIONS_CORE.md` apply.

## Acceptance criteria

- [x] AC1 — Given `skills/verify/SKILL.md` Step 3, when the clause-table paragraph is read, then it puts every guard of a quantified code surface into the round-one table and cites the quantifier-sweep rule. Red if the statement sits only under the later quantifier paragraph, where it already fires late.
- [x] AC2 — Given `skills/queue/SKILL.md` Step 2, when read, then it requires a rule-plus-list constraint to say which is the contract and to name the grep when the list is exhaustive. Red if only one of the two readings is offered.
- [x] AC3 — Given `skills/develop/SKILL.md` and `skills/verify/SKILL.md`, when each is read, then each requires a recorded probe for a carve-out from a categorical constraint. Red if either skill lacks it.
- [x] AC4 — Given `skills/develop/SKILL.md` Step 5, when read, then it requires a per-entry sweep of a site-to-guard map before every hand-off with its tally recorded, and proof by mutation for an "already asserted" claim. Red if the sweep is left to verify or allowed by sample.
- [x] AC5 — Given the change, when `for t in tests/*.test.sh; do "$t" || exit 1; done` runs, then it is green.

## QA plan

Mechanical, run at QA time and **not committed as a guard** (this repo's *No new guard greps prose*):
for each AC, collapse newlines in the named file and grep a short phrase inside the named step; then
the full suite. Whether each statement carries what the AC says is a reading, recorded in QA evidence.

## Out of scope

The proposal's part 2 — routing to a queue re-spec *after the second bounce*. A fixed bounce count
is the rule 0244 replaced: sprint's *A re-entry is routed, never counted* and *Whether a ticket is
looping is your judgement, never a count's* already route a `LIKELY-LOOP` to `queue`. Not filed.

## Notes & decisions

- 2026-11-30 queue (findings sweep, tail of run-20261130T062412Z) — Filed from the FINDINGS entry pointing at `.tickets/traitors-0060-retro-proposals.md`, item 1; consumer-confirmed. Amend-first test: no open ticket's outcome is verify-round economy (0128 is cost by sprint shape, not by gap class), so minted. One outcome — a gap class closed in the round it is first found — so parts 1, 3, 4, 5 are FRs of one ticket. Part 2 is out of scope against the 0244 decision. Routed `develop`: no surface, no open decision. `qa_level: verify`: no `review:` block in `config.yml`.
- 2026-12-01 develop [020b] — Built in the commit before this hand-off. FR1: one sentence inside verify Step 3's clause-table paragraph (*Before any clause mutation…*), after the row enumeration, pointing at "the quantifier-sweep rule below" rather than restating it. FR2: its own paragraph in queue Step 2 directly after *An FR stating what a mechanism is…*, offering both readings and naming the grep for the exhaustive one. FR3: develop Step 5 (in the new map-sweep paragraph after *A mutation sweep enumerates from the AC text*) and verify Step 3 (own paragraph after *Never trust a mutation you did not run*). FR4: develop Step 5, same paragraph — every entry, before every hand-off, tally recorded, "a sample is not the sweep", and proof-by-mutation for "already has". Sizes: develop 57,378 (argued 56,655, margin to 61,655), queue 55,263 (argued 54,095), verify 46,813 (argued 45,522; ~3.7 KB left — 0263 also grows it). Whole suite green. No guard committed (Out of scope via *No new guard greps prose*). Mutation claims: none made.

- 2026-12-01 verify [a2f3] — PASS. Each AC was checked against its named section (table under *QA evidence*). The FR1 sentence sits inside the clause-table paragraph, between its row-enumeration sentence and the *A Given row* sentence. It reads correctly but splits the Given-row guidance from the enumeration it qualifies, which is a placement note and not a red.

## QA evidence

Conventions: ../ai-building-conventions (resolved from `.tickets/config.yml` `conventions.path`)
Commands run, verbatim: `for t in tests/*.test.sh; do "$t" || true; done` (`commands.unit_by_file`, every file reporting) — 51 files, every tally `0 failed`, none ABORTED; QA-plan clause check run from the session scratchpad (newline-collapsed, case-insensitive phrase per clause inside the named section; not committed, per *No new guard greps prose*) — `37 passed, 0 failed` across 0261/0262/0263.
Executed copy: the repo copy under `skills/` (the change under test); the session itself ran the installed 0.9.54 skill, which predates it.
Tree: `git status --porcelain` empty at Step 2 and after the last check in both repos; dirty set empty, so the advisory intersection is empty.
Suite-can-red control: 6,000 bytes appended to `skills/verify/SKILL.md` → `tests/skill-size.test.sh` `44 passed, 1 failed` (`FAIL skills/verify/SKILL.md is 52972 bytes … over the 5000 margin`); restored by path → `45 passed, 0 failed`.
Clause-row mutation: each phrase deleted from an in-memory copy of its section reds its row (37/37); the tree was not touched. This proves the QA-time grep can red, nothing more — whether each sentence says what the AC says is a reading, recorded per row below.

| AC | Clause rows (section) | Result |
|---|---|---|
| AC1 | "Where an AC quantifies over a code surface"; "every guard in that surface is a row of the round-one table"; "the quantifier-sweep rule below" — inside the *Before any clause mutation* paragraph, `skills/verify/SKILL.md` | PASS 3/3. Control: the statement is in the clause-table paragraph and **not** in the later quantifier paragraph |
| AC2 | "says which is the contract"; reading 1 "the list is examples and the rule governs"; reading 2 "the list is every site and the ticket names the grep" — `skills/queue/SKILL.md` Step 2 | PASS 3/3. Both readings are offered |
| AC3 | develop: "…is taken only with a recorded probe" (`skills/develop/SKILL.md` Step 5); verify: "passes only on a recorded probe that tried the route" (`skills/verify/SKILL.md` Step 3) | PASS 2/2 |
| AC4 | "where the change maps sites to guards"; "sweep every entry before every hand-off"; "record the tally"; "a sample is not the sweep"; "leaving it to `verify` buys a round per missed entry"; "proved by mutating that site, never by reading" — `skills/develop/SKILL.md` Step 5 | PASS 6/6 |
| AC5 | `commands.unit_by_file`, 51 files | PASS, every file `0 failed`. Suite-can-red control above |
| NFR | No dimension row. Always-on: no prose guard was added (*No new guard greps prose*); skill sizes are inside the margin (`tests/skill-size.test.sh` green) | PASS |

Verdict: **PASS**.
