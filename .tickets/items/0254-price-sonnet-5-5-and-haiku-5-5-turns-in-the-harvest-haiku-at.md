---
id: "0254"
title: Price Sonnet 5.5 and Haiku 5.5 turns in the harvest, Haiku at its long-prompt rate above 100K
type: chore
next:
status: done
qa_level: unit
close_by: verify
size: s
created: 2026-11-29
source: user
parent: "0128"
blocked_by: []
relates: ["0240", "0253", "0255", "0241", "0192", "0128"]
expects:
  - tools/harvest-usage.sh
  - tests/sprint-ledger.test.sh
  - CHANGELOG.md
claimed_by:
claimed_at:
touches:
ac_digest: AC1=3ef7c4c6 AC2=8ff1e927 AC3=60b0ad48 AC4=8979cc20 AC5=b9e25f17 AC6=ccdf04b8 AC7=4d63b2be AC8=42dfe7b5
closed: 2026-12-02
---

## Problem

**Siblings under 0128, in its `## Progress` order:** 0240 (effort), 0253 (active and elapsed time), 0254 (Sonnet 5.5 and Haiku 5.5 pricing), 0255 (the overhead decision). The outcome they share, from 0240's Problem: every sprint's cost is priced for every model it ran on, attributed to effort and to real working time, and estimated from that record, and its avoidable per-session overhead is decided.

`RATES` in `tools/harvest-usage.sh` (as at `4cff5b5`) lists `claude-opus-5-5`, `claude-opus-5`, three
Opus 4.x, `claude-sonnet-5`, `claude-sonnet-4-6` and `claude-haiku-4-5`. It has no `claude-sonnet-5-5`
and no `claude-haiku-5-5`, so every turn on either is an **unpriced** turn. That is the failure the
comment above `RATES` already cites: run-20260913T034946Z recorded USD 0.00 for two real sessions on
an unlisted model.

The 2026-11-26 model-tiering review (0149) needs those two models priced before any trial of them can
be scored. Any trial run today reads as unpriced in the harvest and the ledger.

Haiku 5.5 cannot be one `RATES` row as it stands. The claude-api skill's model table (cached
2026-11-03) and `shared/models.md` price it at **USD 0.10 / 0.50 per MTok when the prompt is 100K
tokens or fewer and 0.50 / 2.50 above that**. A stage session's context averages above 100K
(`MEASUREMENT.md`, 106,139 per turn), so pricing every turn at the short rate would understate it by
about 5x on exactly the sessions a trial would run. The same sources give Sonnet 5.5 as USD 2.00 /
10.00 with cache reads at 0.10. Neither source states Haiku 5.5's cache-read or cache-write rate.


## Functional requirements

- **FR1** *(was 0241 FR1)* — `RATES` gains `claude-sonnet-5-5` at input 2.00, output 10.00, cache read 0.10, with
  the source and the date it was read cited in the comment above `RATES`.
- **FR2** *(was 0241 FR2)* — A `claude-haiku-5-5` turn is priced by its **prompt size**, meaning input + cache read +
  cache creation tokens. A prompt of 100,000 tokens or fewer is priced at 0.10 / 0.50; above that,
  0.50 / 2.50.
- **FR3** *(was 0241 FR3)* — Haiku 5.5's cache-read rate for each tier comes from Anthropic's published pricing page,
  the Pricing row of the claude-api skill's `shared/live-sources.md`, cited in the comment with the
  date it was read. **A figure the page does not publish is not invented.** If the tier boundary or a
  cache rate cannot be read, `develop` hands the ticket off as `waiting`, saying which figure is
  missing.
- **FR4** *(was 0241 FR4)* — The harvest's `RATES per million:` header, derived from `RATES` since 0192 FR7, names
  `claude-sonnet-5-5` and both Haiku 5.5 tiers.
- **FR5** *(was 0241 FR5)* — `CHANGELOG.md` `## Unreleased` gains one entry naming the two newly priced models.

## Non-functional requirements

| Dimension | Requirement for this item | How it would red | Convention |
|---|---|---|---|
| Observability | A Sonnet 5.5 or Haiku 5.5 session is priced in the harvest and the ledger, not reported as unpriced or USD 0.00 | AC1–AC3: delete the entry and each fixture prints `UNPRICED` | `observability-conventions.md` |
| Documentation | Every new figure's source and read date sit in the comment above `RATES`; the CHANGELOG names the models | AC7 and AC8 are readings | `documentation-conventions.md` |

## Acceptance criteria

