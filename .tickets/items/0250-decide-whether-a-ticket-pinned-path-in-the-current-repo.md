---
id: "0250"
title: decide whether a ticket-pinned path in the current repo stands in for `prototype.root` at level 3
type: chore
next:
status: done
qa_level: verify
close_by: verify
size: s
created: 2026-11-29
source: split
parent: "0238"
blocked_by: []
relates: []
expects:
  - skills/prototype/SKILL.md
  - CHANGELOG.md
claimed_by:
claimed_at:
touches:
ac_digest: AC1=7e6d5f24 AC2=cb8c7548 AC3=20e5bd2f AC4=4187e15c AC5=e53c2814 AC6=9af008aa AC7=484d4d17
closed: 2026-12-26
---

## Outcome

Slice S1 of 0238. The outcome, the problem and the NFRs belong to the outcome: [items/0238-decide-whether-a-pinned-path-stands-in-for-prototype-root.md](0238-decide-whether-a-pinned-path-stands-in-for-prototype-root.md).

## Functional requirements

The slice builds the outcome's FR1 (0238) in `skills/prototype/SKILL.md`, as the decision below lays out.

- FR1 — **The pinned case is a named row, not a stop.** The configuration table gains a row for level 3
  when no `prototype:` block is configured, the base product is the repo the session runs in, and an AC
  or `expects` of the ticket pins an existing file: it works, in place on that file. The existing
  `Level 3 | prototype | stop` row keeps its stop for every other case.
- FR2 — **Each key the level-3 steps read has a stated stand-in or a stated stop, for the pinned case:**
  - `prototype.root` → the repo root; the build edits the pinned file where it is, not a copy in
    `prototypes/[slug]/`.
  - `prototype.routes_file`, `prototype.launcher_file` → not read: an existing file is already reached by
    the product's own navigation, so steps c and d are skipped.
  - `prototype.component_catalog`, `prototype.mock_data_import` → not read: the components and data
    source are the ones the pinned file and its repo already use; the design system is still read per
    *Design system*.
  - `prototype.build_command` → `.tickets/config.yml`'s `commands.typecheck`, else `commands.unit`, run as
    configured; both empty is a stop naming `prototype.build_command`.
  - `prototype.serve_url` → not invented. The report quotes the serve command the project itself declares
    (its `CLAUDE.md` or README) with where it was read; none declared, the report says so and names
    `prototype.serve_url` as the key that would supply it. This alone is not a stop.
- FR3 — **A pinned path that does not exist yet stops**, naming `prototype.root` and
  `prototype.routes_file`: a new screen has nothing that reaches it, so a route would be invented.
- FR4 — **The report says the real file changed.** A pinned level-3 build reports the pinned path and the
  branch it was changed on, since it is product code rather than a prototype directory.
- FR5 — **A configured `prototype:` block is untouched**: with one present, level 3 runs steps a–e as now,
  and the existing *A path the ticket pins wins over this default* line still governs where it builds.
  Figma export still needs `prototype.figma`.

## Acceptance criteria

- [x] AC1 — Given `skills/prototype/SKILL.md`'s configuration table, when it is read for level 3 with no `prototype:` block, a base product that is the current repo and a ticket pinning an existing file, then a row says it works in place on that file, and the existing stop row still covers every other level-3 case.
- [x] AC2 — Given the level-3 section, when it is read for the pinned case, then each of `root`, `routes_file`, `launcher_file`, `component_catalog`, `mock_data_import`, `build_command` and `serve_url` has the stand-in or stop FR2 states, and no step reads a key FR2 says is not read.
- [x] AC3 — Given a ticket pinning a path that does not exist, when level 3 runs with no `prototype:` block, then the skill stops and names `prototype.root` and `prototype.routes_file`.
- [x] AC4 — Given a pinned level-3 build, when it is reported, then the report names the pinned path and branch, and quotes a serve command only with the file it was read from, never an invented URL.
- [x] AC5 — Given a project with a `prototype:` block configured, when level 3 runs, then steps a–e and the Figma stop read as before this change: the diff of `skills/prototype/SKILL.md` touches no line of steps a–e except to scope them to the configured case.
- [x] AC6 — Given the configuration table and the level-3 section, when both are read, then they give the same answer for the pinned case and name it explicitly (0238 FR1).
- [x] AC7 — Given `CHANGELOG.md`, when the change lands, then `## Unreleased` carries one line saying level 3 now builds in place on a ticket-pinned file in the current repo without a `prototype:` block.

