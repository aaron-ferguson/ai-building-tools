---
id: "0246"
title: Make sprint reason about a stale main or a stale plugin before its first dispatch
type: bug
next:
status: done
qa_level: unit
close_by: verify
qa_manual:
size: m
created: 2026-11-27
source: user
parent:
blocked_by: []
relates: ["0064", "0245"]
expects:
  - skills/sprint/preflight # new — the refusing script
  - tests/sprint-preflight.test.sh # new — its behaviour test
  - skills/sprint/SKILL.md
  - CHANGELOG.md
  - README.md # the tests/ registry citations.test.sh checks
claimed_by:
claimed_at:
touches:
slice:
ac_digest: AC1=340d9d1f AC2=1c1eca5c AC3=cbfc89ad AC4=e931af01 AC5=2245799a AC6=2b3d863f AC7=b45ffcea AC8=a2507154 AC9=db55495c AC10=476be790
closed: 2026-11-29
---

## Problem

**Outcome:** before its first dispatch, every sprint knows whether it is set up for success toward
its confirmed goal — whether the checkout is the current shared branch, whether the installed
plugin is the latest release and holds that release's bytes, whether there is a *reason* either is
behind, and what that means for the confirmed scope — and has acted on it: the local, reversible
repairs done, everything else put in front of the person in the proposal with a recommendation.
A stale checkout or install does not by itself refuse the run.

**Re-specified at the person's direction, 2026-11-29, verbatim:**

> For 246, you don't need to refuse if main is stale, but you should be smart about what we are
> doing. Think through if there is a reason we aren't using the most up to date main or plugin.
> Don't just go, think about the goal and make sure we are set up for success before we start. I
> don't want to waste token on unnecessary checks, but an ounce of prevention is worth more than a
> pound of cure and I'd rather overspend doing things the right way than plan/build carelessly and
> then need to cleanup afterwards. Queue these updates before we stay the ticket

The original request below asked for refusals; the direction above supersedes that shape and
keeps its evidence.

Filed at the user's direct request on 2026-11-27, during sprint run-20261127T205235Z, rather than
held. The request, verbatim:

