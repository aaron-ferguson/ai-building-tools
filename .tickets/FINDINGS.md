# Findings — parked, not yet placed

**One or two lines each, dated.** A buffer, not a second backlog: it holds findings whose home is
**not local and not yet decided** — a possible row, a suspected skill or convention problem, a cost
pattern nobody has named yet.

**If a finding's home is obvious, write it there instead and do not park it.** A mechanism goes in a
comment beside the code, a rule goes in a test that fails, a unit of work goes to `queue` as a row.
Parking those is how a session ends with nothing written down *and* a growing file.

Format: `- YYYY-MM-DD — **what happened.** why it might matter (pointer: file, item id)`

**The date goes outside the bold, and this is load-bearing.** Every sweeper and `./next --findings`
find entries by line shape, so an entry whose date sits inside the `**` is skipped and nobody ever
notices — two such entries once made `MEASUREMENT.md` publish 26 findings in one sentence and 28 two
paragraphs later. Readers match `^- (\*\*)?20[0-9]{2}-` to tolerate the drift; writers use the
canonical form so as not to add to it. **Entry order is not guaranteed** — sessions have appended at
both ends — so a sweep reads to the end rather than stopping at the first entry outside its window.

**The date is UTC**, like `claimed_at:` in an item's frontmatter. Two sessions working the same hour
either side of midnight otherwise write different dates and both are defensible — and `retro` Step 1
expires entries on age, so the ambiguity lands on the one decision the date is actually read for.

**Refer to a sibling entry by item id or file path, and never by quoting it.** A sweeper removes the
entry it processed and cannot know another entry quoted it, so the quote resolves to nothing while
still reading as though the evidence is at hand — worse than a dead link, which at least announces
itself. An id or a path survives the removal, and a quoted phrase is not a key anything could check.

**A sweeper marks an entry on the way out with a head token, immediately after the date:**

```
```

`[->NNNN]` means a row now carries this entry's work half; `[->none]` means a pass read the entry and
established that no destination exists yet. It sits at the head so a large buffer partitions with one
`grep` on `\[->`, and after the date so both line shapes above still match — trailing prose was tried
and bought the next sweeper nothing, because partitioning still meant reading every entry to its end.

**The noticer never writes the token.** It means *a sweeper dispositioned this*, and classifying an
entry at the moment of noticing is exactly the friction this buffer exists to avoid. The cheap hint —
the row the parking session was already holding — goes in the `(pointer: …, item NNNN)` clause, which
is not a classification.

**The token does not change what the gate counts.**
`./next --findings` counts every entry, marked or not: a count that fell as markers accumulated
would go quiet precisely when deferred and handed-over entries pile up, which is when the gate's
whole job is to be loud. The old trailing-prose form
stays readable — nothing rewrites an entry it is not processing.

**Emptying this file is `queue`'s and `retro`'s job and their skills carry the rules**: who takes
which entries, what is expired unprocessed, and why a sweeper removes only what it processed. The
normal state of this file is empty, and **if it has grown, that is itself the finding**.

---

