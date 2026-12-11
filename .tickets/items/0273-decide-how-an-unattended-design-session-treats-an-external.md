---
id: "0273"
title: Decide how an unattended design session treats an external fact it cannot check
type: feature
next: develop
status: in-progress
qa_level: verify
close_by: verify
qa_manual:
size: s
created: 2026-12-09
source: agent (consuming project, via retro)
parent:
blocked_by: []
relates: []
expects:
  - skills/design/SKILL.md
  - CHANGELOG.md
claimed_by: "ea05"
claimed_at: 2026-12-11T06:32:09Z
touches:
  - skills/design/SKILL.md
  - CHANGELOG.md
slice:
ac_digest: AC1=bfc83c8b AC2=13f9f8f8 AC3=cc52420b AC4=3e8d7b3d
---

## Problem

Design 0072 in a consuming project, 2026-12-02, from the retro hand-off `.tickets/runs/retro-to-queue-2026-12-09.md` in Traitors-and-Allies (sprint run-20261202T013757Z) (U9):

> A design question turning on iOS/Android notification behaviour and store fees could not
> re-check them: WebSearch is refused in an unattended `claude -p` stage. The brief marked those
> facts as model knowledge only. Either sprint grants WebSearch to design stages, or design names
> how an unverifiable external fact is presented. The retro landed nothing for this; it is one
> decision.

## Functional requirements

- FR1 — `skills/design/SKILL.md` Step 2, item 4 (the evidence the ticket rests on), states: a fact the
  answer turns on that lives outside the repository and can change without it — platform behaviour,
  a vendor's price or fee, a store or API policy, a library's current interface — is checked with a
  tool the session has. One it cannot check is **unverified**, and is never cited as settled.
- FR2 — The same file states the one marker form for an unverified fact, once, one line per fact:
  `unverified — <fact> — model knowledge, not checked <YYYY-MM-DD>; <changes the answer | does not
  change the answer, because <reason>>`. The date is the pass's own.
- FR3 — Step 3 sorts an unverified fact by whether the recommendation turns on it (would a different
  value change the choice?):
  - **It turns on it** — it is a fact the session does not have (the existing Step 3 *Say what it
    depends on* and Step 6 refusal). Attended: ask, recommendation and question in one message, as
    Step 3 already says. Unattended: the decision-brief path Step 3 already lays out — no *Notes &
    decisions* answer, no FRs, ACs or `ac_digest` — with each such fact listed under `### What to do`
    as a check for the person, in the FR2 form plus where it would be checked; release with
    `./handoff <id> <token> design waiting`; verdict `blocked`.
  - **It does not turn on it** — the decision is recorded as normal, and the fact is listed in
    *Notes & decisions* in the FR2 form, with its reason. It blocks nothing.
- FR4 — `sprint`'s dispatch tool set is not changed by this item: no stage gains `WebSearch` or
  `WebFetch`. `CHANGELOG.md` `## Unreleased` carries one note for the FR1–FR3 behaviour. No test is
  added that greps the new prose (`CLAUDE.md`, *Tests*).

## Acceptance criteria

- [ ] AC1 — Given `skills/design/SKILL.md` after the change, when a reviewer reads Step 2 item 4, then
  it defines an external fact as FR1 does, directs checking one with a tool the session has, and
  states the FR2 marker form once, dated. Red: no marker form, a marker with no date, or an unchecked
  external fact permitted as settled.
- [ ] AC2 — Given an unattended pass whose recommendation would change if an unverified external fact
  differed, when a reviewer follows Step 3, then the pass writes the `## Waiting on` brief with each
  such fact under `### What to do` in the FR2 form, records no decision (no *Notes & decisions*
  answer, FRs, ACs or `ac_digest`), and releases `design waiting` with verdict `blocked`. Red: the
  skill lets FRs or ACs be recorded while such a fact is unchecked.
- [ ] AC3 — Given a pass with an unverified external fact the recommendation does not turn on, when a
  reviewer follows Step 3, then the decision is recorded and the fact appears in *Notes & decisions*
  in the FR2 form with its reason. Red: the skill lets the fact go unlisted, or sends the row to
  `waiting` for it.
