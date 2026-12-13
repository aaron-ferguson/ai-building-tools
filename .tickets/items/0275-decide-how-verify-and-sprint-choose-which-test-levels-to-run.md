---
id: "0275"
title: Decide how verify and sprint choose which test levels to run, and when
type: feature
next: verify
status: in-progress
qa_level: verify
close_by: verify
qa_manual:
size: m
created: 2026-12-13
source: user
parent:
blocked_by: []
relates: []
expects:
  - skills/verify/SKILL.md
  - skills/sprint/SKILL.md
  - skills/queue/templates/config.yml
claimed_by: "289a"
claimed_at: 2026-12-13T21:10:23Z
touches:
slice:
ac_digest: AC1=f74b88a6 AC2=7f3aac07 AC3=61238309 AC4=09fac94a AC5=c79c0c2a AC6=31815eb2 AC7=f934cc56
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

## Functional requirements

- FR1 — **`qa_level` stays the per-ticket floor.** `verify` closes a ticket only on evidence produced
  at its declared level in its own pass, unchanged. No later run (a sprint-end full suite, a pre-push
  hook, a CI job) discharges a ticket's level, and no ticket closes on the promise of one.
  `skills/verify/SKILL.md` Step 2 says so in one rule next to the level table.
- FR2 — **At `qa_level: e2e` the per-ticket discharge is the QA plan's named journeys, not the whole
  suite.** Step 2's `e2e` row already reads "plus the journeys the QA plan names"; the rule beside it
  makes the cost consequence explicit: run the narrowest invocation of `commands.e2e` that executes
  every journey the QA plan names (a spec path or a grep filter), record that exact command in the QA
  evidence, and do not run the full e2e suite for the ticket. A QA plan naming no journey runs
  `commands.e2e` as configured, never less.
- FR3 — **Running above the floor is allowed and never replaces it.** `verify` may additionally run one
  slice of a higher level than the declared one where the change touches something only that level
  observes (a real database, a change signal, browser layout, a multi-device flow), recording which
  slice and why. Such a run is extra evidence: it neither substitutes for the declared level nor
  raises the ticket's `qa_level`.
- FR4 — **An optional `commands.full_gate` names the project's full gate**: the one command its
  pre-push hook or CI runs before the shared branch reaches `main` (`cicd-conventions.md`, *The local
  gate and CI run one command*). `skills/queue/templates/config.yml` documents it beside the other
  commands, as optional; absent, nothing below happens.
- FR5 — **Sprint runs the full gate once, at the end of confirmed scope.** In
  `skills/sprint/SKILL.md` Step 6, when `commands.full_gate` is configured and the run closed at least
  one ticket, the supervisor dispatches one ticketless `verify` session after the last scope ticket
  and before the tail (or before stopping, when no tail is due). That session runs `commands.full_gate`
  once, in a worktree at the work branch's head SHA (verify Step 2, whole-project gate), stops every
  server it started, and reports green or red with the SHA. Its outcome carries `stage: verify` and an
  empty `tickets` array; it claims, closes and reopens nothing.
- FR6 — **A red full gate reopens nothing and is escalated.** The tickets the run closed stay closed:
  each closed on its own evidence at its own level (FR1). The supervisor writes the red as an
  escalation naming the SHA and the failing specs, and the end-of-run release checklist marks the push
  to `main` outstanding and blocked on it. The verify session parks one finding naming the failing
  specs, so a queue sweep in the tail can file the regression as work. A green full gate is a done
  line on the same checklist, with its SHA.

## Acceptance criteria

- [ ] AC1 — Given a sprint-dispatched `verify` of a `qa_level: e2e` ticket whose QA plan names one
  journey spec, when a reviewer follows the changed `skills/verify/SKILL.md` Step 2, then the one
  reading is: run lint, typecheck, unit and integration as configured plus that one spec through
  `commands.e2e`, record the exact command in the QA evidence, and do not run the full e2e suite. Red:
  the text requires the full e2e suite per ticket, or permits skipping the named spec.
