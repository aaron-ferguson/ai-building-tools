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
claimed_by: "fdaf"
claimed_at: 2026-12-13T19:06:23Z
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
