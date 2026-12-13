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
- 2026-12-13 — design 0250: `./capture --split` left the outcome's `## Open design question` in the epic (0238) while routing the slice child (0250) to design, so design Step 4.3 'delete the Open design question section' names a file the pass does not hold. The only correct path was a sibling-consequence handoff to queue, which costs a queue pass on every design-routed slice. Candidate fix: --split moves the question into the child that the unspecified slice owns.
- 2026-12-13 — design 0251: the slice child arrived with neither an `## Open design question` nor FRs (`None of its own`), so design Step 1's fallback for a row with no question ('take those FRs as the question') had nothing to take. The only material was the epic 0238's 'Open questions for the unspecified slices' evidence (0208's reference fix), and the pass had to make up the question from that. This is the same split root as the 0250 finding. Candidate: `./capture --split` copies an unspecified slice's carried question or evidence into the child it creates.
- 2026-12-12 — **The queue skill's script check would downgrade a backlog synced by a newer plugin.** A session loaded ai-building-tools 0.9.49 while the project's scripts had been synced from 0.9.60; queue Step 0 says to re-copy any template whose bytes differ, which reads newer copies as drift. Skipped by hand. (pointer: skills/queue/SKILL.md Step 0)
- 2026-12-12 — **`claim` fails on macOS when an item's expects holds two or more paths.** 0.9.60 passes a multi-line list through `awk -v`, which BSD awk rejects (newline in string), so claim exits 2; Linux awk accepts it, so cloud runs stay green. Pass it through ENVIRON instead. (pointer: skills/queue/templates/claim, the two `-v list=` calls)
- 2026-12-12 — **prototype level 2 promises 'double-click, no server', which a no-build ES-module product cannot meet while also 'starting from the product'.** Traitors and Allies renders its screens with lit-html ES modules, which a browser will not load from file://, so the prototype reused the product's stylesheet and fonts but reimplemented the screen in plain script. The step should say which wins, or allow serving it with the product's own dev server. (pointer: skills/prototype/SKILL.md, Level 2)
- 2026-12-13 — queue (0214, 0070 expects repair): an expects: edit on an unclaimed develop row has no named script. CONCURRENCY.md's by-hand lock list covers Notes, blocked_by and Waiting on only, and ./claim would seed a develop build scope, so the repair went through ./capture --restamp, which commits the edit but is described as a digest re-stamp. Candidate: name --restamp as the commit path for any unclaimed-item edit, or list expects: among the by-hand writes. (pointer: skills/queue/SKILL.md Step 1 Re-specify; references/CONCURRENCY.md 'Lock every write')
- 2026-12-13 — tests/measurement.test.sh is red on the shared tree: its home-directory-path privacy guard flags .tickets/items/0264-decide-whether-conventions-resolution-gains-a-rung-for-a.md lines 50-55 (absolute cloud-mount paths in a design note), committed by cbc93a8b (0264 hand-off to design, token fdaf). No row owns the red; it needs one, or 0264's next holder rewrites those lines repo-relative. Found by 0260's whole-suite run (develop d450). The pre-push hook will refuse a push to main until it is fixed.
- 2026-12-13 — verify 0260: the 0134 AC5/privacy charset guard in tests/sprint-ledger.test.sh checks only the with-estimate fixture block; a record --no-estimate block writes an em dash and a free-text reason (both outside LEDGER_CHARSET) into committed LEDGER.md, as --estimate-source already does unguarded. The ledger's 'every generated line within the aggregate set' invariant no longer holds for supervisor-authored source cells; decide whether source text is validated against the set or the invariant is narrowed to figures.
- 2026-12-13 — **Every reference to one of our own files should be a hyperlink, in every surface a person reads** (the user's request, 2026-12-13, during sprint run-20261213T182210Z). Supervisor status lines, escalations and notification lines named tickets and files as bare ids or plain paths, so the person had to ask for the link to 0264's brief. sprint Step 9 already requires links for tickets in the report; widen that to every mention of a repo file (items, references, skills, tests) in every stage's and the supervisor's output, with :<line> where a line is meant. User-requested, so not held (pointer: .tickets/items/0264-decide-whether-conventions-resolution-gains-a-rung-for-a.md).
