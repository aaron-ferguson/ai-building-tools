# Retro toolkit proposals — for Aaron to route

Lessons from this project's `.tickets/FINDINGS.md` (retro, 2026-11-29, sprint run-20261128T041347Z)
that belong in **ai-building-tools** or **ai-building-conventions**, not here. Per the dispatch,
none were edited, committed or released in those repos; each is a proposed change for you to route.
All are from a real project using the tools (this one), so they count as confirmed findings, not held ones.

Checked against the ai-building-tools checkout at `500c57a` (2026-11-29; `origin/main` was `5989056`)
before writing, so a proposal below is not already in that tree. Two clusters were already fixed
there and are **not** proposed:

- `claim`'s `xxd` token (17 entries), flow-style `expects:` read as absent (9) and `--touches` taken
  as the token (2): the template now mints with `od`, reads `expects:` through `fm_list` and refuses a
  `-*` token. This project's copies are stale, which is item **0064** (re-sync) here.
- Sprint `deadline`/budget as a stop (2026-11-19, Aaron): `skills/sprint/SKILL.md` already says no
  sprint-wide budget or deadline is proposed or enforced.

---

## 1. Repeat verify bounces: settle the class on round one, and re-specify after the second bounce

**Targets:** `skills/verify/SKILL.md` (Step 3 class audit, Step 5 *Name the constraint*),
`skills/sprint/SKILL.md` (bounce routing, Step 4), `skills/queue/SKILL.md` (Re-specify),
`skills/develop/SKILL.md` (pre-hand-off sweep).

**Lesson.** When a slice bounces twice with gaps of the same class, the ticket is under-specified,
not under-built. Five parts, all observed on 0060:

1. **A quantifier over a code surface puts every guard in that surface in the clause table on round
   one.** The rule exists (`verify` "named mutations sample it and only a sweep settles it"), but it
   fired on the third round, so this is reach, not a missing rule: say it where the clause table is
   built.
2. **After the second bounce, sprint routes to a queue re-spec (and the person), not to develop.**
   Queue writes success as a rule plus the full pattern of cases, not the cases one verify probed.
   The re-spec route exists in sprint Step 4; the proposal is the trigger.
3. **A constraint that gives a rule and then a list must say which is the contract.** Either the list
   is examples and the rule governs, or the list is every site, found by a named grep.
4. **A carve-out from a categorical constraint is backed by a probe or not taken.** "I found no
   route" is not evidence.
5. **A registry mapping sites to guards is proved only by a per-entry sweep, and develop runs it
   before every hand-off**, rather than leaving verify to sample it. The same goes for a reasoned
   "already asserted" about a declaration line.

**Evidence.** 0060 S9 took five verifies (4680, 7f92, d72b, 44e3, 10b2) and S3 four or more (88d7,
fd6b, 8667, da33, 9757, 9aed), each adding gaps of the same class, about USD 34 on S3 alone. d72b's
whole-surface sweep (33 mutations) found four guards no earlier round had listed. A rule-plus-list
constraint was built as the list only, and `isHostStale()` and `roleFromRealtime` were missed. A
"no route to a collision" carve-out was taken twice and then broken by the next-game name confirm.
A per-entry sweep of AC16's 66 registry entries found nine mapped guards that never drove their
site. A develop "already has by-name assertions" claim was false for `resolve_vote_at_deadline`
`caller:`. Aaron's direction on stage roles (2026-11-20): develop builds to the ticket only, verify
reviews objectively, and the supervisor owns oversight and dispatches the deeper verify.

## 2. Mutation mechanics in verify Step 3

**Target:** `skills/verify/SKILL.md` Step 3. Possibly `testing-conventions.md` for (a) and (d), which
would hold without a backlog.

- **(a) A mutation must make the guard admit more, never refuse more.** `AND false` inside an
  `IF NOT EXISTS (…)` made two guards refuse everything, and one red came from `setUp` throwing and
  read as a guard that holds. "Confirm the break landed" checks that the diff is non-empty, not its
  direction. (verify 44e3)
- **(b) Don't mutate a tree that a run is reading.** Step 2's e2e worktree and Step 3's mutations
  overlapped: Playwright's `webServer` served the mutants mid-run. Finish or stop every reader first,
  or mutate in a second worktree. (verify 88d7)
- **(c) A sweep killed at the background time limit leaves its current mutant applied**, because
  SIGTERM skips the restore. Split a sweep to fit under the limit, and re-read the restored state
  after any killed run. (verify 4e4d, 71 mutants at ~190 s each; develop 9edc)
- **(d) Equivalence is per prior state when the guard is a state rewrite, not a refusal.** CB6 was
  probed on one state and recorded as equivalent for all, but a voter who already held a ballot had
  it erased. (verify a995)

## 3. A sliced ticket's AC whose clause needs a later slice

