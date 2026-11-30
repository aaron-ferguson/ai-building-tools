---
id: "0257"
title: Stop the shared-branch rule from forcing unpushed work or gated main pushes on feature-branch sessions
type: bug
next: design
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
  - tests/sprint.test.sh
claimed_by: "e875"
claimed_at: 2026-11-30T06:43:09Z
touches:
slice:
ac_digest: AC1=f621f724 AC2=0257883a AC3=442ab976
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

## Non-functional requirements

| Dimension | Requirement for this item | How it would red | Convention |
|---|---|---|---|
| Security | No path pushes to a branch that can deploy, or that others work from, without the user approving that push; an ungraded branch is treated as deploying | A sprint fixture whose Environments block lists the work branch as deploying, or lists nothing for it, where the supervisor pushes without escalating | `git-conventions.md` |
| Progressive delivery | Consumer backlogs already working on their shared branch with no `shared_branch:` key keep claiming, closing and capturing unchanged after re-sync | A `tests/claim.test.sh` case on a `main` checkout with no key that refuses after the FR1 change | `progressive-delivery-conventions.md` |
| Documentation | Each changed behaviour has a `CHANGELOG.md` Unreleased note, and `CONCURRENCY.md` describes what the scripts do rather than the old refusal | `tools/release --bump` refusing on an empty `## Unreleased`; a reading of the rewritten section against the script's check | `documentation-conventions.md` |

## Open design question

- **Question:** What replaces the up-front shared-branch refusal in `claim`/`close`/`handoff`/
  `reopen`/`capture` so a session pinned to a non-shared branch (a harness `claude/*` branch, or a
  project's work branch whose `main` deploys) can write the backlog with no person's decision, while
  two sessions still cannot both hold one row? Candidates the findings name, not exhaustive: a
  dedicated backlog branch written through a worktree or `git push` of backlog-only commits whatever
  the work branch; a feature-branch workflow where the backlog lives on the work branch and merging
  to `main` is the one gated step; resolving the shared branch from the session's own branch when it
  is a harness branch; or keeping the refusal and making its remedy one an unattended stage may take.
  The person has **not** chosen; `design` decides.
- **Why it blocks specification:** FR1, FR2, FR5's "would refuse" test and FR6's rewritten rule all
  name the mechanism, so no AC for S1 or S4 can be written until it is chosen.
- **Settle it with:** `/ai-building-tools:design`

## Acceptance criteria

- [ ] AC1 — Given sprint Step 8, retro's durability rule and every stage text that states a push rule, when each is read against `git-conventions.md` *Pushing*, then none forbids a push that rule grades as sync, and each gated case (deploying branch, shared branch, ungraded branch) still requires approval. Red: any of those texts still saying "never pushes … without the user approving" with no carve-out for a sync-graded branch, or a carve-out that drops the ungraded → ask case.
- [ ] AC2 — Given a sprint run on a work branch whose Environments block grades it sync, when a stage outcome carries commits, then the supervisor's Step text directs a push of that branch before the next dispatch; and given the same run on a branch graded as deploying, then it directs one escalation and no push. Red: a supervisor text that pushes in the deploying case, or that leaves the sync case unpushed.
- [ ] AC3 — Given a backlog whose scripts differ from the installed templates and whose re-copied scripts would refuse on the current branch, when queue Step 0 runs, then it re-copies nothing and escalates naming both branches; and given the same backlog on a branch the scripts accept, then it re-copies as before. Red: Step 0 text that re-copies before the branch check, or that escalates in the accepted-branch case.

## Progress

- [ ] S1 — the replacement mechanism for the shared-branch refusal in the templates, its behaviour tests and `CONCURRENCY.md` (FR1, FR2) — unspecified
- [ ] S2 — push grading in sprint Step 8, retro and stage texts, and the supervisor pushing the work branch after each commit-bearing outcome (FR3, FR4) — discharges AC1, AC2
- [ ] S3 — queue Step 0's branch check before re-sync (FR5) — discharges AC3
- [ ] S4 — this repo's `CLAUDE.md` rule rewritten, and the `CHANGELOG.md` notes (FR6, FR7) — unspecified

## QA plan

- **Why that level:** FR1–FR2 change the backlog scripts, whose behaviour tests are `tests/*.test.sh`; the prose slices (S2, S3) are read against their ACs. No new guard greps prose (`CLAUDE.md`, *Tests*).
- **Specific checks:** the whole suite; the claim/close/handoff/reopen/capture cases `design` adds for S1, each proved red against the pre-change refusal; the Progressive delivery row's no-key `main` case; a reading of sprint Step 8, retro, queue Step 0 and `CONCURRENCY.md` against AC1–AC3.

## Out of scope

- Writing any project's Environments block (finding item (3)): that is each project's own `CLAUDE.md`; this ticket only makes the toolkit defer to it and treat an absent grade as "ask".
- `capture --ranking` being unable to name the id it is about to mint (second half of the held 2026-11-28 entry) — a separate defect.
- Changing `git-conventions.md` *Pushing* itself; it is the rule deferred to, not edited.
- `./drain` addressing `FINDINGS-HELD.md` entries (held 2026-11-27 entry).

## QA evidence  *(written by `verify`, never by `queue` or `develop`)*

## Notes & decisions

- 2026-11-30 queue — **Minted, not amended.** Searched the open rows' outcomes (0252, 0256, 0128, 0238, 0214, 0069, 0070, 0138, 0239): none is about which branch the backlog is written on or the push grade, so this outcome has no home. Filed at the person's request in sprint run-20261130T062412Z, so the held-finding rule (`CLAUDE.md`, *Where toolkit work comes from*) does not hold it.
- 2026-11-30 queue — **`next: design`** because the person left the replacement mechanism unchosen (decision 1) and FR1/FR2/FR5/FR6 cannot get ACs until it is. The ACs written here cover only what the person already decided (decision 2): push grading, the supervisor's push, Step 0's branch check. `design` writes S1's and S4's ACs and restamps `ac_digest:`.
- 2026-11-30 queue — Absorbed FINDINGS.md entries dated 2026-11-28 (×3) and 2026-11-30 (the Stop hook entry), and FINDINGS-HELD.md's 2026-11-28 `claude/*` capture refusal entry; each quoted verbatim in *Problem*.
