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

- 2026-11-30 — **A skill-prose ticket has no resolvable `qa_level` here: `review` is the level queue Step 2 names for it, but this repo's `config.yml` has no `review:` block, so verify must refuse it.** Open 0255 and 0259 declare `review` anyway; the queue sweep filed 0261-0263 at `verify` with QA-time greps that are not committed guards, to stay inside *No new guard greps prose*. Either the repo configures a review checklist or queue says what a prose-only ticket uses here (pointer: .tickets/config.yml, skills/queue/templates/config.yml review block, items 0255, 0259)
- 2026-11-30 — **`expects:` cannot name a file in a sibling repo the ticket edits: `./next --drift` reports `../ai-building-conventions/testing-conventions.md` as existing nowhere, and `--drive` escalates on it.** The queue sweep dropped the entry from 0261 and left the file named only in its FRs, so a collision check cannot see it (pointer: skills/queue/templates/next expects drift, item 0261)
- 2026-11-30 — sprint supervisor (run-20261130T062412Z): a stage dispatched with run_in_background and no explicit timeout inherits the Bash tool's 10-minute default, which would kill any develop longer than that; the supervisor caught it and re-dispatched within seconds (logged stage_killed). Step 3 should say to pass the 2-hour background timeout on every dispatch call (related: 0259).
