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

- 2026-11-27 — **`./drain` cannot remove an entry from `FINDINGS-HELD.md`, so filing a held finding at a person's request still needs a by-hand lock and edit.** queue (sprint run-20261127T024025Z) absorbed 8 held `xxd` entries into 0245 and removed them with mkdir `.tickets/.lock` and a python3 filter, the path 0242 exists to remove. The dispatch also named 3 of the 8, so a sweep that matched only the named entries would have left 5 behind (pointer: `skills/queue/templates/drain`, item 0245).
- 2026-11-27 — **`./next --drive --scope` names an out-of-scope `verify` row as the next dispatch instead of stepping over it.** sprint run-20261127T205235Z, scope 0245 and 0064: after 0245 closed, `--drive --scope 0245 --scope 0064` printed `DISPATCH  verify 0192`, while it stepped over out-of-scope design rows 0243 and 0244 with a NOTE. The person added 0192 to the scope; unattended, the supervisor would have dispatched work nobody confirmed (pointer: `skills/queue/templates/next`, the `--scope` filter; `skills/sprint/SKILL.md` Step 2).
- 2026-11-27 — **The `--scope` gap in `./next --drive` covers `develop` rows too, not only `verify`.** sprint run-20261127T205235Z: once closing 0192 unblocked 0240, `--drive --scope 0245 --scope 0064 --scope 0192` printed `DISPATCH  develop 0240` (out of scope, rank above 0064). The person chose 0064, and the supervisor dispatched it against `--drive`, which Step 2 forbids, so the run had no compliant path to its own scope (pointer: `skills/queue/templates/next`, rank walk under `--scope`).
- 2026-11-27 — (develop 0064) tests/sprint.test.sh pins bare '/sprint' in README's skill table and '/sprint resume <run-id>' in sprint Step 1, so qualifying the sprint skill's own invocation (as 0064 did for the six stages) would red two prose guards on a correct rewording; per CLAUDE.md such guards are deleted, not re-anchored — sprint was left bare.
- 2026-11-28 — **A sprint-dispatched queue session started on a harness branch (claude/*), so ./capture refused off main**; the fix was git switch main plus a cherry-pick of a backlog commit already made on the branch. Separately, capture's --ranking text cannot name the id it is about to mint, so the entry said NNNN until a hand edit (2dccb2c).
- 2026-11-28 — design 50ef (0244): the ticket's worked example cites .tickets/runs/run-20261127T024025Z.jsonl and s13-answer.md, which are gitignored and absent from this checkout — evidence in a gitignored path is unverifiable by any later stage on another machine; queue could quote the cited lines into the item when it cites a run file.
- 2026-11-28 — develop 0247: ./claim 0247 printed 'touches: is unset: 0247 declares no expects:' though the item carried 'expects:' with '- tests/sprint.test.sh' (block-list form); the follow-up './claim 0247 57c0 --touches tests/sprint.test.sh' refused with "0247 is 'in-progress', not ready", so touches: had to be set by hand-editing the item. Either the block-list expects: is not read, or --touches has no path after a claim.
- 2026-11-29 — develop 9970 (0243 S1): tests/backlog-scripts-installed.test.sh's quote checker reads ' #' inside ANY single-quoted shell string as an awk comment, so a printf message saying '## Progress' reds as a quote defect; the message had to be reworded. Separately, tests/next.test.sh runs ~100s, so a 12-mutation sweep over it exceeds the 600s background limit and was killed mid-mutation (restored by git checkout, since the code was committed first): split sweeps across calls.
- 2026-11-29 — develop a30f (0243 S2): piping a backlog script into head (./claim 0011 | head -3) stranded .tickets/.lock. The scripts trap EXIT INT TERM, not PIPE, so a SIGPIPE on a stdout write after the commit kills the script without the trap removing the lock; the next claim refuses 'backlog is locked by: claim 0011'. Seen in a scratch fixture, not the live backlog. Either trap PIPE too, or say in the skills never to pipe a lock-taking script.
- 2026-11-29 — develop 7b4f (0243 S3): tests/next.test.sh's findings-buffer cases ('counts both buffers — 2 + 3', 'exits 5 — the findings gate … dispatches retro') red when several copies of the file run at once from sibling worktrees, and pass sequentially — they appear to resolve a buffer outside their mktemp fixture, so a parallel mutation sweep reads them as reds belonging to the mutation.
- 2026-11-29 — **A backlog script doing $(( )) arithmetic on a four-digit id reads it as octal** (0247+1 = 168): the fixtures' ids (0001–0007) read the same in either base, so no test could see it; develop b64b hit it in 0243 S4's capture --split and found it only by a dry run on a clone of the live backlog. A fixture id of 0008 or more in each minting script's tests would catch the class (pointer: 0243 Notes, S4).
- 2026-11-29 — **A test helper that hands awk an empty file name makes awk read stdin**, so a mutation leaving that file absent hangs the run instead of redding it: recurred in 0243 S4 (develop b64b) after S2 recorded the same hang; tests/*.test.sh have no shared rule that a run closes stdin (pointer: 0243 Notes, S2 and S4).
- 2026-11-29 — develop 0248: a test asserting a refusal 'names <key>' with a bare needle is satisfied by a Python traceback, since the traceback names the function that reads the key (loops_bounce_max). The validation-dropped mutation stayed green until the assertion pinned the refusal's own text. Home: testing-conventions.md, on needles a crash can satisfy.
- 2026-11-29 — **queue Step 0's byte-compare would re-sync backlog scripts backwards when the checkout is newer than the install.** Re-specifying 0246: the install is 0.9.52, `.tickets/{capture,claim,close,handoff,next,reopen}` match the checkout's `skills/queue/templates/` (0243, unreleased), and Step 0 says to re-copy whatever differs from *this skill's* templates — the older install's. Skipped here; in the plugin's source checkout the checkout's templates are the source (pointer: `skills/queue/SKILL.md` Step 0).
- 2026-11-29 — **No backlog script updates a row's title in QUEUE.md after a re-specify retitles the item.** 0246 was retitled and restamped (`./capture --restamp`), but its QUEUE.md row keeps the old title and hand-editing QUEUE.md is forbidden, so the row and the item disagree (pointer: `.tickets/capture` --restamp, `skills/queue/SKILL.md` Step 1 *Re-specify*).
- 2026-11-29 — **`skills/sprint/preflight` writes `cannot open .claude-plugin/plugin.json` to stderr in every project that is not the plugin source**: verify 0246 saw it in a scratch fixture. `_pj="$(json_field name < .claude-plugin/plugin.json 2>/dev/null || true)"` puts the `2>/dev/null` on the function, so the shell reports the failed `<` redirect itself. Stdout and the exit code are fine, but a sprint quoting the run sees noise. Guard the read with `[ -f ]` (pointer: `skills/sprint/preflight` line 165)
- 2026-11-29 — sprint run-20261129T153938Z (supervisor): ./next --drive --scope steps over out-of-scope design rows but not out-of-scope develop rows — after 0249 closed, --drive --scope 0246 named DISPATCH develop 0240 (rank above 0246, not in the confirmed scope), so the supervisor had to drop it and dispatch 0246 by hand. sprint SKILL.md says work is taken in rank order within the confirmed scope; --drive should apply that to develop gates too.