## Notes & decisions

- Split from 0238 on 2026-11-29 (`./capture --split`). Its notes and QA evidence from before the split stay in the outcome.
- **2026-12-13 (design 4a72) — decided: yes, a ticket-pinned existing file in the current repo stands in
  for `prototype.root`, and every other level-3 key is either not needed or comes from a declared
  source.** The question answered is 0238's *Open design question* (it sits in the outcome, not in this
  slice). The skill's own rule is *Never substitute a guess for a missing key*; in the pinned case nothing
  is guessed. The root is the repo the session is in, the file is named by the ticket, the stack is that
  repo's (`skills/prototype/SKILL.md:93`), and a build check already exists in `commands`. Of the seven
  keys steps a–e read, four (`routes_file`, `launcher_file`, `component_catalog`, `mock_data_import`)
  exist to wire a *new* component into a separate prototype workspace. An existing screen needs none of
  them. Demanding them would force invented values, which is the opposite of what the stop is for.
  - **Rejected — keep the stop, with a message naming the minimal block.** It would cost every consuming
    project a config edit to restate what the ticket and the repo already say. The evidence case shows the
    stop does not hold anyway: AetherWorks 0027 went around it on a throwaway branch (0238 *Problem*,
    as recorded; that repo is not visible from here, so this was not re-verified).
  - **Rejected — the pin stands in for `root` only, and the other keys stay required.** For an existing
    file, routes and launcher have no true value to supply, so this is the stop in another form.
  - **Trade-off accepted:** a pinned level-3 build changes product code in place, not an isolated
    `prototypes/` copy. It lives only on the branch it was made on. FR4 makes the report say so, so
    nobody mistakes it for a throwaway prototype.
  - **What would flip it:** a pinned file that does not exist yet (FR3 keeps the stop), or a `products`
    entry naming another repo as the base product (then the current repo is not the base product, so the
    case does not apply).
  - **Re-verified 2026-12-13 in the checkout, and identical in the installed 0.9.61 copy (`diff -q`):**
    the stop row is `skills/prototype/SKILL.md:33`. The pinned-path rule covers levels 1–2 only
    (`:181-184`). Steps a–e read `component_catalog`, `mock_data_import`, `routes_file`,
    `launcher_file`, `build_command` and `serve_url` (`:253-281`). `skills/queue/templates/config.yml:150-155`
    declares `commands.unit|integration|e2e|lint|typecheck`, with no build or serve key, which is why
    FR2 maps `build_command` onto typecheck/unit and does not map `serve_url` onto anything.
  - **Criteria accounting:** the outcome's FR1 is confirmed and specified by FR1 here (AC1, AC6).
    FR2–FR5 and AC2–AC5, AC7 are added. No existing AC is changed, because none existed.
  - **`qa_level: verify`, `close_by: verify` re-read and kept:** the deliverable is prose in a skill file,
    and it is checked by reading. Per this repo's `CLAUDE.md` (*No new guard greps prose*), no test guards
    it.

### Sibling consequences — 2026-12-13, design 4a72

- **0238** (the outcome; observed open, unheld, `status: active`). Its `## Open design question` must be
  deleted, because this slice answers it (above). Its FR1 stays as written, and this item's FR1–FR5 and
  AC1–AC7 build it. **Why:** the design step deletes the question once it is answered, but the question
  lives in the outcome file, which this pass does not hold.
  - **resolved 2026-12-13 queue ac8a: (a), `130cc974`** — re-read 0238 against the source: its `## Open design question` asked exactly the question decided above, and no other open ticket's FRs or ACs read it. Deleted under `./claim 0238` (`5b1add27`), with a dated line in 0238's *Notes & decisions*.

- **2026-12-13 (queue ac8a) — re-specified, routed `next: develop`.** The one sibling consequence is resolved (above); no decision is left open and no person needs to see a surface, so it goes to develop. ACs unchanged, so the `ac_digest:` stamp stands. Filled `size: s` (one prose edit to one skill file plus a CHANGELOG line) and `expects:` (`skills/prototype/SKILL.md`, `CHANGELOG.md`), both left empty by the split.

### Build notes — 2026-12-26, develop bf8e

