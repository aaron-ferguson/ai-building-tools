---
id: "0248"
title: the loop signals, computed by `tools/sprint-ledger.sh loops` from the run log and the items at each outcome's commits; additive, so `--drive` still counts until S2 (FR7–FR13, FR6's S1 line)
type: feature
next:
status: done
qa_level: unit
close_by: verify
size:
created: 2026-11-29
source: split
parent: "0244"
blocked_by: []
relates: []
expects:
claimed_by:
claimed_at:
touches:
ac_digest: AC2=83a7a2ba AC6=1e44df79 AC7=ca21624e AC8=c972eec3 AC9=93ec846d AC10=fb878eed
closed: 2026-11-29
---

## Outcome

Slice S1 of 0244. The outcome, the problem and the NFRs belong to the outcome: [items/0244-make-sprint-judge-loops-and-likely-loops-itself-instead-of.md](0244-make-sprint-judge-loops-and-likely-loops-itself-instead-of.md).

## Functional requirements

- FR13 — `loops` keeps the ledger's privacy invariant (the file's header): it prints ids, stage names,
  verdict-derived words, `detail` pointers, timestamps and sums, and no other field of any event.


## Acceptance criteria

- [x] AC2 — Given a `tests/sprint-ledger.test.sh` fixture (a scratch git repo with an item, plus a run
  log) in which ticket 0901 has two consecutive `stage: verify` outcomes to `next: develop`, a develop
  outcome between them that changes neither `ac_digest:` nor a ticked slice, and distinct `detail`
  pointers, when `tools/sprint-ledger.sh loops --run <log> --repo <fixture>` runs, then it exits 0 and
  prints `LIKELY-LOOP 0901 from verify to next: develop x2` naming both `detail` pointers in order. Red:
  no `loops` subcommand.
- [x] AC6 — Given AC2's fixture with progress between the two verify outcomes, run once per kind (the
  develop outcome's commit ticks `S2`; queue restamps `ac_digest:`; an `escalation_answered` event
  naming 0901 sits between them), when `loops` runs, then it prints no `LIKELY-LOOP` for 0901, and its
  `PROGRESS 0901` line names that kind. Red: a loop reported across real progress.
- [x] AC7 — Given AC2's fixture followed by a verify `pass` outcome for 0901 and then one more verify →
  develop re-entry, when `loops` runs, then 0901's `TICKET` line reads `reentries=1` and
  `window=pass`, and it has no `LIKELY-LOOP` line. Red: counts carried across a pass.
- [x] AC8 — Given a fixture with three re-entries for one ticket, each with progress, and `bounce_max: 2`
  in `--config`, when `loops` runs, then it exits 0 with `REVIEW <id> reentries 3 > bounce_max 2` and no
  `LIKELY-LOOP`. With `bounce_max: 0` and one re-entry it prints `REVIEW`. With `bounce_max: x` it exits
  1 naming `bounce_max`. Red: `REVIEW` absent, or a malformed value accepted.
- [x] AC9 — Given a log with a `loop_addressed` event naming 0901, when `loops` runs, then it prints
  `ADDRESSED 0901 <ts> <action>`. A log with no re-entries prints `NO-LOOPS`. A malformed log line exits
  1, `--repo` at a non-git directory exits 1, and a missing `--run` exits 2.
- [x] AC10 — Given a fixture log whose events carry a sentinel string in a field FR13 does not list
  (e.g. an `escalation` sentence or a `prompt`), when `loops` runs, then the sentinel is absent from its
  output. Red: an event echoed whole.


## Notes & decisions

