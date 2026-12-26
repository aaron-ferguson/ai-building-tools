---
id: "0214"
title: Add a profile-declared gate that a stage refuses to pass without its artifact
type: feature
next:
status: done
qa_level: verify
close_by: verify
qa_manual:
size: l
created: 2026-10-20
source: user
parent:
blocked_by: []
relates: ["0100", "0101"]
expects:
  - references/ARTIFACT-GATES.md  # new
  - skills/queue/SKILL.md
  - skills/queue/templates/close
  - skills/queue/templates/handoff
  - skills/queue/templates/capture
  - skills/queue/templates/next
  - skills/develop/SKILL.md
  - skills/verify/SKILL.md
  - references/TRACKER.md
  - tests/artifact-gate.test.sh  # new
claimed_by:
claimed_at:
touches:
ac_digest: AC1=e2ea7fad AC2=291e3dc1 AC3=16470853 AC4=1771099a AC5=6d77ca4a AC6=5b68e076 AC7=a9c8663c AC8=3d4b5a88
closed: 2026-12-26
---

## Problem

A company profile can already say facts about an organization that these skills read generically — which tracker, which project keys (`references/TRACKER.md`). It cannot say "a change of this kind may not pass a stage until this artifact exists". An organization that needs one (a compliance record, a sign-off, a disclosure sheet for a class of change) can only put the rule in prose in its profile, which a session may or may not load and which nothing refuses on. A rule broken once in prose was never enforceable as prose (`CONVENTIONS_CORE.md`, *Prefer enforcement over instruction*).

The skills must stay company-agnostic: this repo is public and `company: none`. So the mechanism has to be generic — the profile names the gate, the skills only know "a profile-declared gate" — and a project with no profile, or a profile declaring no gate, must behave exactly as it does today.

## Functional requirements

Settled by design 1727 on 2026-12-13 (*Notes & decisions*). Called an **artifact gate** throughout, because "gate" alone already names the develop gate (`gate_max_rows`) and the findings gate in `.tickets/config.yml`.

- FR1 — The declaration shape is documented once, in a new `references/ARTIFACT-GATES.md`, with no company-specific example. A gate has four keys: `name` and `field` (each `^[a-z][a-z0-9_]*$`), `blocks` (one of `queue`, `design`, `develop`, `verify`) and `question` (the trigger question, quoted). `field` may not be a key `skills/queue/templates/item.md` already defines. The same reference states where a profile declares gates (one fenced `yaml` block under a heading the reference names) and the cached form below.
- FR2 — **The cache is the contract.** `queue` resolves the company profile named in the project's `CLAUDE.md` and writes its gates to `.tickets/config.yml` as an `artifact_gates:` block (a list of maps, the four keys each exactly once), rewriting the block whenever it differs from the profile and reporting the change — the same resolve-then-write-back `references/TRACKER.md` rung 2 does for a tracker. A profile declaring no gate leaves no `artifact_gates:` block. No script reads the profile or `CLAUDE.md`.
- FR3 — `queue`, on Add, asks each cached gate's `question` and writes the gate's `field` into the new item's frontmatter: empty on yes (triggered, artifact not yet produced), `n/a` on no. It does not require the artifact before the item leaves `next: queue` unless that gate's `blocks` is `queue`.
- FR4 — **Enforcement is in the scripts.** A move *passes* a gate when it takes an item from the gate's `blocks` stage or an earlier one (order `queue` < `design` < `develop` < `verify`) to a later stage or to `done`. Every backlog script that writes such a move — today `handoff`, `close` (including a `close_by: develop` close, which passes both `develop` and `verify`) and `capture` (a draft or split child created past the stage) — refuses it, writing nothing and taking no lock, when the item's `field` is absent (refusal names the gate and says it was never answered) or empty (names the gate and the field to fill). Any other value, `n/a` included, passes. A move backwards or within a stage is never checked.
- FR5 — `next`, where it prints a row sitting at a gate's `blocks` stage whose `field` is absent or empty, adds one line naming the unmet gate and its field. It does not hide or skip the row: the work at that stage may be what produces the artifact.
- FR6 — **Fail closed (Security).** An `artifact_gates:` block the scripts cannot parse to the FR1 shape — an unknown key, a missing or repeated key, a value outside its pattern, a `field` colliding with an item key — makes every FR4 script refuse every forward move and makes `next` exit non-zero, each naming the offending line, never defaulting to "no gate". This is `next`'s existing stance on a bad `gate_max_rows`.
- FR7 — A profile `queue` cannot read, where `CLAUDE.md` names a company, stops `queue` per `companies/_template.md`'s fail-closed resolution, cited and not restated; a profile whose gate block is not the FR1 shape stops it the same way, and in both cases `config.yml` is left as it was.
- FR8 — `develop` and `verify` name the artifact gate in their closing steps by citing `references/ARTIFACT-GATES.md`, restating neither the keys nor the rule.
- FR9 — A `config.yml` with no `artifact_gates:` block behaves byte-for-byte as before in every changed script.

