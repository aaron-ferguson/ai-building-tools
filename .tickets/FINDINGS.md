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

- 2026-12-19 — verify, a sliced ticket's leg: the leg's ACs passed, but an AC the NEXT slice owns contradicts a passed one (the 0087 AC1/AC2 case parked above). handoff has no verify→queue --slice route, only verify→develop --slice, so the pass goes to develop with a note that its first act is a queue hand-off naming the AC. Either add the route, or have verify Step 5 name this case.
- 2026-12-19 — verify (closing leg of a sliced ticket): an earlier leg's verify saw a deferred AC's count fall below the AC's literal exception (a flag-on test folded away, where the exception names only flag-off removals), and recorded an explanation in its QA evidence instead of flagging the shortfall. The closing verify then had to FAIL on it, a whole develop and e2e verify round later. The verify skill's deferral rule (Step 5, a clause only a later slice can make true) says nothing about a deferred AC an earlier leg already observed failing: whether it hands that back at once, or at least names it as owed against the AC's text, is unstated.
- 2026-12-18 — queue Step 2 'Set next now' allows a ticket entering the pipeline only next: design or develop; verify is named only for a row re-entering with code built. A new ticket that is purely a device observation of code already built and verified elsewhere (Traitors-and-Allies 0116, split from 0111's narrowed Android checks) fits neither entering exit. Chose next: verify by analogy with the re-entry exit; the skill had no stated answer.
- 2026-12-20 — design 0122 (Traitors-and-Allies, unattended): a three-part question where two parts turned on fact and one on taste. Step 3 says to decide fact questions and brief taste ones, but Step 4 only describes writing FRs, ACs and ac_digest on a waiting row for a brief the person answered in part. It does not cover a session that decides some parts itself and then releases the row waiting. I recorded FR1-7, AC1-6 and ac_digest, and briefed the rest. Is that the intended shape?
- 2026-12-20 — design (unattended, /sprint): Step 3 says an unattended pass never records an architecture decision. A sprint dispatch told it to record a caching-trigger choice (service worker for every visitor), which is architecture, as a recommendation with criteria for the person to review, if the person's stated goals settle it. The skill has no 'record a recommendation, pending review' path between 'decide' and 'brief and wait'. The pass followed the dispatch and labelled the entry 'recommendation for Aaron to review'.
- 2026-12-20 — queue re-specify (2026-12-20, Traitors-and-Allies 0117): a waiting row the person answered has no scripted way back to ready. ./claim refuses it ('0117 is 'waiting', not ready — pick another row'), ./capture --restamp edits only the item and leaves the QUEUE.md status stale, and Step 1's re-specify row assumes ./claim works. The only path was a by-hand lock that edits QUEUE.md's Status cell, which CONCURRENCY.md's 'Never rewrite QUEUE.md by hand' forbids. The precedent is b79a0a8 in that repo. Candidate: let ./claim take a waiting row whose ## Waiting on is marked answered, or give ./handoff an unclaimed 'answered' mode.
- 2026-12-20 — verify (2026-12-20, Traitors-and-Allies): Step 3's 'a second worktree isolates files, not a port' gives no working probe. In the cloud image ss and netstat are absent, so 'ss -ltn | grep :8000 || echo free' printed 'free' while a checkout's dev server held the port, and a whole mutation batch read green against the wrong tree. A probe that works everywhere: curl -s -o /dev/null -w '%{http_code}' http://localhost:<port>/, plus 'pgrep -f <server>' and reading /proc/<pid>/cwd. Candidate: name that probe in the skill, and require a fresh port with reuse off for mutation runs.
- 2026-12-20 — design 0112 (e87a): a row resumed to design still carried another stage's `## Waiting on` brief (verify's AC16 device check) that the person's message superseded rather than answered. Step 1 covers only an answered brief (move the answer to Notes, delete it) and a partly answered one, so whether a superseded brief is deleted, kept, or re-briefed had no stated answer. Deleted it, with a dated Notes line saying it was neither answered nor observed.
- 2026-12-20 — **(verify 4ec2, Traitors and Allies 0099) `./handoff <id> <tok> verify` accepted a develop -> verify hand-off without `--slice` on a ticket whose `## Progress` holds one slice, leaving `slice:` empty; `./close` then refused the closing verify ("ends at slice: <empty>, not at its last slice S1"), with every AC green.** The refusal surfaces one stage late and costs a develop session plus a second verify, because verify has no supported way to set `slice:`; `handoff` could refuse develop -> verify without `--slice` on a sliced ticket, or default it to the last slice when only one remains (pointer: templates/handoff, the develop -> verify transition; templates/close, the seventh refusal).
- 2026-12-20 — (verify, a using project) — A sprint dispatch prompt told verify that a person had 'observed AC<n> passing', while the item's own notes said that report did not cover two of the AC's clauses, and a third clause had been rewritten after it. verify Step 3's device-AC rule caught it, because it reads the item and not the prompt. But nothing in sprint stops a dispatcher from summarising a person's partial device report as a pass, and a verify that trusted the prompt would have closed on that report. Candidate: sprint's dispatch should quote where the observation is recorded rather than restate its verdict.
- 2026-12-20 — (verify 3a6a, 0111, 2026-12-20) A sprint closing dispatch relayed a person's device reply as covering a multi-clause qa_manual AC whole, when the reply answered one clause of four (the paste step, not the link landing, the install steps or the join). The verify pass had to route back to waiting. sprint's relay of a person's answers has no rule to map the reply clause by clause onto the AC's own outcomes before dispatching a close, so the gap surfaces only in verify, one session later.
- 2026-12-21 — (design 76d8, Traitors-and-Allies 0112, sprint) the sprint's design dispatch offered 'if too large, hand off for queue to split it' on an item with no parent:, but design Step 4 says an outcome never asks to be split (0256): the dispatch offered a route the skill forbids. Resolved by keeping the work in the item.
- 2026-12-21 — (develop eb7d, Traitors-and-Allies 0112, sprint dispatch) The dispatch prompt said 'Baseline green at HEAD 239bafa', but HEAD was bce5e83 and 239bafa is ~217 commits older — the supervisor's baseline SHA was stale, so a stage trusting it would attribute reds against the wrong tree. Nothing here depended on it; the stage ran its own whole suite.
- 2026-12-21 — (design da5f, Traitors-and-Allies 0112, sprint dispatch) — The sprint's design dispatch prescribed the release stage ('Hand the row to next: develop'), but the decision it described had sibling consequences (0124 FR6, FR11 and AC5 name the removed plain-text code), so design Step 4 required ./handoff ... queue. The dispatch only knew that 0124 was blocked_by the ticket, not that 0124's text cited the removed feature. Proposed: a sprint dispatch to design names the release stage as 'develop unless Step 4 finds a sibling consequence', or skips naming it, rather than stating a stage the skill may have to overrule.
- 2026-12-21 — (queue f9a3, sibling consequences) — the queue skill's Sibling consequences row, path (a), says `./claim <id>`, amend, `./handoff`; but `./claim` refuses a sibling whose row is `blocked` ('is blocked, not ready'), and a design pass that orders a sibling after the held item makes exactly that case. I took the unclaimed route instead (amend, then `./capture --restamp <id>`), which the skill names for Amend but not for (a). Path (a) should name it for a blocked sibling.
- 2026-12-21 — (design 8b2c, a project's 0112) ./claim tells a design pass it 'holds no file scope' and 'writes only its item', but a design pass told to keep a prototype in step with its decision writes prototypes/<id>-*/ too, and ./handoff then reports it as 'touched but undeclared'. Second time on this item (design da5f did the same). design/SKILL.md Step 4 has no line for a prototype the decision changes, so each pass invents it: either let design seed touches: from a prototypes/<id>-* path it will edit, or say in Step 4 that the prototype update is expected and the scope note is benign.
- 2026-12-22 — **retro (sprint tail, a using project) deferred eight confirmed skill lessons because tests/skill-size.test.sh refuses each destination at its margin** (queue 59064 bytes, cap 59095; prototype 30356, cap 30361; design 20168, goal 20190), so each file needs a relocation first. Destinations opened, by file: queue Step 1 re-specify row — an answered waiting row resumes with ./reopen <id> --resume queue before ./claim (three passes improvised it, 2026-12-16/18/20; verify got the same line this pass); queue Step 1 sibling-consequences path (a) — a blocked sibling, which ./claim refuses, is amended unclaimed then ./capture --restamp (2026-12-21); queue's absence-assertion paragraph — check an absence AC against the same ticket's other ACs and the live code (0087 AC1 vs AC2, 2026-12-19); queue 'Set next now' — a new ticket that only observes code built and verified elsewhere enters at next: verify (0116, 2026-12-18); prototype Level 2 'From a base product' — scope simulated OS chrome away from the product's global element rules and window-pinned header (0111, 2026-12-16); design Step 1 — a brief the person superseded rather than answered is deleted with a dated Notes line (0112, 2026-12-20); design Step 3 unattended — a question with fact and taste parts decides the fact parts and briefs the rest (0122, 2026-12-20); design Step 4 — a prototype the decision updates is expected scope though ./handoff reports it touched but undeclared (twice, 2026-12-21). Cheaper reach for the first: ./claim's 'is waiting, not ready' refusal could itself name ./reopen <id> --resume.
- 2026-12-22 — **./next --drive put the findings gate ahead of an in-scope repair** (sprint supervisor, a using project, run-20261218T184737Z, originally parked 2026-12-19 in that project's buffer): with an in-scope row at next: queue from a develop bounce, --drive printed both the 'dispatching queue to repair the contract' NOTE and 'DISPATCH retro, then queue'; the gate should defer until confirmed scope is finished, so the supervisor routed the repair by hand. Separately, a develop or verify outcome whose escalation says one AC contradicts another (0087 AC1 vs AC2) leaves the row at next: develop, so --drive re-dispatches develop into the contradiction; with the verify->queue --slice route missing (entry of 2026-12-19 above) these are one routing gap. Work for queue (pointer: templates/next --drive).
