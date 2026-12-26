---
id: "0276"
title: Decide how queue's script re-sync tells an older install from a newer backlog
type: bug
next: design
status: in-progress
qa_level: verify
close_by: verify
qa_manual:
size: s
created: 2026-12-13
source: agent (consuming project, via retro)
parent:
blocked_by: []
relates: []
expects:
  - skills/queue/SKILL.md
claimed_by: "c00a"
claimed_at: 2026-12-26T13:52:43Z
touches:
slice:
ac_digest: AC1=7ecbb8b7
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

## Open design question

- **Question:** what does Step 0 read to know which side is newer when the bytes differ — the loaded
  skill's version against the newest installed one, a version stamped by the sync commit, or the
  backlog script's git history — and what does it do when it cannot tell?
- **Why it blocks specification:** the AC for "never downgrade" needs a signal to assert against.
- **Settle it with:** `/ai-building-tools:design`. Constraint: Step 0 says *compare the bytes, not a
  version string*; a version signal is for direction only, never for whether to sync.

## Acceptance criteria

- [ ] AC1 — Given the design answer, when this row is re-specified, then its ACs replace this line.

## Notes & decisions

- 2026-12-13 — retro: **filed** from `.tickets/FINDINGS.md` (2026-12-12) together with the matching held
  entry (2026-11-29). Filed, not held: observed in a consuming project.