## Non-functional requirements

| Dimension | Requirement for this item | How it would red | Convention |
|---|---|---|---|
| Security | A gate block that cannot be parsed blocks every forward move rather than passing it (FR6) | AC5: a fixture with a malformed block; the move must exit non-zero | `security-conventions.md` |
| Privacy & data | No company, client or industry material in any changed file, the ticket, or the commit | verify reads the diff and the commit message for any organization's names or gate content | `data-privacy-conventions.md` |
| Documentation | The declaration shape lives in `references/ARTIFACT-GATES.md` only, and every skill cites it | verify reads each changed skill for a restated key list; no prose guard (`CLAUDE.md`, *Tests*) | `documentation-conventions.md` |

## Acceptance criteria

- [x] AC1 — Given a fixture `config.yml` with one artifact gate on field `x_record` blocking `verify` and a ticket at `next: verify` whose `x_record:` is empty, when `close` runs, then it exits non-zero, names the gate and `x_record`, and leaves the tree unchanged. Red: removing the check lets the close succeed (`tests/artifact-gate.test.sh`).
- [x] AC2 — Given the AC1 fixture with `x_record:` set to a path, and again with it set to `n/a`, when `close` runs, then it succeeds. Red: a check that refuses whenever a gate is declared fails this (`tests/artifact-gate.test.sh`).
- [x] AC3 — Given the AC1 fixture with the `x_record:` key absent, when `close` runs, then it exits non-zero and says the gate was never answered. Red: a check that treats an absent key as `n/a` passes it (`tests/artifact-gate.test.sh`).
- [x] AC4 — Given a gate blocking `develop` and an item at `next: develop` with the field empty, when `handoff <id> <token> verify` runs, then it refuses; given the same gate and an item at `next: verify` with the field empty, `handoff <id> <token> develop` (a move backwards) is not refused on the gate; and given a `capture` draft at `next: verify` with the field empty, `capture` refuses. Red: enforcing in `close` alone lets the handoff and the capture through (`tests/artifact-gate.test.sh`).
- [x] AC5 — Given an `artifact_gates:` block with an unknown key, and separately one with a `field` colliding with `next`, when `close`, `handoff` and `next` run, then each exits non-zero naming the offending line. Red: a parser that defaults to "no gate" on error lets the close succeed (`tests/artifact-gate.test.sh`).
- [x] AC6 — Given the AC1 fixture, when `next` lists the ticket, then its output carries one line naming the gate and `x_record`, and the row is still listed. Red: removing the annotation, or skipping the row (`tests/artifact-gate.test.sh`).
- [x] AC7 — Given a `config.yml` with no `artifact_gates:` block, when the existing suite runs, then every file in `tests/*.test.sh` is green with no expected output changed. Red: any new line in `close`, `handoff`, `capture` or `next` output reds an existing case.
- [x] AC8 — Given `references/ARTIFACT-GATES.md` and the changed `queue`, `develop` and `verify` skills, when verify reads them, then the four keys and the pass rule appear in the reference only, each skill cites it, and no organization's name or gate appears in any changed file or the commit. Red: a reading finding a restated key list or company material.

## QA plan

