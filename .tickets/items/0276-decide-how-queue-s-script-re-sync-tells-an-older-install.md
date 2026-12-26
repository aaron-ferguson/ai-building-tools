---
id: "0276"
title: Decide how queue's script re-sync tells an older install from a newer backlog
type: bug
next: develop
status: in-progress
qa_level: unit
close_by: verify
qa_manual:
size: m
created: 2026-12-13
source: agent (consuming project, via retro)
parent:
blocked_by: []
relates: []
expects:
  - skills/queue/sync-scripts  # new
  - skills/queue/superseded-scripts.txt  # new
  - tools/superseded-scripts  # new
  - tests/sync-scripts.test.sh  # new
  - skills/queue/SKILL.md
  - skills/sprint/preflight
  - tools/release
  - tests/sprint-preflight.test.sh
  - tests/backlog-scripts-installed.test.sh
  - tests/release.test.sh
  - README.md
  - CHANGELOG.md
claimed_by: "2789"
claimed_at: 2026-12-26T14:57:20Z
touches:
  - skills/queue/sync-scripts  # new
  - skills/queue/superseded-scripts.txt  # new
  - tools/superseded-scripts  # new
  - tests/sync-scripts.test.sh  # new
  - skills/queue/SKILL.md
  - skills/sprint/preflight
  - tools/release
  - tests/sprint-preflight.test.sh
  - tests/backlog-scripts-installed.test.sh
  - tests/release.test.sh
  - README.md
  - CHANGELOG.md
  - skills/sprint/SKILL.md
slice:
ac_digest: AC1=5aa18f69 AC2=c7a35a84 AC3=80f35bf7 AC4=9e0085cc AC5=0127af95 AC6=9949c40d AC7=9fca09e7 AC8=253cb2fb AC9=88db9e7a AC10=a9d88202 AC11=dae88106
---

## Problem

`skills/queue/SKILL.md` Step 0 re-copies every backlog script whose bytes differ from the loaded
skill's `templates/`. Its direction rule covers only a script the install lacks. Where both sides hold
the same scripts with different bytes, an older loaded install reads the newer backlog copies as drift
and the re-sync downgrades them.

Seen twice:
- 2026-12-12, a consuming project: a session loaded the plugin at 0.9.49 while the project's scripts
  had been synced from 0.9.60. Skipped by hand.
- 2026-11-29, this repo (held in `.tickets/FINDINGS-HELD.md`, the 2026-11-29 entry on queue Step 0's
  byte-compare): the install was 0.9.52 and the backlog matched the newer, unreleased checkout.

## Functional requirements

- FR1 — A committed list, `skills/queue/superseded-scripts.txt`, holds one `<name> <blob id>` line for
  every version the plugin's git history has held of each plugin-owned template: the executables in
  `skills/queue/templates/` and `item.md`. Sorted under `LC_ALL=C`, no duplicates. It sits beside
  `templates/`, never inside it, so scaffolding does not copy it into a project.
- FR2 — `tools/superseded-scripts [--checkout <dir>]` (default: its own repo) writes that list from
  `git log -m --full-history --raw --no-abbrev -- skills/queue/templates`, so versions that lived only
  between releases or on a merged branch are in it. In a shallow clone it exits non-zero, names
  `git fetch --unshallow` and leaves the list as it was.
- FR3 — `tools/release --bump` regenerates the list at step 7 and commits it in the bump commit. A
  shallow checkout is refused at step 4, before anything is authorised or written. A checkout with no
  `skills/queue/templates/` skips both.
- FR4 — `skills/queue/sync-scripts [--apply] [--backlog <dir>]` (default `.tickets`), run from the
  project root, is the one implementation of the re-sync. It compares the backlog with the `templates/`
  beside itself, by bytes, over the plugin-owned files only, and prints preflight's vocabulary:
  `FINDING scripts …`, then `OK`, `REPAIR …` or `ASK …`. Without `--apply` it changes nothing. It exits
  0 whenever the state could be read.
