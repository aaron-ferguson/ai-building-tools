---
id: "0285"
title: Make the prototype template's animation test pass where reduced motion is on
type: bug
next:
status: done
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
claimed_by:
claimed_at:
touches:
slice:
ac_digest: AC1=728dc9a0 AC2=3b916435 AC3=9b9f17e5
closed: 2026-12-27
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

- [x] AC1 — Given `CHROME` names a wrapper that forces reduced motion, when the test runs against the
  shipped template, then it passes and its output says motion is reduced. Red before the change, with
  the four cases above.
- [x] AC2 — Given a browser that allows motion, when the test runs against the shipped template, then it
  passes with both preferences checked. Given a copy of the template without its `* { animation: none
  !important; … }` reduced-motion rule, then it fails. Red if FR3's second load is dropped.
- [x] AC3 — Given a browser that allows motion and a copy of the template whose views carry no enter
  animation, when the test runs, then it fails on the four cases. Red if the test accepts "no
  animation" whatever the preference.

## QA plan

- **Why that level:** one shell test driving headless Chrome; the project has no runner above `unit`.
- **Specific checks:** the test under both preferences, the two broken template copies through
  `TEMPLATE=`, then the whole suite with `tools/run-suite`.

## Out of scope

- Any change to `skills/prototype/assets/prototype-template.html`.
- Making a release wait for CI, which is 0284.

## QA evidence

### 2026-12-27, verify 89e8 — PASS

Conventions: ../ai-building-conventions

Command, `unit` by file, run at 61c63599's tree in the checkout: `tools/run-suite`, printing
`61 files, 0 red, 6081 cases passed`. No lint or typecheck is configured. `ac_digest` matches. The tree
was clean before the suite and after the last check, so nothing here is advisory. Run on Linux with
Chrome. Mutations were made in scratch copies; each diff was read and was non-empty. "Reduced wrapper"
is a script that runs `google-chrome --no-sandbox --force-prefers-reduced-motion "$@"`.

| Clause | How it was checked | Result |
|---|---|---|
| AC1 `CHROME` forces reduced motion, shipped template: passes | reduced wrapper | 36 passed, 0 failed |
| AC1 its output says motion is reduced | same run | prints `the browser reports motion is reduced` |
| AC1 red before the change, with the four cases | the test at dfa50b5a, reduced wrapper | 32 passed, 4 failed: the four named cases |
| AC1 mutation | the test ignores the preference, reduced wrapper | the same four red |
| AC2 motion allowed, shipped template: passes, both preferences checked | default browser | 72 passed, 0 failed; prints `allowed`, then `reduced` |
| AC2 template without its `*` reduced-motion rule: fails | default browser | 68 passed, 4 failed, all in the forced load |
| AC2 red if FR3's second load is dropped | second load removed, same broken template | wrongly green (36 passed), so that load is what catches it |
| AC3 no enter animation: fails on the four cases | default browser, both `.entering` rules removed | 68 passed, 4 failed: the four, in the first load |
| AC3 red if "no animation" is always accepted | test accepts `none` always, same template | wrongly green (72 passed), so the preference check is what catches it |
| FR3 the forced load is really reduced | flag removed from the second load | red: `forcing reduced motion had no effect` |
| Control after the mutations | shipped test, shipped template | 72 passed, 0 failed |
| NFR Accessibility | the row's own mutation, AC2's broken template; also run under the reduced wrapper | red both ways, 4 failed each. The template is unchanged by this ticket |

Paths: `tests/prototype-template-render.test.sh`, `skills/prototype/assets/prototype-template.html`,
`tools/run-suite`.

AC3 is read as removing both enter animations, since its fourth case is the layer's. With only
`.view.entering` removed, three cases fail and the layer's passes, as it should.

Not covered: the Windows runner itself. That its browser asks for reduced motion is still inferred, and
the next CI run there settles it; a red there reopens this ticket. The NFR row cites
`accessibility-conventions.md`, which does not mention reduced motion; the rule is stated in
`ui-conventions.md`, and the row was checked against that.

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
- 2026-12-27 — develop: built in `575eafff` (and a comment rewrap after it), only in
  `tests/prototype-template-render.test.sh`. The probe reads `matchMedia`, prints `the browser reports
  motion is allowed|reduced`, and expects the enter animation or none to match. Where motion is allowed
  it loads the page again with `--force-prefers-reduced-motion`, and fails if that flag had no effect.
- 2026-12-27 — develop: every line below was run on Linux, none reasoned. The mutations were made in
  scratch copies of the test and the template, run by path with `TEMPLATE=`, so the checkout stayed whole.

  | AC clause | Run | Result |
  |---|---|---|
  | AC1, before the change | wrapper forcing reduced motion | the four cases red, 32 passed |
  | AC1 | the same wrapper | 36 passed, one load, output says `reduced` |
  | AC1, mutation | the test ignores the preference, same wrapper | the four cases red |
  | AC2 "passes with both preferences checked" | default browser | 72 passed, output says `allowed` then `reduced` |
  | AC2 template without its `*` reduced-motion rule | default browser | four red, all in the second load |
  | AC2 "Red if FR3's second load is dropped" | second load removed, same template | wrongly green, so that load is what catches it |
  | AC3 no enter animation | default browser | the four cases red in the first load |
  | AC3 "whatever the preference" | the test accepts `none` always, same template | wrongly green, so the preference check is what catches it |
  | FR3 | the forcing flag removed from the second load | red: `forcing reduced motion had no effect` |

- 2026-12-27 — develop: for AC3's four reds the copy must lose two animations, `.view.entering` and
  `.modal-backdrop.entering .modal-box`. The fourth case is the layer's, so a copy stripped of the view
  animation alone gives three.
- 2026-12-27 — develop: `tools/run-suite` gave 61 files, 0 red, 6081 cases. Not covered here: the
  Windows runner itself, which is read at the next push that runs CI.