- **Why that level:** the enforcement is shell scripts with a behaviour test; FR3, FR7 and FR8 are skill prose, which this repo does not guard by grep (`CLAUDE.md`, *Tests*), so AC8 is a reading.
- **Specific checks:** a new `tests/artifact-gate.test.sh` with fixture `config.yml` and item files for AC1–AC6, carrying the announce-on-abort block from a sibling; the full suite for AC7; a reading for AC8.

## Out of scope

- Any specific gate. What a gate is called, what it asks and what artifact it demands is the profile's content and never this repo's.
- Reading a company profile for anything other than gate declarations.
- A migration for existing backlogs. Once a gate is declared, an open item without its field is refused at the gate (FR4) until someone answers it; that is the fail-closed intent, and the refusal says how.
- Checking that a filled field's artifact exists or is adequate. The scripts check presence; the artifact's content is the blocked stage's reading.
- A pointer to `references/ARTIFACT-GATES.md` from `companies/_template.md` in the conventions repo. That repo is another backlog; once this ships, a finding there is the route.

## Notes & decisions


- 2026-10-20: Captured from a request to make an organization's pre-pilot AI documentation requirement mechanical instead of prose. Routed to `design` because decision (b) — script reads the profile, or `queue` caches the gate in `config.yml` — blocks writing the enforcement ACs. Company-specific content was deliberately left out of this ticket; it lives in that company's profile.
- 2026-10-20: Minted as 0204 and renumbered to 0214 on rebase — another session had issued 0204 upstream (`0204-route-a-queue-completion-that-re-specifies-a-waiti.md`). Citations to 0204 for this work are this ticket.
- 2026-12-13, design 1727 — **decided: `queue` resolves the profile and caches the gates in `config.yml`; the scripts read only `config.yml`.** Question (b). Decided on fact, not taste:
  - **Prior art.** Both profile- and project-level facts the scripts or skills need are already handled this way. `references/TRACKER.md` rung 2 fills the `tracker:` block from the profile and writes it back to `config.yml`. `references/CONVENTIONS.md` rung 1 reads `conventions.path` from the same file. Every script that reads settings reads `config.yml` with `awk`: `shared_branch` in `skills/queue/templates/close:171`, `gate_max_rows` in `skills/queue/templates/next:96`.
  - **Rejected: scripts read the profile.** The profile path is declared only as a comment line in `CLAUDE.md` (`# profile: <path>`, `companies/_template.md` in the conventions repo), so it has no machine contract. The profile is free-form markdown in a private repo outside the project. Its path is per machine, the case `references/CONVENTIONS.md` warns against writing into a backlog. A script would need a markdown parser and a path resolver it does not have. On any machine without the company repo it would fail every gated move, even with a correct cache in hand.
  - **Cost accepted:** the cache can go stale. A gate added to the profile is not enforced until `queue` next runs and rewrites the block. A gate removed keeps refusing until then too, which is fail-closed. Staleness is visible in git history, and `queue` runs often.
- 2026-12-13, design 1727 — **decided (a), the shape:** four keys, cached as `artifact_gates:` (FR1/FR2). The gate's artifact link lives in a frontmatter key that the gate names. An item records three states in that key: absent (never asked), empty (triggered, artifact missing) and `n/a` (asked, not triggered), so an unanswered gate is distinguishable from a declined one (AC3).
  - **Rejected: absent means no.** A skipped question would then pass silently.
  - **Cost accepted:** anyone can write `n/a`. That carries the same trust as every other frontmatter field, and git attributes it.
  - **Name:** "artifact gate", not "gate", because `config.yml` already uses gate for `gate_max_rows` and the findings gate.
  - **"Blocks" means the stage cannot be left:** AC1's `close` exits `verify`. FR4 therefore covers every script that moves an item forward, and that includes `capture`, which can create an item past a stage (`skills/queue/templates/capture:410`).
