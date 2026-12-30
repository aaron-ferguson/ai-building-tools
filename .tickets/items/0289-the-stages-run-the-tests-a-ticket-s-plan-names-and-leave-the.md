---
id: "0289"
title: The stages run the tests a ticket's plan names, and leave the rest to the full run
type: feature
next: develop
status: ready
qa_level: unit
close_by: verify
size: m
created: 2026-12-30
source: split
parent: "0286"
blocked_by: []
relates: ["0290", "0291"]
expects:
  - skills/develop/SKILL.md
  - skills/verify/SKILL.md
  - skills/queue/SKILL.md
  - skills/queue/templates/item.md
  - skills/queue/templates/config.yml
  - .tickets/item.md
  - tests/batching.test.sh
  - tests/qa-level-once.test.sh
  - CHANGELOG.md
claimed_by:
claimed_at:
touches:
ac_digest: AC1=66a6a9cc AC2=97eab1b8
---

## Outcome

Slice S1 of 0286. The outcome, the problem and the NFRs belong to the outcome: [items/0286-choose-each-ticket-s-tests-by-what-it-changes-verify-related.md](0286-choose-each-ticket-s-tests-by-what-it-changes-verify-related.md).

## Functional requirements

- FR1 — **An item's QA plan is its test plan.** *Specific checks* names what runs for this ticket, and why. `qa_level` goes on naming the slowest runner the ticket needs. The project's quick suite, `commands.unit`, runs whole every time. Of each slower runner, what runs is what the plan names; where the plan names nothing for the declared level, that level's command runs as configured, never less. `templates/item.md`, `queue` Step 2 and `verify` Step 2 say the same thing in the same words, and say it once each.
- FR2 — **The plan is drawn from what the change can break, not from the files it touches alone.** It holds the tests written for the change, those of the files it touches, and every test that reaches the change through something shared, a test helper above all. A list drawn from the changed files alone once missed eleven browser cases that broke through a shared helper. `queue` writes the plan, `develop` corrects it against the code, and `verify` adds what it finds missing. No stage takes a check out without saying why in *Notes & decisions*.
- FR3 — **`develop` runs the plan and the quick suite, and leaves the rest to the full run where one is still to come.** One is to come in a sprint whose config has `commands.full_gate`; the dispatch prompt says so. It writes one line in *Notes & decisions*, `Left to the full run: <what, and why it was safe to leave>`. Outside a sprint, or with no such command, every suite runs once before the work goes to the shared branch, not once for each ticket or slice. A light close (`close_by: develop`) follows the same rule.
- FR4 — **`verify` runs the plan, for each ticket it holds, and not the whole suite for each leg.** It stays a session of its own, apart from the one that built. Each ticket keeps its own verdict, its own evidence and its own proof that a check can go red. The full run still discharges no ticket's criteria.

## Acceptance criteria

- [ ] AC1 — Given the four skills and `templates/item.md` as shipped (FR1, FR2, FR3, FR4), when they are read against the outcome's table in *Problem*, its rows for FR1, FR3 and FR4, then none of the sentences named in those rows is left, in those words or in others, and each of FR1 to FR4 is stated in one place that the others cite. Red: a stage that is still told to run every suite for each ticket or leg.
- [ ] AC2 — Given a dispatch prompt that says a full run is to come, and an item whose plan names one browser file and one unit file, when `develop` and then `verify` are walked through step by step from their text, then the commands each would run are the quick suite, those two files, and nothing else; and with no `commands.full_gate` in the config, `develop` also runs every suite once before the shared branch (FR3). Red: a step that sends either to a whole slow suite.

## QA plan

- **Why that level:** the change is prose, which no guard may grep here; the suites show that nothing beside it broke. AC1 and AC2 are read and walked through.
- **Specific checks:** `tests/batching.test.sh`, `tests/qa-level-once.test.sh`, `tests/skill-size.test.sh`, `tests/backlog-scripts-installed.test.sh`, `tests/citations.test.sh`. A guard that holds a sentence the outcome's table replaces is changed or taken out on purpose, and the notes say which.

## Notes & decisions

- Split from 0286 on 2026-12-30 (`./capture --split`). Its notes and QA evidence from before the split stay in the outcome.

## QA evidence