> Make /sprint refuse to start on a stale main or a stale plugin. Each time a sprint starts, main
> must be fully up to date with the remote, and the plugin must be fully up to date, released and
> installed, so a sprint never starts on old information. Proposed shape, in skills/sprint/SKILL.md
> Step 1, before the first stage: (1) git fetch, and refuse unless the checkout is on main and local
> main equals origin/main; (2) tools/release verify --commit origin/main, and refuse unless the
> installed plugin bytes match it; (3) if CHANGELOG.md has a non-empty ## Unreleased, stop and ask
> the person to release first (a release is always the person's decision, never automated). A
> script that refuses, with a behaviour test, rather than prose.

Evidence from that run, as reported:

> this run started with the installed plugin at 0.9.49 while origin/main was 0.9.51, and local main
> was a stale 53ecb3a diverged 50/50 from origin/main. The cloud session also started on a claude/*
> branch that ./claim refuses, so develop 0245 escalated before doing any work. The environment
> setup script has since been changed to refresh the marketplace and plugin and reset main at
> container build, which covers only new containers, not a later sprint in the same container.

Absorbed parked finding (`.tickets/FINDINGS.md`, 2026-11-27, parked at `c0a1884`), verbatim:

> **A fresh cloud session does not start on current `main` or the current plugin, and nothing says
> so until a stage fails.** sprint run-20261127T205235Z: the installed plugin was 0.9.49 while
> `origin/main` was 0.9.51, because the environment setup script only adds the marketplace if
> missing and runs `claude plugin install`, which neither refreshes the marketplace nor updates; the
> container's local `main` was a stale 53ecb3a diverged 50/50 from `origin/main`; and the session is
> put on a `claude/*` branch, which `./claim` refuses (it claims only on `main` unless
> `shared_branch:` is set), so develop 0245 escalated before doing any work. A setup step running
> `claude plugin marketplace update` and `claude plugin update --scope user`, plus a sprint Step 1
> check that fails on a stale install or a checkout that is not current `main`, would catch all
> three (pointer: `skills/sprint/SKILL.md` Step 1, `skills/queue/templates/claim`
> `refuse_off_shared_branch`, `tools/release verify`).

Second occurrence, sprint run-20261127T234238Z (`.tickets/FINDINGS.md`, 2026-11-28), verbatim:

> **A sprint-dispatched queue session started on a harness branch (claude/*), so ./capture refused
> off main**; the fix was git switch main plus a cherry-pick of a backlog commit already made on the
> branch.

So the branch check must come first and name its repair. The session had already written a backlog
commit on the wrong branch before any script refused, and the recovery needed a cherry-pick. The
person accepted the remedy on 2026-11-28: keep the backlog scripts' main-only guard and work on
`main`. A `claude/*` assignment is not a reason to set `shared_branch:` (CLAUDE.md, *Concurrency*).

**One correction to the proposed shape, from reading the code.** `tools/release verify --commit
origin/main` compares *every* tracked path at that commit against the install directory
(`verify_one` → `paths_that_differ`), so it reds on the first backlog commit after a release — the
defect 0157 recorded and 0064 FR5/FR6 now carry. Every sprint pushes backlog commits, so check (2)
against `origin/main` would refuse almost every sprint on a correct install. FR3 below checks the
install against the commit it was released at, and the version against `origin/main`'s, which
answers the same question without that false red.

**A worked case of why "refuse" was the wrong shape, observed at this re-specify (2026-11-29).**
The installed plugin is 0.9.52 while `CHANGELOG.md`'s `## Unreleased` on `origin/main` carries
0243's epic/slice model, and `.tickets/{capture,claim,close,handoff,next,reopen}` already match the
checkout's `skills/queue/templates/`, not the 0.9.52 install's. `queue` Step 0's byte-compare would
"re-sync" them *backwards* to 0.9.52. The right move is neither to refuse nor to go: it is to see
that the stages will run skill text older than the scripts they drive, and that whether that
matters turns on what the scope touches. That is the judgement this ticket asks the sprint to make.

## Functional requirements

- FR1 — A new script, `skills/sprint/preflight`, run from the project root, **reports and never
  refuses**: it exits 0 whenever it could read the state, and non-zero only on bad usage or when it
  is not in a git checkout. It prints one machine-readable line per finding —
  `FINDING <kind> <observed state>` — followed by exactly one of `REPAIR <command>` (a local,
  reversible fix it may apply), `ASK <recommendation and command>` (a person's decision) or
  `OK`. It makes one `git fetch` of the shared branch from `origin` and no other network call.
- FR2 — **The checkout.** The shared branch resolves exactly as `skills/queue/templates/claim`'s
  `refuse_off_shared_branch` resolves it (`shared_branch:` in `config.yml`, then `origin/HEAD`, then
  `main`). The script reports, as distinct kinds: on a branch other than the shared one; a failed
  fetch (currency unknown — never reported as current); and local versus `origin/<shared>` as
  current, *behind N*, *ahead M* or *diverged N/M*.
- FR3 — **A reason the checkout is behind is looked for before a repair is offered.** Each of these
  is reported as its own `FINDING`, and any one present turns that checkout repair from `REPAIR`
  into `ASK`: uncommitted changes to tracked files; a held `.tickets/runs/.active` (another
  supervisor); a row `in-progress` in `.tickets/QUEUE.md` (another session's work); the current
  branch having commits not on `origin/<shared>`; and a current branch not matching `claude/*` (a
  person's branch is assumed deliberate; a harness branch is not — CLAUDE.md, *Concurrency*).
  With none present, the repair for a `claude/*` branch is `git switch <shared>` and for *behind N*
  is `git merge --ff-only origin/<shared>`. *Ahead* and *diverged* are always `ASK`, since the
  repair is a push or a choice between histories.
- FR4 — **`--repair`** applies every `REPAIR` line's command in the order printed, then re-runs the
  checks and prints the result. It never applies an `ASK`, and never pushes, resets, merges other
  than `--ff-only`, bumps, installs or releases.
- FR5 — **The install, only in the plugin's source checkout** (one whose
  `.claude-plugin/plugin.json` names this plugin). It reports the installed record's version beside
  `origin/<shared>`'s `.claude-plugin/plugin.json` version, and the result of `tools/release verify
  --commit <the record's gitCommitSha>` — never `--commit origin/<shared>`, so a backlog-only commit
  after a release reads as current. An install older than the release, or bytes differing from its
  commit, is `ASK` naming the update command, since installing needs the person's approval
  (`skills/sprint/SKILL.md` Step 8). A missing or unreadable record is its own finding, never `OK`.
- FR6 — **Unreleased work, only in the plugin's source checkout.** When `origin/<shared>`'s
  `CHANGELOG.md` has a non-empty `## Unreleased`, it reports it, and lists the paths under
  `skills/` and `references/` that differ between the installed commit and `origin/<shared>` —
  the rules the dispatched stages will run without. It is `ASK` naming `tools/release`; it runs no
  part of a release.
- FR7 — **`--scope <id>[,<id>…]`** ties the findings to the goal: for each id, it reads the item's
  `expects:` and prints `SCOPE <id> <path>` for every FR6 path the ticket expects to reach, so the
  proposal can say *this scope builds on rules the stages are not running* rather than a bare
  version number. Without `--scope`, no `SCOPE` line is printed.
- FR8 — In any other project, the install and unreleased-work checks print one `SKIPPED` line each
  saying why, and add no `ASK`.
- FR9 — The script accepts `--record <file>` (passed through to `tools/release verify`) so the
  behaviour test drives it against fixture repositories and a fixture install record rather than the
  machine's real install.
- FR10 — `skills/sprint/SKILL.md` Step 1 runs `skills/sprint/preflight --repair --scope <the default
  scope>` (from the plugin root) **before** the CLI probe, since every stage is a fresh process that
  resolves skills from the install at its own start. The proposal quotes every `FINDING`, `SCOPE`
  and `ASK` line, states for each `ASK` the supervisor's recommendation for *this* scope (for
  example: update the install before the first dispatch when a `SCOPE` line names a skill the
  stages will run; proceed when the only finding is unreleased work no scope ticket touches), and
  takes the person's answer with the confirmation, so nothing staler than the person chose is
  dispatched. An unanswered `ASK` is not a refusal: the person's confirmation over it is recorded in
  `scope_confirmed` as `preflight_waived` with the lines. The heading's count of checks, and the
  "four checks above" back-reference in *The proposal*, are updated to match. Step 8's rule against
  installing without approval stays as written.

## Non-functional requirements

| Dimension | Requirement for this item | How it would red | Convention |
|---|---|---|---|
| Security | Fail-closed on unknowns: a failed fetch, a missing record or an unreadable `plugin.json` is reported as its own finding and never as `OK`; `--repair` applies only `REPAIR` lines, and only `git switch` and `git merge --ff-only`. | AC3 reds if a failed fetch prints `OK`; AC5 reds if `--repair` touches a dirty tree; AC9 reds if a missing record reads `OK`. | `security-conventions.md` |
| Observability | Each finding names the observed state (branch names, ahead/behind counts, both versions, differing paths, the reason found) and the next command. | AC1, AC2, AC4, AC6, AC7 and AC8 each assert the named state in the output; dropping it reds them. | `observability-conventions.md` |
| Privacy & data | Nothing it prints reaches a tracked file; the test fixtures are built under `mktemp -d` and hard-code no home path. | `tests/measurement.test.sh` reds on a home path in a tracked file. | `data-privacy-conventions.md` |
| Documentation | One `## Unreleased` entry in `CHANGELOG.md` saying a sprint now reports a stale checkout or install, repairs what is local and reversible, and asks about the rest in the proposal. | `tools/release` refuses a bump on an empty `## Unreleased`; a reading at verify finds the entry absent. | `documentation-conventions.md` |

## Acceptance criteria

All fixtures are built by `tests/sprint-preflight.test.sh`: a bare `origin`, a clone, and for the
plugin-source cases a `.claude-plugin/plugin.json`, a `CHANGELOG.md`, an install directory and a
fixture install record passed with `--record`.

- [x] AC1 — Given a clean clone on branch `claude/x` with no commits beyond `origin/main`, when `preflight` runs, then it exits 0, prints a `FINDING` naming `claude/x` and `main` followed by `REPAIR git switch main`, and `git symbolic-ref HEAD` is still `refs/heads/claude/x`; with `--repair`, `HEAD` is then `refs/heads/main`. Red: print `ASK` for a harness branch, or have the run without `--repair` switch.
- [x] AC2 — Given a clean clone on `main` and a commit pushed to the bare `origin` from a second clone *after* the first clone's last fetch, when `preflight` runs, then it exits 0 naming *behind 1* with `REPAIR git merge --ff-only origin/main`, and local `main` still points at its old commit; with `--repair`, local `main` equals `origin/main`. A second case with one local and one remote commit names *diverged 1/1* with `ASK`, and `--repair` leaves local `main` unchanged. Red: compare against the existing `origin/main` ref without fetching — the stale ref then matches and the case prints `OK`.
- [x] AC3 — Given a clone whose `origin` URL points at a path that does not exist, when `preflight` runs, then it exits 0, prints a `FINDING` naming the failed fetch, and prints no `OK` for the checkout. Red: make the fetch `|| true` and fall through to the comparison.
- [x] AC4 — Given AC1's fixture but on branch `topic` (not `claude/*`), when `preflight --repair` runs, then the output names `topic` with `ASK`, not `REPAIR`, and `HEAD` is still `refs/heads/topic`. Red: treat every non-shared branch as a harness branch.
- [x] AC5 — Given AC2's *behind 1* fixture with one modified tracked file, when `preflight --repair` runs, then it prints a `FINDING` naming the uncommitted change, the checkout line is `ASK`, and local `main` and the modified file are both unchanged. A second case replaces the modified file with a `.tickets/QUEUE.md` row whose state is `in-progress` and is likewise `ASK`. Red: drop the reason checks — the fast-forward then runs over the dirty tree or the held row.
- [x] AC6 — Given a current plugin-source clone whose fixture record names version `0.1.0` while `origin/main`'s `plugin.json` says `0.1.1`, when `preflight --repair` runs, then it exits 0 with an `ASK` naming both versions, and the fixture record and install directory are unchanged. Red: drop the version comparison, or have `--repair` touch the install.
- [x] AC7 — Given versions that agree and a fixture install directory differing from the record's `gitCommitSha` in one tracked file, when `preflight` runs, then the output carries that file's path with `ASK`. A second case adds one later commit on `origin/main` changing only `.tickets/QUEUE.md`, over an install whose bytes match its record, and an empty `## Unreleased`: the install and unreleased lines are `OK`. Red: pass `--commit origin/main` to `tools/release verify` — the second case then reports the queue file.
- [x] AC8 — Given the second case of AC7 plus one bullet under `## Unreleased` on `origin/main` and a commit after the release changing `skills/x/SKILL.md`, and an item `0001` in the fixture backlog whose `expects:` names `skills/x/SKILL.md`, when `preflight --scope 0001` runs, then the output names `tools/release` with `ASK`, lists `skills/x/SKILL.md`, prints `SCOPE 0001 skills/x/SKILL.md`, and the clone's `HEAD`, `plugin.json` and `origin` refs are unchanged; without `--scope` no `SCOPE` line is printed. Red: delete the unreleased check, or the `expects:` intersection.
- [x] AC9 — Given a current clone with no `.claude-plugin/plugin.json` and no install record, when `preflight` runs, then it exits 0, prints two `SKIPPED` lines and no `ASK`; and given a plugin-source clone with the `--record` file absent, it prints a `FINDING` naming the missing record and no `OK` for the install. Red: run the install check unconditionally, or read a missing record as current.
- [x] AC10 — Given `skills/sprint/SKILL.md`, when Step 1 and *The proposal* are read, then Step 1 runs `skills/sprint/preflight --repair --scope` before the CLI probe; the proposal quotes the `FINDING`, `SCOPE` and `ASK` lines with a recommendation per `ASK` for the scope, takes the person's answer with the confirmation, and records a confirmation over an unanswered `ASK` as `preflight_waived`; nothing in either section refuses the run on a stale checkout or install; and the check counts match. Red: the step absent or after the probe, a refusal on staleness left in, or the counts left at four.

## Out of scope

- **Refusing the run on a stale checkout or install.** Withdrawn at the person's direction
  (2026-11-29); a stale state is a finding to reason about, not a stop.
- **Checking a consuming project's install against the marketplace's latest version.** It needs
  `claude plugin marketplace update`, a network write the preflight must not make, and a project
  other than this one has no `tools/release` or source `plugin.json` to compare against. Raise it
  as its own ticket if a consuming project confirms the need.
- **The container setup script.** Already changed out of band to refresh the marketplace and
  plugin and reset `main` at build; this ticket covers the later sprint in the same container.
- **Applying any `ASK`** — a push, a reset, choosing between diverged histories, updating the
  install or releasing. Each is a person's decision; the script names the command and the proposal
  carries the recommendation.
- **`queue` Step 0's byte-compare re-syncing backlog scripts backwards to an older install** (the
  worked case in the Problem). A defect of its own in `skills/queue/SKILL.md`, parked as a finding.
- **0064 FR5/FR6** (`tools/release verify`'s own default against `HEAD`). FR5 passes `--commit`
  explicitly, so this ticket neither needs nor changes that default.

## Notes & decisions

- 2026-11-27 — Filed at the user's direct request in sprint run-20261127T205235Z, so filed rather
  than held (CLAUDE.md, *Where toolkit work comes from*). **Amend-first test:** 0064's outcome is
  that a session can tell which installed copy runs and that it matches the released commit; this
  ticket's is that a sprint refuses to *start* on a stale checkout or install. Related but separate
  outcomes, and the user asked for its own ticket ranked below 0064, so minted, not amended.
- 2026-11-27 — **Routed to `develop`:** no surface and no open decision — a refusing script whose
  inputs (git refs, the install record, `plugin.json`, `CHANGELOG.md`) are all readable in code.
  The one deviation from the proposed shape (check 2 against the record's commit, not
  `origin/main`) is a correction with a right answer, recorded in the Problem.
- 2026-11-27 — `close_by: verify`, because AC9 is a reading of skill prose and the repo's rule is
  that no new guard greps prose.
- 2026-11-28 — **Re-specified (queue, dispatched after sprint run-20261127T234238Z).** Nothing is
  built yet. This is a repair that widens the contract, and nothing is narrowed. FR2 now refuses off
  the shared branch *first*, before the fetch, and names `git switch <shared>`. AC1 also asserts the
  `git switch main` line. New AC10 pins the order (wrong branch plus unreachable origin reports the
  branch, not the fetch), and new AC11 pins the `shared_branch:` resolution (`git switch trunk`).
  Observability's row cites both. Evidence is the second occurrence quoted in the Problem. The person
  accepted keeping the scripts' main-only guard and working on `main`. Still no surface and no open
  decision, so it stays `next: develop`. `size: m`, `qa_level: unit`, `close_by: verify`, `expects:`
  and *Out of scope* re-checked and unchanged. Switching branch stays out of scope: the script names
  the command and stops. No AC was ticked, so none needed un-ticking.
- 2026-11-29 — **Re-specified (queue, dispatched in a sprint) at the person's direction, quoted
  verbatim in the Problem.** Nothing is built yet. The outcome changes from *refuse on stale* to
  *reason about stale before the first dispatch and act on it*; this narrows what the old ACs
  asserted (the refusals) and is written unattended only because the person directed exactly that
  narrowing in their own words. Old FR1–FR7 and AC1–AC11 are replaced by FR1–FR10 and AC1–AC10;
  none was ticked. **No decision is left for the person:** the split between what the sprint does
  itself and what it asks is already settled by standing rules — `skills/sprint/SKILL.md` Step 8
  forbids installing, pushing or releasing without approval, so those are `ASK`; CLAUDE.md,
  *Concurrency* already directs a `claude/*` session onto `main`, and `git merge --ff-only` on a
  clean tree with no other work in flight is local and reversible, so those are `REPAIR`. The
  "reason it is behind" checks (dirty tree, held marker, in-progress row, unique commits,
  non-harness branch) are the cheap ones that decide whether a repair is safe — the person's
  *ounce of prevention* — and each costs a local read; the only network call stays the one fetch,
  per *no unnecessary checks*. `--scope` is what ties staleness to the goal. Still no surface and
  no open decision, so it stays `next: develop`, `status: ready`. `size` re-checked and kept at `m`:
  one script, its test and one skill's edits, one develop session.
  `qa_level: unit`, `close_by: verify` (AC10 is a reading of skill prose) unchanged; `expects:`
  unchanged. The item file keeps its original slug; the id resolves it by glob.
- 2026-11-29 — **Built (develop, token 991c).** `76c56c0` adds `skills/sprint/preflight` and
  `tests/sprint-preflight.test.sh` (48 cases, AC1–AC9 plus FR1's two non-zero exits); `0b834c9`
  makes it sprint Step 1's first check, quotes it in *The proposal*, and adds the `CHANGELOG.md`
  entry and the `README.md` registry line `tests/citations.test.sh` requires. Whole suite green,
  51 files, on `0b834c9`. `expects:` corrected: `tools/release` needed no change (its `verify`
  already takes `--record`, `--checkout`, `--plugin` and `--commit`), and `README.md` was missing.
- **Decisions the FRs left to the build.** (a) A reason (dirty, held `.active`, `in-progress` row) is
  printed only where it bites, i.e. when a branch or behind repair is in question; on a current
  checkout an `in-progress` row is normal and would only add an `ASK` per sprint. (b) The output
  carries paths on the `FINDING` line itself, so "followed by exactly one of" holds. (c) `--repair`
  prints `APPLIED`/`FAILED <cmd>`, then `RECHECK` and a second pass that re-reads the refs the one
  fetch wrote, never fetching again (FR1's single network call). It re-checks each command against
  the two permitted forms before running it. (d) With several record entries, the `user` entry's
  version and `gitCommitSha` are the ones compared; `tools/release verify --commit <that sha>` then
  checks every entry against it. A project-scoped install at a different commit would read as an
  `ASK` on bytes, which is the safe direction. (e) `tools/release` is resolved beside the script
  (`<plugin root>/tools/release`), with `--checkout` set to the project, so the test drives the
  repo's copy against fixtures. (f) "This plugin" is the name in the script's own
  `.claude-plugin/plugin.json`. (g) The backlog is `.tickets` only, because a legacy-location
  fallback red `tests/backlog-location.test.sh` (0182 AC7).
- **The AC7 red clause names a mechanism that no longer holds (reasoned from the code, then run).**
  "Pass `--commit origin/main` — the second case then reports the queue file." But `tools/release`
  has excluded `.tickets/` from the byte compare since 0064 FR6, so the queue file is never
  reported. The mutation still reds AC7, through the record half: with `--commit` naming a commit
  other than the record's sha, `verify` fails `record`, so install-bytes is `ASK`, not `OK`. The
  case's "queue file not reported" check cannot fail under that mutation and is kept only as a
  regression check. No AC text changed.
- **Mutations, all run on the committed `76c56c0`, each restored with `git checkout --`, tree clean
  after:** AC1 harness→ASK (red); AC1 switch without `--repair` (red AC1, AC4); AC2 no fetch (red
  AC2, AC3, AC5); AC3 fetch `|| true` (red); AC4 every branch treated as harness (red); AC5 reasons
  dropped (red, both cases); AC6 version compare dropped (red); AC7 `--commit origin/main` (red);
  AC8 unreleased check deleted (red); AC8 `expects:` intersection dropped (red); AC9 install check
  run unconditionally (red); AC9 missing record read as `OK` (red). Twelve of twelve.
- **AC10 is prose; clause table for verify** (reading, no guard, per CLAUDE.md *Tests*):
  | AC10 clause | Where in `skills/sprint/SKILL.md` |
  |---|---|
  | Step 1 runs `skills/sprint/preflight --repair --scope` | check 1, `# step-1-preflight` block |
  | before the CLI probe | check 1 precedes check 2, *Probe the CLI* |
  | the proposal quotes the `FINDING`, `SCOPE` and `ASK` lines | *The proposal*, paragraph before *A red baseline* |
  | with a recommendation per `ASK` for the scope | same paragraph, the two worked recommendations |
  | takes the person's answer with the confirmation | same paragraph |
  | records a confirmation over an unanswered `ASK` as `preflight_waived` | same paragraph, last sentence |
  | nothing in either section refuses on a stale checkout or install | check 1 "reports and never refuses"; heading line "check 1 never does" |
  | the check counts match | heading "Five checks", "All five", "The five checks above" |
  Sprint SKILL.md is 73,993 bytes against an argued-at 70,331 plus the 5,000 margin, so
  `tests/skill-size.test.sh` stays green without a re-argument. About 1,300 bytes of headroom are left.
- 2026-11-29 — **Verified (verify, token 9edd): PASS.** Evidence below. Every mutation the build
  notes recorded was re-run rather than trusted, and six more were added. The build's AC6 "`--repair`
  touches the install" mutation was run first at the repair loop, a path AC6 never reaches (no
  `REPAIR` line there). It reddened AC1 instead, so it was re-placed unconditionally and then reddened
  AC6. Observed outside the ACs: in a non-plugin project the script writes `cannot open
  .claude-plugin/plugin.json` to stderr (line 165: a failed `<` redirect is reported by the shell
  before the substitution's `2>/dev/null` applies). Stdout and the exit code are unaffected. Parked
  as a finding.

## QA evidence

Conventions: ../ai-building-conventions

Level `unit` (frontmatter, no drift). The command ran verbatim as `config.yml`'s
`commands.unit_by_file`: `for t in tests/*.test.sh; do "$t" || true; done`. Result: 51 files, none
`ABORTED`, none with a non-zero `failed` count. `tests/sprint-preflight.test.sh`: `48 passed, 0
failed`. Tree clean at Step 2 and at the verdict, so the intersection is empty and the verdict is
not advisory. `./next --ac-digest 0246 --check`: `0246: ac_digest matches`. The executed copy is the
repo's `skills/sprint/preflight`. The test resolves it from `ROOT`, not from the 0.9.52 install.

Mutations ran on committed `fb36f3b`, one at a time. Each was confirmed by a non-empty `git diff`,
then restored with `git checkout -- skills/sprint/preflight`. Control: `48 passed, 0 failed`.

| AC / clause | Mutation (requirement, at AC altitude) | Red cases |
|---|---|---|
| AC1 harness branch → `REPAIR git switch main` | REPAIR line replaced by `ASK` | AC1 followed by REPAIR; AC1 with --repair HEAD is main |
| AC1 no switch without `--repair` | repair block runs regardless of `--repair` | AC1 HEAD still claude/x; AC2 main unchanged without --repair |
| AC2 fetched before comparing | fetch removed (stale ref compared) | 10, incl. AC2 behind 1, REPAIR ff-only, --repair equals origin, diverged 1/1 |
| AC2 diverged is ASK, main unchanged | covered by the no-fetch row (diverged reads current) | AC2 diverged names diverged 1/1 |
| AC3 failed fetch, no OK | fetch `\|\| true` | AC3 FINDING names failed fetch; AC3 no OK |
| AC4 `topic` is ASK, HEAD unchanged | `claude/*)` → `*)` | AC4 names topic with ASK; AC4 HEAD still topic |
| AC5 reasons turn REPAIR into ASK | `show_reasons` emptied | all 6 AC5 cases |
| AC5 dirty tracked file | dirty reason alone disabled | AC5 dirty: FINDING, ASK, main unchanged |
| AC5 `in-progress` row | held-row reason alone disabled | AC5 in-progress: FINDING 0007, ASK, main unchanged |
| AC6 ASK names both versions | version comparison always equal | AC6 ASK names both versions |
| AC6 record unchanged under `--repair` | `--repair` appends to the record | AC6 record and install directory unchanged |
| AC6 install dir unchanged under `--repair` | `--repair` writes a file into `installPath` | AC6 record and install directory unchanged |
| AC7 differing file's path with ASK | bytes verify always succeeds | AC7 differing file's path with ASK |
| AC7 backlog-only later commit reads OK | `--commit "$UP"` | AC7 install-bytes OK (through the record half, as the build notes say) |
| AC8 unreleased → `tools/release` ASK, lists path | unreleased check deleted | AC8 ASK tools/release; lists SKILL.md; SCOPE line |
| AC8 `SCOPE` from the `expects:` intersection | intersection dropped | AC8 no SCOPE for a non-differing expects path |
| AC8 `--scope` honoured | scope loop disabled | AC8 prints SCOPE 0001 skills/x/SKILL.md |
| AC8 HEAD unchanged | empty commit in the plugin section | AC8 HEAD, plugin.json and origin refs unchanged |
| AC8 plugin.json unchanged | plugin.json appended in the plugin section | same case |
| AC9 non-plugin: two SKIPPED, no ASK | install check run unconditionally | AC9 two SKIPPED; AC9 no ASK |
| AC9 missing record never OK | missing-record ASK replaced by `OK` | AC9 missing record: no OK |
| AC10 (prose, reading; no guard per CLAUDE.md *Tests*) | read `skills/sprint/SKILL.md` Step 1 and *The proposal* against the build's clause table | holds: check 1 `# step-1-preflight` runs `preflight --repair --scope` before check 2 (probe). The proposal quotes FINDING/SCOPE/ASK, gives a recommendation per ASK with two worked cases, takes the answer with the confirmation and records `preflight_waived`. "reports and never refuses" / "check 1 never does". Counts: "Five checks", "All five", "The five checks above" (five named). No stale check-number citation in `skills/`, `references/`, `docs/`, `tools/` or `README.md` |

Not cumulative-AC but checked: FR3's held `.tickets/runs/.active` and local-only-commits reasons
have no AC and no test (unguarded). A scratch fixture showed both work (`ASK resolve the reasons
above`; `ASK 'claude/y' has 1 commit(s) not on origin/main`, HEAD unchanged under `--repair`). A
read-only run against this checkout printed sensible lines (ahead 1 from this pass's unpushed claim
commit, install 0.9.52 OK, unreleased with `SCOPE 0246` lines) and exited 0.

| NFR | Check | Result |
|---|---|---|
| Security (fail-closed) | AC3, AC5, AC9 mutation rows above. `--repair` re-checks each command against the two permitted forms | holds, guarded |
| Observability | AC1/2/4/6/7/8 assertions each name the observed state; their mutation rows red | holds, guarded |
| Privacy & data | fixtures under `mktemp -d` with `HOME` redirected; no home path in either new file (grep empty); `tests/measurement.test.sh` green in the suite | holds |
| Documentation | `CHANGELOG.md` `## Unreleased` carries the 0246 entry, written by develop, so closed without `--note` | holds (prose, read) |
| Always-on (`CONVENTIONS_CORE.md`) | enforcement over instruction: a script with a behaviour test; trailers on the build commits; no push or install made | holds |
