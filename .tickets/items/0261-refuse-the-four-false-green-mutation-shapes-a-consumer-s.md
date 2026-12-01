---
id: "0261"
title: Refuse the four false-green mutation shapes a consumer's verify passes hit
type: bug
next: verify
status: in-progress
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
claimed_by: "cfa0"
claimed_at: 2026-12-01T18:42:28Z
touches:
slice:
ac_digest: AC1=5e4eff6a AC2=21295e59 AC3=21903754 AC4=e401caea AC5=6e28eb33
---

## Problem

A consuming project (Traitors-and-Allies, retro 2026-11-29 of sprint run-20261128T041347Z) recorded
four ways a `verify` Step 3 mutation read as a guard that holds when it did not. Quoted from
`.tickets/traitors-0060-retro-proposals.md` §2:

> - **(a) A mutation must make the guard admit more, never refuse more.** `AND false` inside an
>   `IF NOT EXISTS (…)` made two guards refuse everything, and one red came from `setUp` throwing and
>   read as a guard that holds. "Confirm the break landed" checks that the diff is non-empty, not its
>   direction. (verify 44e3)
> - **(b) Don't mutate a tree that a run is reading.** Step 2's e2e worktree and Step 3's mutations
>   overlapped: Playwright's `webServer` served the mutants mid-run. Finish or stop every reader first,
>   or mutate in a second worktree. (verify 88d7)
> - **(c) A sweep killed at the background time limit leaves its current mutant applied**, because
>   SIGTERM skips the restore. Split a sweep to fit under the limit, and re-read the restored state
>   after any killed run. (verify 4e4d, 71 mutants at ~190 s each; develop 9edc)
> - **(d) Equivalence is per prior state when the guard is a state rewrite, not a refusal.** CB6 was
>   probed on one state and recorded as equivalent for all, but a voter who already held a ballot had
>   it erased. (verify a995)

Checked against the tree at the sweep (2026-11-30): `skills/verify/SKILL.md` Step 3's *Confirm the
break landed* checks the diff is non-empty, reached the harness's copy and moved observable output,
and says nothing of direction; its batch rule orders mutations *between tickets*, not against a Step 2
reader of the same ticket; `testing-conventions.md` has *Restore in a `finally`*, which a SIGTERM or
background-limit kill does not run, and nothing on equivalence per prior state.

## Functional requirements

- FR1 — `testing-conventions.md` (mutation testing bullet) states that a mutation proving a refusal guard makes the guard *admit more* than it should, and that a red reached by the fixture failing to set up (a thrown `setUp`, a refused precondition) is not the guard's red. (a)
- FR2 — `testing-conventions.md` states that a mutation of a guard that *rewrites* state, rather than refusing, is judged equivalent only per prior state, each distinct prior state probed. (d)
- FR3 — `skills/verify/SKILL.md` Step 3 cites FR1 and FR2 by section from *Confirm the break landed* rather than restating them, and adds that confirming the break includes its direction.
- FR4 — `skills/verify/SKILL.md` says no Step 3 mutation starts while any Step 2 reader of the same tree (a dev server, a watcher, an e2e `webServer`) is still running: stop it first, or mutate in a second worktree. (b)
- FR5 — `skills/verify/SKILL.md` Step 3's long-running-sweep guidance says a sweep is split to finish inside the tool's background limit, and that after any killed or timed-out sweep the mutated paths are re-read against `HEAD` (`git diff --quiet -- <paths>`) before any further run counts; `testing-conventions.md`'s *Restore in a `finally`* names the kill as the case a `finally` does not cover. (c)

## Non-functional requirements

No dimension row applies: a prose change to one skill and one convention file, with no data, UI,
schema or dependency. The always-on rules in `CONVENTIONS_CORE.md` apply.

## Acceptance criteria

- [ ] AC1 — Given `testing-conventions.md` after the change, when the mutation-testing bullet is read, then it states the admit-more direction and the setup-failure red (FR1) and per-prior-state equivalence (FR2). Red if either statement is absent or sits only in the skill.
- [ ] AC2 — Given `skills/verify/SKILL.md` Step 3, when *Confirm the break landed* is read, then it names direction as part of confirming the break and cites `testing-conventions.md` for FR1/FR2 without restating either rule. Red if the rule text is copied into the skill, or the citation is missing.
- [ ] AC3 — Given `skills/verify/SKILL.md`, when Step 3's start is read, then it forbids a mutation while a Step 2 reader of the same tree runs and gives both exits (stop it, or a second worktree). Red if only one exit is given or the rule is scoped to batches only.
- [ ] AC4 — Given `skills/verify/SKILL.md` Step 3's sweep guidance, when read, then it requires splitting a sweep under the background limit and a `git diff --quiet -- <paths>` re-read after a killed run; and `testing-conventions.md`'s *Restore in a `finally`* names the kill. Red if either half is missing.
- [ ] AC5 — Given the change, when `for t in tests/*.test.sh; do "$t" || exit 1; done` runs, then it is green. Red if a guard of the edited paragraphs reds.

## QA plan

Mechanical, run at QA time and **not committed as a guard** (this repo's *No new guard greps prose*):
for each AC, collapse newlines in the named file (`tr '\n' ' '`) and grep a short phrase the AC names
inside the named section; then the full suite, plus `../ai-building-conventions/scripts/check-convention-links.sh`
for the conventions edit. Whether a statement says what the AC says is a reading; verify records it.

## Out of scope

A committed guard over any of this prose. Changing how develop proves red before green.

## Notes & decisions

- 2026-11-30 queue (findings sweep, tail of run-20261130T062412Z) — Filed from the FINDINGS entry pointing at `.tickets/traitors-0060-retro-proposals.md`, item 2; consumer-confirmed, so it clears retro Step 4's *Filed* test. Amend-first test: no open ticket's outcome is verify's mutation mechanics, so minted. Routed `develop`: no surface and no open decision; the proposal names the destinations. (a) and (d) go to `testing-conventions.md` because they hold with no backlog (the proposal's own suggestion); the skill cites them. `qa_level: verify` rather than `review`: this repo's `config.yml` has no `review:` block, so `review` would be refused.
- 2026-12-01 develop [020b] — Built. `skills/verify/SKILL.md` 5cf98ac3; `../ai-building-conventions/testing-conventions.md` c659890 (conventions repo, **local only**: its push was refused by this session's git proxy, repo not in the authorized set — someone must push `ai-building-conventions` `main`). Placement: FR1/FR2 and the kill sentence sit in the *Philosophy* bullet that opens "Mutating to the plausible wrong implementation…", the one carrying *Restore in a `finally`* — the Advanced Techniques "Mutation testing" one-liner is a definition, not the rules bullet; the kill sentence follows the *Restore in a `finally`* passage directly. FR3 is one clause in *Confirm the break landed* citing `testing-conventions.md` *Philosophy* by section, no rule text. FR4 is its own paragraph immediately before *Mutate only what is committed* — the first rule of Step 3's mutation half (the paragraphs above it are digest, evidence and tick rules); unscoped to batches, both exits named. FR5 follows the sentinel sentence in the quantifier-sweep paragraph. verify SKILL.md grew 575 bytes to 46,300; skill-size margin is argued-at 45,522 + 5,000, so ~4.2 KB headroom remains. Whole suite green; conventions checks (links, identity, machine-specifics, core-drift) green. No committed guard, per Out of scope. Mutation claims: none made.
