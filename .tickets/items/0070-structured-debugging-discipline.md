---
id: "0070"
title: Add a structured, feedback-loop-first debugging discipline
type: feature
next: develop
status: in-progress
qa_level: verify
size: m
created: 2026-08-26
source: agent
parent:
blocked_by: []
relates: ["0069"]
expects:
  - skills/develop/SKILL.md
  - references/DIAGNOSING.md  # new
claimed_by: "27ae"
claimed_at: 2026-12-26T14:17:10Z
touches:
  - skills/develop/SKILL.md
  - references/DIAGNOSING.md  # new
ac_digest: AC1=ed0c9e36 AC2=65ed8d88 AC3=cde253fc AC4=6b6aa257 AC5=08a531bd AC6=4b1cd3e1 AC7=2f558120
---

## Problem

Neither `/develop` nor `/verify` has a distinct discipline for a bug ticket that resists a first
look: something intermittent, a regression between two known-good states, a symptom that doesn't
reproduce on the first attempt. `/develop` Step 4 says "for a bug, the first test reproduces the
bug and stays as a permanent guard" — correct once a reproduction exists, but silent on how to get
one when it doesn't. `/verify` checks acceptance criteria against a build; it doesn't diagnose.

A comparable external skill (`diagnosing-bugs`, surveyed 2026-08-26) makes one thing the whole
skill: refuse to theorize about the cause until there is a tight, red-capable feedback loop — one
command, already run, that goes red on this exact bug and green once fixed — then generate 3–5
ranked, falsifiable hypotheses before testing any of them, then instrument to distinguish between
them one variable at a time, then turn the minimised repro into the regression test only once a
correct seam exists for it (treating "no correct seam" as its own finding, handed off rather than
papered over with a shallow test that gives false confidence).

That ordering — loop before hypothesis, ranked hypotheses before instrumentation, regression test
at a real seam or a named absence of one — is a discipline this toolkit does not write down
anywhere, and `/develop`'s single line for bugs assumes the hard part is already done.

## Functional requirements

- FR1 — A new reference file, `references/DIAGNOSING.md` at the plugin root, owns the discipline.
  Its first and heaviest section states that no hypothesis is tested until a reproduction command
  exists that has already been run at least once and shown to go red on the reported symptom.
- FR2 — The file requires 3–5 ranked, falsifiable hypotheses (a stated prediction each) before any
  instrumentation, and states that jumping to a single hypothesis is the exact failure this
  discipline exists to prevent. Instrumentation then distinguishes between them one variable at a
  time.
- FR3 — The file states the "no correct seam" outcome: if the only available test seam is shallower
  than the bug's real trigger path, no shallow regression test is written; the session records in
  *Notes & decisions* the trigger path and the shallowest seam it found, and, where an AC requires
  the regression test, takes `skills/develop/SKILL.md`'s existing *Only the author changes a
  criterion* path (`./handoff <id> <token> queue`) rather than adding a new one.
- FR4 — The file requires any command output, log line, or captured artifact the session shows to be
  redacted for secrets and for anything identifying a specific company, court, case, or client before
  it appears in a report, an item file, or a commit, citing `security-conventions.md` and
  `data-privacy-conventions.md` rather than restating them.
- FR5 — The file states what a session does when it cannot build a red-capable loop within the
  session: record every attempt in *Notes & decisions* (the command, the run count, the conditions
  or load, the null result), make no guess at the cause, and release with
  `./handoff <id> <token> develop` so the next leg resumes from the record. A null result with the
  attempts recorded is a legitimate outcome, as 0165 FR4 already treated it.
