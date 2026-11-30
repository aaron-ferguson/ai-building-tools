---
id: "0257"
title: Stop the shared-branch rule from forcing unpushed work or gated main pushes on feature-branch sessions
type: bug
next: verify
status: in-progress
qa_level: unit
close_by: verify
qa_manual:
size: l
created: 2026-11-30
source: user
parent:
blocked_by: []
relates: ["0252"]
expects:
  - skills/queue/templates/claim
  - skills/queue/templates/close
  - skills/queue/templates/handoff
  - skills/queue/templates/reopen
  - skills/queue/templates/capture
  - skills/queue/templates/drain
  - skills/queue/templates/park
  - skills/queue/templates/rank
  - skills/queue/templates/withdraw
  - skills/queue/SKILL.md
  - skills/sprint/SKILL.md
  - skills/sprint/preflight
  - skills/retro/SKILL.md
  - references/CONCURRENCY.md
  - CLAUDE.md
  - CHANGELOG.md
  - tests/claim.test.sh
  - tests/close.test.sh
  - tests/handoff.test.sh
  - tests/reopen.test.sh
  - tests/capture.test.sh
  - tests/drain.test.sh
  - tests/park.test.sh
  - tests/rank.test.sh
  - tests/withdraw.test.sh
  - tests/sprint.test.sh
claimed_by: "2a7f"
claimed_at: 2026-11-30T07:46:15Z
touches:
slice: S4
ac_digest: AC1=f621f724 AC2=0257883a AC3=442ab976 AC4=ea633f93 AC5=67c743c7 AC6=967bb32c AC7=28d0f814 AC8=7617aa4d AC9=d6fb284c
---

## Problem

The person, 2026-11-30 (sprint run-20261130T062412Z): **"The backlog scripts' requirement to write
only on main causes problems."** Filed at their request, not held.

The backlog scripts (`claim`, `close`, `handoff`, `reopen`, `capture` and the other lock-taking
templates under `skills/queue/templates/`) refuse to write when the checkout is not on the shared
branch, resolved as `shared_branch:` → `origin/HEAD` → `main` (`references/CONCURRENCY.md`, *The
backlog is written on one branch*). Sessions are routinely pinned to a branch that is not that one —
a harness-assigned `claude/*` branch, or a project's deliberate work branch because its `main`
deploys production. The only remedy the refusal offers, the `shared_branch:` key, is a person's
decision, so an unattended stage has no correct move. And the toolkit's push rules compound it:
sprint Step 8 refuses every push without approval, though `git-conventions.md` *Pushing* grades a
push that can trigger no deploy as sync needing none, so work either stays unpushed or goes to a
gated `main`. This checkout itself runs on `claude/dreamy-hamilton-hrhkfy` with `shared_branch:` set
to it for this run, the person's decision.

Evidence, quoted verbatim from the buffers this ticket absorbed:

