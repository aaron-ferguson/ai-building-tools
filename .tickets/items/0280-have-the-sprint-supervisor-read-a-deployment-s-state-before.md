---
id: "0280"
title: Have the sprint supervisor read a deployment's state before relaying its preview URL
type: bug
next:
status: done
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
  - skills/sprint/deploy-state # new
  - tests/deploy-state.test.sh # new
  - tests/skill-size.test.sh
claimed_by:
claimed_at:
touches:
slice:
ac_digest: AC1=7b49ab62 AC2=fe2e3c9b AC3=065e3430 AC4=acc9905e AC5=010f9507
closed: 2026-12-27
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

## Functional requirements

- FR1 — A script, `skills/sprint/deploy-state <sha>`, reads what GitHub records for that commit through
  `gh api` (REST only) and prints one line, `READY`, `PENDING`, `ERROR` or `UNKNOWN`, naming the
  environment or status context it read and its URL where there is one. Each state has its own exit
  code: 0, 3, 4 and 5. Usage errors exit 2.
- FR2 — It reads the commit's deployments, taking the latest status of the latest deployment per
  environment, and falls back to the combined commit status where there are no deployments. `error` or
  `failure` anywhere is `ERROR`; otherwise anything unfinished is `PENDING`; otherwise a success is
  `READY`.
- FR3 — Nothing recorded, no `gh`, or a refused or failed call is `UNKNOWN` with the reason, never
  `READY`.
- FR4 — `skills/sprint/SKILL.md` says that before the supervisor relays a preview URL to a person it
  runs `deploy-state` on the SHA that URL serves, and what each state does: `READY` relays; `PENDING`
  waits and asks again; `ERROR` relays nothing and routes the ticket that last touched the deploy
  config (`git log -1 -- <file>`), to `develop` with the line quoted when it is open, or to a `queue`
  session that reopens it when it is closed; `UNKNOWN` relays the URL and says its state was not read.

## Non-functional requirements

| Dimension | Requirement for this item | How it would red | Convention |
|---|---|---|---|
| Security | The script only reads, and prints no token or response body | AC4's fixture puts a token-shaped value in the response and asserts that shape is absent from the output | `security-conventions.md` |

## Acceptance criteria

- [x] AC1 — The sprint skill names the deployment-state read the supervisor makes before it relays a preview URL to the person, and what an `ERROR` state does to the ticket that last touched deploy config. It names `deploy-state` and all four states, as FR4 says. Red if any state has no stated action.
- [x] AC2 — Given a stubbed `gh` whose latest deployment status is `success`, `in_progress` or `error`, when `deploy-state <sha>` runs, then it prints `READY`, `PENDING` or `ERROR` and exits 0, 3 or 4. Given two environments, one `success` and one `error`, it prints `ERROR` and names the failed one. Given an older `error` and a newer `success` in one environment, it prints `READY`. Asserted in `tests/deploy-state.test.sh`; red under reading only the first deployment, and under reading the oldest status.
- [x] AC3 — Given a stub with no deployments and a combined commit status of `failure`, then it prints `ERROR` with the failing context. Given a stub with neither, a stub that exits non-zero, and no `gh` on `PATH`, then each prints `UNKNOWN` with a reason and exits 5. Asserted in `tests/deploy-state.test.sh`; red under treating an empty response as success.
- [x] AC4 — Given a stubbed response holding a long token-shaped value outside the fields FR1 prints, then the output does not contain it. Asserted in `tests/deploy-state.test.sh`; red under echoing the response.
- [x] AC5 — `tests/skill-size.test.sh` passes, with the sprint skill's reason re-argued if the edit takes it past its margin.

## QA plan

- **Why that level:** the script is pure logic over a stubbed `gh`; AC1 is read by the verify pass.
- **Specific checks:** AC2-AC4 under their mutations; one real run on a commit of this repo, which
  deploys nothing, expected `UNKNOWN` or a commit-status result.

## Out of scope

- Reading a hosting provider's own API: stage sessions could not reach it, and it ties the skill to one
  provider.
- Reading the state after every push, and holding a deploy-config ticket's close until a deployment is
  ready. Both were in the finding's candidate. The relay check is the failure that was observed;
  either is a new ticket if it recurs.

## Notes & decisions

- 2026-12-15 — filed by retro from one consuming-project finding (2026-12-14); single occurrence
  but ten hours of failed previews and a wasted manual check. next: queue to decide whether the read
  is provider-neutral (`gh` commit statuses) or names the project's Environments row.