- Built in `48fcc87a` and `a3cd0087`. The new section is `skills/prototype/SKILL.md`, *Level 3 on a pinned
  file*; the configuration table, the three-levels list, Step 5's opening, Step 9 and *Handoff* point at it or
  agree with it. Steps a–e are untouched: only the paragraph above them is scoped (AC5).
- The table row also names the build-command stop, so it cannot promise "works" where the section stops (AC6).
- **Not in FR2, follows from it:** the field reference doc goes to `prototypes/[slug]/field-reference.md` from
  the repo root, because `prototype.root` stands for the repo root. Only the component is never copied there.
- **A third file changed:** `skills/prototype/SKILL.md` was 5 bytes under its size bound before this ticket, so
  `tests/skill-size.test.sh` carries a re-argued reason and argued-at size (32951). It went red on the edit and
  green after (run).
- `tests/citations.test.sh` went red once on the words "own rule: *Level 3 on a pinned file*": `rule:` before an
  italic is its anchor for a `references/CONCURRENCY.md` citation. The sentence was reworded, not the guard.
- No guard was added for the prose, per this repo's `CLAUDE.md`. AC1–AC7 are left for verify to read.
- Whole suite at `a3cd0087`, clean tree, `tools/run-suite`: 58 files, 0 red, 5872 cases passed (run).

## QA evidence

Verify c6c0, 2026-12-26, at `2ce2b814` (the claim, no product change since `a3cd0087`). **PASS.**

Conventions: `../ai-building-conventions` (from `.tickets/config.yml` `conventions.path`)

Commands run: `.tickets/next --ac-digest 0250 --check` → `0250: ac_digest matches`; `tools/run-suite`
(`commands.unit_by_file`) → `58 files, 0 red, 5872 cases passed`. `lint` and `typecheck` are empty in
`config.yml`. The item has no QA plan naming an assertion, so this pass wrote a scratch script (not committed): it
looks for each clause's phrase inside the region the AC names (the table, the level-3 section, Step 9), at
`HEAD`, at the pre-build `cdc04470`, and with that phrase deleted from that region. All 24 clause rows were
green at `HEAD`, and red at both `cdc04470` and the deletion. The two sections were also read in full: a phrase
being present is not proof it says the right thing.

| AC | Clauses checked | How | Result |
|---|---|---|---|
| AC1 | no `prototype` block; base product is the current repo; ticket pins an existing file; works in place on that file; stop row covers every other case | clause script over the configuration table in `skills/prototype/SKILL.md`, and read | pass |
| AC2 | a stand-in or stop for each of the seven keys; steps a–e, which read them, are replaced in the pinned case | clause script; the keys steps a–e read were extracted and all seven are answered in *Level 3 on a pinned file*; the other step reading `serve_url` (Step 7, level 3) is behind the `prototype.figma` stop | pass |
| AC3 | a pinned path that does not exist stops, naming `prototype.root` and `prototype.routes_file` | clause script, and read against the table's "every other case" stop row | pass |
| AC4 | pinned path and branch reported; serve command only with its source file; never an invented URL | clause script over the section and Step 9, and read | pass |
| AC5 | steps a–e and the Figma stop unchanged | text from step a through the closing "Tell the user" line compared `cdc04470` to `HEAD`: byte-identical (an edited step d compares unequal); the Figma table row and Step 7 identical; only the paragraph above step a is scoped | pass |
| AC6 | table and section give the same answer and name the case | the three conditions, the in-place edit and the build-command stop checked in both, and read; the three-levels list and Step 5's opening agree | pass |
| AC7 | one line under `## Unreleased` | one matching line in `CHANGELOG.md`, absent at `cdc04470` | pass |
| NFRs | none declared here or in 0238 | always-on rules in `../ai-building-conventions/CONVENTIONS_CORE.md` read against the diff: no secret, log, egress or auth change | nothing owed |

- **Unguarded, by this repo's rule:** no committed test covers AC1–AC7 (`CLAUDE.md`, *No new guard greps prose*).
- `tests/skill-size.test.sh`, the third file changed: with its argued-at size put back to 25361 it reds; restored,
  47 passed, 0 failed. The recorded 32951 is the file's real size.
- **Not advisory:** `git status --porcelain` was empty before the first command and after the last.
- Copy checked: the repo's `skills/prototype/SKILL.md`. The installed 0.9.68 does not carry this change until a release.
