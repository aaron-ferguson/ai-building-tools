---
id: "0284"
title: Run CI on the work branch and refuse a release until Linux and Windows pass
type: feature
next: develop
status: ready
qa_level: unit
close_by: verify
qa_manual:
size: m
created: 2026-12-27
source: user
parent:
blocked_by: []
relates: ["0084", "0114", "0221"]
expects:
  - tools/release
  - tests/release.test.sh
  - CLAUDE.md
  - README.md
  - .github/workflows/tests.yml
claimed_by:
claimed_at:
touches:
slice:
ac_digest: AC1=1c066937 AC2=132093f3 AC3=5117078c AC4=223e9d43 AC5=3ad2911c AC6=ca79a58f AC7=ec17480a AC8=2f553eba
---

## Problem

A release reaches other machines before Windows or macOS has been tested. `.github/workflows/tests.yml`
runs on a push to `main`, a pull request or a manual start, and in this repo the push to `main` is the
release. `tools/release` runs the suite on the releasing machine only, pushes, and installs at once.

Seen on 0.9.70 (2026-12-27): pushed as `cb2fe5eb` and installed after Linux passed, with all three CI
jobs still queued or running. The user asked "Why do we release and install before the OS CI run is
done?" and, told there was no good reason, asked for this ticket.

A platform red found that way is already released: its fix needs a second release, and a machine that
updates in between runs the broken version. Commits that went red on one platform only have reached
`main` before: CI run 51977480905 failed on macOS after its push.

## Functional requirements

- FR1 — When a run will push, `tools/release` requires a CI result for the exact commit at `HEAD`
  before it writes anything: before the version bump, the bump commit and the push. The result comes
  from a run of `tests.yml` whose `head_sha` is that commit, whatever event started it.
- FR2 — A run already completed or in progress for that commit is used rather than a second one
  started. Where there is none, the tool starts one with `workflow_dispatch` on a branch of `origin`,
  other than the release branch, whose tip is that commit. Where no such branch exists it refuses and
  prints the `git push` command that would create one. It pushes no branch itself.
- FR3 — The verdict is per job, never the run's own conclusion, which reads `failure` when macOS was
  only waived. Linux and Windows must each conclude `success`. macOS must conclude `success`, or
  be waived: conclusion `cancelled` with an annotation holding "not acquired by Runner". Anything else
  refuses, including a macOS job cancelled for another reason and an expected job that is missing. The
  refusal names each job that did not pass, its conclusion and the run's URL.
- FR4 — While it waits, it prints the run's URL once and a line when a job finishes. The wait has a
  limit, 90 minutes by default; past it the tool refuses and says that running it again picks up the
  same CI run. The poll interval and the limit can be set by the caller, so no test has to sleep.
- FR5 — After the wait and before the bump, it fetches again and refuses if the checkout is behind the
  release branch, or if `HEAD` is no longer the commit CI tested.
- FR6 — `tools/release ci` does FR1 to FR4 alone. It bumps, commits, pushes and installs nothing, so a
  session can start CI early and the release then finds the result waiting.
- FR7 — GitHub is read and written only through `gh api` (REST). A missing `gh`, a refused call or an
  unreadable answer refuses the release and says which call failed. It is never read as a pass.
- FR8 — A checkout that ships no `.github/workflows/tests.yml` has no CI to wait for: the tool says so
  and carries on, as it already does for a checkout without the pre-push hook.
- FR9 — `CLAUDE.md`'s release paragraph and its *Portability traps* section, and the header of
  `tools/release`, say that CI on the work branch comes before the push, and that the run on `main` is
  still read afterwards because the bump commit is new.

## Non-functional requirements

| Dimension | Requirement for this item | How it would red | Convention |
|---|---|---|---|
| Security | A failed `gh` call's response body is not printed, only the call and its HTTP status, since an error body can carry a credential | a stub `gh` whose error body holds a token-shaped string; the case greps the tool's output for that shape | `security-conventions.md` |
| CI/CD | The macOS waiver matches the one cause the user accepted and no other | AC3's case with a `cancelled` macOS job and a different annotation passes the release | `cicd-conventions.md` |
| Documentation | `CLAUDE.md` and the `tools/release` header state the order the code runs | prose only — no artifact yet | `documentation-conventions.md` |

## Acceptance criteria

Every criterion but AC8 runs against the fixture checkout and bare remote in `tests/release.test.sh`,
with a stub `gh` on `PATH`.