> 2026-11-28 — **Toolkit-wide: a push to a dedicated feature branch is always allowed; only a push to `main` (or another deploying branch) is gated, and the skills say otherwise.** The user (2026-11-28, sprint run-20261128T035208Z on Traitors-and-Allies): this has come up many times. A harness Stop hook asked to push 2 claim commits on a claude/* feature branch; the supervisor refused, citing sprint Step 8 (never pushes without approval of that specific action), though `git-conventions.md` Pushing already grades a push that can trigger no deploy as sync needing no approval. To resolve: (1) sprint Step 8, retro durability and any stage text with a blanket no-push rule should defer to the graded rule and push the feature branch after each commit-bearing outcome; (2) the backlog scripts and this repo CLAUDE.md require working and pushing on `main`, which forces either unpushed work or main pushes: consider a feature-branch workflow (backlog on a dedicated branch, merge to main as the one gated step) or a better mechanism; (3) a project Environments block should state the deploy trigger of non-main branches (Traitors-and-Allies documents only `main` to production; whether Vercel previews build feature branches is unrecorded) so the grade stays mechanical; (4) the supervisor fought a harness push hook: the toolkit should cooperate with one, not work against it. User-requested, so filed, not held (pointer: `skills/sprint/SKILL.md` Step 8, `references/CONCURRENCY.md` The backlog is written on one branch, `git-conventions.md` Pushing).

> 2026-11-28 — queue (using project, sprint-dispatched): **queue Step 0's byte re-sync of the backlog scripts can break a sprint working on a feature branch.** The project's backlog is deliberately worked on a non-main work branch (main deploys production and the user holds the merge), and its stale scripts carried no shared-branch guard. Re-syncing to 0.9.52 brought one: `capture --restamp` then refused ('this checkout is on <work branch>, and the backlog is shared on main'), and the same guard would have refused develop's next `./claim`. The only fix the refusal offers is `shared_branch:` in config.yml, a person's decision, so an unattended stage has no correct move: the session dropped its unpushed sync commit and amended with the old scripts. Step 0 should check that the shared branch resolves to the current branch before re-syncing, and escalate rather than sync when it does not.

> 2026-11-28 — **queue Step 0's re-copy has no correct answer on a sprint work branch.** In Traitors-and-Allies the backlog scripts differ from the installed 0.9.52 templates (claim, close, handoff, reopen, item.md), and the newer ones refuse to write off the shared branch, while the sprint dispatch pins the session to a claude/* work branch. Re-copying would stop the sprint; not re-copying breaks Step 0. Left unsynced; the queue pass on 0060 ran on the old scripts.

> 2026-11-30 — (consumer Traitors-and-Allies, sprint supervisor) — **A Stop hook that demands every commit be pushed conflicts with the conventions' push-to-main gate**: on a deploying `main` the hook re-fires every turn while approval is pending. What worked: move unapproved commits to a feature branch (push is always allowed there) and reset local main to origin, so the hook quiets without a gated push. Worth a line in git-conventions or the sprint skill (pointer: this session, 2026-11-30)

> 2026-11-28 — **A sprint-dispatched queue session started on a harness branch (claude/*), so ./capture refused off main**; the fix was git switch main plus a cherry-pick of a backlog commit already made on the branch. Separately, capture's --ranking text cannot name the id it is about to mint, so the entry said NNNN until a hand edit (2dccb2c).

(The last entry's second sentence — `--ranking` cannot name the id it mints — is a separate defect
and is **not** carried here; see *Out of scope*.)

## Functional requirements

- FR1 — **The shared-branch refusal is replaced by a mechanism `design` chooses** (the *Open design
  question* below), covering every lock-taking template that refuses today — `claim`, `close`,
  `handoff`, `reopen`, `capture`, and whichever of `drain`, `park`, `rank`, `withdraw` carry the
  same check — so a session pinned to a non-shared branch has a correct move that needs no person.
  The single-holder guarantee the refusal exists for must still hold.
- FR2 — The scripts implementing FR1 are changed in `skills/queue/templates/`, with behaviour tests
  in `tests/`, not only the prose: `references/CONCURRENCY.md` *The backlog is written on one branch*
  and the `shared_branch:` key's role are rewritten to describe what the scripts now do.
- FR3 — **A push to a branch that can trigger no deploy and that no one else works from needs no
  approval.** Sprint Step 8, retro's durability rule, and any other stage text carrying a blanket
  no-push rule defer to `git-conventions.md` *Pushing* instead of restating a stricter one; a push to
  a deploying or shared branch stays gated, and an ungraded branch (no Environments block entry) stays
  "ask".
- FR4 — **The sprint supervisor pushes the work branch after each commit-bearing stage outcome**
  where FR3 grades that push as sync, so a harness Stop hook demanding pushed commits is satisfied
  rather than fought; where the branch is gated, the supervisor escalates once rather than re-firing
  the hook every turn.
- FR5 — **queue Step 0 checks the branch before re-syncing the backlog scripts**: where the
  re-copied scripts would refuse to write on the current branch (under FR1's mechanism), it does not
  re-copy, and escalates naming the current and shared branches, rather than breaking a sprint
  mid-run.
- FR6 — This repo's `CLAUDE.md` *Concurrency* rule "Work on `main`, and push to `main`" is rewritten
  to match FR1 and FR3.
- FR7 — `CHANGELOG.md` `## Unreleased` carries one note per behaviour a session will now see
  differently (FR1, FR3, FR4, FR5).
- FR8 — **FR1's mechanism is Option A, refuse on divergence, not on the name** (the person,
  2026-11-30). The `copy-begin: shared-branch` block in all nine lock-taking templates keeps its
  shared-branch resolution (`shared_branch:` → `origin/HEAD` → `main`) and its place before the
  lock. It no longer compares branch names. It refuses only when the shared branch has backlog
  commits `HEAD` lacks: for each of `refs/heads/<shared>` and `refs/remotes/origin/<shared>` that
  exists, `git rev-list --count HEAD..<ref> -- <backlog dir>` is greater than 0. Where neither ref
  exists, or every count is 0, the write goes ahead on the current branch. A detached `HEAD` still
  refuses, because a commit there is reachable from no branch (0083). Nothing fetches, as today.
  The nine copies stay byte-identical (`tests/declared-copies.test.sh`).
- FR9 — **The refusal's remedy keeps the session on its one branch.** The message names the ref,
  the count of backlog commits `HEAD` lacks, and `git merge <ref>` as the fix. It never suggests
  `git switch`, `git checkout -b` or any other move that changes or creates a branch, and none of
  the nine scripts creates, switches or pushes a branch. This serves the person's goal of one branch
  per cloud session. A session that writes on its assigned branch never needs a second one.
- FR10 — **`references/CONCURRENCY.md` *The backlog is written on one branch*** describes FR8 and
  FR9 as the scripts now do them. It covers what the divergence check protects (never writing past a
  claim the shared branch already holds) and the cost the person accepted: backlog commits on a
  work branch stay invisible to the shared branch until merged, so pushing that branch is what keeps
  them from being lost. `shared_branch:` becomes the key that names *which* branch is shared, no
  longer the only way to write on another one.
- FR11 — **This repo's `CLAUDE.md` *Concurrency* rule (FR6) states the person's three goals as
  rules.** (1) A session works and commits on the one branch it was given, `main` or its assigned
  `claude/*` branch. It creates no further branch, and a `claude/*` assignment is no longer a reason
  to switch to `main`. (2) It pushes that branch after each commit-bearing outcome, as sync that
  deploys nothing. (3) A push to `main` is the gated step, taken only through `tools/release` or the
  person's approval of that push. The "Work on `main`, and push to `main`" sentence is removed.

## Non-functional requirements

| Dimension | Requirement for this item | How it would red | Convention |
|---|---|---|---|
| Security | No path pushes to a branch that can deploy, or that others work from, without the user approving that push; an ungraded branch is treated as deploying | A sprint fixture whose Environments block lists the work branch as deploying, or lists nothing for it, where the supervisor pushes without escalating | `git-conventions.md` |
| Progressive delivery | Consumer backlogs already working on their shared branch with no `shared_branch:` key keep claiming, closing and capturing unchanged after re-sync | A `tests/claim.test.sh` case on a `main` checkout with no key that refuses after the FR1 change | `progressive-delivery-conventions.md` |
| Documentation | Each changed behaviour has a `CHANGELOG.md` Unreleased note, and `CONCURRENCY.md` describes what the scripts do rather than the old refusal | `tools/release --bump` refusing on an empty `## Unreleased`; a reading of the rewritten section against the script's check | `documentation-conventions.md` |

## Acceptance criteria

- [ ] AC1 — Given sprint Step 8, retro's durability rule and every stage text that states a push rule, when each is read against `git-conventions.md` *Pushing*, then none forbids a push that rule grades as sync, and each gated case (deploying branch, shared branch, ungraded branch) still requires approval. Red: any of those texts still saying "never pushes … without the user approving" with no carve-out for a sync-graded branch, or a carve-out that drops the ungraded → ask case.
- [ ] AC2 — Given a sprint run on a work branch whose Environments block grades it sync, when a stage outcome carries commits, then the supervisor's Step text directs a push of that branch before the next dispatch; and given the same run on a branch graded as deploying, then it directs one escalation and no push. Red: a supervisor text that pushes in the deploying case, or that leaves the sync case unpushed.
- [ ] AC3 — Given a backlog whose scripts differ from the installed templates and whose re-copied scripts would refuse on the current branch, when queue Step 0 runs, then it re-copies nothing and escalates naming both branches; and given the same backlog on a branch the scripts accept, then it re-copies as before. Red: Step 0 text that re-copies before the branch check, or that escalates in the accepted-branch case.
- [ ] AC4 — Given a fixture checkout on a branch `work` cut from `main`, with no `shared_branch:` key and no backlog commits on `main` that `work` lacks, when each of `claim`, `close`, `handoff`, `reopen`, `capture`, `drain`, `park`, `rank` and `withdraw` makes its ordinary write, then it exits 0 and its commit lands on `work`, and `git branch --list` afterwards names the same branches as before. Red: any of the nine refusing with "is shared on 'main'", or a run that adds or switches a branch; each case proven red against the pre-change name check.
- [ ] AC5 — Given the same fixture after a backlog commit lands on `main` that `work` lacks, when each of the nine scripts runs, then it exits non-zero before taking the lock and changes nothing. Its stderr names `main`, the count `1`, and `git merge main`, and contains neither `git switch` nor `checkout -b`. Given `git merge main` is then run, the same script exits 0. Red: a write going ahead past the missing commit, a `.tickets/.lock` left behind, or a remedy naming a branch switch.
- [ ] AC6 — Given a fixture whose `refs/remotes/origin/main` carries a backlog commit `HEAD` lacks while local `main` does not (or no local `main` exists), when `./claim` runs, then it refuses as in AC5, naming `origin/main`. Given a clone with neither `main` nor `origin/main`, it writes. Given a detached `HEAD`, it still refuses. Red: the remote-tracking ref ignored, a missing ref treated as a refusal, or a detached `HEAD` allowed to commit.
- [ ] AC7 — Given a `main` checkout with no `shared_branch:` key (the Progressive delivery row), when the existing `tests/claim.test.sh`, `close`, `handoff`, `reopen` and `capture` suites run, then every case that passed before still passes. The existing 0242 AC70 assertions on the old "switch with: git switch main" message are rewritten to FR9's message, not deleted. `tests/declared-copies.test.sh` is green over the nine copies. Red: a no-key `main` case refusing, or the nine blocks differing.
- [ ] AC8 — Given `references/CONCURRENCY.md` *The backlog is written on one branch*, read against the shipped block, then it states the divergence check, both refs it reads, the detached-`HEAD` refusal, the `git merge` remedy, that the scripts never create, switch or push a branch, and the accepted cost: work-branch claims stay invisible to the shared branch until merged, so the branch is pushed. Red: the section still describing a branch-name refusal or `shared_branch:` as the only way to write elsewhere.
- [ ] AC9 — Given this repo's `CLAUDE.md` *Concurrency*, when read, then it directs a session to work and commit on the one branch it was given, create no other branch, push that branch after each commit-bearing outcome, and push `main` only through `tools/release` or the person's approval. It no longer tells a `claude/*` session to switch to `main`. Given `CHANGELOG.md` `## Unreleased`, it carries one note each for FR1/FR8 (divergence refusal), FR3, FR4 and FR5. Red: "Work on `main`, and push to `main`" still present, a rule permitting an ungated `main` push, or a missing note.

## Progress

- [ ] S1 — the replacement mechanism for the shared-branch refusal in the templates, its behaviour tests and `CONCURRENCY.md` (FR1, FR2, FR8, FR9, FR10) — discharges AC4, AC5, AC6, AC7, AC8
- [ ] S2 — push grading in sprint Step 8, retro and stage texts, and the supervisor pushing the work branch after each commit-bearing outcome (FR3, FR4) — discharges AC1, AC2
- [ ] S3 — queue Step 0's branch check before re-sync (FR5) — discharges AC3
- [ ] S4 — this repo's `CLAUDE.md` rule rewritten, and the `CHANGELOG.md` notes (FR6, FR7, FR11) — discharges AC9

## QA plan

- **Why that level:** FR1–FR2 change the backlog scripts, whose behaviour tests are `tests/*.test.sh`; the prose slices (S2, S3) are read against their ACs. No new guard greps prose (`CLAUDE.md`, *Tests*).
- **Specific checks:** the whole suite; the claim/close/handoff/reopen/capture cases `design` adds for S1, each proved red against the pre-change refusal; the Progressive delivery row's no-key `main` case; a reading of sprint Step 8, retro, queue Step 0 and `CONCURRENCY.md` against AC1–AC3.

## Out of scope

- Writing any project's Environments block (finding item (3)): that is each project's own `CLAUDE.md`; this ticket only makes the toolkit defer to it and treat an absent grade as "ask".
- `capture --ranking` being unable to name the id it is about to mint (second half of the held 2026-11-28 entry) — a separate defect.
- Changing `git-conventions.md` *Pushing* itself; it is the rule deferred to, not edited.
- `./drain` addressing `FINDINGS-HELD.md` entries (held 2026-11-27 entry).

## QA evidence  *(written by `verify`, never by `queue` or `develop`)*

**PASS** — verify 2a7f, 2026-11-30, at `ad8e82f` (claim commit over develop's `c52a49a`), closing
leg (slice S4). Repo copy is the authority; the executing verify skill was the installed 0.9.53 copy.

Conventions: ../ai-building-conventions
Command: `for t in tests/*.test.sh; do "$t" || true; done` (`commands.unit_by_file`; `qa_level: unit`, lint/typecheck unconfigured). All 51 files tallied `0 failed`.
`./next --ac-digest 0257 --check`: `0257: ac_digest matches`.
Dirty set at Step 2: empty. At verdict: empty. Intersection empty → not advisory.

Mutations (run by this pass, applied to all nine committed templates, restored by path, diff confirmed non-empty each time; control run green afterwards: claim 254/0, close 353/0, handoff 300/0, reopen 136/0, capture 165/0, drain 101/0, park 120/0, rank 76/0, withdraw 92/0, declared-copies 26/0):

| Mutation | Suites run | Result |
|---|---|---|
| M1 pre-change name check (templates from `8de3000`) | all nine | red in each: claim 19, close/handoff/reopen/capture/drain/rank/withdraw 4, park 5 failed |
| M2 count never refuses | all nine | red in each (4–20 failed: "exits 1", "names main and the count", "changes nothing and leaves no lock") |
| M3 remedy says `git switch` | all nine | red in each ("names git merge main", "never suggests a switch") |
| M4 `refs/remotes/origin/<sb>` dropped from the loop | claim | 6 failed ("with local main behind it exits 1", "naming origin/main") |
| M5 a missing ref refuses | claim | ABORTED, 120 failed (every no-key `main` case) |
| M6 detached HEAD allowed | claim | 3 failed ("names the detached HEAD", "no commit is added") |
| M7 count dropped from the message | claim | 6 failed |
| M8b write creates a branch (inside the function) | all nine | red in each ("the branch list is unchanged") |
| M9b write switches to `main` (inside the function) | close handoff reopen capture drain rank withdraw (claim, park via M9) | red in each ("HEAD is still feature/side"; claim "the claim commit lands on work") |
| M10 refusal prints but writes anyway | claim | 9 failed ("no commit is added", "byte-identical") |
| M11 one copy of the block differs (rank) | declared-copies | 2 failed ("block shared-branch differs") |

A first M8 placement (a top-level line after `copy-end`, outside the function) stayed green in close's suite. That came from where the line was placed, not from a gap: at that point the script had not yet set `$DIR`. Placed inside the function (M8b), it went red in all nine.

Clause table (AC4–AC7 behavioural; plural "each of the nine" rows were swept across all nine suites):

| AC | Clause | Guard / reading | Result |
|---|---|---|---|
| AC1 | sprint Step 8, retro durability, every stage push rule defer to *Pushing* | reading: `skills/sprint/SKILL.md:994-998`, `skills/retro/SKILL.md:358-361`, `skills/develop/SKILL.md:683`, `skills/verify/SKILL.md:506`; grep of all `skills/*/SKILL.md` and `references/*.md` for push rules finds no other blanket rule | pass |
| AC1 | gated cases (deploying, shared, ungraded) still need approval | sprint:997 and retro:359 name all three; develop/verify exempt only a sync-graded push | pass |
| AC2 | sync-graded branch → push before next dispatch | reading `skills/sprint/SKILL.md:674-680` | pass |
| AC2 | deploying branch → one escalation, no push | same paragraph: "push nothing, escalate once per run" | pass |
| AC3 | refusing branch → re-copy nothing, escalate naming both branches; check runs first | reading `skills/queue/SKILL.md:120-125` ("Run that check first") | pass |
| AC3 | accepted branch → re-copy as before | same: "Where it accepts, re-copy." | pass |
| AC4 | Given work cut from main, no key, no divergence | fixtures in each `tests/<nine>.test.sh` | pass, M1 red |
| AC4 | each of the nine exits 0, commit on work | M1, M9/M9b red in all nine | pass |
| AC4 | branch list unchanged | M8b red in all nine | pass |
| AC5 | refuses non-zero before lock, changes nothing | M2, M10 red | pass |
| AC5 | stderr names main, count 1, `git merge main`; no switch/checkout -b | M3, M7 red | pass |
| AC5 | after `git merge main` exits 0 | M9b ("after git merge main it exits 0" cases) / M1 | pass |
| AC6 | origin/main ahead (local behind or absent) refuses naming origin/main | M4 red | pass |
| AC6 | neither ref → writes | M5 red | pass |
| AC6 | detached HEAD refuses | M6 red | pass |
| AC7 | no-key `main` cases still pass; 0242 AC70 rewritten, not deleted | full suite green; M5 reds them; `git diff 8de3000 -- tests/claim.test.sh` shows AC70–AC74 rewritten | pass |
| AC7 | declared-copies green over nine | M11 red | pass |
| AC8 | CONCURRENCY section states divergence check, both refs, detached refusal, `git merge`, never create/switch/push, accepted cost + push | reading `references/CONCURRENCY.md:151-187`, matched against the shipped block in `skills/queue/templates/claim` | pass |
| AC9 | CLAUDE.md one branch, no new branch, push after outcome, main only via release/approval, no claude/* switch | reading `CLAUDE.md:91-98`; "Work on `main`, and push to `main`" count 0 | pass |
| AC9 | four Unreleased notes (FR1/FR8, FR3, FR4, FR5) | reading `CHANGELOG.md` `## Unreleased`, first four bullets | pass |

NFRs:

| Row | Check | Result |
|---|---|---|
| Security | sprint Step 4/8 text read: deploying, shared and ungraded → no push, escalate; ungraded = deploying per `git-conventions.md` *Pushing* | holds. **Unguarded**: prose only, and no sprint fixture exists (`CLAUDE.md` *Tests*: no new prose guard) |
| Progressive delivery | no-key `main` cases in claim/close/handoff/reopen/capture | holds and guarded (M5 reds 120) |
| Documentation | four Unreleased notes present; CONCURRENCY matches block | holds. The `tools/release --bump` refusal on an empty Unreleased is guarded by that tool's own suite, not by this ticket |
| Always-on (`CONVENTIONS_CORE.md`) | no company material, repo-relative paths, no secrets in diff | holds |

Noted, not failing: `skills/sprint/preflight` still repairs a `claude/*` branch with `git switch main`. That contradicts the person's one-branch goal. It is in `expects:`, but no AC covers it. develop parked it in `FINDINGS.md` (`1aaf42b`).

## Notes & decisions

- 2026-11-30 queue — **Minted, not amended.** Searched the open rows' outcomes (0252, 0256, 0128, 0238, 0214, 0069, 0070, 0138, 0239): none is about which branch the backlog is written on or the push grade, so this outcome has no home. Filed at the person's request in sprint run-20261130T062412Z, so the held-finding rule (`CLAUDE.md`, *Where toolkit work comes from*) does not hold it.
- 2026-11-30 queue — **`next: design`** because the person left the replacement mechanism unchosen (decision 1) and FR1/FR2/FR5/FR6 cannot get ACs until it is. The ACs written here cover only what the person already decided (decision 2): push grading, the supervisor's push, Step 0's branch check. `design` writes S1's and S4's ACs and restamps `ac_digest:`.
- 2026-11-30 queue — Absorbed FINDINGS.md entries dated 2026-11-28 (×3) and 2026-11-30 (the Stop hook entry), and FINDINGS-HELD.md's 2026-11-28 `claude/*` capture refusal entry; each quoted verbatim in *Problem*.
- 2026-11-30 person (answer to the *Waiting on* brief, relayed by sprint run-20261130T062412Z) — **Option A: refuse only when the shared branch has backlog commits `HEAD` lacks.** Chosen to meet these goals, in the person's words: *protect main and never accidentally trigger a change to production; make sure a cloud session has the right access and does not keep creating new branches, one branch per cloud session is enough; push regularly to that branch as we go so work is not lost.* Status set `ready` so design can resume.
- 2026-11-30 design d0e1 — **Decision recorded: Option A** (the person's choice above), rejecting B (gives up the 0235 protection: two branches in one checkout each carry their own claims), C (a migration for a case no finding reports) and D (a config line that flips on every branch move). **Re-verified 2026-11-30:** all nine templates carry the `copy-begin: shared-branch` block (`skills/queue/templates/claim:169-206`), kept identical by `tests/declared-copies.test.sh`, and nothing in them fetches or pushes. Every one of the nine has its own `tests/<script>.test.sh` naming `shared_branch`, so `expects:` now lists all nine. Observed in this checkout, on `claude/dreamy-hamilton-hrhkfy`: `git rev-list --count HEAD..main -- .tickets` = 0, `HEAD..origin/main` = 0, and `origin/HEAD` is unset. So under FR8 this session writes with no `shared_branch:` key. That is the result the person asked for.
- 2026-11-30 design d0e1 — **How the person's goals map to criteria.** *Protect main / never trigger production:* FR11 and AC9 make a `main` push the gated step, and S2's AC1 keeps deploying, shared and ungraded branches "ask". *One branch per cloud session:* FR9, AC4 (branch list unchanged) and AC5 (no switch in the remedy) cover it, and FR11 drops the switch-to-`main` instruction. *Push regularly:* S2's AC2 makes the supervisor push after each commit-bearing outcome, FR11 and AC9 do the same for a standalone session, and FR10 says why: work-branch commits exist only there until merged. Scripts stay push-free. A push is a stage's act, graded by `git-conventions.md` *Pushing*, not something a lock-held script does.
- 2026-11-30 design d0e1 — **Accounting against the existing criteria.** AC1, AC2: confirmed unchanged; they already carry the push goal. AC3: confirmed. Its "would refuse" test is now FR8's same `rev-list` count, so it needs no rewording. Added: FR8–FR11 and AC4–AC9. FR1, FR2 and FR6 still stand, with FR8–FR11 naming their mechanism. `qa_level: unit` and `close_by: verify` re-read and kept: S1 is script behaviour under `tests/*.test.sh`, and S2–S4 are prose read against their ACs. No new prose guard, per `CLAUDE.md` *Tests*. Cross-check: no AC forbids what an FR requires. AC7 rewrites the 0242 AC70 assertions that FR9 makes stale rather than deleting them. No detector is specified, so none was run. **No sibling consequences:** 0252 and 0240 hold `skills/sprint/SKILL.md`, `CHANGELOG.md` and `tests/sprint.test.sh` by prediction, and none of their criteria changes. This row only needs to wait its turn for those files at `develop`.
- 2026-11-30 develop e1cf — **S1 built** (`c481965`, `b3a160f`). The `copy-begin: shared-branch` block in all nine templates refuses on divergence: for each of `refs/heads/<shared>` and `refs/remotes/origin/<shared>` that exists, `git -C "$DIR" rev-list --count HEAD..<ref> -- .` above 0, the pathspec `.` being the backlog directory because `-C "$DIR"` makes it the cwd. A detached `HEAD` is tested first and always refuses. The message reads `refusing to <verb> <id>: '<ref>' has <n> backlog commit(s) this checkout's HEAD lacks, and the shared branch is '<sb>'` then `bring them in with: git merge <ref>, then re-run`. `tests/declared-copies.test.sh` green over the nine.
- 2026-11-30 develop e1cf — **Tests, and their red against the old name check (run, not reasoned).** `tests/claim.test.sh` carries the full set: AC4 (work branch, nothing to merge: exits 0, commit on `work`, `main` unmoved, branch list unchanged; and a `main` commit outside the backlog dir is no divergence), AC5 (count `1`, `git merge main`, no `git switch`/`checkout -b`, no commit, byte-identical backlog, no lock; exits 0 after `git merge main`), AC6 (`origin/main` ahead with local `main` behind, then with no local `main`: both refuse naming `origin/main`; neither ref: writes; detached: refuses), and the 0242 AC70–AC74 cases rewritten to the divergence form, not deleted (AC7). Each of the other eight suites' existing off-branch case was rewritten to diverge `main` first, assert FR9's message and no switch, then `git merge main` and assert exit 0, `HEAD` still on the work branch and the branch list unchanged (AC4/AC5 per script). Copying the new test files into a worktree at `8de3000`'s templates (pre-change) and running them: claim 19 failed, close/handoff/reopen/capture/drain/rank/withdraw 4 each, park 5 — every new 0257 case red; all green on the new templates.
- 2026-11-30 develop e1cf — **S2–S4 built** (`719aa38`, `8b782b7`, `779af85`, `a4a0b45`). Sprint Step 4 gains the push-after-outcome paragraph (sync → push before next dispatch; deploying, shared or ungraded → no push, one escalation per run); Step 8's bullet now gates only a push `git-conventions.md` *Pushing* gates; the description and run-end line say "gated push". `develop`, `verify` and retro's durability bullet defer to the same rule. queue Step 0 gains the branch check before re-copy. `CLAUDE.md` *Concurrency* sentence replaced per FR11; four `## Unreleased` notes. **`tests/skill-size.test.sh` re-argued** `skills/sprint/SKILL.md` (75984) and `skills/queue/SKILL.md` (54095): both sat within 262 and 34 bytes of their margins, and each new paragraph is on the main path. 0035 FR6 reds a four-digit run in a reason, so the sprint reason names no ticket id (`8b782b7`). No new prose guard (`CLAUDE.md`, *Tests*): AC1–AC3, AC8, AC9 are readings.
- 2026-11-30 develop e1cf — **This repo's own `.tickets/` scripts re-copied** (`121dc9b`): `tests/backlog-scripts-installed.test.sh` reds on a copy differing from its template. Here `HEAD..main -- .tickets` and `HEAD..origin/main -- .tickets` are both 0 and `origin/HEAD` is unset, so **`shared_branch:` in `.tickets/config.yml` is no longer needed** on this checkout; left in place for the person to remove, per the dispatch.
- 2026-11-30 develop e1cf — **Not changed, and staled by this ticket: `skills/sprint/preflight` (0246) still prints `REPAIR git switch main` for a clean `claude/*` branch and switches under `--repair`** (`tests/sprint-preflight.test.sh` AC1). That contradicts FR11's "a `claude/*` assignment is no longer a reason to switch to `main`" and the person's one-branch goal, but no FR or AC here names it, so it was left for a row; parked in `FINDINGS.md`. Also `CHANGELOG.md`'s 0.9.53 0246 note describes that repair. Whole suite green at `121dc9b` (51 files, clean tree but this item).
