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
- 2026-11-28 — **Toolkit-wide: a push to a dedicated feature branch is always allowed; only a push to `main` (or another deploying branch) is gated, and the skills say otherwise.** The user (2026-11-28, sprint run-20261128T035208Z on Traitors-and-Allies): this has come up many times. A harness Stop hook asked to push 2 claim commits on a claude/* feature branch; the supervisor refused, citing sprint Step 8 (never pushes without approval of that specific action), though `git-conventions.md` Pushing already grades a push that can trigger no deploy as sync needing no approval. To resolve: (1) sprint Step 8, retro durability and any stage text with a blanket no-push rule should defer to the graded rule and push the feature branch after each commit-bearing outcome; (2) the backlog scripts and this repo CLAUDE.md require working and pushing on `main`, which forces either unpushed work or main pushes: consider a feature-branch workflow (backlog on a dedicated branch, merge to main as the one gated step) or a better mechanism; (3) a project Environments block should state the deploy trigger of non-main branches (Traitors-and-Allies documents only `main` to production; whether Vercel previews build feature branches is unrecorded) so the grade stays mechanical; (4) the supervisor fought a harness push hook: the toolkit should cooperate with one, not work against it. User-requested, so filed, not held (pointer: `skills/sprint/SKILL.md` Step 8, `references/CONCURRENCY.md` The backlog is written on one branch, `git-conventions.md` Pushing).
- 2026-11-28 — queue (using project, sprint-dispatched): **queue Step 0's byte re-sync of the backlog scripts can break a sprint working on a feature branch.** The project's backlog is deliberately worked on a non-main work branch (main deploys production and the user holds the merge), and its stale scripts carried no shared-branch guard. Re-syncing to 0.9.52 brought one: `capture --restamp` then refused ('this checkout is on <work branch>, and the backlog is shared on main'), and the same guard would have refused develop's next `./claim`. The only fix the refusal offers is `shared_branch:` in config.yml, a person's decision, so an unattended stage has no correct move: the session dropped its unpushed sync commit and amended with the old scripts. Step 0 should check that the shared branch resolves to the current branch before re-syncing, and escalate rather than sync when it does not.
- 2026-11-28 — **queue Step 0's re-copy has no correct answer on a sprint work branch.** In Traitors-and-Allies the backlog scripts differ from the installed 0.9.52 templates (claim, close, handoff, reopen, item.md), and the newer ones refuse to write off the shared branch, while the sprint dispatch pins the session to a claude/* work branch. Re-copying would stop the sprint; not re-copying breaks Step 0. Left unsynced; the queue pass on 0060 ran on the old scripts.
- 2026-11-29 — develop (consumer backlog): ./claim minted its token with xxd, which this cloud image lacks ('claim: 102: xxd: not found'), so a bare ./claim <id> committed nothing; passing a token by hand worked. The same claim then printed 'touches: is unset: 0060 declares no expects:' for an item whose frontmatter carries a 25-entry expects: list — the seeding step misread it.
- 2026-11-29 — (Traitors-and-Allies 0060, develop 51c9): `.tickets/claim <id> --touches <paths>` on an unclaimed row took `--touches` as the token and committed `Claim 0060 [--touches]`; and with no token, the minting path died on `xxd: not found` (a cloud container has no xxd). The skill's Step 1 documents `./claim <id> --touches <path>...` as a first-claim form. Fix: reject a token starting with `-`, and mint without xxd (od -An -N2 -tx1 /dev/urandom). Also: claim said '0060 declares no expects:' though expects: was set (a single very long line).
- 2026-11-29 — A consumer project (develop, sliced ticket): `./claim <id> --touches <paths>` took `--touches` as the claim token and left touches: unset ('declares no expects:' although expects: was a populated flow list), the second leg of one ticket to hit it. The skill text documents `./claim <id> --touches <path>...`; the script's usage line is `claim <id> [token]`. One of them is wrong, and the script should refuse a token starting with '--'.
- 2026-11-29 — 0060 S11 round 2 (develop f969, consumer Traitors-and-Allies): .tickets/claim draws its token with 'head -c2 /dev/urandom | xxd -p'; this cloud image has no xxd, so a bare './claim <id>' dies at line 102 ('xxd: not found') before taking the lock. Passing the token explicitly worked. The token draw should not depend on xxd (od is POSIX).
- 2026-11-30 — (consumer Traitors-and-Allies, retro of sprint run-20261128T041347Z) — **Seven confirmed toolkit proposals from a project's own retro, copied whole into `.tickets/traitors-0060-retro-proposals.md`**: (1) verify's repeat bounces — settle the defect class on round one, re-specify after the second bounce; (2) mutation mechanics in verify Step 3 — a mutant must admit more, never refuse more, equivalence per prior state; (3) a sliced ticket's AC whose clause needs a later slice; (4) clearing an answered `waiting` row; (5) conventions resolution in a cloud container; (6) single-skill gaps incl. sprint backlog writes on a feature-branch sprint and push-at-every-green-point; (7) `--findings-list` merges both buffers while `drain` addresses one (pointer: that file; source Traitors-and-Allies docs/retro-toolkit-proposals.md @ f4065ef)
- 2026-11-30 — (consumer Traitors-and-Allies, sprint supervisor) — **A stage session outlives the harness's 2-hour background-task limit, and the kill is silent.** Three develop/verify sessions were stopped mid-mutation-run; each was resumed with `claude -p --resume`. The fix that held: launch the stage with `setsid nohup` and wait on its PID with a separate re-armable waiter, so only the waiter hits the limit. `skills/sprint/SKILL.md` should dispatch that way (pointer: sprint run-20261128T041347Z run log, stage_killed events)
- 2026-11-30 — (consumer Traitors-and-Allies, sprint supervisor) — **`sprint-ledger.sh record` cannot run when the sprint never logged an estimate**: it refuses without `--estimate-tickets`/`--estimate-tokens` ("a default would forge one"), so a run that skipped the estimate at scope confirmation ends with no ledger entry. The sprint skill should make the estimate a hard step at scope confirmation, or `record` should write actuals-only with the estimate marked absent (pointer: run-20261128T041347Z)
- 2026-11-30 — (consumer Traitors-and-Allies, sprint supervisor) — **A develop session narrowed a contract leg to the ACs' literal names while the item's own text assigned it more** (S11 dropped 3 RPCs; the item assigned the name mirrors, ready/voted_for, the pre-S2 path and more to S11 in six places). The supervisor ruled from the item text and re-dispatched. develop should read every 'goes in <leg>' / 'until <leg>' assignment in the item before scoping a leg, not only the Progress line (pointer: Traitors-and-Allies 0060 Notes, develop f969 round 2)
- 2026-11-30 — (consumer Traitors-and-Allies, sprint supervisor) — **A Stop hook that demands every commit be pushed conflicts with the conventions' push-to-main gate**: on a deploying `main` the hook re-fires every turn while approval is pending. What worked: move unapproved commits to a feature branch (push is always allowed there) and reset local main to origin, so the hook quiets without a gated push. Worth a line in git-conventions or the sprint skill (pointer: this session, 2026-11-30)
- 2026-11-30 — queue Step 0's mandatory script re-sync performed work an open ticket owned (a 're-sync the backlog scripts' ticket, ACs unverified). Step 0 is silent on that case; the session re-copied, then noted in the ticket that FR1 landed at queue time and left its ACs owed. Step 0 could say so.
