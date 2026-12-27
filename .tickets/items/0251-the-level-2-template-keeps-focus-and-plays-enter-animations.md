---
id: "0251"
title: the level-2 template keeps focus and plays enter animations once (0208)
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
  - skills/prototype/assets/prototype-template.html
  - skills/prototype/SKILL.md
  - tests/prototype-template-render.test.sh # new
claimed_by:
claimed_at:
touches:
ac_digest: AC1=8564245c AC2=f0cc5704 AC3=60450131 AC4=f26f84a5 AC5=503d98b6 AC6=3f9a01cb
closed: 2026-12-27
---

## Outcome

Slice S2 of 0238. The outcome, the problem and the NFRs belong to the outcome: [items/0238-decide-whether-a-pinned-path-stands-in-for-prototype-root.md](0238-decide-whether-a-pinned-path-stands-in-for-prototype-root.md).

## Functional requirements

The outcome's FR1 is S1's (0250). This slice's own, from the design pass of 2026-12-13:

- FR1 — `render()` in `skills/prototype/assets/prototype-template.html` keeps keyboard focus across a
  re-render of the same view. Before it clears `#main`, it records the focused element's `data-key`
  and, for a text field, its selection range. After it rebuilds, it focuses the element carrying the
  same `data-key` and restores the range. When no element carries that key, focus goes to the view's
  `h1`, which takes `tabindex="-1"`. Focus never falls to `<body>`.
- FR2 — The view's enter animation plays once per view. `render()` compares a view key
  (`state.view` plus `state.itemId`) with the key it rendered last. It puts the animation class on
  the new `.view` node only when the key differs. The CSS runs the `fade` keyframes on that class,
  not on bare `.view`. When the view changes, focus moves to the new view's `h1` (FR1's fallback),
  following `accessibility-conventions.md` → *Keyboard and Focus*: "Route changes move focus to a
  sensible landmark".
- FR3 — The template ships a working layer (modal or sheet) built on its existing
  `.modal-backdrop` / `.modal-box` primitive, driven from `state` (`state.layer`) so `render()` draws
  it. Opening it plays its enter animation once, and moves focus into the layer, to its first
  focusable control, on the open only. A re-render while it is open keeps focus by FR1 and does not
  replay the animation. Tab and Shift+Tab stay inside the layer. Escape and the close control close
  it, and focus goes back to the control that opened it. The reference detail view opens one,
  containing a stepper (a −/+ pair around a count) whose clicks mutate `db` and call `render()`.
  That is 0208's failing case, kept in the template as a worked example.
- FR4 — The template's reference markup puts a `data-key` on every control a re-render must keep
  focus on. `skills/prototype/SKILL.md`'s level-2 bullet about "mutate `db` in the handler and call
  `render()`" adds one sentence: give such controls a stable `data-key`, and open layers through
  `state.layer`. That bullet is in the level-2 section, away from the configuration table and
  level-3 section that S1 (0250) edits.
- FR5 — A behaviour test, `tests/prototype-template-render.test.sh`, loads a copy of the template in
  headless Chrome with an injected probe and checks FR1–FR3 against the probe's output. It carries
  the announce-on-abort block. With no headless Chrome on the machine, it prints a `SKIP` line naming
  the missing browser and counts the run as skipped, not passed. It greps no prose.

## Acceptance criteria

- [x] AC1 — Given the template on its detail view with focus on the "Mark Active" button, when the button is clicked and `render()` runs, then `document.activeElement` is the rebuilt button with the same `data-key`, not `<body>`.
- [x] AC2 — Given a re-render that keeps `state.view` and `state.itemId` unchanged, when it completes, then the new `.view` node carries no animation (computed `animation-name` is `none`). Given a `navTo` to a different view, then the new `.view` node runs `fade` and focus is on its `h1`.
- [x] AC3 — Given the reference layer is open with focus on its stepper's "+", when "+" is clicked three times, then the count reads three higher, focus is still on "+", and the layer's enter animation does not run again after the first open.
- [x] AC4 — Given the reference layer is open, when Tab is pressed from its last focusable control, then focus moves to its first one. When Escape is pressed, the layer closes and focus is on the control that opened it.
- [x] AC5 — Given a machine with headless Chrome, when `tests/prototype-template-render.test.sh` runs against the template as built, then it passes and its tally covers AC1–AC4. Given the template with FR1's focus restore removed, then it reds. Given no Chrome, then it prints `SKIP` and does not count a pass.
- [x] AC6 — Given `skills/prototype/SKILL.md` after the change, when its level-2 section is read, then the `render()` bullet tells the builder to give focus-holding controls a stable `data-key` and to open layers through `state.layer`. The configuration table and level-3 section are unchanged by this slice.