- 2026-12-28 — **the level-2 prototype template has no place for the person's notes.** A supervisor added a notes box to one prototype by hand: one box per page shown, saved as typed, one button that copies them all with the answer. The next reply came back page by page, with four usable notes. The template and Step 5 of the skill could carry it (pointer: skills/prototype/assets/prototype-template.html; skills/prototype/SKILL.md, Level 2)
- 2026-12-30 — **the user wants the sprint to choose its tests by what each ticket changes, and to run every suite once, at the end.** In their words: "we should push freely to our feature branch without needing to run all of the heavy time-based tests, just the unit tests that actually matter for the tests that we write for the changes that we are making, and the quick unit test pass. Then we should run all of the tests at the end of the sprint when we're pushing all of that work to dev. Then we may or may not choose to push dev to main also at the end of a sprint, depending on if we are ready for another release or not. And when we push to main, we will run the tests again if it's more than one sprint's worth of work. But if we had just tested everything on dev, then we should be able to accept that on our push to main. And I want the sprint skill to be smart enough and autonomous enough to look at the work that is proposed for each ticket and know what tests to run for each and when to let us bypass or when to enforce using a test." The evidence: a sprint of three tickets passed 44 hours with work left, each slice having its own build, verify, browser run and push, and the user called the changes small or related. Proposed shape, the session's and not yet the user's: the proposal names each ticket's tests and why; small or related slices are built and verified as one; develop and verify take their test level from that plan; the full gate runs once, before the push to the shared branch; some kinds of change, such as migrations, permissions, secrets and data loss, always keep their tests. **Requested by the user, so it needs no second confirmation; it needs a row** (pointer: skills/sprint/SKILL.md, The proposal, Step 2 and Step 6; skills/develop; skills/verify; skills/queue/templates/item.md, qa_level) Retro 2026-12-30, for the row: **this entry and the two after it (a 44-hour sprint; when verify sessions are combined) are ONE outcome, confirmed by the person.** Its slices could be: the proposal names each ticket's tests and why; develop and verify take their test level from that plan; related slices and tickets share one verify session, still separate from the builder; the whole suite runs once, before the push to the shared branch, and a release of that very commit reuses the run. Sentences it overturns: sprint Step 2 (a verify batch holds only what was developed together in one gate), the same condition near the top of develop and verify and in the comments and code of `next --drive`, verify's per-leg "plus the whole suite", develop's "the project's whole suite green" gate, and the cumulative levels in verify Step 2 and `item.md`. sprint Step 6 already runs `commands.full_gate` once, so what is missing is stages that stop running it themselves. Never left to the end: a migration, who may see or do what, secrets, data that could be lost. A trap to design for: a list of tests drawn from the changed files alone missed eleven browser cases that broke through a shared test helper, so the plan also takes every test importing a helper that uses what changed.
- 2026-12-30 — **most of a 44-hour sprint was waiting for tests, not building.** Run-20261228T053224Z had about 32 hours of stage time over three tickets: 16 develop sessions (22 h) and 16 verify sessions (9 h). About 25 of the 32 hours were spent in or waiting on test commands (measured from the transcripts; it counts waits, so it is an upper figure), which leaves about 7 hours of everything else. The user: "instead of 36 hours of runtime, it should have taken us more like 8 hours for the whole thing. But because we're running the whole suite of tests after every single slice, we are eating up so much time unnecessarily." So develop is where the time goes, more than verify: a slice's build ran every suite, and its verify then ran them again. Belongs with the entry of the same day on choosing tests per ticket, as its measure: a like sprint in about 8 hours (pointer: skills/develop, skills/verify, skills/sprint/SKILL.md, Step 6)
- 2026-12-30 — **the user on when verify sessions are combined, with quality first.** "all of this should back up our core philosophy, which is quality first, effectiveness first, efficiency second. So if running a test is important to make sure that we write quality code and are effective at what we're building and don't end up needing to fix a bunch of bugs later, then those tests are worth it. They are worth the time up front. However, when we're splitting up a ticket into multiple slices and doing all of them in the same sprint, or even when we're doing more than one ticket in the same sprint, if they share files or are similar in any way, we should be smart enough about how we coordinate our sprint that we can combine work for our verify sessions." This reverses two rules of the sprint skill: one verify for each slice that comes back built, and only rows developed together in one gate sharing a verify. The verifier stays a separate session from the builder; what changes is how much it takes at once. One ticket with the two entries before it (pointer: skills/sprint/SKILL.md, Step 2, the sliced ticket and the verify batch; skills/queue/templates/next, --drive)
- 2026-12-30 — **There is no way to capture an outcome with its slices directly.** `./capture` demands an AC1, which an outcome may not hold, so each of five merges in a using project took a throwaway one-slice draft, --split, the child's file overwritten and --restamp. Shape worked out, not built: accept a draft with `status: active`, which needs a rank position and an `## Outcome`, may leave `next:` empty, and is refused if it holds an AC; its row reads `queue`, `ready` until its first child is captured with `parent:`. A second command, `./capture --adopt <id> <parent>`, puts an existing ranked ticket under an outcome, its criteria and digests untouched. **Confirmed by a using project; it needs a row** (pointer: skills/queue/templates/capture; first seen 2026-12-23)
- 2026-12-30 — **A new slice can only go last in its outcome.** `./capture` appends it to the parent's Progress and refuses a position, and `./rank` moves rows, not slices, so a slice that costs whole test runs stood after seven that do not, and moving it is a hand edit of the parent under `./claim`. **Confirmed by a using project; belongs in one row with the entry on capturing an outcome with its slices** (pointer: skills/queue/templates/capture and rank, item.md `parent:`; first seen 2026-12-27)
- 2026-12-30 — **No script changes the title in a ticket's QUEUE.md row, now confirmed by a using project, twice (2026-12-23 and 12-24).** Two entries in FINDINGS-HELD.md, of 2026-11-29 and 2026-12-10, are the same defect: file all three as one row. Shape worked out, not built: `handoff` and `capture --restamp` also write the row's Title cell from the item's `title:` (for a slice's hand-off, the outcome's, never the slice's), `./next --drift` reports a difference, and both writers refuse a title holding a pipe character (pointer: skills/queue/templates/handoff, capture and next)
- 2026-12-30 — **A stale figure in a comment or key of `config.yml` has no named way to be corrected.** The by-hand-lock list names only its `artifact_gates:` rewrite, no script writes the rest, and a retro correcting a suite's running time there had to take the lock on its own reading. The list could name project-owned figures (pointer: references/CONCURRENCY.md, *Lock every write to the backlog directory*)
