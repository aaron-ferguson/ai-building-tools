---
id: "0284"
title: Move main only to a commit CI has already passed
type: feature
next: queue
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
  - .githooks/pre-push
  - .github/workflows/tests.yml
  - tests/release.test.sh
  - tests/main-push-gate.test.sh
  - CLAUDE.md
  - README.md
claimed_by:
claimed_at:
touches:
slice:
ac_digest: AC1=3b537a84 AC2=002e7ffc AC3=b3f077de AC4=793082aa AC5=27f747ae AC6=32bdf4a3 AC7=ee39de9a AC8=82ebce63 AC9=cb7008f7 AC10=ca410593
---

## Problem

A release reaches other machines before Windows or macOS has been tested. `.github/workflows/tests.yml`
runs once `main` has moved, and in this repo moving `main` is the release. The same suite runs twice on
the releasing machine first, once in `tools/release` and once in `.githooks/pre-push`, and then a third
time in CI, which is the only run that covers three platforms and the only one nothing waits for.

Seen on 0.9.70 (2026-12-27): `cb2fe5eb` was pushed and installed while all three CI jobs were queued or
running, and its Windows job then failed (run 52117690520). The user: "I don't want to run the ci job
manually or early, I just want us to not finalize the push to main until the checks are done. Running
the same tests manually then again in ci isn't helpful."

## Functional requirements

- FR1 — `main` moves only to a commit whose CI run has passed. `tools/release` makes the release commit,
  version bump included, pushes that commit to a temporary `candidate/<short sha of HEAD>` branch, waits
  for CI on it, and then fast-forwards `main` to the same commit. The commit released is the commit
  tested.
- FR2 — The candidate push is what starts CI: `tests.yml` runs on a push to `candidate/**` and no longer
  on a push to `main`. `pull_request` stays. Nobody starts a run by hand, and nothing dispatches one.
- FR3 — The suite runs once per release, in CI. `tools/release` no longer runs it locally.
  `.githooks/pre-push` asks GitHub whether the commit going to `main` has a passing run: it lets that
  commit through without running the suite, and refuses any other, naming `tools/release push`.
- FR4 — Linux, Windows and macOS must each conclude `success`. Anything else refuses, including an
  expected job that is missing and a macOS job GitHub cancelled because no Mac was free. For that last
  case alone, a `cancelled` job whose annotation holds "not acquired by Runner", the tool says no Mac was
  free, re-runs that job and goes on waiting. One piece of code decides this, and both `tools/release`
  and the hook use it.
- FR5 — Until CI passes, the checkout is as it was: the release commit is made away from the working tree
  and the local branch moves only when `main` does. On a red it names each job that did not pass, its
  conclusion and the run's URL.
- FR6 — While it waits it prints the run's URL once and a line as each job finishes. The wait has a
  limit, 90 minutes by default. A run that was stopped, or reached the limit, is continued by the same
  command: it finds the candidate branch for `HEAD` and reads that CI run rather than starting another.
  The poll interval and the limit can be set by the caller, so no test has to sleep.
- FR7 — If the remote's `main` moved during the wait, it refuses and says so; it resolves nothing.
- FR8 — The candidate branch is deleted once its verdict is read, pass or fail. A deletion the remote
  refuses is reported and does not change the result.
- FR9 — `tools/release push` moves `main` the same way for work that is not a release: no version bump
  and no install. Its authorisation is the one a release asks for.
- FR10 — GitHub is read only through `gh api` (REST). A missing `gh`, a refused call or an unreadable
  answer refuses and says which call failed. It is never read as a pass.
- FR11 — A checkout that ships no `.github/workflows/tests.yml` has no CI to wait for: `tools/release`
  says so and runs the suite locally, as it does today.
- FR12 — `CLAUDE.md` (the release paragraph, *Tests*, *Portability traps*, and *One branch per session*),
  `README.md`, and the headers of `tools/release` and `.githooks/pre-push` describe this order, and no
  longer say to read a CI run on `main` after the push.

## Non-functional requirements

| Dimension | Requirement for this item | How it would red | Convention |
|---|---|---|---|
| Security | A failed `gh` call's response body is not printed, only the call and its HTTP status, since an error body can carry a credential | a stub `gh` whose error body holds a token-shaped string; the case greps the output for that shape | `security-conventions.md` |
| CI/CD | No platform is ever waived | AC3's case with a macOS job cancelled for want of a Mac releases | `cicd-conventions.md` |
| Documentation | The text FR12 names states the order the code runs | prose only — no artifact yet | `documentation-conventions.md` |

## Acceptance criteria

Every criterion runs against fixture checkouts and bare remotes, with a stub `gh` on `PATH`.

- [ ] AC1 — Given a bump is due and CI passes on the candidate, when `tools/release --bump --yes` runs,
  then the remote's `main` ends at the very commit that was pushed to the candidate branch, with the bump
  in it, and the candidate branch is gone. Red if `main` is given a commit made after the CI run.
- [ ] AC2 — Given the candidate's Windows job concludes `failure`, then it exits non-zero, names that job
  and the run's URL, the remote's `main`, the local `HEAD`, `plugin.json` and the install record are
  unchanged, and the candidate branch is gone. Red if `main` is pushed before the verdict is read.
