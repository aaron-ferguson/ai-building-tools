---
id: "0278"
title: Release the backlog lock when a backlog script dies writing to a closed pipe
type: bug
next:
status: done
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
claimed_by:
claimed_at:
touches:
slice:
ac_digest: AC1=f8838296 AC2=5a1e3c77 AC3=60a7176f
closed: 2026-12-27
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

- [x] AC1 — Given a fixture backlog, `./claim <id> | head -1` exits with the claim committed and `.tickets/.lock` absent, and so does `./claim <id> | true`. Asserted in `tests/lock-release.test.sh`; red today under dash.
- [x] AC2 — Given a fixture in which each of the nine scripts has a valid call to make, when that call runs with its stdout a pipe whose reader has already exited, then `.tickets/.lock` is absent afterwards, for all nine. Asserted in `tests/lock-release.test.sh`, which derives the list of scripts from the templates that take the lock and reds on one it has no call for; red under dropping PIPE from any one script.
- [x] AC3 — Given a `git` shim first on `PATH` that, on `commit`, sends TERM to the calling script and exits 1, when `./claim`, `./handoff` and `./reopen --resume` each run, then each exits 143, makes no commit and leaves no lock. Asserted in `tests/lock-release.test.sh`; red today, where the script survives the signal and retries the commit without the lock.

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

## QA evidence

**PASS** — 2026-12-27, verify (f4a9), code at `bf9497a4` (built in `9bc2a49c`).

Conventions: ../ai-building-conventions

- Command run: `tools/run-suite` (`commands.unit_by_file`, every `tests/*.test.sh` without the
  fail-fast): `59 files, 0 red, 5950 cases passed`. No lint or typecheck is configured.
- `./next --ac-digest 0278 --check`: `0278: ac_digest matches`.
- Tree clean before the suite and after the last check, so not advisory.
- The repo copy is what was verified. All nine `.tickets/` copies are byte-identical to it (FR4, `cmp`).
- Mutations ran in separate copies of `HEAD`, on `skills/queue/templates/`, the copies
  `tests/lock-release.test.sh` runs. `sh` here is dash. Control: `lock-release: 39 passed, 0 failed`,
  and the same with the scripts' shebangs set to bash.
- The scripts from before the change, under the new test: `2 passed, 37 failed` under dash,
  `21 passed, 18 failed` under bash.

| Row | Clause | How it was checked | Result |
|---|---|---|---|
| AC1 | `claim` piped to `head -1` and to `true`: committed, lock absent | the two cases; both red with `claim`'s EXIT trap gone. The pipe is a race, so also run by hand 20 times: 0 bad | pass |
| AC2 | each of the nine, reader already gone: lock absent | PIPE dropped from each script in turn: nine mutations, each reds its own script's case | pass |
| AC2 | the list is derived, and an uncovered script reds | a tenth lock-taking template added: red | pass |
| AC3 | `claim`, `handoff`, `reopen --resume` exit 143, no commit, no lock | TERM made to release without exiting, in each of the three: red. `claim` exiting 1 instead: red | pass |
| FR3 | later traps in `handoff` and on `reopen --resume` | TERM put back on each: red | pass |
| FR3 | later traps in `reopen <done-id> top` | by-hand probe: TERM 143, INT 130, HUP 129, each with no commit and no lock; closed pipe: committed, lock released | holds, **unguarded** |

- **Correction to the build notes:** TERM put back on `reopen`'s later traps reds only on the `--resume`
  path. The three traps on its other path redden nothing. No AC names that path, so it is parked in
  `FINDINGS.md`, not failed.
- `migrate` also takes the lock, by its own `mkdir` and with no trap. FR1's list excludes it; parked.
- **The choice left to judge: accepted.** AC3's test covers all nine scripts and HUP and INT as well,
  which is wider than the criterion and contradicts nothing in it.
- **Not covered:** macOS and Git Bash. The CI run is read after the push to `main`, which this pass does
  not make. No AC names those platforms.
- The item has no NFR table; no log, egress, auth or UI surface changed. `CONVENTIONS_CORE.md` read
  against the diff: nothing to report.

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