- [x] AC1 — *(was 0241 AC1)* Given a fixture session of one `claude-sonnet-5-5` turn with 1,000,000 each of input,
  output and cache-read tokens and no cache writes, when the harvest prices it, then its total is USD
  12.10. Red: remove the `RATES` entry, or set cache read to 0.20. (`tests/sprint-ledger.test.sh`)
- [x] AC2 — *(was 0241 AC2)* Given a `claude-haiku-5-5` turn of 50,000 input and 10,000 output tokens with no cache, when
  it is priced, then the total is USD 0.0100. Red: price every Haiku 5.5 turn at the long rate.
  (`tests/sprint-ledger.test.sh`)
- [x] AC3 — *(was 0241 AC3)* Given a `claude-haiku-5-5` turn of 150,000 input and 10,000 output tokens with no cache, when
  it is priced, then the total is USD 0.1000. Red: price every Haiku 5.5 turn at the short rate.
  (`tests/sprint-ledger.test.sh`)
- [x] AC4 — *(was 0241 AC4)* Given two `claude-haiku-5-5` turns with no cache and 0 output, one with a prompt of exactly
  100,000 input tokens and one with 100,001, when each is priced, then the first is USD 0.0100 and the
  second is USD 0.0500005. Red: change the boundary comparison from "or fewer" to "fewer".
  (`tests/sprint-ledger.test.sh`)
- [x] AC5 — *(was 0241 AC5)* Given a `claude-haiku-5-5` turn of 1,000 input tokens and 120,000 cache-read tokens, when it
  is priced, then it is priced at the long tier. Red: compute the tier from `input_tokens` alone.
  (`tests/sprint-ledger.test.sh`)
- [x] AC6 — *(was 0241 AC6)* Given AC2's fixture under the id `claude-haiku-5-5-20261001`, when it is priced, then the
  total equals AC2's. Red: look the tiered model up by its exact id only.
  (`tests/sprint-ledger.test.sh`)
- [x] AC7 — *(was 0241 AC7)* Given an all-priced fixture store, when the harvest prints its `RATES per million:` line,
  then the line names `claude-sonnet-5-5` and both `claude-haiku-5-5` tiers. Red: drop the tier from
  the header derivation. (`tests/sprint-ledger.test.sh`)
- [x] AC8 — *(was 0241 AC8)* Given `tools/harvest-usage.sh` and `CHANGELOG.md`, when the comment above `RATES` and
  `## Unreleased` are read, then every new figure has a source and a read date, and one entry names
  both models. A reading. Red: any figure without a source.

## QA plan

- **Why that level:** pricing is a pure function over fixture transcripts; 0192's AC6–AC17 already
  build such fixtures in `tests/sprint-ledger.test.sh`.
- **Specific checks:** AC1–AC7 there, applying each AC's named mutation once. AC8 is read from the files.


## Out of scope

- Running any model trial. That is 0149's follow-on (now 0255's to decide), gated on this ticket and on 0240.
- Re-pricing models already in `RATES`, or `tools/cost-by-category.sh`, beyond whatever it inherits
  from `RATES`. `develop` confirms on claim which of the two it is.
- Tiered pricing for any other model. None of the others publishes a tier.


## QA evidence  *(written by `verify`, never by `queue` or `develop`)*

**2026-12-02 — verify, token 3d2d, at `8439a377` (code at `24386dfd`). PASS.**

Conventions: ../ai-building-conventions

- Level `unit` (frontmatter; the QA plan agrees). Command, as configured in `.tickets/config.yml`
  `commands.unit_by_file` (batch-safe form of `commands.unit`), run verbatim:
  `for t in tests/*.test.sh; do "$t" || true; done` — 52 files, every tally `0 failed`, no
  `ABORTED`; `tests/sprint-ledger.test.sh`: `372 passed, 0 failed`. No lint/typecheck configured.
- `git status --porcelain` at Step 2 and after the last check: empty. Dirty set empty, so the
  intersection with the evidence set is empty: not advisory.
- `./next --ac-digest 0254 --check`: `0254: ac_digest matches`.
- Copy executed: the repo copy of `tools/harvest-usage.sh`, which `tests/sprint-ledger.test.sh` runs.
- Evidence set: `tools/harvest-usage.sh`, `tests/sprint-ledger.test.sh`, `CHANGELOG.md`.

**Clause table and mutations.** Every mutation applied to committed `tools/harvest-usage.sh`
(non-empty diff confirmed each time), `tests/sprint-ledger.test.sh` run, restored with
`git checkout -- tools/harvest-usage.sh`; control after the sweep `372 passed, 0 failed`,
`git diff --quiet` 0. Tallies pasted from the runs.