- [ ] AC3 — Given Linux and Windows `success` and macOS `cancelled` with the annotation "The job was not
  acquired by Runner of type hosted even after multiple attempts", then `main` does not move, the macOS
  job is re-run, and once it concludes `success` the release goes ahead. Given macOS `failure`, or
  `cancelled` with any other annotation, or no macOS job in the run, then it refuses. Red if a cancelled
  macOS job is read as a pass.
- [ ] AC4 — Given a fixture whose test file records each time it runs, when a release completes with CI
  passing, then that file has not run on the releasing machine. Given the same fixture with no
  `tests.yml`, then it has run. Red if step 6 or the hook still runs the suite.
- [ ] AC5 — Given a direct `git push` to `main` of a commit with no passing CI run, then the hook refuses,
  names `tools/release push`, and `main` has not moved; given a commit with a passing run, then the push
  goes through. Given a push to any other branch, then the hook makes no `gh` call. Red if the hook
  treats "no run found" as a pass.
- [ ] AC6 — Given the wait limit is reached while CI is still running, then it refuses, leaves the
  checkout unchanged and gives the run's URL; given the same command again once that run has passed,
  then it releases, having pushed no second candidate commit. Red if a timeout is read as a pass, or a
  re-run starts another CI run.
- [ ] AC7 — Given another commit reaches the remote's `main` during the wait, then it refuses and neither
  `main` nor the checkout changes. Red if the second fetch is removed.
- [ ] AC8 — Given `tools/release push` and a passing run, then `main` moves to `HEAD` with `plugin.json`
  and the install record unchanged. Red if it bumps or installs.
- [ ] AC9 — Given `gh` is absent, or a `gh api` call fails, or returns something that is not the JSON
  expected, then both `tools/release` and the hook refuse, naming the failed call, and `main` has not
  moved. Red if any of the three is read as a pass.
- [ ] AC10 — Given `.github/workflows/tests.yml` is parsed, then its push trigger names `candidate/**` and
  not `main`. Red if the `main` trigger is put back, which would run the same tests again.

## QA plan

- **Why that level:** shell scripts driven end to end against fixture repos; the project has no runner
  above `unit`.
- **Specific checks:** `tests/release.test.sh`, `tests/main-push-gate.test.sh`, then the whole suite with
  `tools/run-suite`. The first real run against GitHub is the next release, and a fault there refuses
  rather than releases: `main` moves only on a verdict that was read.

## Out of scope

- A flag that skips the check. An urgent fix waits for CI like any other push to `main`.
- Running CI on work branches. They stay fast, and are tested when they become a candidate.
- Making Windows CI faster.
- The suite runs `develop` and `verify` make while building a ticket. They check a change before it is
  offered for release, and are not part of the push.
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
- 2026-12-27 — queue: **re-specified on the user's correction, quoted in the Problem section.** The first
  version started CI by hand or ahead of time on the work branch, kept the local suite and CI on `main`,
  and left the bump commit untested. This one has CI start from the push itself, run once, on the commit
  that is released. It replaces every earlier FR and AC, and the lines above on starting CI early.
- 2026-12-27 — queue: the hook refuses rather than running the suite where a commit has no passing run,
  because the user's rule is about the push to `main`, not only about releases. `tools/release push`
  exists so a push that is not a release has a way through.
- 2026-12-27 — queue: supersedes 0221's hook, which ran the suite on the pushed commit, and `CLAUDE.md`'s
  "read the CI run on `main` after every push". The waiver rule (the user, 2026-12-26) is unchanged.
- 2026-12-27 — **re-specify before building: GitHub should do the blocking.** The user asked: "Is there a
  way to require the ci tests unless a pr has already run them? Running the same tests twice feels
  wasteful but I don't want anything to get to production with out all of the tests", and left the build
  to a later sprint. The design put to them, which replaces the local hook in FR3 and AC5:
  - A GitHub ruleset on `main` requires the checks. It accepts a commit that already passed them in a pull
    request and refuses any other, from any machine. `main` had no protection on this date.
  - GitHub cannot say "required, unless no Mac was free", so a last job in `tests.yml` applies FR4's rule
    and is the one required check. It has to exist before the ruleset can require it.
  - CI no longer runs on a push to `main`. `tools/release` opens a pull request rather than pushing a
    `candidate/` branch, waits, and fast-forwards `main` to the tested commit. A squash or a merge button
    makes a new, untested commit.
  - Turning the ruleset on changes a repository setting, so it is confirmed with the user first.
- 2026-12-29 — **the user withdrew the macOS waiver:** "we should update our rules to not allow for passes
  if there's no machine. I made that decision when I was trying to move fast, but realistically, we
  should prioritize security and stability over speed." FR4, AC3 and the CI/CD row are rewritten to it,
  and every waiver in the notes above is superseded.
- 2026-12-29 — the ruleset exists: `main` requires `test (ubuntu-latest)`, `test (windows-latest)` and
  `test (macos-latest)`, with no bypass. So the extra last job in the 2026-12-27 design is not needed,
  and nobody has to turn the ruleset on. **`tools/release` cannot release until this ticket lands**,
  because it pushes an untested version commit straight to `main`.
