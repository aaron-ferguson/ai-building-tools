---
id: "0279"
title: Decide where ./park --repo commits when the tools checkout sits on a main only a release may push
type: bug
next:
status: done
qa_level: unit
close_by: verify
qa_manual:
size: m
created: 2026-12-15
source: agent (consuming project, via retro)
parent:
blocked_by: []
relates: []
expects:
  - skills/queue/templates/park
  - .tickets/park
  - skills/queue/templates/next
  - .tickets/next
  - tests/park.test.sh
  - tests/next-outcomes.test.sh
  - references/CONVENTIONS.md
  - skills/retro/SKILL.md
  - skills/sprint/SKILL.md
claimed_by:
claimed_at:
touches:
slice:
ac_digest: AC1=fe098742 AC2=1e4614ec AC3=3f6b6808 AC4=2df92e7d AC5=70596cb3 AC6=defdb568 AC7=c7929462 AC8=29006fdd AC9=3b679855
closed: 2026-12-26
---

## Problem

A consuming project's session routes a finding about the tools with `./park "<entry>" --repo
../ai-building-tools`, which commits on whatever branch that checkout has, normally `main`. This
repo's `main` is pushed only through `tools/release` or the person's approval, so those commits stay
local and the checkout diverges from `origin/main` with every park. On 2026-12-14 a sprint retro found
it 7 ahead / 66 behind and had to treat the tools repo as unavailable (`retro` Step 3), leaving 13 of
the 25 entries its findings gate counted undrainable. On 2026-12-15 it was 4 ahead again, all four
of them parks.

Candidates from the finding: `./park --repo` refuses or warns on a target behind its remote; or the
sprint findings gate counts only buffers in repos the retro can reach. A third: parks into another
repo land on a branch that repo's rules let the parking session push.

## Functional requirements

"Upstream" is the destination branch's `@{u}`, read from the refs already on disk. Ahead and behind are
the two counts of `git rev-list --left-right --count @{u}...HEAD`. Nothing here fetches, pushes, or
creates or switches a branch (`CONCURRENCY.md`, *The backlog is written on one branch*).

- FR1 — **`park --repo` refuses a destination that is behind its upstream**, whatever paths the missing
  commits touch. The check runs after the shared-branch refusal, whose message still wins where both
  apply, and before the lock. It writes nothing in either repo and exits non-zero. The message gives the
  branch, its upstream, both counts, that they are as of the last fetch, and the way out: park locally
  with the entry prefixed `[for <repo>]`, where `<repo>` is the destination directory's name.
- FR2 — **A `park --repo` that lands says what it left unpushed**: one line, before the entry line that
  stays last, giving the branch, its upstream, how many commits it is ahead, and that they stay on this
  machine until someone pushes that branch. With no resolvable upstream the line says that instead, and
  the park still lands.
- FR3 — FR1 and FR2 apply only where the destination is a backlog other than the one the script sits in.
  A plain `./park`, or a `--repo` naming its own repo, behaves and prints as it does today.
- FR4 — **`./next` leaves the tools buffer out of the gate while a retro could not reach it.** That is
  when the `tools.path` checkout is behind its upstream and the fast-forward in `CONCURRENCY.md`, *A
  behind checkout fast-forwards only over backlog commits*, is not open to it: it is ahead, or its tree
  is not clean, or an incoming path is outside its backlog directory. The count, the age limit,
  `--findings-list` and `--drive` then all read the local buffer alone. A checkout that is not in git, or
  has no upstream, is counted as today.
- FR5 — **The omission is never silent.** `--findings` prints, and `--drive` prints as a `NOTE`, how many
  tools entries were left out, the checkout, its ahead and behind counts, and that a person has to bring
  it up to date. `--findings` prints it where the project has no local `FINDINGS.md` too.
- FR6 — **`--findings` names a tools checkout holding unpushed commits**: whenever it is ahead of its
  upstream, one line gives the count and the branch. This is what covers `retro` and `./drain`, which
  commit there without going through `park`.
- FR7 — Prose, each in place:
  - `references/CONVENTIONS.md`, *Routing a finding to the repo it is about*: a destination behind its
    upstream joins the cases that fall back to a marked local park.
  - `skills/sprint/SKILL.md`, the supervisor's parking paragraph: "never this project's buffer" gains
    that same fallback, which it contradicts today.
  - `skills/retro/SKILL.md` Step 3: a finding left in the local buffer for an unavailable repo is
    written as `- <date> — [for <repo>] …` with its worked-out edit after `**Exact change`, the shape
    `count_findings` already leaves out of the gate and no skill documents.
  - `skills/retro/SKILL.md` Step 5, *Nobody to ask*: the report names every repo the pass left ahead of
    its upstream, with the count, as an outstanding push on the run's checklist.

## Non-functional requirements

| Concern | What this item must satisfy | How it would red |
|---|---|---|
| Fail loudly (`coding-conventions.md`) | A refusal changes neither repo and leaves no lock | AC1's fingerprint, commit-count and `.lock` assertions |
| Read-only `./next` | FR4's reads write nothing in the tools checkout, the index included (`git --no-optional-locks`) | AC5's before-and-after comparison of the tools checkout |
| Portability (project `CLAUDE.md`, *Portability traps*) | Linux, macOS and Git Bash; no `<rev>:<path>` argument | The CI run on `main` |

## Acceptance criteria

- [x] AC1 — Given a `--repo` destination on `main` that is one code-only commit behind `origin/main` and ahead of nothing, when `./park "x" --repo <it>` runs, then it exits non-zero; stderr names `main`, `origin/main`, both counts, the last fetch and `[for <repo>]` with that directory's name; and both repos' backlogs, commit counts and lack of a `.lock` are unchanged. The same holds when the destination is also ahead by one.
- [x] AC2 — Given a destination level with its upstream, when two parks land there in turn, then each exits 0, the first output says 1 commit is unpushed and the second says 2, each naming the branch and upstream, and the last line of each is the entry written.
- [x] AC3 — Given a destination whose branch has no upstream, when a park lands there, then it exits 0, the output says there is no upstream, and the entry is committed.
- [x] AC4 — Given this project's own checkout is one code-only commit behind its upstream, when `./park "x"` runs, and again with `--repo` naming that same checkout, then both land and neither prints FR1's or FR2's line.
- [x] AC5 — Given a threshold of 4, two local entries and two in a `tools.path` checkout that is behind its upstream, when that checkout is also ahead, or has an uncommitted change, or an incoming commit touches a path outside its backlog directory (one case each), then `--findings` counts 2 and names the 2 left out, the checkout and both counts; `--findings-list` lists only the local two; `--drive` with its scope spent does not dispatch `retro` and prints the omission as a `NOTE`; and the checkout's files, index, refs and commits are unchanged.
- [x] AC6 — Given the same buffers, when the tools checkout is level with its upstream, or is behind by backlog-only commits with a clean tree and nothing ahead, or has no upstream, or is not in git (one case each), then `--findings` counts 4 and `--drive` with its scope spent exits 5.
- [x] AC7 — Given an unreachable tools checkout holding an entry older than `findings_max_sprints` allows and a newer local entry, when `--findings` runs, then the oldest entry it dates is the local one. Given no local `FINDINGS.md` at all, then it still prints the omission.
- [x] AC8 — Given a tools checkout three commits ahead of its upstream and behind by none, when `--findings` runs, then it says 3 commits are unpushed and names the branch, and the entries there are still counted. Level with its upstream, it prints no such line.
- [x] AC9 — Each of FR7's four edits is present where FR7 names it and agrees with what the scripts do, checked by reading. No test greps for them (project `CLAUDE.md`, *Tests*).

## Notes & decisions

- 2026-12-15 — filed by retro from a consuming project's 2026-12-14 sprint-retro finding, re-observed
  2026-12-15; next: design because the choice is which branch a cross-repo park belongs on.
- 2026-12-15 — retro, same pass: a consuming project's retro draining this buffer commits here too, one commit per `./drain`. This pass left `main` 42 ahead of `origin/main` with nobody to approve the push, so the divergence this row describes is produced by retro as well as by `./park --repo`; the design should cover both writers.

### Decision — 2026-12-26, design c876

**A cross-repo park belongs on the branch the destination checkout is already on, and only while that
branch is not behind its upstream.** Behind, `park --repo` refuses and the entry goes to the local buffer
marked `[for <repo>]`, the fallback `CONVENTIONS.md` already gives an unusable destination. Landed, it
says how many commits now wait on a push. The findings gate stops counting a tools buffer its own retro
could not drain, and says so.

**Why this holds without a fetch.** The state a park creates is "ahead", which local refs give exactly, so
FR2 always reports it. "Behind" can be stale. But `retro` Step 3 fetches, so a gate that counted too much
once reads the fresh ref the next time.

**Observed**, in a throwaway repo: a checkout one code-only commit behind read `1 0` (behind, ahead) and
could fast-forward. One park made it `1 1`, and `git merge --ff-only @{u}` exited 128. The shared-branch
check counted 0 missing backlog commits, so it does not catch this. That check's allowance for code-only
commits (0257) stays for a repo's own backlog, where a claim should not wait on a code merge.

**Rejected:**
- *A separate branch for parks, pushed by the parking session.* It breaks one branch per session (the
  user's decision, 2026-11-30, 0257), and `./next` and `retro` read the working tree, so neither would see
  the entries. It wins only if parks must reach the remote unattended. Where the destination is already
  on a `claude/*` branch, parks land on that pushable branch today.
- *Warn and commit anyway.* It turns a checkout that may still fast-forward into one that cannot, and the
  finding is safe in the local buffer. It wins only if there were no local fallback.
- *Always park locally.* No divergence from parks, but every tool finding would need a retro to forward
  it, and that retro commits to the same `main`.
- *Fix the gate alone.* The count would be honest while the checkout went on diverging.

**Cost accepted.** Commits still wait on `main` until a person approves the push. Park and retro both
still produce them, and a later release elsewhere can still make that checkout diverge. The change makes
the wait visible and stops parks from deepening a divergence already known; it does not remove the push.

**Both writers** (the second 2026-12-15 note): `park` is FR1 and FR2; `retro` and `./drain` are FR6 and
FR7. `./drain` itself is unchanged, because it cannot tell a visiting retro from the repo's own session.

**Criteria accounting.** The queued AC1 named the property but no given or when. It is replaced: AC1 to
AC3 discharge it at park time, and AC4 to AC9 are added. `qa_level: unit` and `close_by: verify` re-read
and kept, since AC9 is a reading. `size` goes from s to m, because `./next` is now in scope.

**For the builder.** `tests/findings-routing.test.sh` greps the CONVENTIONS section, so add to it without
rewrapping the guarded phrases. The tools fixtures in `tests/next.test.sh` and
`tests/next-outcomes.test.sh` are not git checkouts, which AC6 keeps counted. Edit the `templates/`
copies and carry the same bytes to `.tickets/`.

### Build — 2026-12-26, develop 276f

Commits `89026ac3` (scripts and tests), `c6734a68` (prose), `be6c3416` (two wraps the suite refused).
`tools/run-suite --jobs 4` at `be6c3416`, clean tree: 58 files, 0 red, 5872 cases.

- `upstream_state` is a declared copy in `park` and `next` (`tests/declared-copies.test.sh`).
- `park` compares resolved directories, not whether `--repo` was given, so naming its own repo by any
  path is exempt (FR3).
- `next` tests "an incoming path outside the backlog directory" with `diff-tree` and an exclusion
  pathspec. `git diff --name-only`, the form `CONCURRENCY.md` gives, lists only a rename's destination,
  so a file moved out of code into `.tickets/` would have read as backlog-only. A test covers it.
- `--findings-list` prints no omission line: FR5 names `--findings` and `--drive`, and a sweeper reads
  the listing by line.
- `--drive` prints its NOTE where it evaluates the findings gate. A call that dispatches verify or queue
  before reaching the gate prints none, since no count was read.
- In a shallow clone the counts are only what git can see. `park` then errs towards the local fallback.
  Reasoned, not run.

**Mutations, all run**, one per scratch clone, against the 0279 sections of `tests/park.test.sh` and
`tests/next-outcomes.test.sh`; both unmutated controls green, all 19 red:

| Criterion | Mutation that reds it |
|---|---|
| AC1 | refusal removed; refusal only when ahead is 0; counts swapped; directory name replaced by a literal `<repo>`; shared-branch refusal removed (FR1 order) |
| AC2, AC3 | each `unpushed:` line silenced |
| AC4 | every destination treated as another repo; any `--repo` treated as another repo |
| AC5 | ahead, dirty and outside-path tests each removed; `--no-optional-locks` removed; NOTE removed; buffer still counted when left out |
| AC6 | every incoming path blocks; a level checkout blocks |
| AC7 | omission removed from the no-local-buffer path |
| AC8 | unpushed line removed |

AC9 is a reading: `references/CONVENTIONS.md` *Routing a finding to the repo it is about*,
`skills/sprint/SKILL.md` the supervisor's parking paragraph, `skills/retro/SKILL.md` Step 3 and Step 5
*Nobody to ask*.

Nothing surprising to park.

## QA evidence

Verify 356f, 2026-12-26, at `dc02ac2b` (scripts and prose as of `be6c3416`). Tree clean before and after.

Conventions: ../ai-building-conventions

Command: `tools/run-suite` (`commands.unit_by_file`): `58 files, 0 red, 5872 cases passed`.
No lint or typecheck is configured. `./next --ac-digest 0279 --check`: matches.
`.tickets/park` and `.tickets/next` are byte-identical to `skills/queue/templates/`.

Mutations are this pass's own, not the build table: 41, one per scratch copy, applied to
`skills/queue/templates/{park,next}` and run against the 0279 sections of `tests/park.test.sh` and
`tests/next-outcomes.test.sh`. Every one was confirmed applied. Controls: `park: 38 passed, 0 failed` and
`66 passed, 0 failed`. All 41 red.

| Row | Clauses broken, each red | Result |
|---|---|---|
| AC1 | refusal removed; refused only when ahead is 0; `main`, `origin/main`, the counts, the last fetch and the directory name each removed or wrong; exits 0; leaves a `.lock`; writes before refusing; shared-branch message no longer first (FR1) | pass |
| AC2 | count stuck at 1 (the two-park fixture tells it from 2); branch, upstream and the whole line each removed; line printed after the entry | pass |
| AC3 | no-upstream line silenced; no upstream refuses | pass |
| AC4 | every destination treated as another repo; any `--repo` treated as another repo | pass |
| AC5 | ahead, dirty and outside-path tests each removed; index refreshed; `NOTE` removed; `--findings` line removed; buffer still counted; checkout, counts, number left out and "a person has to" each removed or wrong; rename read by name only (FR4) | pass |
| AC6 | a level checkout blocks; backlog-only commits block; no upstream or no git blocks | pass |
| AC7 | omission removed where there is no local buffer; the older tools entry is dated again when the buffer is still counted | pass |
| AC8 | line removed; count wrong; branch removed; ahead alone uncounted; printed when level | pass |
| AC9 | read: `references/CONVENTIONS.md` *Routing a finding to the repo it is about*, `skills/sprint/SKILL.md` parking paragraph, `skills/retro/SKILL.md` Step 3 and Step 5 *Nobody to ask*. All four present and agree with the scripts. | pass |
| NFR Fail loudly | AC1's lock and write mutations red. Probe: with the destination's lock already held, the refusal returned in 0.03s, so it runs before the lock | pass |
| NFR Read-only `./next` | removing `--no-optional-locks` reds AC5's before-and-after comparison | pass |
| NFR Portability | read only: no `<rev>:<path>` argument. Linux ran here. **macOS and Git Bash not observed**: the check the row names is the CI run on `main`, which follows the push | pending CI |

AC9 against behaviour, in a scratch pair of repos: the refusal's printed way out was followed as written
(`./park "[for other] …"` without `--repo`) and landed; an entry in the retro shape, with `**Exact change`,
was reported as `1 carried, not counted`, as the retro text says.