- [ ] AC1 — Given a bump is due and the run for `HEAD` has Linux and Windows `success` and macOS
  `success`, when `tools/release --bump --yes` runs, then it bumps and pushes. Given the same run with
  Windows `failure`, then it exits non-zero, names the Windows job and the run's URL, `HEAD` and
  `plugin.json` are unchanged, and the remote's `main` has not moved. Red if the check is removed or
  placed after the bump.
- [ ] AC2 — Given a run for `HEAD` already exists, then no dispatch call is made. Given none exists and
  a branch of `origin` other than `main` has `HEAD` as its tip, then exactly one dispatch is made and it
  names that branch. Given neither, then it refuses, prints a `git push` command, and makes no dispatch.
  Red if the lookup by commit is dropped, or if a run for another commit is accepted.
- [ ] AC3 — Given Linux and Windows `success`, the run's own conclusion `failure`, and macOS `cancelled`
  with the annotation "The job was not acquired by Runner of type hosted even after multiple attempts",
  then the release goes ahead and prints that macOS was waived. Given macOS `failure`, or `cancelled`
  with any other annotation, or no macOS job in the run, then it refuses. Red if the run's own
  conclusion decides, or if every cancelled macOS job is waived.
- [ ] AC4 — Given a run still in progress when the wait limit is reached, then it refuses, changes
  nothing, and gives the run's URL; given the same command again once that run has passed, then it
  releases with no dispatch. Red if a timeout is read as a pass, or a re-run starts a second CI run.
- [ ] AC5 — Given another commit reaches the remote's `main` during the wait, or `HEAD` moves during it,
  then it refuses before the bump and changes nothing. Red if the second fetch or the `HEAD`
  comparison is removed.
- [ ] AC6 — Given `tools/release ci` and a passing run, then it exits 0, and `HEAD`, `plugin.json`, the
  remote's `main` and the install record are unchanged; given a failing run, then it exits non-zero.
  Red if it falls through into the release chain.
- [ ] AC7 — Given `gh` is absent, or a `gh api` call fails, or returns something that is not the JSON
  expected, then the release refuses naming the failed call and nothing is bumped. Given a checkout
  with no `tests.yml`, then it says there is no CI to wait for and releases. Red if any of the first
  three is treated as the last.
- [ ] AC8 — Given this repo's work branch is pushed and no CI run exists for its tip, when
  `tools/release ci` runs against the real GitHub, then a run for that commit starts and the tool's
  verdict agrees with the three jobs' conclusions as `gh api` lists them. Red if the dispatch or the
  job reading works only against the stub.

## QA plan

- **Why that level:** a shell script driven end to end against a fixture repo; the project has no
  runner above `unit`.
- **Specific checks:** `tests/release.test.sh`, then the whole suite with `tools/run-suite`. AC8 is one
  real CI run on the work branch, about 25 to 60 minutes; start it in the background. It pushes nothing
  to `main`.

## Out of scope

- A flag that skips the check. An urgent fix waits for CI like any other release unless the user
  decides otherwise.
- Testing the bump commit itself on three platforms before the push. It adds only `plugin.json`,
  `CHANGELOG.md` and `skills/queue/superseded-scripts.txt`; the pre-push hook tests it on the releasing
  machine, and CI on `main` tests it afterwards.
- Making Windows CI faster.
- The same check in projects that use this plugin: `tools/release` releases this repo only.

## Notes & decisions

- 2026-12-27 — queue: a new ticket, not an amendment: the queue was empty and no parked ticket covers
  it. Filed because the user asked, which is `CLAUDE.md`'s condition for work on this toolkit.
- 2026-12-27 — queue: `next: develop`. The user agreed the approach (CI on the work branch, refuse until
  Linux and Windows pass, macOS waived only when no Mac was free); no surface, nothing left to decide.
- 2026-12-27 — queue: the main cost is time. Windows took 24 to 57 minutes in the five completed runs
  read, Linux 2 to 5. Nothing is written until CI passes, so a session killed during the wait leaves
  the tree as it was, and the next attempt reuses the run.
- 2026-12-27 — queue: observed on GitHub, not assumed: a waived macOS job is `cancelled` with zero steps
  and the annotation quoted in AC3, inside a run whose own conclusion is `failure` (run 52031928121).
  Manual starts on a work branch have worked: five on 2026-12-26.
- 2026-12-27 — queue: starting CI before the local suite and judging it after saves the suite's few
  minutes. Left to `develop`; both have to pass before the bump either way.