- [ ] AC2 — Given the same ticket in a sprint whose `commands.full_gate` will run at the end, when a
  reviewer follows the changed `skills/verify/SKILL.md`, then the ticket cannot close before its named
  journey has run in this pass. Red: any reading lets the later full gate discharge the ticket's level.
- [ ] AC3 — Given a `qa_level: integration` ticket whose change touches browser layout, when a reviewer
  follows the changed `skills/verify/SKILL.md`, then running one e2e spec in addition is permitted and
  recorded with its reason, and the ticket still closes only on its integration-level evidence. Red:
  the extra spec replaces a declared-level command, or changes `qa_level`.
- [ ] AC4 — Given a run that closed two tickets in a project whose `config.yml` sets
  `commands.full_gate`, when a reviewer follows the changed `skills/sprint/SKILL.md` Step 6, then
  exactly one ticketless `verify` session is dispatched after the last scope ticket and before the
  tail, running the full gate once in a worktree at the work branch's head SHA. With `commands.full_gate`
  absent, or with no ticket closed, none is dispatched. Red: a per-ticket dispatch, a dispatch after the
  tail, or a dispatch with the key absent.
- [ ] AC5 — Given that full-gate session reports red, when a reviewer follows the changed
  `skills/sprint/SKILL.md`, then no closed ticket is reopened, the escalation names the SHA and the
  failing specs, and the release checklist marks the push to `main` blocked on it. Red: the text
  reopens a ticket, or the checklist can show the push as unblocked.
- [ ] AC6 — Given the changed `skills/queue/templates/config.yml`, when a reviewer reads its `commands:`
  block, then `full_gate` appears as an optional key described as the one command the pre-push hook or
  CI runs before `main`.
- [ ] AC7 — Given the changed files, when `tests/item-ac-form.test.sh` and the whole suite run
  (`for t in tests/*.test.sh; do "$t" || exit 1; done`), then every file is green.

## QA plan

- **Specific checks:** walk AC1–AC5 through the changed text and record the single outcome each
  reaches. Confirm `skills/sprint/outcome.schema.json` needs no change: `tickets` may already be empty
  for a stage holding no row. Confirm `.tickets/close` is unchanged: FR1 keeps the close rule as it is.
- Run `tests/item-ac-form.test.sh` and the suite green. No new guard: per `CLAUDE.md` *Tests*, no
  guard greps prose.

## Out of scope

- A consuming project's own rule that a level is never run unattended (the Traitors-and-Allies "e2e
  is never auto-run, verify asks first"). It is that project's rule; under it a driven verify of an
  e2e ticket correctly goes `waiting`. The person has since said every suite there can run
  unattended, so that rule is the project's to drop.
- Setting `commands.full_gate` in this repo's own `.tickets/config.yml`.
- Batching verify across develop gates to share one e2e run: FR2's named-journey run makes per-ticket
  e2e cheap enough that the batch rule (verify Step 1) needs no widening.

## Notes & decisions

- 2026-12-13 — retro: **filed** from `.tickets/FINDINGS.md` (2026-12-12). Filed, not held: the person
  asked for it and it was observed in a consuming project. `next: design`: the semantics of `qa_level`
  under a sprint are a decision before they are FRs.