- Split from 0244 on 2026-11-29 (`./capture --split`). Its notes and QA evidence from before the split stay in the outcome.
- **2026-11-29 (develop `ec42`) — built.** `b91b3ce` (the `loops` mode, its tests, the CHANGELOG
  `## Unreleased` line that is FR6's S1 half), `c3b7a0b` (two guards tightened after mutation).
  The FRs this slice builds are 0244's FR7–FR12 plus FR13 here. Whole suite green at `c3b7a0b`, clean
  tree.
- **Where FR10 reads two ways, AC6 settles it, and the code follows AC6.** FR10 says a no-progress re-entry
  has "no progress since the ticket's previous outcome". Read literally, AC6's S2-tick case fails: the
  slice is ticked by the *develop* outcome, and the verify outcome after it cites no commit, so the
  one-step comparison into the second re-entry sees no change. So progress is counted **since the
  ticket's previous re-entry**, or since its window start for the first one. A re-entry spends the
  progress before it (the `no-reset` mutation below pins that). This only removes an ambiguity, so it is
  recorded here rather than sent to design. `usd_since_progress` sums `cost_usd` over the outcomes
  *after* the one at which progress was seen. The window's opening `pass` outcome counts, which is why
  AC7's fixture reads 1.25.
- **Shape choices the FRs leave open**, each one in the code comment as well:
  - `commits` and `cost_usd` are read at the outcome event's top level, where the stage-outcome schema
    puts them. A batched outcome's `cost_usd` is attributed whole to every ticket it names.
  - A commit missing from `--repo` reads as unchanged, not as a refusal, so the result is a false
    `LIKELY-LOOP` that the supervisor judges, never a stopped run.
  - When the item has no state yet (a first outcome with no commits), a later outcome compares against
    the parent of its own first commit.
  - Mixed `next` values in one run print as `a/b`.
  - The log reader is strict: unlike `read_run`, which skips a partial trailing line, a malformed line
    exits 1 naming its line number, as AC9 requires. An empty log prints `NO-LOOPS`.
  - FR11's "nothing else" is taken literally. A log with a `loop_addressed` event but no re-entry
    prints only `NO-LOOPS`.
- **FR13 against FR11's `ADDRESSED <action>`.** `action` is not in FR13's list and nothing bounds it to
  a word (FR16 is S2's), so it prints only when it is one token (`[A-Za-z0-9_.:/=+-]{1,64}`). Anything
  longer prints as `(action withheld: not a single word)`. AC10 asserts both. `detail` is printed with
  its whitespace collapsed.
- **0243 check (0244 *Out of scope*).** FR9(b) reads `- [x] S<n>` under the ticket's own `## Progress`.
  For a post-0243 child slice, a tick lands in the epic only at `./close`, so (b) fires for a legacy
  single-file sliced item. For a child, (a) and (c) carry the signal, and that is the right reading,
  since a child's own re-entry ticks nothing.
- **Mutation sweep (run, not reasoned)**: each line below is a mutation of `tools/sprint-ledger.sh` at
  the committed state, restored with `git checkout --`, with a control run at 315/0 afterwards. Rows are
  the ACs' clauses.

  | AC clause | mutation | FAILs |
  |---|---|---|
  | AC7 "counts carried across a pass" | the window never opens at `pass` | 2 |
  | AC6 "an `escalation_answered` event naming 0901" | `APPROVAL_EVENTS = ()` | 3 |
  | AC6 "queue restamps `ac_digest:`" | digest comparison disabled | 3 |
  | AC6 "ticks `S2`" | ticked-set growth disabled | 3 |
  | AC8 "`reentries 3 > bounce_max 2`", "`bounce_max: 0` and one re-entry" | `>` to `>=` | 1 |
  | AC8 "With `bounce_max: x` it exits 1 naming `bounce_max`" | validation dropped | 0 at first, then 3 |
  | AC10 "the sentinel is absent from its output" | `action` printed unfiltered | 2 |
  | AC2 "two consecutive" (progress spent by a re-entry) | no reset after a re-entry | 0 at first, then 1 |
  | AC9 "A malformed log line exits 1" | malformed line skipped | 2 |
  | AC9 "a missing `--run` exits 2" | `--run` not required | 1 |

  Two first-pass survivors were fixed in `c3b7a0b`. The validation survived because Python's traceback
  for `int("x")` names the function `loops_bounce_max`, which satisfied a bare `bounce_max` needle. The
  assertion now pins the refusal's own text. Not swept: AC9's non-git `--repo` and AC2's exit 0, each a
  direct `rc_is`. AC10's escalation and `prompt` sentinels are absent by construction, because no code
  path reads those fields.

- **2026-11-29 (verify `46d8`) — PASS.** A survivor to publish, not a FAIL: merging no-progress
  re-entries from *different* stages into one run (`run["stage"] == stage` dropped, M5 below) leaves
  the whole suite green. That pins 0244 FR10's "from the same `stage`" clause, which no AC of this slice
  states. AC2's named outcome holds under M5, because its fixture is two verify re-entries. So the
  clause is recorded as unguarded and left uncovered here, and no guard was invented for it.

## QA evidence

Conventions: ../ai-building-conventions

Level `unit` (frontmatter; the outcome's QA plan does not restate it). Command, from `config.yml` `commands.unit_by_file`,
verbatim: `for t in tests/*.test.sh; do "$t" || true; done`. Result: all 50 files print `N passed, 0 failed`.
`tests/sprint-ledger.test.sh` reports `315 passed, 0 failed`. No lint or typecheck is configured. Copy executed: the repo
checkout (`tools/sprint-ledger.sh` is run directly, not from the plugin cache). `./next --ac-digest 0248 --check`
reported `0248: ac_digest matches`.

Tree: `git status --porcelain` was empty at Step 2, empty after the sweep's control run, and empty at the
verdict. The dirty set is empty, so the intersection with the evidence set is empty and the verdict is not advisory.
Evidence set: `tools/sprint-ledger.sh`, `tests/sprint-ledger.test.sh`, `CHANGELOG.md`, `.tickets/config.yml`.

Clause table, with mutations. Each mutation was applied to `tools/sprint-ledger.sh` at `81d3dd6` and confirmed
as a non-empty diff (1 line). The file was restored with `git checkout -- tools/sprint-ledger.sh`, and the control
run afterwards was `315 passed, 0 failed`.

| AC | clause | mutation | result |
|---|---|---|---|
| AC2 | Given: two consecutive verify→develop, develop changing neither digest nor slice | M5: no-progress runs merge across stages | **green (survivor)**: AC2's outcome still holds, but 0244 FR10's "same `stage`" is unguarded |
| AC2 | exits 0 | M4: exit 3 | 7 FAIL |
| AC2 | prints `LIKELY-LOOP 0901 from verify to next: develop x2` | M1: run needs 3 | 4 FAIL |
| AC2 | naming both `detail` pointers | M3: only the first | 1 FAIL |
| AC2 | in order | M2: reversed | 1 FAIL |
| AC6 | Given: develop commit ticks `S2` | M6: slice growth ignored | 4 FAIL |
| AC6 | Given: queue restamps `ac_digest:` | M7: digest ignored | 3 FAIL |
| AC6 | Given: an `escalation_answered` event naming 0901 | M8: only `scope_amended` counts | 2 FAIL |
| AC6 | qualifier: naming 0901 | M10: any ticket's event counts | 1 FAIL |
| AC6 | no `LIKELY-LOOP` (each kind; the three fixtures differ in kind) | M6, M7, M8 | red per kind |
| AC6 | `PROGRESS 0901` names that kind | M9: generic word | 4 FAIL |
| AC7 | Given: a pass, then one more re-entry / `reentries=1`, no LIKELY-LOOP | M11: window never opens at pass | 2 FAIL |
| AC7 | `window=pass` | M12: label `run-start` | 1 FAIL |
| AC8 | three re-entries each with progress → no LIKELY-LOOP | M17: progress never seen | 6 FAIL |
| AC8 | `REVIEW <id> reentries 3 > bounce_max 2` | M14: REVIEW dropped | 3 FAIL |
| AC8 | `>` (3 at bounce_max 3 is not REVIEW) | M13: `>=` | 1 FAIL |
| AC8 | `bounce_max: 0` and one re-entry prints REVIEW | M15: 0 read as the default | 2 FAIL |
| AC8 | `bounce_max: x` exits 1 naming `bounce_max` | M16: validation dropped | 3 FAIL |
| AC9 | `ADDRESSED 0901 <ts> <action>` | M18: dropped | 2 FAIL |
| AC9 | no re-entries prints `NO-LOOPS` | M19: prints empty | 1 FAIL |
| AC9 | malformed line exits 1 | M20: line skipped | 2 FAIL |
| AC9 | non-git `--repo` exits 1 | M21: check dropped | 1 FAIL |
| AC9 | missing `--run` exits 2 | M22: defaults to /dev/null | 1 FAIL |
| AC10 | an event echoed whole (`escalation` sentinel) | M23: first event's JSON appended | 2 FAIL |
| AC10 | `prompt` sentinel absent | M25: dispatch prompts appended to ADDRESSED | 1 FAIL |
| AC10 | a free-text `action` is withheld | M24: action printed unfiltered | 2 FAIL |

NFRs: the ticket defers them to 0244, which has no NFR section, so no rows were checked. Always-on
(`CONVENTIONS_CORE.md`):
- Inputs are validated at the top: `--run` is required, unknown arguments exit 2, and `bounce_max` is validated.
- Failures are loud: a malformed log line exits 1, and so does a non-git `--repo`.
- Silent case: a commit that cannot be read is treated as "unchanged", and `git` stderr is discarded. This is
  documented in the build notes as producing a false `LIKELY-LOOP` that the supervisor judges, never a hidden
  pass, so it is accepted.
- Privacy (FR13): no new log field or egress was added. The mode reads the log and git and prints to stdout, and
  AC10 pins what it prints.
- Release note: develop already wrote the `## Unreleased` line in `CHANGELOG.md` at `b91b3ce`. It was checked
  against the ACs, so the close adds no `--note`.
