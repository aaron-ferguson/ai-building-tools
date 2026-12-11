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

- 2026-12-09 — retro (consuming project, sprint run-20261202T013757Z): the dispatch told retro to hand units of work to queue in .tickets/runs/retro-to-queue-<date>.md instead of ./capture, and that project gitignores .tickets/runs/. So every drained work entry's only copy is an untracked file until queue files it; a lost checkout loses eight project rows and nine tools rows with nothing in git but the drain commits. retro Step 4 has no case for a person-directed hand-off file; it should say the file is committed (or the work filed) before the entries drain.
- 2026-12-09 — **queue's amend-first rule has no answer when the served row is in the current sprint.** Traitors-and-Allies queue pass over the retro hand-off: five items served 0078's outcome ("no test that lies"), but the supervisor ruled none join the current sprint and 0078 is a sprint row. Amending widened the sprint silently; the pass reverted and minted 0100 instead. queue Step 2 could say that a row in a confirmed sprint scope is amended only with the person's say, else a sibling is minted and cross-referenced.
- 2026-12-10 — **No script retitles a QUEUE.md row.** Re-specifying 0266 at the person's direction changed its title; `handoff` and `capture --restamp` rewrite Next/Status or the item only, so the row's Title cell took a hand edit under a hand-taken lock (322cee3), which queue's *every backlog write is a script call* forbids. Either a retitle path or a stated rule that the Title cell follows the item.
- 2026-12-10 — verify 0266 — AC1's red ('setsid nohup … &' reaped at ~25 s) did not reproduce in a claude-code cloud harness: the backgrounded sleep survived and only $! was dead (setsid forked off it). The reaping is harness-specific; an AC citing a red measured on one host should name the host, or the red reads as unreproducible elsewhere.
- 2026-12-10 — sprint run-20261210T152138Z (supervisor): after develop 0266 returned, `./next --drive --completed develop:0266` printed `DISPATCH  verify 0255 0266` — one verify batch over two rows that were never developed together (0255 was a design-only re-entry, 0266 its own develop gate), which sprint Step 2 names as the one verify-batching mistake to avoid. The supervisor split it by hand (gate_decision event in the run log). Either --drive should batch verify only over rows one develop dispatch built (it would need the run's develop sets, e.g. via --completed history or a --gate flag), or Step 2 should say the supervisor trims the printed verify set.
- 2026-12-11 — develop 0268: skills/sprint/preflight's `json_field name < .claude-plugin/plugin.json 2>/dev/null` prints 'cannot open .claude-plugin/plugin.json' on stderr in every consuming project, because the < redirection fails before 2>/dev/null applies; swap the order. Seen in tests/sprint-preflight.test.sh output; no row covers it.
- 2026-12-11 — develop 0271: tests/backlog-scripts-installed.test.sh's early_close scan treats every single-quoted shell string as an awk program, so a plain printf message containing ' ##' (e.g. '## Waiting on') reds as a 'quote defect'; worded around it in skills/queue/templates/next. A false positive class for any script message naming a markdown heading.
- 2026-12-11 — verify 0267 (f896): skills/sprint/SKILL.md's supervisor escalation list (*It escalates a design question or a narrowed contract*) names 'a repair that would narrow the outcome' as an escalation with no exception for a narrowing the person already recorded and dated in the item, which queue Step 1 Re-specify and the sprint bounce prompt now write unattended (0267); a supervisor reading it literally could escalate before dispatching that queue session.
- 2026-12-11 — verify 0273: skills/design/SKILL.md Step 3's unattended paragraph now lists 'turns on an unverified fact' as a brief trigger, yet still ends 'Fact-turning questions you still decide.' Read with the Step 3 bullet the intent is clear (a checkable fact is decided, an unverified one the choice turns on is briefed), but the closing sentence alone reads as the opposite; 'Questions turning on a fact you checked you still decide' would remove it. Not a fail: AC2's red clause is not met.
