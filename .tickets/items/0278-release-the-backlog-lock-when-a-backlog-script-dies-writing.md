---
id: "0278"
title: Release the backlog lock when a backlog script dies writing to a closed pipe
type: bug
next: develop
status: in-progress
qa_level: unit
close_by: verify
qa_manual:
size: xs
created: 2026-12-15
source: agent (consuming projects, via retro)
parent:
blocked_by: []
relates: []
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
  - .tickets/claim
  - .tickets/close
  - .tickets/handoff
  - .tickets/reopen
  - .tickets/capture
  - .tickets/drain
  - .tickets/park
  - .tickets/rank
  - .tickets/withdraw
  - tests/lock-release.test.sh # new
claimed_by: "b77e"
claimed_at: 2026-12-27T04:56:17Z
touches:
  - skills/queue/templates/claim
  - .tickets/claim
  - skills/queue/templates/close
  - .tickets/close
  - skills/queue/templates/handoff
  - .tickets/handoff
  - skills/queue/templates/reopen
  - .tickets/reopen
  - skills/queue/templates/capture
  - .tickets/capture
  - skills/queue/templates/drain
  - .tickets/drain
  - skills/queue/templates/park
  - .tickets/park
  - skills/queue/templates/rank
  - .tickets/rank
  - skills/queue/templates/withdraw
  - .tickets/withdraw
  - tests/lock-release.test.sh
  - README.md
slice:
ac_digest: AC1=f8838296 AC2=5a1e3c77 AC3=60a7176f
---

## Problem

Every lock-taking backlog script traps `EXIT INT TERM` only. `./claim <id> 2>&1 | head -1` committed
the claim, then died of SIGPIPE writing its later lines, and left `.tickets/.lock` held
(`held-by: claim <id> by <token>`); the next `./close` refused on it (a consuming project's verify,
parked 2026-12-06). A second consuming project's develop leg (2026-12-13) found
`held-by: claim <id> by <token>` left behind after two re-scope calls with no claim process running,
and the next `./park` refused naming the session's own token; which call leaked it was not isolated.

Candidate: add `HUP PIPE` to each trap, or release the lock before printing the trailing notes.

## Functional requirements

- FR1 — Each of the nine lock-taking scripts (`claim`, `close`, `handoff`, `reopen`, `capture`,
  `drain`, `park`, `rank`, `withdraw`; found by grepping `skills/queue/templates/` for
  `mkdir "$LOCK"`) releases the lock when it dies of HUP, INT, PIPE or TERM.
- FR2 — On any of those signals the script stops, exiting 128 plus the signal number. Cleanup belongs
  to the `EXIT` trap alone, and each signal's trap only calls `exit`. Today an INT or TERM removes the
  lock and the script carries on writing without it.
- FR3 — Every later `trap` that replaces the first one while the lock is held, in `handoff` and
  `reopen`, keeps FR1 and FR2 true.
- FR4 — The nine `.tickets/` copies are re-copied from the templates in the same change.

## Acceptance criteria

- [ ] AC1 — Given a fixture backlog, `./claim <id> | head -1` exits with the claim committed and `.tickets/.lock` absent, and so does `./claim <id> | true`. Asserted in `tests/lock-release.test.sh`; red today under dash.
- [ ] AC2 — Given a fixture in which each of the nine scripts has a valid call to make, when that call runs with its stdout a pipe whose reader has already exited, then `.tickets/.lock` is absent afterwards, for all nine. Asserted in `tests/lock-release.test.sh`, which derives the list of scripts from the templates that take the lock and reds on one it has no call for; red under dropping PIPE from any one script.
- [ ] AC3 — Given a `git` shim first on `PATH` that, on `commit`, sends TERM to the calling script and exits 1, when `./claim`, `./handoff` and `./reopen --resume` each run, then each exits 143, makes no commit and leaves no lock. Asserted in `tests/lock-release.test.sh`; red today, where the script survives the signal and retries the commit without the lock.

## QA plan

- **Why that level:** script behaviour over a fixture backlog.
- **Specific checks:** AC1-AC3; the full suite green; the CI run on Linux, macOS and Windows read after
  the push to `main`. The leak shows under dash and not under bash, so the red is proved on Linux.
  Git Bash has no `pkill`, so the shim signals by pid.

## Out of scope

- Undoing a partly applied edit when a signal lands between the first write and the commit. Such a
  script now stops with its edit uncommitted, where before it went on without the lock; the scripts'
  own dirty-file refusals report it.
- SIGKILL, which no trap can catch: an aged lock stays a person's.

## Notes & decisions

- 2026-12-15 — filed by retro from two consuming-project findings; next: queue to decide trap versus
  release-before-print and to list every script the AC must cover.
- 2026-12-27 — queue: re-specified. Reproduced today under dash: `./claim 0251 tok1 | head -1` and
  `| true` each committed and left `.lock` held. Under bash the same script released it, so macOS and
  Git Bash, where `sh` is bash, would not show it. Chose the trap over releasing before the trailing
  prints, which would have to be right at every print in nine scripts. Found on the way, and folded in
  as FR2 because it is the same line: a trap on INT or TERM that does not exit lets the script
  continue unlocked (reproduced in both shells, exit 0 after a TERM). Adding PIPE to the existing trap
  alone would spread that. Routed `develop`: no decision left.
- 2026-12-27 — develop [b77e]: built in 9bc2a49c, with the README's test list after it. Conventions:
  `../ai-building-conventions`. Built in the same conversation that specified the ticket. Under dash,
  37 of the new file's 39 cases were red before the scripts changed.
  `tools/run-suite` at 9bc2a49c: 59 files, 5949 cases, one red, `citations`, because the README did not
  list the new test file. Fixed in README.md; `citations` and the other suites that read the README are
  green after it. The whole suite was not run again after that README-only change.
- 2026-12-27 — develop: `claim | head -1` passed once before the fix and `claim | true` failed: whether
  that pipe breaks is a race. AC2's cases have the reader close its end before the script starts, so
  they are not. AC3 is checked for all nine scripts and for HUP and INT too, wider than it asks.
- 2026-12-27 — develop: mutations, all **run** in scratch copies of 9bc2a49c, each red: PIPE dropped
  from each of the nine scripts in turn; `claim`'s TERM trap releasing without exiting; TERM put back on
  the later traps in `handoff` and in `reopen` (FR3).
- 2026-12-27 — develop: not covered here: macOS and Git Bash. Read the CI run after the push to `main`.
