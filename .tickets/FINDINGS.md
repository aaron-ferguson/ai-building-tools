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

- 2026-12-13 — sprint run-20261213T205406Z: supervisor ran 10.3 turns/cycle against a budget of 3. Two extra turns came from a harness Stop hook demanding a push of a stage's claim commit while that stage was still running (the supervisor's turn ends after dispatch, the stage commits its claim, the hook fires). Step 4 only pushes after an outcome; pushing claim commits inside the waiter would avoid those turns.
- 2026-12-13 — develop 0102 (Traitors-and-Allies, 9dde): develop Step 1 says widen touches: with './claim <id> <token> --touches <path>...', but claim REPLACES the list with exactly the paths named (its own output says so), so passing only the new path silently dropped the nine held ones until re-run with all ten. The same pair of re-scope calls also left .tickets/.lock/held-by = 'claim 0102 by 9dde' behind with no claim process running; the next ./park refused on it, naming the session's own token. Which of the two calls leaked it was not isolated.
- 2026-12-13 — queue 0102 (5e68) — **A done ticket whose contract the person overturned has no single queue row.** ./reopen always lands at verify and unticks every AC, while the re-specify rule unticks only the ACs it touches. Composed ./reopen + ./claim + re-tick the 14 untouched ACs by hand + ./handoff develop (the Sibling-consequences (b) shape). Candidate: a ./reopen --respecify <stage> form, or a queue Step 1 row naming that composition.
- 2026-12-13 — **`./claim <id> <token> --touches <path>...` on a ticket already held replaced `touches:` with the paths named instead of widening it.** develop Step 1 says to widen `touches:` with that command, and claim's own stderr says "widen it with ./claim <id> <token> --touches <path>..."; a Traitors-and-Allies develop leg (0105, fe20) passed three new paths and the item's 15 declared paths became 3, recovered only because the session read the field back and re-declared all 18. Either the wording should say the list is replaced (name every path) or the held-ticket form should union. (pointer: Traitors-and-Allies commits 318d91e then 956eb69)
- 2026-12-13 — verify 0105 (f2b8): Step 5's waiting branch is written for 'ACs only a person can clear', but here every AC was scripted-green and the only person-owed check was an NFR row whose 'How it would red' names the qa_manual device check. Took waiting by analogy and ticked all 15 ACs; the skill does not say whether an NFR row's device guard holds the close the way a device AC does.
- 2026-12-13 — queue (8c22, Traitors-and-Allies 0101): the Step 1 table has no row for re-specifying a done ticket as a repair that needs new code. ./reopen is the only way back and always sets next: verify, so the path was reopen, then claim, amend, and handoff develop. That worked, but it was invented here, not read from a row.
- 2026-12-13 — **queue had no scripted path to re-specify a `waiting` row held at `next: verify` back to `develop`.** Traitors-and-Allies 0105: the person answered the `## Waiting on` with a layout change. `./claim` refuses any row not `ready`, so the claim/amend/handoff path is shut; `./capture --restamp` commits the item only, never the QUEUE.md row; and Step 1's table has no row for 'a waiting verify row whose answer changes the contract'. Done by hand under `mkdir .lock`: the item's next/status, the QUEUE.md row (`verify | waiting` to `develop | ready`), the digest from `./next --ac-digest`, one pathspec commit (f3e78b2). `./next --drift` clean after. The hand edit to QUEUE.md is the thing CONCURRENCY.md says never to do.
- 2026-12-14 — verify 0105 (d770): a verify resumed from an answered ## Waiting on has no scripted path. ./claim refuses a 'waiting' row ('is waiting, not ready'), Step 1 says there is no by-hand claim, and neither verify nor handoff/reopen names how the answer moves the row to ready. The session recorded the answer, deleted the section and flipped status by hand under a mkdir lock, as an earlier 0060 resume did (a project-side finding parked 2026-11-20 said the same, so this is a recurrence).
- 2026-12-13 — **`tools/release --bump` skipped the bump and pushed new bytes under an already-published version.** Step 4 compares local plugin.json with the oldest recorded install (a `project` entry at 0.9.49 whose directory no longer exists, which step 9 itself skips), so local 0.9.61 == origin 0.9.61 read as "newer" and the release reported verified; machines holding 0.9.61 in cache would get nothing. The gate should also require local > the remote version (pointer: tools/release step 4) Again at 0.9.63 the same day (installs at 0.9.61, origin at 0.9.62): bumped by hand.
- 2026-12-14 — sprint supervisor (run-20261213T080633Z, Traitors-and-Allies): next --drive printed 'NOTE 0105 bounced from develop to next: queue — dispatching queue to repair the contract' and then 'DISPATCH retro, then queue' with exit 5, while in-scope 0105 sat at next: queue, ready. The NOTE and the decision line disagree (same defect as the drained 2026-12-12 entry about 0104, so it recurred). Expected: exit 0 DISPATCH queue 0105 until no scope ticket is dispatchable.
- 2026-12-14 — sprint supervisor (run-20261213T080633Z, Traitors-and-Allies): nothing in the loop observes a deployment. 0101 (close_by: develop) pushed a vercel.json whose ignoreCommand exceeded Vercel's 256-char schema limit, and every branch preview went ERROR for ~10 hours; the supervisor then relayed a preview URL to the person for a qa_manual check without reading its state, and the person found it failed. Stage sessions cannot reach mcp.vercel.com (proxy 403), so only the supervisor can. Proposal: before relaying any preview URL, and after any push touching deploy config, the supervisor reads the deployment state (Vercel list_deployments or gh commit statuses) and treats ERROR as a bounce of the ticket that last touched deploy config; a ticket that changes deploy config should close only on an observed READY.
- 2026-12-15 — design 0027 [bf4f]: the ticket's own AC3 (written by an earlier design pass under an older skill) required 0029/0033 restamped in the same commit as the decision, which the current design skill forbids (a stage writes only the item it holds); design had to rewrite its own AC3 to route via queue. Nothing re-checks a held item's ACs against the stage rules that will run them. (originally parked 2026-12-06 on claude/mandata-sprint-findings-20261207; recovered when that branch was cleaned up)
- 2026-12-15 — queue 0027/0028 [cc73]: queue Step 1's sibling-consequences row ends with './handoff <id> <token> develop' (or design on a (c)). That has no correct answer when the held item is itself a design-decision ticket (qa_level: verify, nothing to build): develop would claim it, find no code and hand it straight to verify. Both items were routed to verify instead, by analogy with Step 2's third exit (criteria-only re-specify → verify), with the reason in their Notes. The row could name verify where the held item's FRs build nothing. (originally parked 2026-12-06 on claude/mandata-sprint-findings-20261207; recovered when that branch was cleaned up)
- 2026-12-15 — queue 0027/0028 [cc73]: a new child of a legacy project ticket (status active, a hand-kept Children table, no ## Progress, every existing child carrying parent: and its own QUEUE row) cannot be captured as a sibling of those children. './capture' treats any draft with parent: as a rowless slice, which would have hidden two new tickets from the queue. Captured both with parent: empty and relates: <project> instead, and noted it in the project's table. Step 1's new-slice row assumes the epic model, and nothing says what to do for a pre-0243 project parent. (originally parked 2026-12-06 on claude/mandata-sprint-findings-20261207; recovered when that branch was cleaned up)
- 2026-12-15 — design (Mandata 0045, 80e7): a decision brief the person accepted 'exactly as written' contradicted itself — Option A/point 5 put the backup key 'never in CI', point 7 asked for an automated monthly CI restore drill, which needs it. Nothing in design Step 3's brief layout asks the author to cross-check the Recommendation's points against each other before the person sees them; the resuming session had to pick a reading and escalate. (originally parked 2026-12-06 on claude/mandata-sprint-findings-20261207; recovered when that branch was cleaned up)
- 2026-12-15 — verify: `./claim <id> 2>&1 | head -1` committed the claim, then died on SIGPIPE writing its later lines, and left `.tickets/.lock` held (`held-by: claim <id> by <token>`); the next `./close` refused on it. `templates/claim` (and `close`) trap `EXIT INT TERM` only, so an untrapped PIPE skips the release. Fix candidates: add PIPE to the trap, or release before printing the trailing notes; skills could also say never to truncate a backlog script's output with `| head`. (originally parked 2026-12-06 on claude/mandata-sprint-findings-20261207; recovered when that branch was cleaned up)
- 2026-12-15 — **queue's sibling-consequence path (a) has no route for a `waiting` sibling.** A project's design pass listed a one-id Notes fix for a sibling at `next: develop`, `status: waiting`, unheld. Step 1 row (a) says `./claim <id>`, but `claim` refuses any non-ready row: `<id> is 'waiting', not ready — pick another row`. Resolved by a hand Notes edit under the lock (Step 6 permits Notes lines on unheld items), which contradicts CONCURRENCY.md *A stage writes only the ticket it holds*. Either `claim` should accept a `waiting` row for `queue`, or row (a) should name the hand-edit path for it. (originally parked 2026-12-07 on claude/mandata-sprint-findings-20261207; recovered when that branch was cleaned up)
- 2026-12-15 — **Confirms the 2026-12-07 `waiting`-row entry from a second path: answering a `waiting` row's brief.** `./claim 0049` refused ("0049 is 'waiting', not ready — pick another row"), and `./capture --restamp` commits only the item. So the row's move from `waiting` to `blocked` (a `blocked_by:` added with the answer) and its new title were a hand edit to QUEUE.md under a hand-made `.lock`. Step 1's waiting row says how to *enter* `waiting`; no script or step covers leaving it on an unclaimed item. Seen on a consumer project's supervised queue re-specify. (originally parked 2026-12-07 on claude/mandata-sprint-findings-20261207; recovered when that branch was cleaned up)
- 2026-12-15 — verify 0043 (Mandata): develop found AC4 unsatisfiable as written (its grep must match the db push --dry-run line FR1 requires), reinterpreted it in Notes and handed to verify 'flagged for verify'; verify cannot pass reinterpreted text, so it cost a verify session to route to queue. develop has no stated branch for a self-contradictory AC: it should hand to queue before building, or at hand-off. (originally parked 2026-12-07 on claude/mandata-sprint-findings-20261207; recovered when that branch was cleaned up)