- FR5 — **Direction.** A backlog script that differs from the template is *superseded* when its blob id
  (`git hash-object --stdin`, over its bytes with CRs removed) is on the list under its own name,
  or equals the current template's (a line-ending difference only).
  Where every differing script is superseded, the install is newer: `REPAIR`, and `--apply` copies
  every differing and missing file.
- FR6 — **When it cannot tell.** Where any differing script is not on the list, or the list is missing
  or empty while something differs, it copies nothing at all, missing files included, and prints
  `ASK`. The line names each unrecognised file, says the install is older than the backlog or the copy
  was edited by hand, and gives both ways out: update the plugin and restart; or, for a hand edit,
  `git rm` that copy, commit, and re-run. The session carries on with the backlog's own scripts.
- FR7 — The branch check and the commit move from `skills/sprint/preflight` into this script
  unchanged: a detached HEAD, or a shared branch with backlog commits HEAD lacks, is `ASK`; a shallow
  clone is `ASK` too, since that count cannot be trusted there. `--apply` reads with `cat`, sets the
  template's mode, and commits exactly the copied paths.
- FR8 — `skills/sprint/preflight` drops its own `scripts_check` and `sync_scripts` and relays this
  script's lines, passing `--apply` only under `--repair`. Its `APPLIED`, `FAILED` and `RECHECK` output
  and its `SKIPPED` lines stay as they are.
- FR9 — `queue` Step 0 runs the script from the loaded skill's own directory, then acts on what it
  prints. The prose for the byte compare, the direction rule, `cat` over `cp`, and the branch check is
  replaced by that call. The old direction rule (a script the install lacks) goes: FR5 covers it. The
  project-owned file list and "a fix flows one way" stay.
- FR10 — `CHANGELOG.md` `## Unreleased` says a re-sync no longer downgrades a newer backlog, from
  `queue` or from `preflight --repair`, and that a hand-edited script is now reported, not overwritten.

## Non-functional requirements

| Dimension | Requirement for this item | How it would red | Convention |
|---|---|---|---|
| Portability | Runs on macOS, Linux and Git Bash: no `rev:path` argument, `LC_ALL=C sort`, CRs removed before hashing | AC5, and the CI run on all three systems | `coding-conventions.md` |
| Single definition | One implementation of the compare, direction, copy and commit | AC8, whose stub replaces the only copy | `coding-conventions.md` |
| Documentation | Step 0, the README's test list and the changelog describe the script | prose only — no artifact yet | `documentation-conventions.md` |

## Acceptance criteria

Fixtures copy `sync-scripts`, a `templates/` and a list into a scratch install, so no case depends on
this repo's current template bytes.

