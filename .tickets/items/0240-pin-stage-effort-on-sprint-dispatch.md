---
id: "0240"
title: Pin and log each stage's effort on its sprint dispatch
type: chore
next:
status: done
qa_level: unit
close_by: verify
size: m
created: 2026-11-26
source: user
parent: "0128"
blocked_by: ["0192"]
relates: ["0253", "0254", "0255", "0149", "0192", "0241", "0135", "0152", "0162", "0164", "0160"]
expects:
  - tools/sprint-ledger.sh
  - tests/sprint-ledger.test.sh
  - skills/sprint/SKILL.md
  - skills/queue/templates/config.yml
  - .tickets/config.yml
  - CHANGELOG.md
  - tests/sprint.test.sh
claimed_by:
claimed_at:
touches:
ac_digest: AC1=a189a364 AC2=c596ad7d AC3=f32163d4 AC4=42c38151 AC5=e1970d71 AC6=15d3aab7 AC7=786e7dcb AC8=1cb16db0
closed: 2026-11-30
---

## Problem

**Siblings under 0128, in its `## Progress` order (restructured 2026-11-29, at the person's direction):** this ticket (effort), 0253 (active and elapsed time), 0254 (Sonnet 5.5 and Haiku 5.5 pricing), 0255 (the overhead decision). Each holds one slice of the outcome they share, which is unchanged:

**Outcome (merged 2026-11-26, at the user's direction):** every sprint's cost is priced for every model it ran on, attributed to effort and to real working time, and estimated from that record, and its avoidable per-session overhead is decided. A cheaper configuration can then be tried and scored instead of guessed.

`/sprint` Step 3 pins every stage's **model** on the dispatch (`--model "$RUN_MODEL"`) and logs it on
every `dispatch` event, because an unpinned model once let a whole run drift to claude-sonnet-4-6
(run-20260913T034946Z). It pins no **effort**. The dispatch passes `--setting-sources user,project`,
so each stage inherits whatever `effortLevel` the dispatching host's settings hold — on the host
that recorded the current ledger, `~/.claude/settings.json` carries `"effortLevel": "medium"`
(read 2026-11-26). Step 3 says a stage's settings should be "a property of the dispatch and not of
whatever shell the supervisor happened to start in"; for effort they are a property of the shell.

Two consequences, both found during the 2026-11-26 model-tiering review (0149):

- **The same sprint costs differently on two hosts and nothing records why.** Effort controls
  thinking depth and token spend within a model; a host whose settings say `high` runs every stage
  above the ledger's priors, and the ledger, the run log and `harvest-usage.sh` carry no effort field
  to explain the gap.
- **No effort comparison is possible.** The cheapest quality-preserving lever ahead of any model
  change is the same model at a different effort (the claude-api skill's cost guidance: measure the
  strongest model at lower effort before building a multi-model cascade, and caches are per model).
  Nothing can be compared while effort is unpinned and unrecorded.

`claude --help` (2026-11-26): `--effort <level>  Effort level for the current session (low, medium,
high, xhigh, max)`.

## Functional requirements

- **FR1** — `config.yml` carries a `stage_effort:` block beside `stage_budget_usd:`, one key per
  stage (`develop`, `verify`, `queue`, `design`, `retro`), each a level the CLI accepts. Both the
  shipped template (`skills/queue/templates/config.yml`) and this repo's `.tickets/config.yml` carry
  it, every stage at `medium`, with a comment saying `medium` is the level the ledger's figures were
  recorded at and that pinning a model's default effort costs nothing in cache.
- **FR2** — `tools/sprint-ledger.sh effort --stage <stage> --config <config.yml>` prints the level
  `stage_effort:` names for that stage and exits 0. It is ledger-free, like `tail-cap`.
- **FR3** — Where `stage_effort:` is present, `effort` refuses — non-zero exit, nothing on stdout, a
  stderr line naming the stage and the accepted levels — when the stage has no key or its value is
  not one of `low`, `medium`, `high`, `xhigh`, `max`.
- **FR4** — Where `config.yml` has no `stage_effort:` block at all, `effort` prints `inherit`, exits
  0, and says on stderr which key would pin it. A project that has not adopted the block keeps
  today's behaviour rather than having every sprint refused.
- **FR5** — `skills/sprint/SKILL.md` Step 3's dispatch passes `--effort <level>` from FR2 and omits
  the flag on `inherit`; Step 7's `--resume` passes the same level the session was dispatched at;
  Step 5's `dispatch` event carries `effort` (the level, or `inherit`), as it already carries `model`.
- **FR6** — `tools/sprint-ledger.sh record`'s window table gains an `Effort` column read from each
  window's `dispatch` event, printing `unrecorded` for a window whose event carries no `effort`.
- **FR7** — `CHANGELOG.md` `## Unreleased` gains one entry naming the new `stage_effort:` key and that
  a project without it dispatches exactly as before.

## Non-functional requirements

| Dimension | Requirement for this item | How it would red | Convention |
|---|---|---|---|
| Observability | Every dispatch's effort is on its run-log event and in the ledger's window table, so a cost difference between two sessions can be attributed to effort or ruled out | AC5: drop the column read and the `unrecorded` window shows the column missing | `observability-conventions.md` |
| Progressive delivery | A host or project whose `config.yml` lacks `stage_effort:` dispatches with no `--effort`, exactly as before; only a project that sets the block sees pinned effort | AC4: make `effort` refuse or print `medium` on a missing block | `progressive-delivery-conventions.md` |
| Documentation | The key's meaning and its default's provenance live in the `config.yml` comment beside it, and the CHANGELOG names the behaviour | AC6 reads both configs; AC8 is a reading of the entry | `documentation-conventions.md` |

## Acceptance criteria

- [x] AC1 — Given a fixture `config.yml` whose `stage_effort:` sets `develop: high`, when
  `sprint-ledger.sh effort --stage develop --config <it>` runs, then it prints exactly `high` and exits
  0. Red: make `effort` print a constant `medium`. (`tests/sprint-ledger.test.sh`)
- [x] AC2 — Given a fixture whose `stage_effort:` sets `develop: extreme`, when `effort --stage develop`
  runs, then it exits non-zero, prints nothing on stdout, and its stderr names `develop` and all five
  accepted levels. Red: remove the value check. (`tests/sprint-ledger.test.sh`)
- [x] AC3 — Given a fixture whose `stage_effort:` names `develop` but not `verify`, when `effort --stage
  verify` runs, then it exits non-zero naming `verify`. Red: default a missing stage to `medium`.
  (`tests/sprint-ledger.test.sh`)
- [x] AC4 — Given a fixture `config.yml` with no `stage_effort:` block, when `effort --stage develop`
  runs, then stdout is exactly `inherit`, the exit is 0, and stderr names `stage_effort`. Red: refuse
  on the missing block, or print `medium`. (`tests/sprint-ledger.test.sh`)
- [x] AC5 — Given a fixture run log with two `dispatch` events, one carrying `"effort":"high"` and one
  carrying no `effort`, when `record` writes its block, then the window table's `Effort` column reads
  `high` for the first window and `unrecorded` for the second. Red: read the column from a constant.
  (`tests/sprint-ledger.test.sh`)
- [x] AC6 — Given the committed `skills/queue/templates/config.yml` and `.tickets/config.yml`, when
  `effort` runs for each of the five stages against each file, then every call prints `medium`. Red:
  delete one stage's line from either file. (`tests/sprint-ledger.test.sh`)
- [x] AC7 — Given `skills/sprint/SKILL.md`, when Step 3's dispatch block, Step 7's resume and Step 5's
  `dispatch` event are read, then the dispatch takes `--effort` from `effort --stage`, omits it on
  `inherit`, the resume reuses the dispatched level, and the event names `effort`. A reading, not a
  grep (`CLAUDE.md`, *Tests*). Red: any of the three absent.
- [x] AC8 — Given `CHANGELOG.md`, when `## Unreleased` is read, then one entry names `stage_effort:` and
  says a project without it dispatches as before. A reading. Red: entry absent.

## QA plan

- **Why that level:** the behaviour is a script's output over fixture configs and a fixture run log;
  `tests/sprint-ledger.test.sh` already builds both for `tail-cap` and `record`.
- **Specific checks:** `tests/sprint-ledger.test.sh` for AC1–AC6, each mutation named on its AC
  applied once; AC7 and AC8 read from the files.

## Out of scope

- Choosing any level other than `medium`. Which stage repays a higher or lower effort is a measured
  trial that needs this ticket and `0254` (was `0241`) first (`0149`'s notes), and is 0255's to decide.
- Effort on the Step 1 probe, which returns a fixed object and resolves the run's model only.
- The supervisor's own effort: it is the person's session, not a dispatch.
- `harvest-usage.sh`, which reads transcripts and has no effort to read; the effort comes from the
  run log.

## QA evidence  *(written by `verify`, never by `queue` or `develop`)*

**Verdict: PASS** — 2026-11-30, verify token 0426, sprint run-20261130T062412Z. Copy executed: the repo
copy (`tools/sprint-ledger.sh`, both configs, via `tests/sprint-ledger.test.sh`); the installed skill
0.9.53 ran this verify session only.

Conventions: ../ai-building-conventions (resolved from `.tickets/config.yml` `conventions.path`)

Command (`commands.unit_by_file`, since this session held two tickets): `for t in tests/*.test.sh; do "$t" || true; done`
— 51 files, every tally `0 failed`; `tests/sprint-ledger.test.sh: 343 passed, 0 failed`,
`tests/sprint.test.sh: 389 passed, 0 failed, 0 skipped`.
`./next --ac-digest 0240 --check`: `0240: ac_digest matches`.

Tree: `git status --porcelain` empty at Step 2 and after the last check, so the dirty set is empty and
the intersection with the evidence set is empty — not advisory.

Mutations were run in a detached worktree of `HEAD` (`baf899d`), never the shared checkout, against the
whole `tests/sprint-ledger.test.sh`: control `343 passed, 0 failed` after the last restore, worktree clean; every diff non-empty.

**Clause table**

| AC | Given | Predicate | Object / qualifier |
|---|---|---|---|
| AC1 | `stage_effort:` sets `develop: high` | `effort --stage develop` | prints exactly `high`, exit 0 |
| AC2 | `develop: extreme` | `effort --stage develop` | non-zero, empty stdout, stderr names `develop` and **all five** levels (each asserted) |
| AC3 | block names develop, not verify | `effort --stage verify` | non-zero, naming `verify` |
| AC4 | no `stage_effort:` block | `effort --stage develop` | stdout exactly `inherit`, exit 0, stderr names `stage_effort` |
| AC5 | run log with **two** dispatch events, one `"effort":"high"`, one without | `record` | Effort `high` for window 1, `unrecorded` for window 2 (differing values, so a first-only or constant read reds) |
| AC6 | both committed configs | `effort` × five stages × two files | every call `medium` |
| AC7 | `skills/sprint/SKILL.md` Steps 3, 5, 7 | read | `--effort` from `effort --stage`; omitted on `inherit`; resume reuses; event names `effort` |
| AC8 | `CHANGELOG.md` `## Unreleased` | read | names `stage_effort:`; without it dispatches as before |

| AC / NFR | How checked | Result |
|---|---|---|
| AC1 | "0240 AC1"; N1 (`print("medium")`) → `342 passed, 1 failed` | PASS |
| AC2 | "0240 AC2"; N2 (value check reduced to `level is None`) → `335 passed, 8 failed` (exit, stdout, all six stderr names) | PASS |
| AC3 | "0240 AC3"; N3 (`levels.get(stage, "medium")`) → `340 passed, 3 failed` | PASS |
| AC4 | "0240 AC4"; N4a (missing block exits 1) → `341 passed, 2 failed`; N4b (prints `medium`) → `342 passed, 1 failed`; N4c (stderr line suppressed) → `342 passed, 1 failed` | PASS |
| AC5 | "0240 AC5"; N5 (priced row's Effort constant `high`) → `342 passed, 1 failed` (window 2 `unrecorded`); N7 (dispatch `effort` never read) → `342 passed, 1 failed` (window 1 `high`) | PASS |
| AC6 | "0240 AC6"; N6a (`queue:` deleted from `skills/queue/templates/config.yml`) → `342 passed, 1 failed`; N6b (`retro:` deleted from `.tickets/config.yml`) → `342 passed, 1 failed` | PASS |
| AC7 | Read `skills/sprint/SKILL.md`: Step 3's dispatch block passes `--effort "$STAGE_EFFORT"` and the bullet after `--model` says it is what `effort --stage <stage> --config .tickets/config.yml` prints and "Where it prints `inherit` … **omit the flag**"; Step 7 resume passes "the `--effort` that session's `dispatch` event recorded (none where it reads `inherit`)"; Step 5: "every `dispatch` event carries the `model` it passed, and the `effort` it passed: the level, or `inherit`". Observation, not a gap: the code block itself shows the flag unconditionally, so the omission lives in the bullet beside it | PASS (reading) |
| AC8 | Read `CHANGELOG.md` `## Unreleased`: "New `stage_effort:` in `config.yml` … **A project whose `config.yml` has no `stage_effort:` block dispatches exactly as before**" | PASS (reading) |
| NFR Observability | N5/N7 red; `observability-conventions.md` *Structured Logs* — `effort` is a key on the JSON `dispatch` event | PASS, guarded |
| NFR Progressive delivery | N4a/N4b red; a config without the block keeps today's dispatch (`progressive-delivery-conventions.md` *Deploy Is Not Release*) | PASS, guarded |
| NFR Documentation | AC6 (both config comments present beside the key, read) and AC8 reading; `documentation-conventions.md` | PASS, comments unguarded (readings) |
| Privacy pass (new log field) | `effort` is a fixed enum value, no PII; no new egress (`data-privacy-conventions.md`) | PASS |
| Always-on (`CONVENTIONS_CORE.md`) | Fails loudly on a bad level/stage; no secrets; trailer present | PASS |

## Notes & decisions

- **2026-11-26 (queue) — captured on the user's request** during the 0149 model-tiering review, as a
  sibling of 0149 under 0128 rather than its child: a child would make 0149 a project and take its
  row, and two of its three questions are still open design work.
- **Routing: `develop`.** No surface and no open decision: the flag, its accepted values and the
  config shape are all read from the CLI and the existing `stage_budget_usd:` block.
- **Amend-first test applied:** no open ticket's outcome is "pin effort". 0149's is the decision this
  feeds; 0192's is pricing unpriced sessions. Minted.
- **One default chosen here, flagged as a guess for the user to overturn:** a missing block prints
  `inherit` rather than refusing (FR4). Refusing would stop every sprint in a project that has not
  re-scaffolded its `config.yml`, which `queue` Step 0 never overwrites; `inherit` keeps today's
  behaviour and still records the fact on the event.
- **2026-11-26 (queue): merged by outcome, at the user's direction.** The 2026-11-26 consolidation grouped the backlog by outcome so a whole outcome is worked in one ticket and its context is paid for once. Absorbed and withdrawn, each id burned and each item file kept as the record:
  - `0241` (Price Sonnet 5.5 and Haiku 5.5 turns in the harvest, Haiku at its long-prompt rate above 100K): FR8–FR12, AC9–AC16
  - `0164` (Record active and elapsed time and interruptions in the sprint ledger, and estimate them): FR13–FR18, AC17–AC21
  - `0149` (Audit sprint efficiency — suite-check dedup, per-agent overhead, and model tiering): FR19–FR21, no ACs (an unspecified slice)
  Each absorbed ticket's Problem is quoted verbatim above, and its FRs, ACs, NFR rows, QA plan, Out of scope and Notes are carried below with `*(was NNNN FRn)*` tags. **Bare FR and AC numbers inside the carried text were renumbered to this ticket's.** A reference to another ticket's criterion not written as `NNNN ACn` may have been renumbered too, and the withdrawn file holds the original. An unspecified slice sends this ticket to `design` when it is next; its open question is below.
- **2026-11-29 (queue) — restructured into siblings under 0128, at the person's direction.** The
  person's rule, verbatim: *"For 240, we will do all of the work for a parent ticket at once. If one
  of the children needs to be split, then it's just two different children under the same parent
  that reference each other. The sprint skill should be able to be between sprint and queue. It
  should be fairly easy to order them in a way that we preserve context, have the right pointers in
  place, and get everything done. Everything should happen within the same sprint anyway, so we
  should split the ticket and then just be intentional about where we put the pieces."* This ticket
  held four slices while being a child of 0128, which `./capture --split` refuses under the
  two-level cap (0243's notes, *Migration (FR27)*). **Converted, not withdrawn**: 0240 keeps its id
  and its S1 work (FR1–FR7, AC1–AC8, whose digests are unchanged), because 0149's notes cite *"0240
  (pin and log effort per dispatch)"* and that citation stays true. Its other three slices moved,
  verbatim apart from renumbering, to new siblings, each `relates:` to the others:
  - S3 (FR13–FR18, AC17–AC21, from 0164) → **0253**, as 0128's S13;
  - S2 (FR8–FR12, AC9–AC16, from 0241) → **0254**, as 0128's S14;
  - S4 (FR19–FR21 and the proposed AC22–AC24, from 0149, unspecified) → **0255**, as 0128's S15, at
    `next: design`.
  **The withdrawn 0241, 0164 and 0149 still say `--into 0240`; follow that pointer here, then to the
  sibling above.** Order chosen for context: this ticket and 0253 both change `record`'s window table
  and sprint Step 5's ledger prose, so they run adjacent; 0254 is the harvest's `RATES`, a separate
  file; 0255 decides on the figures the first three make measurable, so it goes last. 0128 became a
  ranked epic to hold them (its *Notes & decisions*).
- **2026-11-30 (develop, token 3e4e, sprint run-20261130T062412Z) — built** in `5457ed0` (`effort`
  mode, `Effort` column, both configs, tests) and `09f5b69` (sprint Step 3/5/7 prose, CHANGELOG,
  template block moved).
  - **Taken by explicit id over a higher row.** After 0252's hand-off `./next develop` offered
    0256 (rank above 0240). The dispatch named this gate as 0252 + 0240, and 0256 was not in it, so
    0240 was taken as dispatched.
  - **`Effort` is the LAST window-table column**, so every existing substring guard on the
    `| <sid> | <stage> | … | USD |` rows and the total/average rows (0041 AC16) still holds; total
    and average get an empty `Effort` cell. Effort is keyed by the dispatch event's `session_id`,
    the same key `sessions_of` builds windows from (0173), and an empty or non-string `effort` reads
    `unrecorded`. Older `LEDGER.md` blocks keep their five-column header; nothing parses them.
  - **The template's block sits ABOVE `stage_budget_usd:`, not below it.** Placed below, the
    `sprint.test.sh` AC26 guard (an awk that treats every `#` line after `stage_budget_usd:` as
    inside that block) read the digits in the new comment ("0240") as a shipped cap figure, and
    went red on a correct config. Moving the block kept the guard unchanged. In `.tickets/config.yml`
    it follows the budget block's TAIL SCALING comment, which no guard reads that way.
  - **The repo config's comment cites the host's `effortLevel: medium`** as the ticket's Problem
    recorded it (read 2026-11-26); not re-read this session (a cloud host, not the recording one).
  - **Mutations, each run once against the committed files** (`tests/sprint-ledger.test.sh`,
    control 343/0, all run):

    | Mutation | AC | Result |
    |---|---|---|
    | `effort` prints constant `medium` | AC1 | red (1) |
    | value check reduced to "key present" | AC2 | red (8) |
    | a missing stage defaults to `medium` | AC3 | red (3) |
    | missing block refuses | AC4 | red (2) |
    | missing block prints `medium` | AC4 | red (1) |
    | `Effort` column read as constant `high` | AC5 | red (1) |
    | `queue:` line deleted from the template | AC6 | red (1) |
    | `retro:` line deleted from `.tickets/config.yml` | AC6 | red (1) |

    AC2's "nothing on stdout" half was already green before the build (the unknown mode printed
    nothing), so it only bites with the value check removed.
  - **AC7/AC8 (readings):** Step 3's dispatch block passes `--effort "$STAGE_EFFORT"`, and the bullet
    after `--model` says it comes from `effort --stage` and the flag is omitted on `inherit`; Step 7's
    resume passes the `--effort` the session's `dispatch` event recorded; Step 5's
    `scope_confirmed`/`dispatch` paragraph says every `dispatch` event carries `effort`, the level or
    `inherit`. `CHANGELOG.md` `## Unreleased` names `stage_effort:` and says a project without it
    dispatches exactly as before.
