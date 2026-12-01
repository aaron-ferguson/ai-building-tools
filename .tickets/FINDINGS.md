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
- 2026-11-30 — **The sprint supervisor is an autonomous agent working within parameters, not a rulebook that forbids it from making changes** (the user, 2026-11-30, after run-20261130T062412Z; user-requested, so filed, not held). Priority: effective first, efficient second. Every action the supervisor takes adds to the context it re-sends every later turn, so by default it hands work to specialist stage sessions; that is a soft cost rule, not a ban. Exception: a change small enough, or one at the end of a sprint when no more turns are expected (e.g. removing a one-line config key after the tail), the supervisor just makes itself. Hand it out when it would bloat the supervisor's context or is large. When unsure whether a change is the supervisor's to make, do the sprint's work and park a finding asking the person after the sprint, so the toolkit is refined together. Only harmful consequences are hard constraints (e.g. a gated push to main, a release, deleting work); everything else should be soft, judgement-based guidance toward the most effective, then efficient, long-running sprint. To resolve: reword skills/sprint/SKILL.md Step 8 'never writes to the backlog except to park findings' and similar absolutes as soft defaults with this exception, and keep hard wording only for the harmful set.
- 2026-12-01 — design f8f8 (0256): an answered waiting brief has no scripted path back to ready. ./claim refuses a waiting row, the brief's What to do says 'first set status: ready', and CONCURRENCY.md's by-hand-lock list names only Notes lines and blocked_by/Waiting on edits, so the flip (item status plus QUEUE.md row) was done under a by-hand lock in 945599b. A ./claim --answered, or ./handoff accepting waiting->ready, would close it.
- 2026-12-01 — tests/skill-size.test.sh's stale-number check (0035 FR6) reds on a ticket id anywhere in a justification after the leading one, e.g. '(0256)', reporting it as a byte count that will go stale; a re-argument has to cite its ticket only in the argued_at comment. Found by develop 2eab on 0256 S4.
- 2026-12-01 — develop 0261 [020b]: a ticket whose FR edits ../ai-building-conventions had no route to land it — that checkout has no local user.email (its CLAUDE.md says it does), so the commit took the global noreply identity and check-commit-identity.sh refused it (re-authored with the repo's history identity), and its push was refused by the session's git proxy (repo outside the authorized set). A dispatched cross-repo ticket needs the conventions remote in the session's sources, or the sprint must say who pushes it.
- 2026-12-01 — verify [cfa0] 0261: develop's build note recorded ../ai-building-conventions core-drift green, but scripts/check-core-drift.sh exits 1 at the conventions commit c659890 (green at its parent). The script reds on any cited source committed after CONVENTIONS_CORE.md, so a ticket editing a convention file cannot leave that repo green without a core commit. Neither develop nor queue says this for a cross-repo FR, and the QA plan named only check-convention-links.
