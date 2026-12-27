---
id: "0264"
title: Decide whether conventions resolution gains a rung for a named working directory
type: feature
next:
status: done
qa_level: verify
close_by: verify
qa_manual:
size: s
created: 2026-11-30
source: external:traitors-0060-retro-proposals
parent:
blocked_by: []
relates: []
expects:
  - references/CONVENTIONS.md
  - skills/queue/templates/config.yml
  - skills/queue/SKILL.md
claimed_by:
claimed_at:
touches:
slice:
ac_digest: AC1=08bb8df3 AC2=3504a326 AC3=eadd8d8c AC4=3840f19e
closed: 2026-12-27
---

## Problem

Quoted from `.tickets/traitors-0060-retro-proposals.md` §5:

> **Lesson.** Add a rung for a machine where `conventions.path` and the `CLAUDE.md` import do not
> resolve but a clone of `conventions.repo` is one of the session's named working directories.
> Resolve it, and say so loudly. Today rung 3 says stop, and every cloud session here resolves by
> judgement against "do not guess a path". **Evidence.** retro 2026-11-19. Recheck it against the
> current tree: this session's `../ai-building-conventions` resolved directly, so the gap may only bite
> on another layout.

Checked at the sweep: `references/CONVENTIONS.md` *Resolution order* has three rungs, the third
*Nothing resolved → stop* with *Do not guess a path, do not search the filesystem*. No
`conventions.repo` key exists in `skills/queue/templates/config.yml`; the stop message names the
repository URL in prose only. This session (cloud, `../ai-building-conventions` a named additional
working directory) resolved at rung 1, so the gap is unreproduced here.

## Functional requirements

- FR1 — `references/CONVENTIONS.md`, rung 1: `conventions.path` is one path or a `- ` list of
  candidates, each resolved as a single path is today. They are tried in order and the first directory
  containing `CONVENTIONS_CORE.md` wins. A single value keeps its present meaning.
- FR2 — A session whose `conventions.path` is a list prints which candidate resolved, in the form
  `conventions: candidate 2 of 2, ../ai-building-conventions`.
- FR3 — The *fails open* paragraph says how a list reads: a candidate that does not resolve on this
  machine is expected and is covered by FR2's line; a list in which none resolves is the broken
  explicit setting the paragraph already describes, reported the same way before rung 2 is tried.
- FR4 — Rung 3 is unchanged in meaning: a clone the session can see but the project does not declare is
  not resolved. Its stop message adds that a machine with a different layout is fixed by adding its
  path to the list.
- FR5 — The comment on `conventions:` in `skills/queue/templates/config.yml` shows the list form, with
  a home layout and a cloud layout as the example. The shipped value stays a single path.
- FR6 — `skills/queue/SKILL.md` Step 0, which records the resolved path in `config.yml`, says an
  existing list is left as it is and never collapsed to the path that resolved.

## Acceptance criteria

- [x] AC1 — Given `references/CONVENTIONS.md` after the change, when *Resolution order* is read, then rung 1 accepts a list tried in order, says what the session prints, and separates a candidate missing on this machine from a list where none resolves; and rung 3 still forbids guessing a path or searching for one. Red if a named working directory the project did not declare would resolve.
- [x] AC2 — Given a scratch project whose `conventions.path` lists `../../ai-building-conventions` then `../ai-building-conventions`, placed where only the second holds `CONVENTIONS_CORE.md`, when the verify pass follows the reference literally, then it resolves the second and prints `conventions: candidate 2 of 2, ../ai-building-conventions`; given the list with neither resolving and no `CLAUDE.md` import, then it reports the broken setting and stops. The pass records both outcomes. Red if the text leaves either step to judgement.
- [x] AC3 — Given `skills/queue/templates/config.yml`, when it is parsed as YAML as shipped, and again with its commented list example uncommented in place of the single value, then both parse, the first giving a string and the second a list of two. Red if the example is not valid in place.
- [x] AC4 — Given `skills/queue/SKILL.md` Step 0 after the change, when it is read against a `config.yml` holding a list, then it leaves the list unchanged. Red if it still says only to record the path.

## QA plan

- **Why that level:** resolution is done by the model reading the reference, and no script reads the key.
- **Specific checks:** AC2 walked in a scratch directory; AC3 by a one-off YAML parse; the full suite,
  since existing guards read all three files.

## Out of scope

- Resolving from a named working directory (options A and B), and a `conventions.repo` key: rejected
  below.
- Searching the filesystem for a conventions clone.
- A list for the `CLAUDE.md` import, which the harness resolves and not these tools.
- A script that checks the candidates. The declared list makes one possible; nothing needs it yet.
- The `--add-dir` path in the sprint skill's dispatch example.

## Notes & decisions