- [ ] AC4 — Given the change, when `git diff` over its commits is read, then `skills/sprint/SKILL.md`
  and `.claude/settings.json` are untouched, `CHANGELOG.md` `## Unreleased` holds the FR4 note, no new
  test greps the added prose, and `for t in tests/*.test.sh; do "$t" || exit 1; done` is green. Red:
  either file changed, the note missing, or the suite red.

## QA plan

- **Specific checks:** a reviewer reads Step 2 item 4 and Step 3 of `skills/design/SKILL.md` against
  AC1–AC3, walking both branches of FR3 by hand; AC4 by `git diff` and the suite. Prose only, so
  `verify` is a reading, not a run (`CLAUDE.md`, *Tests*: no new guard greps prose).

## Out of scope

- Other stages' tool permissions.

## Notes & decisions

- 2026-12-09 — queue: **minted, `next: design`** — the retro framed it as one decision between two
  treatments (trigger 1). Filed, not held: observed in a consuming project. Amend-first: no open row names
  web access or external facts.
- 2026-12-11 — design 3ecd: **decided (b); (a) not taken here.** (b) is needed whatever (a) becomes:
  a session with web search still meets facts it cannot settle (paywalled, region-specific,
  contradictory sources), so the presentation rule has to exist either way. (a) is not rejected on
  its merits — it is a separate choice and a security one (`coding-conventions.md`, *What Not to
  Delegate to AI*): it puts untrusted web content into an unattended `claude -p` session that holds
  `Bash` and push rights, and it reverses this repo's own `permissions.deny` of `WebSearch` and
  `WebFetch` (`.claude/settings.json`, priced in `MEASUREMENT.md`, *The experiment*: 10 unused tool
  definitions denied saved 9,085 tokens of floor per turn). A person who wants it files it; nothing
  here forecloses it. Observed 2026-12-11: `skills/sprint/SKILL.md` Step 3 names no per-stage tool
  list at all (`--allowed-tools '<the tools that stage needs>'`), so (a) would also first have to
  write one.
- 2026-12-11 — design 3ecd: **rejected within (b): record the decision and mark the fact for a later
  check.** That is what the ticket's framing proposed ("carried as a `## Waiting on` check ... before
  the decision is acted on"). Rejected because `develop` builds from FRs and ACs, not from a marker
  beside them; a recorded decision resting on an unchecked fact is the "confident answer to an
  unanswerable question" Step 6 already forbids, since it gets built. The sort in FR3 keeps the
  waiting for facts the answer actually turns on, so a marker on an irrelevant fact costs nothing.
- 2026-12-11 — design 3ecd: criteria accounting — AC1 (placeholder) replaced by AC1–AC4; FR1
  (placeholder) replaced by FR1–FR4. `expects:` drops `skills/sprint/SKILL.md` (not touched under (b),
  per FR4) and adds `CHANGELOG.md`. `qa_level: verify` and `close_by: verify` re-read against the ACs
  and kept: the deliverable is prose read by a reviewer. No sibling consequences.
- 2026-12-11 — develop ea05: **built in 4905fd1.** FR1–FR2 are a paragraph closing Step 2 item 4. FR3
  extends Step 3's *Say what it depends on* bullet with both branches. The unattended paragraph's
  trigger list now includes "or turns on an unverified fact", so its existing no-decision rule and
  `design waiting` / `blocked` release cover AC2 without restating them. CHANGELOG `## Unreleased`
  carries the FR4 note. Size: `skills/design/SKILL.md` went from 19,158 to 20,049 bytes against
  `tests/skill-size.test.sh`'s 20,190 goal, so ~140 bytes of headroom are left before a design-skill
  edit needs a relocation argument. That is why the wording is terse. Not touched:
  `skills/sprint/SKILL.md`, `.claude/settings.json`, `tests/`. Whole suite green at 4905fd1 on a clean
  tree (run). Mutation claims: none, because no guard was written (FR4).