- FR6 — `skills/develop/SKILL.md` Step 4 gains one pointer beside its existing bug sentence ("For a
  bug, the first test reproduces the bug…"): when the item is `type: bug` and the session's first
  reproduction attempt does not go red (or the item records the symptom as intermittent or not yet
  reproduced), read `references/DIAGNOSING.md` before writing any fix. The discipline itself is not
  restated in the skill file.
- FR7 — No new skill, no new `next:` stage, and no change to any backlog script or the stage-outcome
  schema.

## Non-functional requirements

| Dimension | Requirement for this item | Convention |
|---|---|---|
| Security | Any shown command output or captured artifact has secrets redacted before display or commit (FR4) | `security-conventions.md` |
| Privacy & data | Any shown command output has personal or client-identifying data redacted before display or commit (FR4) | `data-privacy-conventions.md` |
| Documentation | The loop-before-hypothesis and ranked-hypothesis rules are stated once, in `references/DIAGNOSING.md`; `skills/develop/SKILL.md` points to it and does not restate it | `documentation-conventions.md` |
| Performance (token cost) | The addition to `skills/develop/SKILL.md` is the single pointer of FR6: every develop session loads that file, and only the sessions FR6 gates on load the reference | — (this repo's *One skill per session* cost rule) |

## Acceptance criteria

- [ ] AC1 — Given `references/DIAGNOSING.md`, when read, then its first section states that no hypothesis is tested until a reproduction command has been run at least once and shown red on the reported symptom.
- [ ] AC2 — Given `references/DIAGNOSING.md`, when read, then it requires 3–5 ranked, falsifiable hypotheses, each with a prediction, before any instrumentation step, and names jumping to a single hypothesis as the failure it prevents.
- [ ] AC3 — Given a bug whose only test seam is shallower than its trigger path, when a session follows `references/DIAGNOSING.md`, then it writes no shallow regression test, records the trigger path and the seam in *Notes & decisions*, and, where an AC requires the test, hands off to `queue` by develop's existing criterion path.
- [ ] AC4 — Given any command output or artifact the reference has a session show, when the reference is read, then it requires secrets and company, court, case or client-identifying content redacted before display, item file or commit, and cites `security-conventions.md` and `data-privacy-conventions.md`.
- [ ] AC5 — Given a session that cannot build a red-capable loop, when the reference is read, then it directs the attempts and the null result into *Notes & decisions*, no guessed cause, and a release by `./handoff <id> <token> develop`.
- [ ] AC6 — Given `skills/develop/SKILL.md` Step 4, when read, then it carries one pointer to `references/DIAGNOSING.md` gated on `type: bug` plus a first reproduction that did not go red, and restates none of the discipline.
- [ ] AC7 — Given the change, when `git diff --stat` is read against the base, then no new `skills/*/` directory, no backlog script, and no stage-outcome schema file is touched, and `for t in tests/*.test.sh; do "$t" || exit 1; done` is green.

## QA plan

- **Level:** verify — the deliverable is prose in one new reference file and one pointer line; no
  script is added.
- **Why this level:** nothing executable changes; the checks are readings plus the existing suite.
- **Specific checks:** read `references/DIAGNOSING.md` against AC1–AC5 and `skills/develop/SKILL.md`
  Step 4 against AC6; run AC7's diff and the suite. **No new prose guard** — this repo's `CLAUDE.md`,
  *Tests*, forbids one, so the earlier plan's "scoped greps" are withdrawn.

## Out of scope

- Building any specific debugging harness or script template — a follow-on ticket once the skill
  exists.
- Retrofitting this discipline onto tickets already closed in `DONE.md`.

## Notes & decisions

- Captured 2026-08-26 from a comparison against a third-party skills repo (`diagnosing-bugs`,
  github.com/mattpocock/skills).
- FR4 is this ticket's own addition, not verbatim in the surveyed source — its redaction step
  covers secrets only; this toolkit's context (built by, and sometimes run against, projects that
  carry a `company:` profile) needs the wider rule stated explicitly, even though this repo's own
  `company: none` means it never fires here.
- Relates to 0069 — see that ticket's note.
- Sized `l`: plausibly a new skill, not a one-file edit.
- **2026-12-13 design `4005` — decided: a reference file loaded on demand from `/develop`, not a
  standalone skill and not an inline `/develop` step.** The question was standalone `/diagnose` vs a
  gated step inside `/develop`. The answer is a third shape, already prior art here:
  `references/*.md` files that a skill reads only when a condition holds (`CONCURRENCY.md`,
  `TRACKER.md`, `REPORTING.md`). Evidence, re-read this pass (2026-12-13):
  - **How often a bug needs more than a first look.** 140 items carry `type: bug`. A search of them
    for intermittent / flaky / not-reproduced / nondeterministic / bisect found 10, and reading them
    leaves two whose reproduction was the hard part: **0165** (a one-off `tests/sprint.test.sh` red;
    85 runs under load did not reproduce the original, and a null result was recorded) and **0247**
    (a 1-in-12 red, cause a zombie read alive by `kill -0`). 0232 and 0054 were deterministic or
    environmental once read. So about 2 in 140, and **each was finished in one `/develop` leg**,
    because `queue` wrote "establish a reproduction" into the FRs (0165 FR2/FR4, 0247 AC2). The
    "loop-building eats a whole session" risk has not materialised in this backlog's history.
  - **Cost.** `skills/develop/SKILL.md` is 793 lines and is loaded by every develop session; Step 6
    cites a measured run at 191,752 context tokens per turn. An inline step (option B) adds the
    discipline's prose to all of those sessions for the ~2% of bugs that need it. A reference file
    costs every session one pointer line and only the gated sessions the rest.
  - **Rejected — standalone `/diagnose` skill (A).** It would win if hard bugs were common or
    routinely outlasted a session. They are neither, and it costs a new `next:` stage or an
    out-of-band invocation, a new entry in every session's skill list, edits to `./next`,
    `./handoff` and the stage-outcome schema, and one more bare skill name able to resolve to
    another plugin's (this repo's `CLAUDE.md` records `/verify` doing exactly that).
  - **Rejected — inline gated step in `/develop` (B).** It would win if the discipline were a few
    lines. Four rules plus a null-result path is not, and option C gives B's routing for one line.
  - **Trade-off accepted:** the discipline sits outside the skill a session loads, so a session that
    misjudges FR6's gate (a first reproduction it wrongly reads as red) never reads it. The gate is
    stated as an observation (the command was run and did not go red), not a judgement, to keep this
    small.
  - **Why this is decided here and not briefed:** it turns on facts (frequency, file sizes, prior
    art), which the ticket's own *Settle it with* named. It adds no stage, skill or script (FR7),
    so it is not an architecture choice in `coding-conventions.md`'s sense. It is reversible: if hard
    bugs become common, the reference can become a skill.
  - **Criteria accounting.** FR1–FR4 confirmed, re-homed to the reference file. FR5 (null-result
    path), FR6 (the pointer and its gate) and FR7 (nothing structural) added. AC1–AC4 changed from
    future-session behaviour to readings of the files, since a prose deliverable is verified by
    reading. AC5–AC7 added. The QA plan's scoped greps withdrawn per `CLAUDE.md` *Tests*.
    `qa_level: verify` re-read and kept. `size: l` → `m` (one new reference file and one line).
  - **No sibling consequence.** 0069 (held by `c16e`, same day) also expects
    `skills/develop/SKILL.md`. This decision adds one pointer line there and changes no FR or AC of
    0069; its note to "revisit if 0070 lands first" stays 0069's to act on.
  - **Detector run on paper (AC7):** the suite, `for t in tests/*.test.sh`, ran green over the tree
    at this pass (2026-12-13), so AC7's green is a build-time check, not a pre-existing red. Every
    criterion line re-read against the `- [ ] ACn — ` form by hand, since
    `tests/item-ac-form.test.sh` skips rows at `next: design`.