- [ ] AC1 — Given a backlog whose `claim` and `next` hold bytes that are not on the install's list, when `sync-scripts --apply` runs, then it prints `ASK` naming both files, exits 0, and HEAD and every backlog file are unchanged. Red if any difference is copied, which is today's rule.
- [ ] AC2 — Given a backlog whose `claim` holds a version on the list and which lacks `rank`, when `sync-scripts` runs, then it prints `REPAIR` and changes nothing; when it runs with `--apply`, then both files equal the templates and are executable, and one new commit touches exactly those two paths. Red if the list is not read or the commit is wider.
- [ ] AC3 — Given one superseded script, one unrecognised script and one missing script, when `--apply` runs, then nothing is copied. Red if the decision is taken per file.
- [ ] AC4 — Given a differing script and a list that is absent, then empty, when `--apply` runs, then it prints `ASK` and copies nothing; and given a script whose bytes are listed only under another script's name, then the same. Red if a missing list reads as "all superseded" or the name is ignored.
- [ ] AC5 — Given a backlog `claim` equal to a listed version, or to the current template, except for CRLF line endings, when `--apply` runs, then it is replaced by the template. Red if the hash is taken over the raw bytes.
- [ ] AC6 — Given a backlog whose scripts match the install and which also holds an executable the install lacks, when `--apply` runs, then it prints `OK` and that file is untouched. Red if the old lacks-a-script rule is kept.
- [ ] AC7 — Given superseded scripts and, in turn, a detached HEAD, a shared branch with a backlog commit HEAD lacks, and a shallow clone, when `--apply` runs, then each prints `ASK` and copies nothing; and `config.yml`, `QUEUE.md`, `DONE.md`, `FINDINGS.md` and `RANKING.md` are byte-identical after every case in this file. Red if any one check is removed.
- [ ] AC8 — Given a consuming project, when `preflight --repair` runs over an unrecognised script, then it relays the `ASK` and commits nothing; over superseded scripts it prints `APPLIED` and a `RECHECK` that matches; and with `sync-scripts` replaced by a stub that prints a marker line, the marker appears in its output. Red against today's `preflight`, which copies in the first case and ignores the stub in the third.
- [ ] AC9 — Given a fixture repo where a template had versions A, B and C, B only on a merged branch, when `tools/superseded-scripts` runs, then all three are listed once each; and in a shallow clone of it the tool exits non-zero naming `git fetch --unshallow`, with the list unchanged. Red if only first-parent or tagged versions are read.
- [ ] AC10 — Given a release fixture with `skills/queue/templates/`, when `tools/release --bump --yes` runs, then the bump commit carries the regenerated list; in a shallow checkout it exits 3 with HEAD and `plugin.json` unchanged; and the existing fixtures without that directory still pass. Red if the step 7 call or the step 4 refusal is removed.
- [ ] AC11 — Given a full clone of this repo, when `tests/sync-scripts.test.sh` reads the newest commit that changed `skills/queue/superseded-scripts.txt`, then every plugin-owned template version in that commit's history is on the list. Red if a line is deleted. Versions committed since are not required, so an unreleased template edit does not red it.

## QA plan

- **Why that level:** shell scripts over fixture repos; no runner above `unit` exists here.
- **Specific checks:** `tests/sync-scripts.test.sh` (AC1–AC7, AC9, AC11), `tests/sprint-preflight.test.sh`
  (AC8), `tests/release.test.sh` (AC10), then the whole suite.
- **Fixtures that must change:** `tests/sprint-preflight.test.sh`'s `consumer_backlog` drifts `reopen`
  by appending a byte, which is now an unrecognised copy; use a listed version of `reopen` instead.
  `tests/backlog-scripts-installed.test.sh`'s `step0_sync` imitates the old prose; call the script.

## Out of scope

- Installs released before this ships: they run their own Step 0 and can still downgrade a backlog.
- Choosing or updating the install. The script reports; the person updates.

## Notes & decisions

- 2026-12-13 — retro: **filed** from `.tickets/FINDINGS.md` (2026-12-12) together with the matching held
  entry (2026-11-29). Filed, not held: observed in a consuming project.
- 2026-12-26 — design c00a: **decided. The signal is the backlog script's own bytes, looked up in a
  list of superseded versions that ships with the install.** An install knows every version it
  replaced and cannot know a later one, so "listed" means the install is newer and "not listed" means
  it is older or the copy was edited by hand. When it cannot tell, it copies nothing and says so.
  This keeps Step 0's rule: bytes decide, no version string is read.
- 2026-12-26 — design c00a: **measured on this repo's history.** Over every ordered pair of the 78
  releases that carry templates (0.2.0 to 0.9.66): where the install was newer, 2,932 of 2,932 pairs
  copied; where it was older, 2,932 of 2,932 were safe (2,930 refused, 2 had nothing to copy). With
  the backlog at any template commit, unreleased ones included, 12,456 of 12,456 went the right way
  (6,002 copied, 6,454 refused). Today's rule copies backwards in 512 of the 2,932 older-install
  pairs. The list is 230 to 265 lines at this commit, the range depending on whether the
  project-owned templates are counted.
- 2026-12-26 — design c00a: **the defect is in two places.** `skills/sprint/preflight` `scripts_check`
  has no direction rule at all, and under `--repair`, which `sprint` Step 1 runs, it copies and commits
  the downgrade unasked. Hence one script for both callers (FR4, FR8), and size `m`, `qa_level: unit`.
