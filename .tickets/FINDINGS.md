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

- 2026-12-12 — sprint (Traitors-and-Allies run-20261212T073909Z): --drive exited 5 (findings tail) right after develop handed in-scope 0104 to next: queue, while its own NOTE said 'dispatching queue to repair the contract'. The tail ran mid-scope, and the in-scope repair rode on the tail's queue sweep. Expected: route the in-scope queue re-entry first and defer the gate until scope is spent (sprint Step 6).
- 2026-12-12 — sprint and verify should choose test levels by judgement, not by a fixed rule (Aaron, 2026-12-12, Traitors-and-Allies run-20261212T073909Z). Every suite can run unattended in a cloud session (ta-test-env starts the local Supabase stack; unit, types, schema, integration, realtime and 78 e2e all passed), but the slow ones take minutes (e2e ~5). What happened: the project said 'e2e is never auto-run, verify asks first', so a sprint-dispatched verify of 0104 (qa_level e2e) could not ask anyone and left the ticket waiting with no code owed. Wanted: the sprint coordinator and verify decide per ticket and per sprint when each level earns its time — run a slow suite, or one spec of it, when it covers what a faster test cannot (a real database, the change signal, browser layout and multi-device flow); in a multi-ticket sprint it may be right to defer the full suite and run it once over all the changes together before the branch goes to main, and sometimes right to run part of it sooner (a ticket whose risk only e2e sees, or one a later ticket builds on). The full suite (npm run test:everything) is required before any push to main, which deploys production; the pre-push hook enforces it. Today neither skill states this: verify's level is fixed by qa_level, and sprint has no notion of a sprint-end full-suite gate.
- 2026-12-13 — develop 0102 (Traitors-and-Allies, 9dde): develop Step 1 says widen touches: with './claim <id> <token> --touches <path>...', but claim REPLACES the list with exactly the paths named (its own output says so), so passing only the new path silently dropped the nine held ones until re-run with all ten. The same pair of re-scope calls also left .tickets/.lock/held-by = 'claim 0102 by 9dde' behind with no claim process running; the next ./park refused on it, naming the session's own token. Which of the two calls leaked it was not isolated.
- 2026-12-13 — queue 0102 (5e68) — **A done ticket whose contract the person overturned has no single queue row.** ./reopen always lands at verify and unticks every AC, while the re-specify rule unticks only the ACs it touches. Composed ./reopen + ./claim + re-tick the 14 untouched ACs by hand + ./handoff develop (the Sibling-consequences (b) shape). Candidate: a ./reopen --respecify <stage> form, or a queue Step 1 row naming that composition.
- 2026-12-13 — **`./claim <id> <token> --touches <path>...` on a ticket already held replaced `touches:` with the paths named instead of widening it.** develop Step 1 says to widen `touches:` with that command, and claim's own stderr says "widen it with ./claim <id> <token> --touches <path>..."; a Traitors-and-Allies develop leg (0105, fe20) passed three new paths and the item's 15 declared paths became 3, recovered only because the session read the field back and re-declared all 18. Either the wording should say the list is replaced (name every path) or the held-ticket form should union. (pointer: Traitors-and-Allies commits 318d91e then 956eb69)
- 2026-12-13 — verify 0105 (f2b8): Step 5's waiting branch is written for 'ACs only a person can clear', but here every AC was scripted-green and the only person-owed check was an NFR row whose 'How it would red' names the qa_manual device check. Took waiting by analogy and ticked all 15 ACs; the skill does not say whether an NFR row's device guard holds the close the way a device AC does.
- 2026-12-13 — queue (8c22, Traitors-and-Allies 0101): the Step 1 table has no row for re-specifying a done ticket as a repair that needs new code. ./reopen is the only way back and always sets next: verify, so the path was reopen, then claim, amend, and handoff develop. That worked, but it was invented here, not read from a row.
- 2026-12-13 — **queue had no scripted path to re-specify a `waiting` row held at `next: verify` back to `develop`.** Traitors-and-Allies 0105: the person answered the `## Waiting on` with a layout change. `./claim` refuses any row not `ready`, so the claim/amend/handoff path is shut; `./capture --restamp` commits the item only, never the QUEUE.md row; and Step 1's table has no row for 'a waiting verify row whose answer changes the contract'. Done by hand under `mkdir .lock`: the item's next/status, the QUEUE.md row (`verify | waiting` to `develop | ready`), the digest from `./next --ac-digest`, one pathspec commit (f3e78b2). `./next --drift` clean after. The hand edit to QUEUE.md is the thing CONCURRENCY.md says never to do.
- 2026-12-14 — verify 0105 (d770): a verify resumed from an answered ## Waiting on has no scripted path. ./claim refuses a 'waiting' row ('is waiting, not ready'), Step 1 says there is no by-hand claim, and neither verify nor handoff/reopen names how the answer moves the row to ready. The session recorded the answer, deleted the section and flipped status by hand under a mkdir lock, as an earlier 0060 resume did (a project-side finding parked 2026-11-20 said the same, so this is a recurrence).
