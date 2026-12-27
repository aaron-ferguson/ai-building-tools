---
id: "0278"
title: Release the backlog lock when a backlog script dies writing to a closed pipe
type: bug
next: queue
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
claimed_by: "q7809"
claimed_at: 2026-12-27T04:52:41Z
touches:
slice:
ac_digest: AC1=2d741385
---

## Problem

Every lock-taking backlog script traps `EXIT INT TERM` only. `./claim <id> 2>&1 | head -1` committed
the claim, then died of SIGPIPE writing its later lines, and left `.tickets/.lock` held
(`held-by: claim <id> by <token>`); the next `./close` refused on it (a consuming project's verify,
parked 2026-12-06). A second consuming project's develop leg (2026-12-13) found
`held-by: claim <id> by <token>` left behind after two re-scope calls with no claim process running,
and the next `./park` refused naming the session's own token; which call leaked it was not isolated.

Candidate: add `HUP PIPE` to each trap, or release the lock before printing the trailing notes.

## Acceptance criteria

- [ ] AC1 — Given a fixture backlog, `./claim <id> | head -1` exits with the claim committed and
  `.tickets/.lock` absent.

## Notes & decisions

- 2026-12-15 — filed by retro from two consuming-project findings; next: queue to decide trap versus
  release-before-print and to list every script the AC must cover.