- 2026-12-26 — design c00a: **rejected.** (1) *Loaded version against the newest installed*: on a
  machine whose only install is old there is nothing newer to compare with, and it says nothing about
  the backlog. (2) *A version stamped by the sync*: existing backlogs have none; an older install that
  ignores the stamp leaves it wrong; and unreleased scripts share the last release's version, which is
  this repo's 2026-11-29 case. It would win only if the list could not be shipped. (3) *The backlog
  script's git history*: a project that skipped the install's version never held those bytes, so an
  older install reads as new. (4) *Keeping the lacks-a-script rule as well*: the measurement above has
  no wrong copy without it, and it would block every re-sync in a project with a helper script of its
  own.
- 2026-12-26 — design c00a: **costs accepted.** A hand-edited script stops being overwritten silently
  and becomes an `ASK`. A template restored to exactly an earlier version could be read as superseded
  by an install from in between; no pair above did so. The list grows by a line per template change.
- 2026-12-26 — design c00a: decided without a person because it turns on fact, which signal separates
  the two cases, and that was measured. AC1 as filed was a placeholder and is replaced; AC1–AC11 are
  all new. The first list is generated and committed by the build, after any template edit it makes.
  No sibling consequence: 0138, 0214, 0277 and 0279 may edit templates, and the next bump lists those.
- 2026-12-26 — develop 2789: **built** in e134b1c6 (`sync-scripts`, the list, `tools/superseded-scripts`),
  a57a5167 (`preflight` relays it), 088e2d25 (the bump regenerates the list) and bda43e97 (Step 0, changelog).
  Whole suite green: 54 files, 0 red, 5,701 cases. The list holds 240 versions.
- 2026-12-26 — develop 2789: **mutations, all run, none reasoned**, each in its own clone at bda43e97, with a
  green control for each of the three suites. Every one below is red.

  | AC | Mutations that red it |
  |---|---|
  | AC1 | any difference counts as superseded |
  | AC2 | list not read; commit takes everything (`-a`); `--apply` not checked; mode not set |
  | AC3 | ASK only when every differing script is unrecognised |
  | AC4 | missing list reads as superseded; empty-list check dropped; name ignored in the lookup |
  | AC5 | hash over raw bytes; current template not accepted; empty commit not skipped |
  | AC6 | the old lacks-a-script rule put back |
  | AC7 | detached, shallow, local-ref, origin-ref and `shared_branch:` checks removed one at a time; project-owned files included |
  | AC8 | lines not relayed; `--apply` always passed; `--apply` never passed |
  | AC9 | `--first-parent` for `-m --full-history`; shallow refusal removed |
  | AC10 | step 7 call removed; list left out of the commit; step 4 refusal removed; templates-directory check removed |
  | AC11 | one line deleted from the list |

  The new AC8 and AC10 cases were also run against `preflight` and `release` before their change, and were red.
- 2026-12-26 — develop 2789: **checked on real releases.** A 0.9.59 install, with the list it would have
  shipped, over a backlog holding this commit's scripts: `ASK`, nothing changed. This commit's install over a
  0.9.59 backlog: `APPLIED` in one commit, then `OK`.
- 2026-12-26 — develop 2789: **choices the FRs left open.** (1) `sync-scripts` prints `APPLIED` or `FAILED`
  itself, after `REPAIR`, so Step 0 sees the outcome too; `preflight` relays that line. (2) A failed copy or
  commit still exits 0, as FR4 says, so a caller reads the line, not the status. (3) Where only a converted
  checkout's line endings differed there is nothing to commit; it says `APPLIED` and makes no commit.
  (4) `preflight --repair` reads the state again at apply time, because a fast-forward it has just made can
  change the scripts. (5) The list takes every version of a name that was ever executable, whatever the mode
  of that version.
- 2026-12-26 — develop 2789: **known, and as it was before this ticket:** if git refuses the commit, the
  copies stay in the working tree, so the next run compares equal and prints `OK` over uncommitted scripts.
  FR7 moved the commit unchanged, so this was left; it has no row.
- 2026-12-26 — develop 2789: `skills/sprint/SKILL.md` was edited beyond `expects:`: its Step 1 described the
  old branch-check-only repair.