| AC | Clause (Given / predicate / object) | Guard | Mutation run → result |
|---|---|---|---|
| AC1 | one `claude-sonnet-5-5` turn, 1M each input/output/cache read, no cache writes / priced / total USD 12.10 | `0254 AC1` (TOTAL row, fixture writes `cache_creation_input_tokens:0`) | remove the entry → `369 passed, 3 failed`, AC1 `counted unpriced`; cache read 0.20 → `369 passed, 3 failed`, AC1 got `12.20` |
| AC2 | `claude-haiku-5-5`, 50,000 in / 10,000 out, no cache / priced / USD 0.0100 | `0254 AC2` | every turn at long rate → `369 passed, 3 failed`, AC2 got `0.0500` |
| AC3 | 150,000 in / 10,000 out, no cache / priced / USD 0.1000 | `0254 AC3` | every turn at short rate → `369 passed, 3 failed`, AC3 got `0.0200` |
| AC4 | exactly 100,000 vs 100,001 input, no cache, 0 output / each priced / 0.0100 and 0.0500005 | `0254 AC4` (`cost_of()` lifted by AST, 7 places) | `<=` → `<` → `371 passed, 1 failed`, 100,000 got `0.0500000` |
| AC5 | 1,000 in + 120,000 cache read / priced / long tier | `0254 AC5` (0.0065 long vs 0.0013 short) | tier from `input_tokens` alone → `371 passed, 1 failed`, got `0.0013` |
| AC6 | AC2's fixture under `claude-haiku-5-5-20261001` / priced / equals AC2's | `0254 AC6` | exact-id lookup only → `369 passed, 3 failed`, AC6 `counted unpriced` (0192 AC6/AC7 also red) |
| AC7 | all-priced store / header printed / names `claude-sonnet-5-5` and both Haiku 5.5 tiers | `0254 AC7` (three substrings), `0186 AC3` golden | header keeps first tier only → `370 passed, 2 failed`, AC7 lacks the `above 100000` clause; sonnet entry removed → AC7 lacks the sonnet clause |
| AC8 | comment above `RATES`, `## Unreleased` / read / every new figure sourced and dated; one entry names both models | reading | Read: comment cites Anthropic's pricing page via `shared/live-sources.md`, read 2026-12-02, for Sonnet 5.5 and both Haiku 5.5 tiers incl. cache-hit rates; `CHANGELOG.md` `## Unreleased` carries one entry naming `claude-sonnet-5-5` and `claude-haiku-5-5` |

| NFR | Check | Result |
|---|---|---|
| Observability | AC1 entry-removal mutation turns the fixture `UNPRICED` and reds | holds, guarded |
| Documentation | AC8 reading | holds; a reading, unguarded by design |

- **Published gap, not a fail:** FR2 counts cache *creation* tokens in the prompt; mutating
  `cost_of()` to drop them from the tier computation stays green (`372 passed, 0 failed`). No AC
  names cache writes (AC5 names cache read only), so no AC is unverified; the FR2 clause is
  unguarded.
- Always-on pass (`CONVENTIONS_CORE.md`): rates live in the one `RATES` table and the header is
  derived from it; no new egress, log field or credential. The CHANGELOG note was written by
  `develop` and is the note; closed without `--note`.

## Notes & decisions

- **2026-11-29 (queue) — split out of 0240, at the person's direction.** The person's rule, verbatim (2026-11-29): *"For 240, we will do all of the work for a parent ticket at once. If one of the children needs to be split, then it's just two different children under the same parent that reference each other. The sprint skill should be able to be between sprint and queue. It should be fairly easy to order them in a way that we preserve context, have the right pointers in place, and get everything done. Everything should happen within the same sprint anyway, so we should split the ticket and then just be intentional about where we put the pieces."* This was 0240's S2, FR8–FR12 and AC9–AC16, which 0240 had absorbed from 0241; its text is carried verbatim, with this ticket's FR and AC numbers renumbered from 0240's (the `was NNNN` tags still give the original ticket's numbers). It is a sibling of 0240 under 0128, not a grandchild, and `relates:` names the other siblings. 0240's *Notes & decisions* records the mapping and why 0128's Progress orders the siblings as it does.
- **`blocked_by:` cleared.** 0241 was blocked on 0192, which is `done`.
- **Routing: `develop`**, as 0241 was: no decision is open.

### Build notes — 2026-12-02 (develop, token fe08, commit ed9575cd)