- 2026-12-13, design 1727 — **decided (c):** fail closed at both ends. An unreadable profile stops `queue` by the conventions' own fail-closed resolution (FR7). A malformed cache stops every script (FR6), following the precedent of `next` stopping on a bad `gate_max_rows`. The ticket's own Security NFR already required this.
- 2026-12-13, design 1727 — **accounting against the provisional criteria:**
  - FR1 is confirmed and given a concrete shape.
  - FR2 is changed. The artifact is required before the gate's `blocks` stage is left, not before `next: queue`, and the question-asking moves to FR3.
  - FR3 is changed. Enforcement now reaches `handoff` and `capture` as well as `close`, and `next` annotates rather than refuses (FR5), because the blocked stage may be what produces the artifact.
  - FR4 becomes FR8 and FR5 becomes FR9.
  - FR6 and FR7 are added.
  - AC1 and AC2 are confirmed, and AC2 gains `n/a`.
  - Old AC3 becomes AC7.
  - Old AC4 becomes AC5, now concrete.
  - AC3, AC4, AC6 and AC8 are added.
  - The Documentation NFR's "drift guard" is replaced by a reading (AC8), because `CLAUDE.md` *Tests* forbids a new guard that greps prose.
  - `qa_level: verify` and `close_by: verify` are re-read and kept. AC8 is a reading, so the light tier is not open to this item.
  - `expects:` now lists the scripts FR4 and FR5 name and the new reference, and drops `references/CONVENTIONS.md` and `skills/queue/templates/item.md`, which no FR changes.
- **2026-12-13 (queue) — `expects:` repaired, contract unchanged.** `./next --drift` reported a path that exists nowhere; FR1 names `references/ARTIFACT-GATES.md` as new and the QA plan names `tests/artifact-gate.test.sh` as new, so each entry is marked `# new` (block-list form, one entry per line, so the mark is per entry). ACs untouched, so the `ac_digest:` value is unchanged; the commit goes through `./capture --restamp`, the scripted commit for an unclaimed item's edit.
- **2026-12-26 — built (develop `27ae`): 74523196, 8f4314c2, and the test commit after them.** One declared
  copy of the parser and the pass rule (`artifact-gates`) sits in `close`, `handoff`, `capture`, `next` and
  `reopen`; the refusal (`artifact-gate-refusal`) sits in the four that write. It runs before the lock.
  - **`reopen` was added to FR4's list.** FR4 rules on "every backlog script that writes such a move" and
    names three as today's; `./reopen <id> --resume <stage>` is a fourth, since it can resume a row waiting
    at `develop` straight to `verify`. The rule was built, not the list. `expects:` did not name it.
  - **A split slice is given its item's answers.** FR4 has `--split` refuse a child created past the stage.
    Without carrying the field over, every child would read as never answered and no split could pass.
  - **An outcome with slices is not checked** when its last slice closes it: it stands at no stage (its
    `next:` is empty), and each slice answered the gate at its own close. Stated in the reference.
  - **`next` refuses in the modes that print rows.** `--help`, `--findings`, `--findings-list` and
    `--ac-digest` read no gate; `--ac-digest` has to stay readable because `close` and `capture` call it.
    Under `--drive` the annotation is a `NOTE` line, the prefix a supervisor already expects there.
  - **`artifact_gates:` with nothing under it, or `[]`, is malformed**, not zero gates: FR2 says a profile
    with no gate leaves no block, so an empty one is an edit that went wrong.
  - The rewrite of the cached block is a by-hand locked write, so `references/CONCURRENCY.md`'s closed list
    of those now names it. `references/TRACKER.md` needed no change and is not touched.
  - `skills/queue/SKILL.md` started 31 bytes under its size margin; its reason is re-argued at the new size.
  - **Mutations, all run, each in a throwaway copy of the commit, control green (146):**

    | Site or clause | Mutation | Result |
    |---|---|---|
    | AC1 `close` | check removed | red, 83 |
    | AC2 filled and `n/a` pass | refuse whenever a gate is declared | red, 9 |
    | AC3 absent key | absent read as answered | red, 7 |
    | AC4 `handoff` / `capture` draft | each check removed | red, 12 / 7 |
    | AC4 backward move not refused | direction test removed | red, 7 |
    | FR4 `--split` / `reopen --resume` | each check removed | red, 3 / 5 |
    | FR4 answers carried, item split / slice split | each removed | red, 1 / 1 |
    | AC5 malformed block | parser defaults to no gate; `next` carries on | red, 89 / 10 |
    | AC5 colliding `field` | reserved keys allowed | red, 37 |
    | AC6 stage, bare, `--drive`, `--waiting`, `TAKEABLE` | each annotation removed | red, 2 / 1 / 1 / 1 / 1 |
    | AC6 row still listed | row skipped when unmet | red, 4 |

  - AC7: the whole suite at 8f4314c2, 53 files, 5404 passed, 0 failed; no existing expectation was edited
    except the recorded size argument in `tests/skill-size.test.sh` and README's list of suites.
  - AC8 is verify's reading. The gate names in the test are invented.