- 2026-12-27 — queue: re-specified. Provider-neutral, through GitHub's record of the commit: no
  provider credential, and it works wherever the host reports to GitHub. A script rather than prose,
  because this repo guards behaviour and not wording. **Unverified:** whether a deployment refused for
  an invalid config is recorded as a deployment or only as a commit status; FR2 reads both, so either
  is caught. The sprint skill has about 340 bytes left before its size guard fails, hence AC5. Routed
  `develop`: no decision left.
- 2026-12-27 — develop 02d4: built. FR1-FR3 are `skills/sprint/deploy-state`; FR4 is the paragraph after
  *Checks sent to a person* in `skills/sprint/SKILL.md` Step 2. The size reason was re-argued at the new
  size (AC5). `README.md`'s guard block gained the new suite, which `tests/citations.test.sh` requires.
  - **Two GitHub behaviours that would have read as success or as a wait.** The combined status of a
    commit with no statuses says `pending`, so the list is read and never the top-level state. A short
    SHA in the deployments query matches nothing and returns an empty list, so the script resolves it to
    the full one, and exits 2 where this checkout lacks it.
  - **States FR2 does not name.** A deployment with no status yet is `PENDING`. One whose latest status
    is only `inactive` (superseded) is `UNKNOWN`, because a wait on it would never end. A state the
    script does not know is `UNKNOWN`, even beside a success.
  - URLs are printed without query or fragment, which can hold a bypass token. A refused call prints the
    HTTP code and `gh`'s exit status, never its message.
  - **Limits, both following FR2 as written.** The commit status is read only where there is no
    deployment, so a host that failed as a commit status beside another tool's successful deployment
    reads `READY`. And any successful commit status, a CI check included, reads `READY` where no
    deployment exists. The line names what was read, so the supervisor can see it is not the host.
  - Mutations, **run** against `tests/deploy-state.test.sh`, each red: first deployment only; oldest
    status; empty response as success; response echoed; URL query kept; `gh` stderr echoed; failed call
    ignored; `inactive` as ready; unrecognised state dropped (green at first, so a case was added);
    no `gh` check; top-level commit state trusted; short SHA unresolved.
  - One real run on this repo's `HEAD` at claim: `UNKNOWN GitHub records no deployment and no commit
    status for this commit`, exit 5.
  - Suite: one full `tools/run-suite` was green but for `tests/citations.test.sh`, red on the missing
    `README.md` line; every suite that reads `README.md` was re-run green after the fix.

## QA evidence

### 2026-12-27, verify 17e2 — PASS

Conventions: ../ai-building-conventions

Commands: `tools/run-suite` (`commands.unit_by_file`) at 59a26a8 in a clean detached worktree: 61 files, 0 red, 6045 cases passed.
No lint or typecheck is configured. `ac_digest` matches. The tree was clean at the first capture and at
the last, so nothing dirty intersects the evidence.

| Row | How it was checked | Paths | Result |
|---|---|---|---|
| AC1 | Read whole: the read is made before relaying, on the SHA the URL serves; `READY` relays, `PENDING` waits and asks again, `ERROR` relays nothing and routes the ticket (open to `develop`, closed to a reopening `queue` session), `UNKNOWN` relays and says so | `skills/sprint/SKILL.md` Step 2 | pass |
| AC2 | `tests/deploy-state.test.sh`, 45 passed. Red under: first deployment only; oldest status; oldest deployment; each exit code changed; `error` not a failure; environment not named | `skills/sprint/deploy-state`, `tests/deploy-state.test.sh` | pass |
| AC3 | Same suite. Red under: empty response as success; no commit-status fallback; `UNKNOWN` exiting 0; `gh` not checked; context not named; `failure` not a failure | same | pass |
| AC4 | Same suite. Red under: response echoed; URL query kept; a failed call ignored | same | pass |
| AC5 | `tests/skill-size.test.sh`, 47 passed; the sprint reason names what was considered relocating for this edit | `tests/skill-size.test.sh` | pass |
| NFR Security | The row's check is AC4's, red under the two leaking mutations. By reading: only `gh api` GETs, no write | `skills/sprint/deploy-state` | pass, guarded |

Mutations: 17 of 17 red, between two green controls, in a second worktree. Real runs on two commits of
this repo: `UNKNOWN GitHub records no deployment and no commit status for this commit`, exit 5. **Not
observed:** a real deployment in any other state; every `READY`, `PENDING` and `ERROR` here is a stub's.
