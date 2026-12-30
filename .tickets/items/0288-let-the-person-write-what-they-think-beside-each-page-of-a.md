---
id: "0288"
title: Let the person write what they think beside each page of a prototype, and send it back in one piece
type: feature
next: design
status: ready
qa_level: unit
close_by: verify
qa_manual:
size: s
created: 2026-12-30
source: agent
parent:
blocked_by: []
relates: ["0251", "0285"]
expects:
  - skills/prototype/assets/prototype-template.html
  - skills/prototype/SKILL.md
  - tests/prototype-template-render.test.sh
  - CHANGELOG.md
claimed_by:
claimed_at:
touches:
slice:
ac_digest: AC1=8a22746e AC2=9f94086c AC3=f58109ca AC4=0830c963
---

## Outcome

**A person shown a prototype answers page by page, with nothing lost on the way**, so the next build starts from what they thought of each page and not from what they remembered at the end.

## Problem

The level 2 prototype has no place for the notes of the person who looks at it. In a using project, on 2026-12-28, a supervisor added one by hand: a box for each page shown, saved as it is typed, and one button that copies them all with the answer to the question asked. The next reply came back page by page, with four notes that could be used. Every project that wants this builds it again.

`skills/prototype/SKILL.md`, *Level 2*, says a *Notes & Questions* section was tried in the template and removed, because it distracted in demos.

## Functional requirements

- FR1 — **The level 2 template has a box for notes for each page**, off unless the prototype is made to be answered. What is typed is kept in the browser as it is typed, under the prototype's own versioned key, and is there after a reload.
- FR2 — **One button copies everything**: the question asked, the answer chosen where there is one, and each page's note under that page's name, as plain text that can be pasted into a reply. A page with no note is left out. Where the browser refuses the clipboard, the same text is shown, selected.
- FR3 — **Nothing typed leaves the page by itself**, and the notes are not part of a saved scenario, which is passed to other people.
- FR4 — *Level 2* says when to turn it on, and that a demo leaves it off.

## Non-functional requirements

| Dimension | Requirement for this item | How it would red | Convention |
|---|---|---|---|
| Accessibility | Each box has a label naming its page, and the copy is announced. | AC1 and AC2; mutation: the label taken off. | `accessibility-conventions.md` |
| Privacy & data | FR3. | AC3. | `data-privacy-conventions.md` |

## Open design question

- **Question:** where does the box stand, so that it is found on each page and does not read as part of the product being shown: under the page, at its side, or in a sheet opened from the top bar? And how is it turned on: a constant in the file, or something in its address?
- **Why it blocks specification:** AC1 and AC2 cannot name what is pressed, nor say what a demo must not show. An earlier section in the drawer was removed because it distracted.
- **Settle it with:** `/ai-building-tools:design`

## Acceptance criteria

These hold whatever the answer. `design` completes them.

- [ ] AC1 — Given a prototype with the notes on and two pages, when a note is typed on each and the page is loaded again, then each page shows its own note in a box whose label names that page. Red: one box for all pages; a note kept only until the reload.
- [ ] AC2 — Given those notes, when the button is pressed, then the copied text holds the question and both notes, each under its page's name, and the copy is announced; given the clipboard refused, then the same text is on the page, selected. Red: a note missing; a refusal that says nothing.
- [ ] AC3 — Given the notes on, when a scenario is saved, then the saved file holds no note, and no request leaves the page while typing or copying. Red: the notes kept in the state that is exported.
- [ ] AC4 — Given the notes off, which is how the template ships, then the page shows and announces nothing of them. Red: an empty box in a demo.

## QA plan

- **Why that level:** the template has a behaviour test that loads it in a headless browser.
- **Specific checks:** `tests/prototype-template-render.test.sh`, with a browser present: without one it skips, and proves nothing.

## Out of scope

- Sending notes anywhere, or a server that collects them.
- Levels 1 and 3.

## QA evidence

## Notes & decisions

- 2026-12-30 — **From one entry of `FINDINGS.md`** (2026-12-28), met in a using project. No open ticket's outcome is the prototype. **To `design`:** a person will look at it, and the last attempt was taken out for how it looked.
