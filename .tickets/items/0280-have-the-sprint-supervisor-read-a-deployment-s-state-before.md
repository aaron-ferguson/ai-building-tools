---
id: "0280"
title: Have the sprint supervisor read a deployment's state before relaying its preview URL
type: bug
next: queue
status: in-progress
qa_level: unit
close_by: verify
qa_manual:
size: s
created: 2026-12-15
source: agent (consuming project, via retro)
parent:
blocked_by: []
relates: []
expects:
  - skills/sprint/SKILL.md
claimed_by: "q8018"
claimed_at: 2026-12-27T04:52:42Z
touches:
slice:
ac_digest: AC1=f2489ad4
---

## Problem

Nothing in the sprint loop observes a deployment. In a consuming project's sprint
(run-20261213T080633Z), a `close_by: develop` ticket pushed a `vercel.json` whose `ignoreCommand`
exceeded the platform's 256-character schema limit, and every branch preview went to `ERROR` for
about ten hours. The supervisor then relayed a preview URL to the person for a `qa_manual` check
without reading its state, and the person found it failed. Stage sessions there could not reach the
hosting provider's API (proxy 403), so only the supervisor could have looked.

Candidate from the finding: before relaying any preview URL, and after any push touching deploy
config, the supervisor reads the deployment state (the provider's deployment list, or `gh` commit
statuses); `ERROR` bounces the ticket that last touched deploy config, and a ticket that changes
deploy config closes only on an observed ready deployment.

## Acceptance criteria

- [ ] AC1 — The sprint skill names the deployment-state read the supervisor makes before it relays a
  preview URL to the person, and what an `ERROR` state does to the ticket that last touched deploy
  config.

## Notes & decisions

- 2026-12-15 — filed by retro from one consuming-project finding (2026-12-14); single occurrence
  but ten hours of failed previews and a wasted manual check. next: queue to decide whether the read
  is provider-neutral (`gh` commit statuses) or names the project's Environments row.