- 2026-12-13 — design ccd3: **decided — `qa_level` stays the floor verify discharges per ticket;
  a sprint-end full run is an extra gate before `main`, never a discharge.** Option A of the open
  question. Decided on fact, not taste: the source finding (`.tickets/FINDINGS.md`, 2026-12-12, at
  commit 3c77cb1d) asks for (i) running one spec of a slow suite per ticket, (ii) deferring the *full*
  suite to once per sprint before `main`, (iii) running part of it sooner where only it sees the risk.
  A gives all three: (i) is already verify's `e2e` row ("the journeys the QA plan names",
  `skills/verify/SKILL.md` Step 2 table, re-read 2026-12-13), (ii) is FR5, (iii) is FR3. Option B (the
  sprint-end run discharges every ticket's level) adds only closing a ticket on a run that has not
  happened, which the finding never asked for, and it contradicts written invariants: verify closes
  each ticket on its own evidence and "one green ticket does not carry its neighbours" (verify, opening
  section); the supervisor "claims no row and closes no ticket" (`skills/sprint/SKILL.md`, opening),
  so under B either a ticket sits open until the sprint ends (A's FR5 with the per-ticket check
  removed) or closes before its evidence exists. **Trade-off accepted:** each e2e ticket pays a
  named-spec run in its own verify (seconds to a minute, not the ~5-minute suite), and the full suite
  can still go red at the end after its tickets closed; that red is a regression found before `main`,
  escalated and parked rather than charged back to closed tickets (FR6).
- 2026-12-13 — design ccd3: accounting — the old AC1 placeholder is replaced by AC1–AC7. `.tickets/close`
  needs no change under A. `size` re-read `l` → `m`: the decision removes the design half. `qa_level:
  verify` and `close_by: verify` re-read and kept: every AC is a reviewer's walk through changed prose
  plus the suite, as on 0267, and `review` is unavailable because `.tickets/config.yml` has no
  `review:` block. `expects:` gains `skills/queue/templates/config.yml` (FR4). No sibling
  consequence: no other open item's FR or AC changes (searched open items for full-suite and gate
  wording 2026-12-13; 0214's artifact gates are a different mechanism).
- 2026-12-13 — develop de41: **built** in 8641f621. Where each FR landed:
  FR1–FR3 → `skills/verify/SKILL.md` Step 2, the paragraph directly under the level table (*`qa_level`
  is the floor, and only this pass discharges it*). FR5/FR6 verify half → the next paragraph
  (*Dispatched with no ticket as `full-gate <sha>`*): an invocation form was needed for a ticketless
  dispatch, and Step 1's "No backlog ticket at all" path already admits a pass that closes nothing.
  FR5/FR6 supervisor half → `skills/sprint/SKILL.md` Step 6, a paragraph before *The tail is `retro`,
  and then `queue`*, plus one sentence on the release-checklist paragraph. FR4 →
  `skills/queue/templates/config.yml` `commands.full_gate`, commented as optional; citation
  `cicd-conventions.md` *The local gate and CI run one command* re-read and resolves.
- 2026-12-13 — develop de41: `tests/skill-size.test.sh` touched, not named in `expects:`. verify's
  SKILL.md grew 49,567 → 51,050 bytes, past its argued-at 45,522 + 5,000 margin, so its reason was
  re-argued (relocating the full-gate paragraph rejected on (a); the floor rule on every pass's path)
  and `argued_at` moved with it, per that file's header. First draft of the reason carried figures
  and `0275`; the guard's no-number check (0035 FR6) red it, so the reason names neither. sprint
  SKILL.md is 84,175, inside its 87,396 bound. No new guard, per the QA plan and `CLAUDE.md` *Tests*;
  so no mutation claims are made, run or reasoned.
- 2026-12-13 — develop de41: checked, not changed: `skills/sprint/outcome.schema.json` `tickets` has
  no `minItems` and is described "Empty for a stage that holds no row" (read); `.tickets/close`
  untouched. Whole suite 52/52 green at 8641f621, `git status` clean before the run.

## QA evidence

verify 289a, 2026-12-13, at b3b78d6a (build 8641f621). `qa_level: verify`.
Conventions: ../ai-building-conventions
Commands run, verbatim: `tests/item-ac-form.test.sh`; `for t in tests/*.test.sh; do "$t" > /dev/null 2>&1 && echo "PASS $t" || echo "FAIL $t"; done` (the configured `unit_by_file` form, so every file reports).
Copy executed: the installed skill 0.9.62 ran this pass; the repo copy at 8641f621 is the one that was checked.
`./next --ac-digest 0275 --check`: `0275: ac_digest matches`.
Dirty set at Step 2: empty. At the verdict it held only this pass's own scratch output directory, which was removed. Intersection with the evidence set: empty, so not advisory.

| Row | How checked | Result |
|---|---|---|
| AC1 | Walked `skills/verify/SKILL.md` Step 2: the table's `e2e` row is "the above, plus the journeys the QA plan names" (cumulative: lint, typecheck, unit, integration as configured), and the floor paragraph says to run the narrowest `commands.e2e` invocation that executes every named journey, record that exact command, and not run the full e2e suite for the ticket. With no journey named, `commands.e2e` runs as configured, never less. No other line in the file requires the full e2e suite per ticket. The unit row's "never a substitute set of files" is scoped to `unit`. | one reading, pass |
| AC2 | Same paragraph: "No later run — a sprint-end full gate, a pre-push hook, a CI job — discharges a ticket's level, and no ticket closes on the promise of one." | pass |
| AC3 | Same paragraph: one slice of a higher level is allowed where only that level observes the change (browser layout is named), recorded with which slice and why; it "replaces no declared-level command and does not raise `qa_level`"; closing rests on "evidence produced at its declared level in its own pass". | pass |
| AC4 | `skills/sprint/SKILL.md` Step 6, new paragraph: "exactly one ticketless `verify`" after the last scope ticket and before the tail (or before stopping when no tail is due), at the work branch's head SHA, in a worktree; "Never one per ticket, and none with the key absent or nothing closed." The verify half (Step 2, *Dispatched with no ticket as `full-gate <sha>`*) runs `commands.full_gate` once in a worktree at that SHA. | pass |
| AC5 | Sprint paragraph: "A red reopens nothing"; escalation names the SHA and the failing specs; the release checklist marks the push to `main` outstanding and blocked. The release-checklist paragraph adds that the full gate's line comes first: "red and the push to `main` blocked on it". No reading shows the push as unblocked on a red. | pass |
| AC6 | `skills/queue/templates/config.yml` `commands:` holds `full_gate`, commented "Optional", described as "the one command its pre-push hook or CI runs before the shared branch reaches main". Citation `cicd-conventions.md` *The local gate and CI run one command* resolves (line 20). | pass |
| AC7 | `tests/item-ac-form.test.sh`: `8 passed, 0 failed`, exit 0. Whole suite per file: 52 lines `PASS`, 0 `FAIL` (`grep -c PASS` = 52). Mutation: `tests/skill-size.test.sh` verify bound reverted 51050 → 45522 gave `FAIL skills/verify/SKILL.md is 51050 bytes, 5528 past the 45522 bytes …` / `44 passed, 1 failed`. Restored by path (`git diff --quiet` clean), then the control run gave `45 passed, 0 failed`. | pass |
| QA plan: schema | `skills/sprint/outcome.schema.json` is unchanged since 5d1f58ac. `tickets` has no `minItems`, so an empty array is valid for a ticketless outcome. | pass |
| QA plan: close | `.tickets/close` is unchanged since 5d1f58ac. | pass |
| NFRs | None declared. No auth, data, logging or UI surface is touched. Newly reachable: the ticketless `full-gate <sha>` invocation. It claims, closes and reopens nothing, and it runs in a worktree, so it adds no destructive route. Always-on core rules checked against the diff: no company material, and paths are repo-relative. | pass |

ACs 1–6 are reviewer walks through prose, with no guard by design (`CLAUDE.md` *Tests*). So no mutation applies to them, and they rest on the reading recorded above.
Minor wording note, not a failure: sprint's "Every escalation names the ticket" (Step 2) predates a ticketless escalation. The full-gate escalation names a SHA instead.