## QA evidence

**PASS**, 2026-12-26, verify `baa7`. Checked the committed tree at 8f2f7c22, in a detached worktree.

Conventions: ../ai-building-conventions
Command: `tests/artifact-gate.test.sh` (`artifact-gate: 146 passed, 0 failed`), then `.tickets/runs/suite.sh .tickets/runs/ver2/base .tickets/runs/ver2/suite-out 3`, which runs every `tests/*.test.sh` three at a time: `files 53, red 0, cases passed 5539`. No lint or typecheck is configured.
`./next --ac-digest 0214 --check`: `ac_digest matches`.

Clause table and mutations. Each mutant ran `tests/artifact-gate.test.sh` in its own scratch copy; the unmutated control was 146 passed, 0 failed. A mutation of the shared block went into every copy of it.

| AC / clause | Mutation | Result |
|---|---|---|
| AC1 `close` exits non-zero, tree unchanged | check removed from `close` | red, 83 |
| AC1 empty field | empty read as filled | red, 40 |
| AC1 names the gate / names `x_record` | each name dropped from the refusal | red, 4 / 6 |
| AC2 a path, and `n/a`, both close | refuse whenever a gate is declared / `n/a` read as empty | red, 9 / 5 |
| AC3 absent key refused | absent read as answered | red, 7 |
| AC3 says it was never answered | absent reported as empty | red, 2 |
| AC4 `handoff` develop to verify refused | check removed | red, 12 |
| AC4 backward hand-off not refused | direction and range tests removed | red, 7, the verify to develop case among them |
| AC4 `capture` draft at verify refused | check removed | red, 7 |
| AC5 unknown key / colliding `field` | each allowed | red, 21 / 37 |
| AC5 `close`, `handoff`, `next` each exit non-zero | each alone defaults to no gate | red, 59 / 6 / 20 |
| AC5 names the offending line | the line dropped from the message | red, 48 |
| AC6 one line naming the gate and `x_record` | annotation removed / field omitted | red, 6 / 3 |
| AC6 the row is still listed | annotated row skipped | red, 4 |
| FR4 beyond the ACs: `--split`, `reopen --resume`, a light close over a develop gate | each check removed | red, 3 / 5 / 3 |

- **AC7:** the suite is green, and the only existing test file the build changed is `tests/skill-size.test.sh`, in its recorded size argument. No expected output changed.
- **AC8, a reading:** the four keys and the pass rule are stated in `references/ARTIFACT-GATES.md` only. `queue` (Steps 0 and 2), `develop` (Step 5) and `verify` (Step 5) each cite it and list no keys. The diff, the item and the commit messages hold no organization's name or gate; the test's gate names are invented.
- **Walk-through in a throwaway repo:** a gate declared after an item was open made `./next develop` print the `GATE` line with the row still offered, refused `./handoff … verify` with exit 1, and let `./handoff … develop` through.

| NFR | How it was checked | Result |
|---|---|---|
| Security | the AC5 mutations: a parser that defaults to no gate reds | holds, guarded |
| Privacy & data | the diff and the commit messages read against `data-privacy-conventions.md` | holds; a reading, no standing guard, as the row says |
| Documentation | each changed skill read for a restated key list | holds; a reading, no standing guard, as the row says |

- **Newly reachable:** nothing without a declared gate. With one, every forward move can be refused, and each refusal says how to answer it.
- Evidence set: the five changed scripts under `skills/queue/templates/`, `references/ARTIFACT-GATES.md`, the three skill files, `tests/artifact-gate.test.sh`. The tree was clean at both captures, so the verdict is not advisory.
