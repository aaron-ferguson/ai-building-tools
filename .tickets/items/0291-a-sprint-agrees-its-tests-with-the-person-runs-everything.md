---
id: "0291"
title: A sprint agrees its tests with the person, runs everything once before the shared branch, and repairs a red itself
type: feature
next: develop
status: in-progress
qa_level: unit
close_by: verify
size: m
created: 2026-12-30
source: split
parent: "0286"
blocked_by: []
relates: ["0289", "0290"]
expects:
<<<<<<< ours
claimed_by: "b231"
claimed_at: 2026-12-30T07:03:09Z
=======
  - skills/sprint/SKILL.md
  - skills/verify/SKILL.md
  - skills/queue/templates/config.yml
  - tests/sprint.test.sh
  - README.md
  - CHANGELOG.md
claimed_by: "b231"
claimed_at: 2026-12-30T07:03:09Z
>>>>>>> theirs
touches:
ac_digest: AC9=03c5c652
---

## Outcome

Slice S3 of 0286. The outcome, the problem and the NFRs belong to the outcome: [items/0286-choose-each-ticket-s-tests-by-what-it-changes-verify-related.md](0286-choose-each-ticket-s-tests-by-what-it-changes-verify-related.md).

## Functional requirements

- FR13 — **The proposal says which tests each ticket gets, why, what is left to the full run, and what is verified together**, in words a person can answer. The person may change any of it. What was agreed is in `scope_confirmed`, and every dispatch prompt carries its ticket's part. Quality comes first: where the supervisor is unsure whether a slow test matters, it runs.
- FR14 — **The full run comes before the push to the shared branch, and a red in it is put right by the run.** It runs once, at the commit that is to be pushed. On a red, one `queue` session reopens the ticket that caused it, or gives it a row where none did, as for a red baseline. That is built and verified, and the full run is made again at the new commit. A case that is red in two full runs goes to the person. The shared branch moves only to a commit whose full run is green, and by the sprint itself only where the project's `CLAUDE.md` says that push needs no approval.
- FR15 — **The checklist at the end says whether a release may use that run.** It may, when the commit released is the very one that was tested, the project's own limit on its age is kept, and the release holds this sprint's work alone. Otherwise the line says that a new full run is owed.


## Acceptance criteria

- [ ] AC9 — Given `skills/sprint/SKILL.md` as shipped (FR13, FR14, FR15), when a run is walked through it from the proposal to the checklist, once with a green full run and once with a red one, then the green one pushes the shared branch only where the project allows it, at the tested commit; the red one pushes nothing, repairs, and runs the full run again at the new commit; and the checklist's line on a release is right for the same commit, for a later one, and for a release holding two sprints' work. Red: a path on which the shared branch moves to a commit with no green run.


## QA plan

- **Why that level:** the change is the supervisor's prose; AC9 is walked through, both ways, and written down step by step.
- **Specific checks:** `tests/sprint.test.sh`, `tests/sprint-ledger.test.sh`, `tests/skill-size.test.sh`; then `tools/run-suite` once, for the whole of the outcome.

## Notes & decisions

- Split from 0286 on 2026-12-30 (`./capture --split`). Its notes and QA evidence from before the split stay in the outcome.

## QA evidence
