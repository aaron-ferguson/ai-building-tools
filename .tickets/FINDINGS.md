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
- 2026-12-03 — sprint run-20261202T013757Z (Traitors-and-Allies), raised by the person: **hard time limits on stage sessions hurt productivity; the supervisor should judge, not a clock.** Step 3 says to launch stages with `setsid nohup … &` and wait with a background waiter. In this cloud harness, `setsid nohup … &` was reaped when its launching Bash call returned (the first queue stage died at about 25 s with no outcome). So the supervisor ran every stage inside a harness background task, whose 2-hour cap kills the stage itself, including a develop stage that is only waiting on a long e2e or mutation run. `setsid -f` (a forked, fully detached session) survives the call. The person's direction: there should be no hard ceiling on a stage's wall-clock. When a waiter's limit is reached, the supervisor should re-arm it and think about what the run is trying to accomplish. If the stage's stream shows it still working (tool calls or test output advancing), let it run however long it needs. Only if it is clearly stuck or broken (no stream progress, a hung process, a dead PID with no outcome) should it intervene: diagnose, fix or resume, and log why. Suggested changes: Step 3 dispatch uses `setsid -f` with a pidfile; the waiter is always re-armable; Step 7 gains a 'stalled vs still running' judgement read from the capture's last-event timestamp in place of any fixed limit. (pointer: Traitors-and-Allies .tickets/runs/dispatch.sh and wait.sh as a working shape)
- 2026-12-08 — **A person-run reproduction brief named no commit, so 20 runs measured old code.** A develop leg's Waiting on brief (the 'Option A' command) asked a person to loop the suite but did not pin the checkout; their 7-of-20 red came from a tree before the fix the brief followed (test line and test count both showed it), costing a re-entry. A Waiting on brief asking a person to run something should name the branch and minimum commit plus a cheap check that the right code ran (expected test count or line), and ask for every red run's failure block, not one (pointer: develop SKILL Step 5 / verify's waiting branch, the Waiting on template).
- 2026-12-08 — **queue had no shape for a row gated on both a person's act and an open ticket.** Traitors-and-Allies 0086 (flip a release flag) waits on the owner's merge and smoke AND logically on 0061; `status: waiting` with a non-done `blocked_by` is reported as drift by `next --drift`, so 0061 went into the Waiting-on brief only. 0087 is the mirror case (blocked_by 0086, plus 'after it has run cleanly for a while', a person's judgement), handled as a claim-time FR telling develop to hand back as waiting. Neither keeps the graph and the person gate both machine-readable (queue SKILL Step 1, 'Something blocked by a non-ticket is not blocked' assumes exactly one of the two).
- 2026-12-08 — verify (Traitors-and-Allies 0083): later Notes & decisions bullets from queue and develop were appended after the item's ## QA evidence section rather than inside ## Notes & decisions — appending notes at end-of-file lands them under whichever section is last, so the QA record and the notes interleave. The notes append should target the Notes section.
