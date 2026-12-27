---
id: "0264"
title: Decide whether conventions resolution gains a rung for a named working directory
type: feature
next: design
status: in-progress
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
claimed_by: "d64c"
claimed_at: 2026-12-27T04:55:25Z
touches:
slice:
ac_digest: AC1=9606f56b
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

## Waiting on

### Outcome
A consumer project whose sessions run on more than one machine layout resolves its conventions on
every one of them without a session overriding rung 3's *do not guess a path*.

### Where it stands
The design pass on 2026-12-13 reproduced the gap and narrowed the options. Facts it found:
- **The gap is real, but only for some layouts.** A cloud session mounts every repo at `<cloud-home>/<name>`.
  A project whose `conventions.path` (or `CLAUDE.md` import) is `../ai-building-conventions` resolves
  there, and this repo does at rung 1. A project nested one level deeper on its home machine, which
  needs `../../ai-building-conventions`, resolves to `<parent-of-cloud-home>/ai-building-conventions` in the cloud.
  That directory does not exist, so the session hits rung 3 even though the clone is a named working
  directory at `<cloud-home>/ai-building-conventions`. Checked with `test -f` from this checkout on
  2026-12-13.
- **The consumer cannot fix this with today's single `conventions.path` alone.** One relative value
  cannot fit two layouts that differ in depth. The `CLAUDE.md` import has the same limit, and an
  absolute path breaks the rule in `references/CONVENTIONS.md` against machine-specific paths.
- **No script reads `conventions.path`.** Resolution is done by the model reading
  `references/CONVENTIONS.md` (grepped `.tickets/*` scripts, `skills/queue/templates/next`, `tools/`
  on 2026-12-13). Neither option below needs a script change. Only the reference and the
  `skills/queue/templates/config.yml` comment change.
- **A remote match identifies the clone here, but it would reject forks.** In this cloud container the
  clone's `origin` is the plain GitHub URL
  `https://github.com/aaron-ferguson/ai-building-conventions` (2026-12-13), so a `conventions.repo`
  match would work here. It would also reject a fork or a renamed mirror.

Nothing else waits on this row. The traitors project resolves by judgement until it is answered.

### Answered
2026-12-13, the person: **Option C** — only a project-declared list of `conventions.path` candidates. Their reason: the project is self-contained, and a user can always fork the repo and change it; for the average user a list of acceptable options works well and stays well documented. A design session records this as the decision and writes the criteria.

### What needed you
Whether a session may resolve conventions from its environment (a named working directory), or only
from what the project declares. This loosens a deliberate safety stop, which makes it an
architecture/trust choice that an unattended session does not make.

### Options
#### Option A — New rung 3: a named working directory holding `CONVENTIONS_CORE.md`
Between the import and the stop: if exactly one of the session's named working directories holds
`CONVENTIONS_CORE.md`, resolve there and print a line naming the directory and the rung it came from.
If two or more qualify, stop. Rung 1 or 2 being present but unresolved is still reported, as the
fail-open paragraph requires.
- Pros: no config for any consumer, and it covers every layout the person already mounted.
- Cons: the source is inferred from the session's environment rather than declared by the project.
  The only identity test is one filename, so a stale clone or a fork that is a named directory is
  taken as the standard. `./next` and other scripts cannot see a session's working directories, so
  no script can ever check this rung.
- Wins if: zero-config matters more than declared provenance, and named working directories are
  always set up by the person rather than by a dispatcher.
#### Option B — Option A, plus a `conventions.repo` key matched against the clone's `origin`
- Pros: identity rests on more than a filename.
- Cons: everything in A except the identity weakness, plus a new config key and URL normalisation.
  It rejects forks and mirrors, and it still cannot be checked by a script.
- Wins if: Option A is wanted, but a wrong clone is a real risk on your machines.
#### Option C — `conventions.path` accepts a list of candidates; rung 3 untouched
`conventions.path` may be a `- ` block of relative paths, tried in order. The first that holds
`CONVENTIONS_CORE.md` wins, and the session prints which candidate resolved (`conventions: candidate
2 of 2, ../ai-building-conventions`). The consumer lists its home layout and its cloud layout once.
- Pros: every path is still declared by the project, so *do not guess* holds exactly as written.
  No identity problem beyond today's. A later script could check it.
- Cons: each consumer edits its config once and has to know its cloud layout. A broken first
  candidate on one machine is rescued by the second, which is the fail-open pattern the reference
  warns about. Printing the resolved candidate is the mitigation, and a weak one.
- Wins if: the project, not the environment, should stay the only source of where its standards
  live.

### Recommendation
**Option C.** It fixes the reproduced case with no new trust in the environment, and the stop keeps
its meaning. The cost is one config edit per consumer, which the traitors project is already
motivated to make. Options A and B trade that edit for a source no script can ever verify.

### What to do
Reply with **A**, **B** or **C**, plus any amendment, then run
`/ai-building-tools:design 0264` after `./reopen 0264 --resume`. That pass writes the FRs and ACs,
rewrites AC1 and replaces this brief with the answer.

### If no answer
Only this row waits. The traitors project keeps resolving by judgement in cloud sessions. Neither
side has to accept a workaround meanwhile.

## Open design question

- **Question:** Does *Resolution order* gain a rung between the import and the stop that resolves a session's named working directory holding `CONVENTIONS_CORE.md` — and if so, what identifies it as the right repository (a new `conventions.repo` key matched against the clone's remote, or `CONVENTIONS_CORE.md` alone) — or is the consumer's layout better fixed by its own `conventions.path`?
- **Why it blocks specification:** every AC turns on it — the rung's identity test, whether `config.yml` gains a key, and whether the fix is in this repo at all. It also loosens a deliberate *do not guess* stop, which is a choice about which standards a session trusts.
- **Settle it with:** `/ai-building-tools:design` — reproduce the consumer layout first (a working directory that is not at `conventions.path`), since the proposal itself doubts the gap still bites.

## Acceptance criteria

- [ ] AC1 — Given the design decision, when `references/CONVENTIONS.md` *Resolution order* is read, then it states what the decision says for a named working directory holding `CONVENTIONS_CORE.md`, and a session resolving that way says so in its output. Placeholder: design rewrites this criterion with the decision.

## QA plan

Set by design with the criteria.

## Out of scope

Searching the filesystem for a conventions clone, which rung 3 forbids whatever is decided.

## Notes & decisions

- 2026-11-30 queue (findings sweep, tail of run-20261130T062412Z) — Filed from the FINDINGS entry pointing at `.tickets/traitors-0060-retro-proposals.md`, item 5; consumer-reported, unreproduced here. Amend-first test: no open ticket touches conventions resolution, so minted. Routed `design` (trigger 1): the rung's identity test is a decision, and it relaxes a deliberate stop.
- 2026-12-13 design fdaf (unattended) — Reproduced the gap for a nested layout: `../../ai-building-conventions` resolves to `<parent-of-cloud-home>/ai-building-conventions`, which does not exist. A single-valued `conventions.path` cannot fix that across two layouts. No decision recorded: the choice relaxes rung 3's deliberate stop, which makes it an architecture/trust choice (`coding-conventions.md`, *What Not to Delegate to AI*). It is briefed in `## Waiting on` with Option C recommended.
- 2026-12-13 the person (answering `## Waiting on`, during sprint run-20261213T182210Z) — **Option C**: resolution reads only a project-declared list of `conventions.path` candidates, never the session's environment. Reason: the project is self-contained and a user can always fork the repo and change it; for the average user a list of acceptable options works well and stays well documented. Row returned to `design ready` so the next design session records the decision and its criteria.
