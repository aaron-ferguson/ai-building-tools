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

- 2026-12-02 — design 0255 [998f]: the ticket's Open design question told design to 'file any implement work as further siblings under 0128', which design Step 4 forbids (a stage writes only the item it holds; new siblings go through queue via a sibling-consequence handoff). Moot here since nothing was filed, but queue can author design instructions the design skill cannot follow.
- 2026-12-02 — develop (run-20261202T003646Z): 0253 renamed sprint-ledger record's --estimate-wall to --estimate-active/--estimate-elapsed/--estimate-interruptions and 0265 reworded sprint Step 8; neither ticket's expects: names CHANGELOG.md, so the ## Unreleased behaviour notes tools/release requires are still owed for both. A ticket that changes what a session sees has no step that writes its changelog line.
- 2026-12-02 — develop 0265: `./claim <id> <token> --touches` refuses on the session's own in-progress row ('not ready'), so develop Step 1's 'widen touches: the moment the work reaches further' has no script path after the claim; widened by hand under .tickets/.lock instead.
- 2026-12-02 — sprint run-20261202T003646Z: supervisor averaged 8.1 turns/cycle against a budget of 3. The excess was mostly the harness Stop hook demanding a push after every stage claim commit (one turn each) and once demanding a commit of a running develop's uncommitted tree, which the supervisor must refuse. A dispatch-time push of claim commits, or a hook that ignores a tree held by a live stage, would remove those turns.
- 2026-12-02 — develop 0254: tools/cost-by-category.sh keeps its own RATES copy (deliberately duplicated, per its header) and it has drifted from tools/harvest-usage.sh: no claude-opus-5-5 (the default model), no claude-sonnet-5-5 or claude-haiku-5-5, claude-sonnet-5 at 3.00/15.00 where the published rate is 2.00/10.00, and a global 0.1x cache read where opus-5-5 and sonnet-5-5 are 0.05x. Every category figure over a current sprint is unpriced or mispriced. 0254's Out of scope excluded it; it still needs a row.
- 2026-12-02 — sprint run-20261202T033918Z (supervisor): (1) Step 5 never states the outcome event's shape. I logged the stage object nested under an "outcome" key, and sprint-ledger.sh record silently reported CLOSED none and FINDINGS parked 0 until I flattened it. record could refuse an outcome event that has no tickets field. (2) After claude plugin update 0.9.54->0.9.57, tools/release verify still reported 'bytes ok' against 8b80270 (0.9.54) while installed_plugins.json named 0.9.57 at the right path. (3) The supervisor ran 15 turns per cycle against a budget of 3, over a 1-ticket scope where preflight, shallow-clone triage and the install update dominated. (4) In a shallow clone, preflight reports 'checkout diverged 50/50' and an ASK to merge main; git fetch --unshallow showed main was only behind. Preflight could check git rev-parse --is-shallow-repository first.
- 2026-12-06 — design 0027 [bf4f]: the ticket's own AC3 (written by an earlier design pass under an older skill) required 0029/0033 restamped in the same commit as the decision, which the current design skill forbids (a stage writes only the item it holds); design had to rewrite its own AC3 to route via queue. Nothing re-checks a held item's ACs against the stage rules that will run them.
- 2026-12-06 — queue 0027/0028 [cc73]: queue Step 1's sibling-consequences row ends with './handoff <id> <token> develop' (or design on a (c)). That has no correct answer when the held item is itself a design-decision ticket (qa_level: verify, nothing to build): develop would claim it, find no code and hand it straight to verify. Both items were routed to verify instead, by analogy with Step 2's third exit (criteria-only re-specify → verify), with the reason in their Notes. The row could name verify where the held item's FRs build nothing.
- 2026-12-06 — queue 0027/0028 [cc73]: a new child of a legacy project ticket (status active, a hand-kept Children table, no ## Progress, every existing child carrying parent: and its own QUEUE row) cannot be captured as a sibling of those children. './capture' treats any draft with parent: as a rowless slice, which would have hidden two new tickets from the queue. Captured both with parent: empty and relates: <project> instead, and noted it in the project's table. Step 1's new-slice row assumes the epic model, and nothing says what to do for a pre-0243 project parent.
- 2026-12-06 — design (Mandata 0045, 80e7): a decision brief the person accepted 'exactly as written' contradicted itself — Option A/point 5 put the backup key 'never in CI', point 7 asked for an automated monthly CI restore drill, which needs it. Nothing in design Step 3's brief layout asks the author to cross-check the Recommendation's points against each other before the person sees them; the resuming session had to pick a reading and escalate.
- 2026-12-06 — verify: `./claim <id> 2>&1 | head -1` committed the claim, then died on SIGPIPE writing its later lines, and left `.tickets/.lock` held (`held-by: claim <id> by <token>`); the next `./close` refused on it. `templates/claim` (and `close`) trap `EXIT INT TERM` only, so an untrapped PIPE skips the release. Fix candidates: add PIPE to the trap, or release before printing the trailing notes; skills could also say never to truncate a backlog script's output with `| head`.
- 2026-12-07 — **queue's sibling-consequence path (a) has no route for a `waiting` sibling.** A project's design pass listed a one-id Notes fix for a sibling at `next: develop`, `status: waiting`, unheld. Step 1 row (a) says `./claim <id>`, but `claim` refuses any non-ready row: `<id> is 'waiting', not ready — pick another row`. Resolved by a hand Notes edit under the lock (Step 6 permits Notes lines on unheld items), which contradicts CONCURRENCY.md *A stage writes only the ticket it holds*. Either `claim` should accept a `waiting` row for `queue`, or row (a) should name the hand-edit path for it.
- 2026-12-07 — **Confirms the 2026-12-07 `waiting`-row entry from a second path: answering a `waiting` row's brief.** `./claim 0049` refused ("0049 is 'waiting', not ready — pick another row"), and `./capture --restamp` commits only the item. So the row's move from `waiting` to `blocked` (a `blocked_by:` added with the answer) and its new title were a hand edit to QUEUE.md under a hand-made `.lock`. Step 1's waiting row says how to *enter* `waiting`; no script or step covers leaving it on an unclaimed item. Seen on a consumer project's supervised queue re-specify.
- 2026-12-07 — verify 0043 (Mandata): develop found AC4 unsatisfiable as written (its grep must match the db push --dry-run line FR1 requires), reinterpreted it in Notes and handed to verify 'flagged for verify'; verify cannot pass reinterpreted text, so it cost a verify session to route to queue. develop has no stated branch for a self-contradictory AC: it should hand to queue before building, or at hand-off.