- **FR3's figures were all published; the `waiting` branch was not taken.** Fetched the Pricing row
  of the claude-api skill's `shared/live-sources.md` (`platform.claude.com/docs/en/about-claude/pricing.md`)
  on 2026-12-02. Model pricing table, columns base input / 5m write / 1h write / cache hit / output:
  Sonnet 5.5 `2 / 2.50 / 4 / 0.10 / 10`; Haiku 5.5 up to 100,000 `0.10 / 0.125 / 0.20 / 0.01 / 0.50`;
  over 100,000 `0.50 / 0.625 / 1 / 0.05 / 2.50`. So writes are 1.25x and 2x input on both, matching
  the existing global multipliers. Its "Long context pricing" section says the prompt length "counts
  all of its input tokens, including cache reads and cache writes", each request priced on its own,
  which is what FR2 says. The comment above `RATES` cites the page and the read date.
- **Shape.** One table still: a `RATES` value is either flat `(in, out, read)` or a tuple of tiers
  `(ceiling, in, out, read)`, ceiling inclusive and `None` on the last. `tiers_of()` normalises;
  `cost_of()` picks the first tier whose ceiling holds the prompt; `rate_label()` writes the header,
  one clause per tier (`... up to 100000 prompt tokens`, `... above 100000 prompt tokens`). That
  keeps 0192 AC8's key-in-header guard meaningful for the new keys without touching it. The prompt
  counts cache writes as `max(cache_creation_input_tokens, 5m + 1h split)`, so a transcript carrying
  only one of the two forms still counts its writes.
- **Out of scope confirmed:** `tools/cost-by-category.sh` keeps its own `RATES` copy (its header
  explains the deliberate duplication) and inherits nothing, so it still does not price either model.
  The CHANGELOG entry says so.
- **0186 AC3's golden `RATES` line was falsified by design and re-captured**: its own comment says
  that line is derived from the table (0192 re-captured it the same way). Every other golden line unchanged.
- **AC4 is read from `cost_of()` itself**, lifted out of the script's heredoc by its syntax tree
  (imports, UPPER-CASE constants, functions), because no printed column carries 7 places. AC1–AC3,
  AC5, AC6 are read from the TOTAL row of a one-turn harvest (USD/TURN, 4 places), so they exercise
  the whole pipeline. AC5's short-tier wrong answer is 0.0013 against 0.0065.
- **Mutation sweep, RUN** (each applied to committed `tools/harvest-usage.sh`, restored with
  `git checkout`, transient), reds by AC:
  | mutation (the AC's named red) | reds |
  |---|---|
  | AC1: remove the sonnet-5-5 entry | 0254 AC1, AC7; 0186 AC3 |
  | AC1: sonnet-5-5 cache read 0.20 | 0254 AC1, AC7; 0186 AC3 |
  | AC2: every Haiku 5.5 turn at the long rate | 0254 AC2, AC4, AC6, AC7; 0186 AC3 |
  | AC3: every Haiku 5.5 turn at the short rate | 0254 AC3, AC4, AC5, AC7; 0186 AC3 |
  | AC4: `<=` to `<` at the boundary | 0254 AC4 only |
  | AC5: tier from `input_tokens` alone | 0254 AC5 only |
  | AC6: exact-id lookup only | 0254 AC6; 0192 AC6 |
  | AC7: header drops the second tier | 0254 AC7; 0186 AC3 |
- AC8 is a reading: the comment above `RATES` and the `## Unreleased` entry.
- **Whole suite at `ed9575cd`, RUN:** 52 files, 4163 passed, 0 failed, `git status` clean but for
  this item. A comment-placement follow-up (`git log -1 -- tools/harvest-usage.sh`, no code moved
  but the `rate_label` def) re-ran `measurement`, `sprint-ledger` and `sprint`, the three files
  that drive the harvest: 143 / 372 / 386 passed, 0 failed.

### Carried from 0241 (via 0240)

- **2026-11-26 (queue): captured at the user's request** during the 0149 model-tiering review. It is
  a sibling of 0149 under 0128 for the same reason 0240 is.
- **`blocked_by: 0192`.** 0192 is at `next: verify` and its evidence rests on this same file's
  `RATES` and `cost_of`. Building here first would change the code under a verdict that hasn't been
  given yet (`CONCURRENCY.md`, *The working tree is shared too*, the stricter rule for a row held at
  verify).
- **Routed to `develop`.** No decision is open. The rates are published figures, and FR3 names the
  one gap and what to do if it stays a gap.
- **Amend-first test.** 0192's outcome was pricing what was unpriced as at 2026-10-08, and it is
  built and awaiting verify. Amending a ticket at verify would invalidate its evidence, so this is a
  new ticket.
- **For whoever runs the trial:** Haiku 5.5's tokenizer counts the same text as about 30% more tokens
  (claude-api `shared/models.md`). Compare sessions in dollars, not tokens.

