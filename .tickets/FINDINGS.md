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

- 2026-11-29 — develop (consumer backlog): ./claim minted its token with xxd, which this cloud image lacks ('claim: 102: xxd: not found'), so a bare ./claim <id> committed nothing; passing a token by hand worked. The same claim then printed 'touches: is unset: 0060 declares no expects:' for an item whose frontmatter carries a 25-entry expects: list — the seeding step misread it.
- 2026-11-29 — (Traitors-and-Allies 0060, develop 51c9): `.tickets/claim <id> --touches <paths>` on an unclaimed row took `--touches` as the token and committed `Claim 0060 [--touches]`; and with no token, the minting path died on `xxd: not found` (a cloud container has no xxd). The skill's Step 1 documents `./claim <id> --touches <path>...` as a first-claim form. Fix: reject a token starting with `-`, and mint without xxd (od -An -N2 -tx1 /dev/urandom). Also: claim said '0060 declares no expects:' though expects: was set (a single very long line).
- 2026-11-29 — A consumer project (develop, sliced ticket): `./claim <id> --touches <paths>` took `--touches` as the claim token and left touches: unset ('declares no expects:' although expects: was a populated flow list), the second leg of one ticket to hit it. The skill text documents `./claim <id> --touches <path>...`; the script's usage line is `claim <id> [token]`. One of them is wrong, and the script should refuse a token starting with '--'.
- 2026-11-29 — 0060 S11 round 2 (develop f969, consumer Traitors-and-Allies): .tickets/claim draws its token with 'head -c2 /dev/urandom | xxd -p'; this cloud image has no xxd, so a bare './claim <id>' dies at line 102 ('xxd: not found') before taking the lock. Passing the token explicitly worked. The token draw should not depend on xxd (od is POSIX).
- 2026-11-30 — (consumer Traitors-and-Allies, retro of sprint run-20261128T041347Z) — **Seven confirmed toolkit proposals from a project's own retro, copied whole into `.tickets/traitors-0060-retro-proposals.md`**: (1) verify's repeat bounces — settle the defect class on round one, re-specify after the second bounce; (2) mutation mechanics in verify Step 3 — a mutant must admit more, never refuse more, equivalence per prior state; (3) a sliced ticket's AC whose clause needs a later slice; (4) clearing an answered `waiting` row; (5) conventions resolution in a cloud container; (6) single-skill gaps incl. sprint backlog writes on a feature-branch sprint and push-at-every-green-point; (7) `--findings-list` merges both buffers while `drain` addresses one (pointer: that file; source Traitors-and-Allies docs/retro-toolkit-proposals.md @ f4065ef)
- 2026-11-30 — (consumer Traitors-and-Allies, sprint supervisor) — **A stage session outlives the harness's 2-hour background-task limit, and the kill is silent.** Three develop/verify sessions were stopped mid-mutation-run; each was resumed with `claude -p --resume`. The fix that held: launch the stage with `setsid nohup` and wait on its PID with a separate re-armable waiter, so only the waiter hits the limit. `skills/sprint/SKILL.md` should dispatch that way (pointer: sprint run-20261128T041347Z run log, stage_killed events)
- 2026-11-30 — (consumer Traitors-and-Allies, sprint supervisor) — **`sprint-ledger.sh record` cannot run when the sprint never logged an estimate**: it refuses without `--estimate-tickets`/`--estimate-tokens` ("a default would forge one"), so a run that skipped the estimate at scope confirmation ends with no ledger entry. The sprint skill should make the estimate a hard step at scope confirmation, or `record` should write actuals-only with the estimate marked absent (pointer: run-20261128T041347Z)
- 2026-11-30 — (consumer Traitors-and-Allies, sprint supervisor) — **A develop session narrowed a contract leg to the ACs' literal names while the item's own text assigned it more** (S11 dropped 3 RPCs; the item assigned the name mirrors, ready/voted_for, the pre-S2 path and more to S11 in six places). The supervisor ruled from the item text and re-dispatched. develop should read every 'goes in <leg>' / 'until <leg>' assignment in the item before scoping a leg, not only the Progress line (pointer: Traitors-and-Allies 0060 Notes, develop f969 round 2)
- 2026-11-30 — queue Step 0's mandatory script re-sync performed work an open ticket owned (a 're-sync the backlog scripts' ticket, ACs unverified). Step 0 is silent on that case; the session re-copied, then noted in the ticket that FR1 landed at queue time and left its ACs owed. Step 0 could say so.
- 2026-11-30 — design (0257, sprint run-20261130T062412Z): queue wrote 'The person has not chosen; design decides' on an architecture question, but design Step 3 forbids an unattended session from making an architecture choice, so the row could only go to a brief. Queue should not promise an unattended decision that design's rule withholds; route such rows straight to a person's brief.
- 2026-11-30 — **`tests/sprint.test.sh` AC26 reads every `#` comment line after `stage_budget_usd:` in the queue template as inside that block, so any digit in a comment placed below it reads as a shipped cap figure.** develop 0240 (sprint run-20261130T062412Z) added a `stage_effort:` block below it whose comment cited "0240" and turned AC26 red on a correct config; moved above instead. A prose-adjacent guard that reds on a placement, not a figure (pointer: `tests/sprint.test.sh` the awk under AC26; `skills/queue/templates/config.yml`).
- 2026-11-30 — design (0257, sprint-dispatched resume): no script resumes a `waiting` row. `./claim` refuses it ('is waiting, not ready') and `./handoff` needs a claim, so setting `status: ready` meant a by-hand lock editing the item and QUEUE.md's status cell, which CONCURRENCY.md says is never edited by hand (commit e3140f8). Design Step 1 has no step for resuming after a person answers a brief.
- 2026-11-30 — develop (0257, sprint run-20261130T062412Z): **skills/sprint/preflight still repairs a clean claude/* branch with git switch main** (tests/sprint-preflight.test.sh AC1), which 0257 made wrong: the backlog scripts now accept the assigned branch, and CLAUDE.md now says a claude/* assignment is no reason to switch to main and one branch per session is enough. Needs a row to drop the switch (pointer: skills/sprint/preflight branch check, 0257 Notes).