**Targets:** `skills/queue/SKILL.md` (writing `## Progress`), `skills/verify/SKILL.md` (leg rule).

**Lesson.** Queue refuses a Progress line that assigns an AC to a slice when one of the AC's clauses
can only come true in a later slice. Failing that, verify's leg rule says the clause is deferred to
the closing verify and recorded in Notes. That is the decision this session made ad hoc.
**Evidence.** 0060 S9 "discharges AC4", but AC4's client-supplied-outcome clause needed S11's
contract drop (verify 4680).

## 4. Clearing an answered `waiting` row, and adding evidence to one

**Targets:** `.tickets/claim` / `handoff` templates, `skills/queue/SKILL.md` Step 1.
**Status.** Already noted in ai-building-tools item 0243's notes ("An answered `waiting` row has no
scripted way back to `ready`"). This project's evidence confirms it from a consumer, so append it there.
**Evidence.** 0059 design passes f405 and 62bc, and 0060 queue 9bf2, each flipped `waiting`→`ready`
by hand under `.lock` (e.g. commits d9d7604, 89bbf82). An evidence-adding pass on a row that must
stay `waiting` also had no claim path (0059, *Spikes run*). Proposed: a `handoff --answered` (or
`claim` accepting `waiting` for `queue`) that clears the wait under the lock and removes
`## Waiting on`.

## 5. Conventions resolution in a cloud container

**Target:** ai-building-tools `references/CONVENTIONS.md`, *Resolution order*.
**Lesson.** Add a rung for a machine where `conventions.path` and the `CLAUDE.md` import do not
resolve but a clone of `conventions.repo` is one of the session's named working directories.
Resolve it, and say so loudly. Today rung 3 says stop, and every cloud session here resolves by
judgement against "do not guess a path". **Evidence.** retro 2026-11-19. Recheck it against the
current tree: this session's `../ai-building-conventions` resolved directly, so the gap may only bite
on another layout.

## 6. Smaller single-skill gaps

- **`skills/design/SKILL.md` Step 3/4.** There is no path for a question a convention reserves to a
  named person (`coding-conventions.md`, *What Not to Delegate to AI*). It is neither taste nor fact.
  0059 was parked `design waiting`, which stretches the waiting path.
- **`skills/queue/SKILL.md` and `references/CONCURRENCY.md`.** 0058 FR12 told develop to write into
  0060's Notes, which *A stage writes only the ticket it holds* forbids. Either queue does not write
  such an FR, or the rule names the exception.
- **`skills/queue/SKILL.md` (`qa_manual:`).** An AC that is discharged only by CI on a pushed throwaway
  branch, where pushing is reserved to the person, needs `qa_manual:` filled, or phrasing that gives
  the AC to the stage that may push. 0058 AC2 left both develop and verify unable to discharge it.
- **`skills/sprint/SKILL.md`: push at every green point.** Aaron (2026-11-21): stages push their own
  commits to the session branch at each hand-off or green commit, and the supervisor pushes after
  each outcome. In run-20261120T075201Z, commits sat unpushed for hours, and S2 hit the weekly limit
  with 7 local commits. This dispatch already told the retro to push, so the rule is in prompts but
  not in the skill.
- **`skills/sprint/SKILL.md`: backlog writes on a feature-branch sprint.** `park` (and `capture`)
  refuse off `main`, and this sprint ran its backlog on the 0060 branch. Develop parked into the item
  instead (2026-11-28), until the sprint-local `shared_branch:` bypass. The skill should state how a
  feature-branch sprint writes its backlog, so each run does not improvise it.
- **`skills/develop/SKILL.md` / queue Step 0: stale local scripts.** The installed develop (0.9.52)
  documents `claim --touches`, but this project's copy predates it, and `--touches` was minted as the
  token. A version stamp in the scripts, checked by the skill (or a `claim` that refuses a `-*` token,
  now done), would stop a skill from documenting a flag the local copy lacks.

## 7. Found by this retro: `--findings-list` merges both buffers, and `drain` addresses only one

**Targets:** `.tickets/next` (`--findings-list`), `.tickets/drain`, `skills/retro/SKILL.md` Step 4.
**Lesson.** In a project that reads the tools buffer, `./next --findings-list` prints both buffers'
entries, each as `<absolute buffer path>:<line>`. A loop that takes the line number and date from
that listing and calls `./drain <date> removed --line <n>` gets the tools entries mixed in, and their
line numbers overlap the local ones. `drain` refused the first mismatch (date and line disagreed),
so nothing was removed wrongly. But where a tools entry's date and line happen to match a local
entry, it would remove the wrong one. Retro Step 4 tells the reader to enumerate with this listing.
Either `drain` takes the `<buffer>:<line>` token the listing prints, or the step says to filter the
listing to the local buffer first. **Evidence.** This pass: `refusing to drain the 2026-11-29 entry:
line 69 is not a findings entry dated 2026-11-29`, after 24 local drains had run.
