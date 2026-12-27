---
id: "0285"
title: Make the prototype template's animation test pass where reduced motion is on
type: bug
next: develop
status: in-progress
qa_level: unit
close_by: verify
qa_manual:
size: s
created: 2026-12-27
source: agent
parent:
blocked_by: []
relates: ["0251", "0284"]
expects:
  - tests/prototype-template-render.test.sh
claimed_by: "e8ba"
claimed_at: 2026-12-27T14:50:37Z
touches:
  - tests/prototype-template-render.test.sh
slice:
ac_digest: AC1=728dc9a0 AC2=3b916435 AC3=9b9f17e5
---

## Problem

CI on `main` is red on Windows for the 0.9.70 release: run 52117690520, commit `cb2fe5eb`, 61 files, 1
red. `tests/prototype-template-render.test.sh`, added by 0251, gives 32 passed and 4 failed:

    FAIL FR2 the first view plays its enter animation, saw none
    FAIL AC2 a different view runs fade, saw none
    FAIL AC2 another item is a different view, saw none
    FAIL AC3 the layer opens with its enter animation, saw none

Reproduced on Linux: with Chrome started with `--force-prefers-reduced-motion`, the same four cases fail
and the other 32 pass; without it, 36 pass. The template turns animations off under
`prefers-reduced-motion: reduce`, as it should, and the test assumes a browser that has not asked for
that. That the Windows runner's browser asks for it is inferred from the match, not read from the runner.

The shipped template is not at fault. While the test is red, every Windows run of CI is red, for this
and for any later commit.

Steps: write an executable wrapper that runs `google-chrome --no-sandbox --force-prefers-reduced-motion
"$@"`, then run `CHROME=<wrapper> tests/prototype-template-render.test.sh`.

## Functional requirements

- FR1 — The test reads the preference its browser reports, `matchMedia('(prefers-reduced-motion:
  reduce)')`. Where motion is allowed, the four cases expect the enter animation, as now. Where it is
  reduced, they expect none, which is the template's rule for that preference.
- FR2 — The output says which preference the browser reported, so a run that never saw an animation play
  is not read as one that did.
- FR3 — On a machine whose browser allows motion, the test also loads the page once with reduced motion
  forced on, so both halves of the rule are checked on one machine.

## Non-functional requirements

| Dimension | Requirement for this item | How it would red | Convention |
|---|---|---|---|
| Accessibility | The template keeps turning its animations off for a person who asks for reduced motion | AC2's mutation: the template's `prefers-reduced-motion` rule deleted | `accessibility-conventions.md` |

## Acceptance criteria

- [ ] AC1 — Given `CHROME` names a wrapper that forces reduced motion, when the test runs against the
  shipped template, then it passes and its output says motion is reduced. Red before the change, with
  the four cases above.
- [ ] AC2 — Given a browser that allows motion, when the test runs against the shipped template, then it
  passes with both preferences checked. Given a copy of the template without its `* { animation: none
  !important; … }` reduced-motion rule, then it fails. Red if FR3's second load is dropped.
- [ ] AC3 — Given a browser that allows motion and a copy of the template whose views carry no enter
  animation, when the test runs, then it fails on the four cases. Red if the test accepts "no
  animation" whatever the preference.

## QA plan

- **Why that level:** one shell test driving headless Chrome; the project has no runner above `unit`.
- **Specific checks:** the test under both preferences, the two broken template copies through
  `TEMPLATE=`, then the whole suite with `tools/run-suite`.

## Out of scope

- Any change to `skills/prototype/assets/prototype-template.html`.
- Making a release wait for CI, which is 0284.

## Notes & decisions

- 2026-12-27 — queue: filed because `main` is red, which `CLAUDE.md`'s *Portability traps* says is to be
  fixed. 0251 introduced it and is closed, so it needs a row of its own.
- 2026-12-27 — queue: `next: develop`: reproduced, no surface, nothing to decide.
- 2026-12-27 — queue: forcing motion on with `--force-prefers-no-reduced-motion` was tried and not
  chosen. Given both flags, Chrome still reduced motion, so nothing here shows that flag would beat the
  runner's own setting. Reading the preference does not depend on it.
- 2026-12-27 — queue: AC4 is removed. It proved the fix with a CI run started by hand, and the user does
  not want CI run by hand. AC1 covers the same case locally by forcing the preference; the Windows job
  itself is read at the next push that runs CI, and a red there reopens this ticket.