## Notes & decisions

- Split from 0238 on 2026-11-29 (`./capture --split`). Its notes and QA evidence from before the split stay in the outcome.

### Design — 2026-12-13, design c0e1

**Question, sharpened.** The slice came with no *Open design question*. 0238 carried only its
evidence: quantum-catan 0014's `sheetFresh` one-shot flag, focus restore by `data-key`, and autofocus
only when a layer opens. So the question became: should the template keep its wipe-and-rebuild
`render()` and gain focus restore plus a one-shot enter animation? Or should it stop rebuilding
(targeted updates or DOM diffing)? Or should it only document the pattern in `SKILL.md`?

**Observed, 2026-12-13.** I loaded a copy of the template at HEAD in headless Chrome
(`google-chrome --headless=new --dump-dom` with an injected probe), opened the detail view, focused
`#act` and clicked it. Result: focus `act -> BODY`, and the new `.view` node's computed
`animation-name` was `fade`. That confirms both defects in this repo's own template, not only in the
quantum-catan copy. The reason is in the code: `render()` sets `#main.innerHTML = ''`
(`skills/prototype/assets/prototype-template.html:339`), and `.view` runs `fade` unconditionally
(`skills/prototype/assets/prototype-template.html:76`). The template ships `.modal-backdrop` CSS
(lines 176–180) but no modal behaviour. That is why 0208's case (a sheet with steppers) had nothing
in the template to start from.

**Decision: keep wipe-and-rebuild, and add focus restore by `data-key`, a view-key gate on the
enter animation, and a state-driven layer helper** (FR1–FR5).

**Rejected:**
- *Targeted updates or a DOM differ.* This would win only if builders needed partial updates for
  speed, and no finding says so. It would break the one contract `skills/prototype/SKILL.md` teaches
  (mutate `db`, call `render()`). It would also add a dependency, or a hand-rolled differ, to a
  throwaway file.
- *Document only.* Every builder would re-invent the fix, which is what quantum-catan 0014 had to
  do. And focus loss is an accessibility defect (`accessibility-conventions.md` → *Keyboard and
  Focus*: focus moves into a modal, is trapped, and returns). A template that ships the bug by
  default fails the standard every time someone forgets the note.
- *Native `<dialog>` with `showModal()` for the layer.* Prior art decides this one: the template
  already ships `.modal-backdrop`, and `SKILL.md` tells builders to reuse it. A `<dialog>` that
  `render()` wipes would also lose its open state on every rebuild, which is the very defect being
  fixed. `unverified — that current browsers return focus to the opener when a <dialog> closes —
  model knowledge, not checked 2026-12-13; does not change the answer, because prior art and the
  wipe rule decide against <dialog> either way`.

**Trade-off accepted.** Focus survives only on controls the builder has given a `data-key`. A
control without one loses focus to the view's `h1`, not to `<body>`. That is a sensible landmark,
but it is still a jump. The FR4 sentence and the keyed reference markup are what keep builders from
forgetting.

