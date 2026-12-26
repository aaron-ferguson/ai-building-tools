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

- 2026-12-22 [->0277] — **retro (sprint tail, a using project) deferred eight confirmed skill lessons because tests/skill-size.test.sh refuses each destination at its margin** (queue 59064 bytes, cap 59095; prototype 30356, cap 30361; design 20168, goal 20190), so each file needs a relocation first. Destinations opened, by file: queue Step 1 re-specify row — an answered waiting row resumes with ./reopen <id> --resume queue before ./claim (three passes improvised it, 2026-12-16/18/20; verify got the same line this pass); queue Step 1 sibling-consequences path (a) — a blocked sibling, which ./claim refuses, is amended unclaimed then ./capture --restamp (2026-12-21); queue's absence-assertion paragraph — check an absence AC against the same ticket's other ACs and the live code (0087 AC1 vs AC2, 2026-12-19); queue 'Set next now' — a new ticket that only observes code built and verified elsewhere enters at next: verify (0116, 2026-12-18); prototype Level 2 'From a base product' — scope simulated OS chrome away from the product's global element rules and window-pinned header (0111, 2026-12-16); design Step 1 — a brief the person superseded rather than answered is deleted with a dated Notes line (0112, 2026-12-20); design Step 3 unattended — a question with fact and taste parts decides the fact parts and briefs the rest (0122, 2026-12-20); design Step 4 — a prototype the decision updates is expected scope though ./handoff reports it touched but undeclared (twice, 2026-12-21). Cheaper reach for the first: ./claim's 'is waiting, not ready' refusal could itself name ./reopen <id> --resume.
- 2026-12-26 — (design 0282) — `handoff <id> <token> develop --slice S<n>` from verify accepts the CLOSING leg: on a fixture whose `slice:` is its last slice S3 it ticked all three slices, left the row at develop/ready with nothing to build and no close, and `--drive --completed verify:<id>` then dispatched develop. 0282 FR2 refuses this on the new verify -> queue route only; the same guard, naming `./close`, belongs on this one. Observed on a scratch fixture, no real ticket hit it.
- 2026-12-26 — (develop 0274) — **`tests/next.test.sh` is not safe to run twice at once.** Its `add_tools_repo` fixture lives at a fixed name beside the `mktemp -d` directory (`../toolsrepo`), so a mutation run beside a suite run in the same `TMPDIR` reds `0060 AC10` with a count from the other run. A separate `TMPDIR` per run avoids it; the file is also 118 s of a serial run, and splits cleanly at `scaffold` boundaries (912 assertions either way).
- 2026-12-26 — (develop 0070) — **`tests/citations.test.sh` 0189 AC1 reds on any uncommitted new citation.** It compares the count in a worktree of HEAD with the count in the checkout, so a session that runs the whole suite before committing a file citing one more item or convention sees one red (41 against 44) that the commit clears. The message names two counts and not the cause; saying the checkout holds uncommitted citations would save the look.
- 2026-12-26 — (develop 0276) — **a script re-sync whose commit git refuses leaves the copies in the tree, and the next run then prints OK over uncommitted scripts.** Behaviour kept from preflight's old copy; it prints FAILED once and nothing reports it after that (pointer: skills/queue/sync-scripts copy_and_commit)
- 2026-12-26 — (verify 0276) — **`tools/harvest-usage.sh` has no rate for `claude-opus-5-6`, so a session on it harvests as 0.00 USD, listed as unpriced.** A stage on that model cannot report its cost, and the sprint spend estimates have no figure to compare (pointer: the RATES table in tools/harvest-usage.sh)
- 2026-12-26 — (sprint supervisor) — **the suite in `commands.unit_by_file` runs its 52 files one at a time; run three at a time on a 4-core host it took 2m13s with the same 5,242 cases passing.** `tests/next.test.sh` alone is 127 s of that, so splitting it is what would lower it further (pointer: commands in .tickets/config.yml, baseline check in skills/sprint/SKILL.md Step 1)
- 2026-12-26 — (sprint supervisor) — **the ledger block for run-20261226T133920Z records tokens and USD as unpriced although every stage capture holds the CLI's own `total_cost_usd`.** The eight stage sessions sum to USD 21.61 there against an estimate of 29.15, so `record` could fall back to the capture when a model has no rate (pointer: labelled() in tools/sprint-ledger.sh)