- 2026-11-30 queue (findings sweep, tail of run-20261130T062412Z) — Filed from the FINDINGS entry pointing at `.tickets/traitors-0060-retro-proposals.md`, item 5; consumer-reported, unreproduced here. Amend-first test: no open ticket touches conventions resolution, so minted. Routed `design` (trigger 1): the rung's identity test is a decision, and it relaxes a deliberate stop.
- 2026-12-13 design fdaf (unattended) — Reproduced the gap for a nested layout: `../../ai-building-conventions` resolves to `<parent-of-cloud-home>/ai-building-conventions`, which does not exist. A single-valued `conventions.path` cannot fix that across two layouts. No decision recorded: the choice relaxes rung 3's deliberate stop, which makes it an architecture/trust choice (`coding-conventions.md`, *What Not to Delegate to AI*). It is briefed in `## Waiting on` with Option C recommended.
- 2026-12-13 the person (answering `## Waiting on`, during sprint run-20261213T182210Z) — **Option C**: resolution reads only a project-declared list of `conventions.path` candidates, never the session's environment. Reason: the project is self-contained and a user can always fork the repo and change it; for the average user a list of acceptable options works well and stays well documented. Row returned to `design ready` so the next design session records the decision and its criteria.

### Decision — 2026-12-27, design d64c

**`conventions.path` may be a list of candidates the project declares; nothing resolves from the
session's environment.** This records the person's answer of 2026-12-13 above (Option C).

- **Rejected:** a rung resolving a named working directory that holds `CONVENTIONS_CORE.md` (A), whose
  only identity test is a filename and whose source the project never declared; and A plus a
  `conventions.repo` key matched against `origin` (B), which rejects forks and mirrors and adds a key.
- **Cost accepted:** each project edits its config once and has to know its cloud layout, and a first
  candidate that is broken for good is rescued by the second. FR2's printed line is the mitigation.
- **Decided here, on fact:** a missing candidate is not an error, because a list exists precisely so
  that some entries miss on some machines. Reporting each as broken would train readers to ignore the
  report that matters, a list where none resolves.
- **Checked 2026-12-27:** no script reads `conventions.path` (`.tickets/next` mentions it only in a
  comment), so nothing but prose and the template comment changes. `queue` Step 0 does write the key,
  which the 2026-12-13 brief did not say; hence FR6.
- **Criteria:** AC1 rewritten from its placeholder; AC2-AC4 added. `qa_level: verify` and
  `close_by: verify` still fit. No sibling item changes: 0283 edits other sections of
  `skills/queue/SKILL.md`.

### Build — 2026-12-27, develop ab57

Built in fcb066a: FR1, FR2 and FR4 in `references/CONVENTIONS.md`, rungs 1 and 3; FR3 as the paragraph
closing *Resolution order*; FR5 in `skills/queue/templates/config.yml`; FR6 in `skills/queue/SKILL.md`
Step 0.

- **Correction to the decision's *Checked 2026-12-27* line:** one script does read the key.
  `tests/citations.test.sh` (`conventions_dir`) takes the first word after `path:`, so against a list it
  resolves nothing and that suite goes red. It reads only this repo's own config, whose value stays a
  single path, so nothing changes here. Turning this repo's value into a list would need that reader
  changed first.
- **`tools.path` said it resolves "exactly as" `conventions.path` does**, which would now imply a list,
  and `./next` reads one value. Both places, *Routing a finding* and the template comment, now say
  a single path, never a list.
- A list of one is still a list, so it prints `candidate 1 of 1`.
- AC3, **run**: a one-off parse with PyYAML 6.0.3 gives a string as shipped, and a list of two with the
  three commented lines uncommented in place of the single value.
- AC2's layout, **run** in a scratch directory: the first candidate holds no `CONVENTIONS_CORE.md` and
  the second does. Following the reference to its printed line is the verify pass's to do.
- Suite: `tools/run-suite` at fcb066a in a clean worktree, 61 files, 0 red.

## QA evidence

### 2026-12-27, verify c9fb — PASS

Conventions: ../ai-building-conventions

Commands: `tools/run-suite` at 59a26a8 in a clean detached worktree: 61 files, 0 red, 6045 cases passed. No lint or typecheck is
configured. `ac_digest` matches. The tree was clean at the first capture and at the last.

| Row | How it was checked | Paths | Result |
|---|---|---|---|
| AC1 | *Resolution order* read whole. Rung 1 takes a list in order and gives the line to print; the closing paragraph separates a candidate missing here (expected) from a list where none resolves (broken). Rung 3 still forbids guessing and searching, and says an undeclared clone is not resolved, a named working directory included | `references/CONVENTIONS.md` | pass |
| AC2 | Followed literally in a scratch project, outcomes below | `references/CONVENTIONS.md`, a scratch directory, since removed | pass |
| AC3 | Parsed with PyYAML: as shipped, `path` is a string; with the three commented lines uncommented in place of the single value, it is a list of two and every other key is unchanged | `skills/queue/templates/config.yml` | pass |
| AC4 | Step 0 says an existing list "stays exactly as it is", never collapsed to the path that resolved | `skills/queue/SKILL.md` | pass |

AC2's two walks. The list was `../../ai-building-conventions`, then `../ai-building-conventions`:

1. Only the second held `CONVENTIONS_CORE.md`. Rung 1 rejects the first, takes the second, and the line
   to print is `conventions: candidate 2 of 2, ../ai-building-conventions`.
2. Neither held it, the project's `CLAUDE.md` had no import, and a clone under another name sat beside
   the project. Rung 1 reports `conventions.path` as broken, naming both candidates; rung 2 finds
   nothing; rung 3 stops with its message. The undeclared clone is not taken.

Neither step needed a judgement the text does not make. **Limit:** I had read the ticket before following
the reference, so this is not a reading by a session that did not know the answer. No script reads a list
and no guard covers the prose, as the QA plan intends.