**Criteria accounting.** The slice arrived unspecified, so FR1–FR5 and AC1–AC6 are all new. The
outcome's FR1 is S1's and is untouched. **`qa_level: verify` stays.** The mechanical check is named
(AC5's test plus the headless probe). No runner from the pyramid applies to an HTML asset, since the
suite is shell scripts. **`close_by: verify` stays**, because AC6 needs an independent read. Size:
`s`, one develop leg. FR1–FR4 are about 60 lines of the template's script and CSS plus one sentence
in `SKILL.md`, and FR5 is one test file, so no split is requested.

**Sibling consequences: none.** S1 (0250) is held by design token `4a72` at the time of this pass,
and nothing here changes what it must say. The two slices share `skills/prototype/SKILL.md` but in
different sections (FR4, AC6). That is a file-scope overlap for `develop`'s claim to see through
`expects:`, not a sibling consequence.

### Build — 2026-12-27, develop 4a6a

FR1–FR3 are `render()` and the helpers under it in `skills/prototype/assets/prototype-template.html`;
FR4 is the `data-key` markup and one sentence in the level-2 `render()` bullet; FR5 is
`tests/prototype-template-render.test.sh`, listed in `README.md`'s guard block because
`tests/citations.test.sh` requires it.

- **Choices the FRs leave open.** While a layer is open, a control that has gone gives focus to the
  layer's first control, not to the `h1` behind it, since FR3 keeps focus inside. The first render takes
  no focus, because loading a page is not a view change. Focus outside the rebuilt area (the drawer) is
  left alone on a same-view re-render. `navTo` closes an open layer. A click on the backdrop closes it,
  because the interaction logger already recorded that click as a dismissal. The logger leaves
  `data-key` out of its lines.
- **Safari does not focus a button on a mouse click**, so a layer can open with nothing focused. It
  still takes focus, but the opener is then unknown and closing it puts focus on the `h1`. Known from
  the platform, not run here: no Safari in this environment.
- **Found, not fixed:** the list rows and the breadcrumb are a `<tr>` and a `<div>` with click handlers,
  so neither can be reached from the keyboard. No FR covers them. This still needs a row.
- **SKIP covers a browser that will not start as well as none:** the test loads a trivial page first.
  A CI machine whose Chrome cannot run headless therefore skips; read its log for the `SKIP` line.
  `CHROME=/nonexistent` shows the skip: `0 passed, 0 failed, 1 skipped`, exit 0.
- **Mutations, run**, each on a copy through `TEMPLATE=`: 24 of 24 red. AC5's own, the focus restore
  removed, reds on *AC1 focus is on the rebuilt button, saw BODY*. The rest cover the fallback, the
  selection range, both `entering` toggles, the view key, the Tab trap in each direction, Escape, the
  opener, the backdrop, and closing on navigation and data switch. One, focus not moved into the layer,
  was green at first and got the nothing-focused case.
- Against the template before the change the test had 10 failures. The layer was also looked at in one
  900px light-theme screenshot; dark theme and phone widths were not.
- Suite: `tools/run-suite` at 46a4a9e in a clean worktree, 61 files, 0 red, this one run and not skipped.

## QA evidence

### 2026-12-27, verify 9f4b — PASS

Conventions: ../ai-building-conventions

Commands: `tests/prototype-template-render.test.sh`: 36 passed, 0 failed, not skipped.
`tools/run-suite` at 59a26a8 in a clean detached worktree: 61 files, 0 red, 6045 cases passed. No lint or typecheck is configured.
`ac_digest` matches. The tree was clean at the first capture and at the last.

Besides the shipped probe, which calls page functions and sends synthetic key events, a one-off script
drove the template in headless Chrome with real key input over the DevTools protocol. "Keys" below is it.

| Row | How it was checked | Paths | Result |
|---|---|---|---|
| AC1 | Probe, and keys: Enter on "Mark Active" leaves focus on `act`, status `active`. Red with the restore removed (*saw BODY*) and with the button's `data-key` removed | `skills/prototype/assets/prototype-template.html`, `tests/prototype-template-render.test.sh` | pass |
| AC2 | Probe, and keys: `none` after a re-render, `fade` and the `h1` after `navTo`. Red under: always animating; never animating; the CSS on bare `.view`; `h1` focus dropped | same | pass |
| AC3 | Probe, and keys: three Enters on "+" give 1, 2, 3 higher, focus on `count-up`, animation `none` each time and `slidein` on the open. Red under: animation replayed; never played; the step doing nothing; focus lost in the layer | same | pass |
| AC4 | Probe, and keys: Tab goes close, count-down, count-up, done, close, and Shift+Tab the reverse; Escape closes and focus is on `adjust`. Red under: no wrap; no Escape; opener not restored | same | pass |
| AC5 | Passes as built with checks named for AC1–AC4; reds with the restore removed (30 passed, 6 failed); `CHROME=/nonexistent` prints `SKIP` and `0 passed, 0 failed, 1 skipped` | `tests/prototype-template-render.test.sh` | pass |
| AC6 | The `render()` bullet says both. The slice's diff of the file is that one line, so the configuration table and level-3 section are unchanged | `skills/prototype/SKILL.md` | pass |

Mutations: 14 of 14 red, between two green controls, on copies through `TEMPLATE=`. The outcome declares
no NFR table, so **a UI change arrived with no Accessibility row**. Checked against
`accessibility-conventions.md` anyway: focus enters, is trapped and returns; the layer has a dialog role,
`aria-modal` and a label from its heading; its icon buttons are named; reduced motion is respected.
Contrast, dark theme, phone widths, a screen reader and Safari were **not** checked. The list rows and
breadcrumb still cannot be reached by keyboard: a defect from before this slice, outside its FRs, and
already parked in `.tickets/FINDINGS.md`.