- **2026-12-13 (queue) — `expects:` repaired, contract unchanged.** `./next --drift` reported a path that exists nowhere; FR1 names `references/DIAGNOSING.md` as a new reference file, so that entry is marked `# new`. ACs untouched, so the `ac_digest:` value is unchanged; the commit goes through `./capture --restamp`, the scripted commit for an unclaimed item's edit.
- **2026-12-26 — built (develop `27ae`), 834fa5c0.** `references/DIAGNOSING.md` in six sections in FR order,
  and one gated sentence beside Step 4's bug sentence.
  - **An intermittent bug needed one rule the FRs imply but do not say:** "gone red" is a rate there, so
    section 1 has the session state one ("3 in 40") and read a fix against the same number of runs. Without
    it, one lucky red would satisfy FR1 and one lucky green would read as fixed.
  - **For the driving session:** the null-result release (FR5) leaves a `develop` row at `develop`, which
    `./next --drive --completed develop:<id>` escalates as "same ticket, same stage". That is correct, a
    person should see it, and FR7 rules out changing the script here.
  - AC7: no new `skills/*/` directory, script or schema in the diff. The whole suite was 5410 passed and
    1 failed before the commit. The one was `citations` 0189 AC1, which compares a worktree of HEAD with
    the checkout, so it reds on any uncommitted new citation; it is green at 834fa5c0 with nothing else changed.
