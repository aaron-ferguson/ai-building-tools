# Why the order is what it is

Standing reasoning. Read on a re-rank, not on every claim. **Current state only** — the dated
narrative of how each placement was argued is in `RANKING-HISTORY.md`, and the sections named below
are its headings.

The tiers, the five tie-breakers and the four overrides are **defined in the `queue` skill** and are
not restated here. One local name: **the "regret operator"** used below is that skill's *"if I could
ship exactly one of these two, which would I regret skipping more?"* — reached only when the
tie-breakers do not separate two rows, and every use of it is flagged, because it is where this
ranking is most arguable.

## The shape of this backlog

**It is dominated by findings sweeps, not by a project plan.** Twenty-six of the
rows came off `FINDINGS.md` on 2026-08-25 in three batches and fifteen more on 2026-09-05, one ticket per root
cause, and together they occupy most of the queue; the live count is `./next`'s to report, not this
file's. Below them sit the project slices that held the
top before the sweep — 0038 from project 0036, 0007/0006/0008 from 0002, 0039/0040, then 0003/0004
from 0001 — in the order they already had.

So the argument a re-rank has to make here is usually **defect against defect**, not feature against
feature: tier, then blast radius, then what a row unblocks. A new slice of project work does not get
in above these rows by being newer or more interesting.

## The order now, by the argument that placed it

**0239 — directly below 0238.** This one-off Codex test has a single-file outcome and no dependent work. The prototype-path decision above it has lasting value for future sessions.

**0232, 0233 — rows 1–2, inserted 2026-11-18, above 0231 by the user's instruction** (repair-first
rows of sprint `run-20261118T074205Z`). Both are the baseline `unit` reds on Linux — already red at
`a118a42`, before 0231 was claimed — and every verify pass reads that baseline, 0231's included, so a
red it did not cause is one it must argue past. 0232 first on blast radius (tie-breaker 1): it fixes
a shipped `skills/sprint/SKILL.md` instruction wrong on every Linux machine, where 0233 fixes one
test fixture in this repo.

**0231 — row 3 (row 1 when inserted 2026-11-18).** Aaron's stated goal for the suite is unattended progress, and the conventions now size tickets by outcome (`a325686`), so every consumer backlog is being written in the shape `sprint` cannot drive past one leg without a cap kill. Blast radius all projects (tie-breaker 1) puts it above 0064, which it does not otherwise touch. A `design` row: `develop` takes 0064 meanwhile.


| Rows, in queue order | Why they sit together | Full argument |
|---|---|---|
| **0085** | Row 1, inheriting the position `0073` held as the diagnosis. It is Aaron's standing token-efficiency instruction with a measured target behind it — 41.9% of every turn in the suite is the backlog protocol — and the only row whose cost is paid by every session working every other row. Nothing was moved to make room. | *2026-09-02*, "0085 goes to row 1" |
| **0053, 0044** | Both at `next: verify` — developed and unclosed. In-flight work closes before new work starts, per *`verify` owns closing*; a green left unverified rots as the tree moves. 0053 is also the prerequisite that made four rows below it cheaper. | *batch 2*, "0053 goes to row 1"; *2026-08-30*, "Why 0053 and 0044 stay above all of it" |
| **0074, 0042, 0051, 0073** | **The token-efficiency spine, now all four closed** — `0073` published the figure and opened `0085`, which inherits row 1. Placed on Aaron's stated priority of 2026-08-30 rather than on tier. 0074 is takeable now and needs no diagnosis; 0042 → 0051 → 0073 is a prerequisite chain, since 0073 publishes measurement figures 0051 must first make reproducible. | *2026-08-30*, "The gap the re-rank found first" and "Why 0073 is blocked by 0051" |
| **0081, 0086, 0078, 0084** | Pulled out of the 2026-09-01 sweep and placed directly under 0085 on 2026-09-02, by Aaron's explicit instruction: these four *are* the cost-reduction set, not merely Tier 1-2 defects. 0081 removes the hand-off's manual mechanism — the same category of turn-cost 0085 cuts, and 0085's own `relates:`. 0086 prices the Light QA tier (32% saving) into the vocabulary. 0078 is why 25 tooling findings sat unreachable for ten days — without it, defects like the rest of this sweep have no route in at all. 0084 sits last of the four: not itself a cost cut, but the guarantee that 0085's and 0081's savings actually reach the installed bytes rather than reporting success and shipping nothing. Order within the four follows that dependency logic, not the tier table. | *2026-09-02*, "Cost-reduction set promoted above the sweep" |
| **0075, 0076, 0077, 0082, 0090, 0080, 0083** | The remainder of the 2026-09-01 sweep, relative order unchanged. Correctly-tiered defects — 0075/0076/0077 protect every session working the rows below them, 0082/0080 are backlog scripts failing open, 0090 is the four gaps 0081 and 0082 left behind in the other two scripts and sits directly under its prerequisite, 0083 is live load since `verify` gained a second worktree prescription — but none moves the cost figure the promoted four above target. | *2026-09-01*, "The AetherWorks tool sweep" |
| **0115** | **Inserted 2026-09-08, directly above 0090.** Tier 1 — silently wrong output, which the tier table calls the worst case because nobody is counting the damage: `./next --drift` is the repo's only drift instrument, three files tell sessions it catches a row and its item disagreeing, and it prints `no drift` over exactly that. Same family as 0090 — a contract gap `0081`'s passes exposed and were forbidden from taking — and it beats 0090 on **blast radius** (tie-breaker 1): 0090's four gaps fire when a session claims, closes or hands off, while a blind `--drift` is consulted at every session's orientation, at `verify` Step 5's post-close check, and by `orchestrate`'s exit-code routing, which spends `1` on drift and stops. Below 0106 on **capture order** (tie-breaker 5), the two being equal on the four above it. Not promoted over the cost-reduction set: it does not move the token figure those rows target. | *2026-09-08*, this row |
| **0111, 0114** (then 0112, 0113 lower) | The 2026-09-07 findings sweep, four rows off a buffer the same day's retro filled. **0111 and 0114 go directly under 0078 and above 0075**, all four being the same subject — how `retro` finds its input and gets its output out. 0111 first on the **regret operator**: skipping it leaves the next workspace-root retro re-inventing which buffers to sweep, and its privacy NFR is the sharp end — one pass reaching both a company-tracked backlog and this public repo. 0114 next, above 0075 on **blast radius** (tie-breaker 1): 0075's stale-tree edit fires only when a checkout is behind, while 0114's half-release fires on *every* agent-run retro that touches a skill; it sits below 0111 only because a known workaround exists (`--yes`). **0112 goes directly under 0063**, which rewrites the same `CLAUDE.md` paragraph — no `blocked_by`, either order works, but whoever lands second edits a paragraph the first moved. **0113 sits low, above 0097**: a real instruction conflict, but inert until a pass touches three repos, which is rarer than anything above it. | *2026-09-07*, "The findings sweep of 2026-09-07" |
| **0038, 0039, 0040** | **Rows 1–3 since 2026-09-05, on Aaron's instruction to get to 0039 as fast as the graph allows.** 0038 is 0039's only `blocked_by` and sits above it by the **prerequisite override**; 0040 stays directly under 0039 by the **regression-guard override**, because 0036 names shipping 0039 and stalling before 0040 as the one sequencing mistake available here — a runnable unattended loop with no lock policy, on a lock whose stranding blocks every claim and close in the repository. | *2026-09-05*, "Orchestrate goes to the top" |
| **0041** | Project 0036's review slice, left where it was when the three above it were promoted past it. **Narrowed to release notes on 2026-09-02 and `size: m`**; the measurement half that earned it this position is built and published, so what holds the row now is a reporting feature and the next re-rank should say whether that still beats the two Tier 1 rows below it. | *0036 became a project*; *2026-09-02*, "Two rows withdrawn and one merged" |
| **0052, 0089, 0046** | Tier 1 — output that is silently wrong today. Unchanged in argument; they sit below the spine only because the spine was promoted over them, and 0042/0051 stepped past them on the prerequisite override. **0089 was inserted between them on 2026-09-05**: 0052 is the rule that a criterion must name what would make it red, 0089 is the sweep of the twenty-one guards that already fail it — the rule outranks the sweep that applies it, and both outrank 0046 on blast radius. | *sweep 1*, "Tier 1"; *batch 2*, "Tier 1" |
| **0091, 0092** | The 2026-09-05 sweep's top pair, above the Tier 2 group on tie-breaker 1. 0091 is every by-hand write to the backlog directory in every project — six skills instruct the `FINDINGS.md` append without the lock `CONCURRENCY.md` requires, and a by-hand lock was observed on 2026-09-05 releasing after a commit that had refused. 0092 is its guard: no script is proven to hold the lock through its commit and no ordinary assertion can prove it, which is 0089's class of defect on the one property the scripts exist for. | *2026-09-05*, "The findings sweep of 2026-09-05" |
| **0047, 0045, 0060, 0054, 0065, 0050** | Tier 2, the compounding defects that fire on ordinary sessions — a lost QA verdict, a `TAKE` on held files, a findings gate that cannot settle, a verdict over a shared dirty tree. | *sweep 1*, "Tier 2"; *batch 2*, "Tier 2"; *batch 3*, "Where the six went" |
| **0093, 0094** | The same sweep's stage-skill fixes, at the head of that cluster on blast radius: 0093 is the before-and-after suite comparison every red-attribution and every mutation sweep runs, rediscovered by three sessions in a row; 0094 is the reason a released row carries, measured once at a full re-derivation of 0086's overlap. 0093 above 0094 because a release is rare and an attribution is not. | *2026-09-05*, "The findings sweep of 2026-09-05" |
| **0055, 0058, 0056, 0059, 0064, 0062** | Tier 2, fully-specified fixes to the stage skills' own steps, above 0048 on tie-breaker 4's *more certain* — 0048 is an open decision of the same size. | *batch 2*, "Tier 2"; *batch 3* |
| **0048, 0057, 0049, 0061** | Tier 2, lower: 0057 on frequency, 0061 above 0043 because the repo↔install identity is paid for continuously as vigilance. | *batch 2*, "Tier 2" |
| **0066, 0063, 0096, 0095, 0067, 0043** | Tier 2, real but not accruing much; 0067 is dormant until someone starts a rename and beats 0043 only on blast radius. **0096 and 0095 were inserted on 2026-09-05**, both below 0063 — which protects every prose guard — and both above 0067, which is dormant: 0096 is the two frontmatter path lists, wrong from birth and unchecked, and 0095 is the `set -e` clean-path trap that has already bitten two guards. | *batch 3*, "Where the six went" |
| **0007, 0006, 0008** | Project 0002's phase 1, in their original order. The recorded argument that 0008 outranks 0039 was **overridden on 2026-08-30**: the backlog stays half-migrated longer, accepted deliberately. | *0036 became a project*, "vs 0008"; *2026-08-30* |
| **0003, 0004** | Phases 2 and 3 of project 0001, whose phase 1 is not done. | *0036 became a project*, "vs 0003 / 0004" |
| **0213** | Swept 2026-10-17 from an AetherWorks retro entry. Tier 4, directly above 0100, which covers the same file, on tie-breaker 4: one indented line plus a guard. The header's example matches the entry pattern the header tells readers to use, so every by-hand count of a scaffolded buffer is off by one. | *2026-10-17*, this row |
| **0100, 0101** | Tier 4, above the capability tickets on tie-breaker 4 — both `s` and certain against three `l`-shaped rows. 0100 gives the two findings markers a form and a count, which is the number 0060's decision will want; 0101 is the batch case `CONVENTIONS.md` leaves undefined, more likely to be hit now that 0078 routes a finding by what it is about. | *2026-09-05*, "The findings sweep of 2026-09-05" |
| **0069, 0070, 0071, 0072** | Tier 4 capability tickets and one Tier 5 polish, from the 2026-08-26 comparison batch. | *2026-08-26*, below |
| **0214** | Tier 4 capability, inserted directly above 0069 and below 0100/0101: a generic hook letting a profile require an artifact before a stage passes. Above 0069/0070 on tie-breaker 3 (the request that motivated it is fresh and specifiable now) and because it turns prose rules into refusals, which is the repo's own stated preference. `design` first: where the gate is read is undecided. | *2026-10-20*, this row |

| **0097, 0103, 0099, 0102, 0098** | Tier 5, the bottom of the queue. 0097 leads them on tie-breaker 3: the residual method for thinking tokens is reconstructable today and its reader is the 2026-10-31 re-measurement. 0103 next, its Tier-2 duplication trigger already fired at three copies of `decomment`. Then 0099, whose stale counts mislead a re-rank; 0102, two of 0028's deferrals coming due; and 0098, two ambiguous citations. | *2026-09-05*, "The findings sweep of 2026-09-05" |

**A standing instruction sits above this table.** On 2026-08-30 Aaron set token efficiency as the
top priority until the sessions are slimmed and orchestrated — *"once we have that, then we'll
continue to build on all of the other many good ideas"*. Rows 3–10 are there by that instruction
and not by the tier system, so a re-rank that disagrees with them is disagreeing with the
instruction. The cost is recorded rather than hidden: two Tier 1 rows (0052, 0046) sit below work
that nothing is bleeding from.

**Superseded 2026-09-05 — orchestrate goes first, and the standing instruction bends to it.** Aaron
asked for 0039 as high as the graph permits: *"I really want to get to ticket 39 so that I can finish
building the orchestrate skill … That way, everything else that we build that could improve something
has that as active context instead of just 'something will eventually do.'"* That is the same person
overriding his own 2026-08-30 sequencing, and the argument is not impatience — it is that 0039 is the
row every *later* row's cost is measured against, so building it early is the cost lever rather than a
detour from one. **The instruction below is not withdrawn**: token efficiency remains the ordering
principle for everything under row 3, and 0086 and 0078 keep their places at the head of it. What
changed is that the orchestrator is now counted as part of that set rather than as its reward.

**What the promotion cost, stated rather than hidden.** 0081, 0086, 0078, 0075, 0076, 0077, 0082 and
0090 each drop three places. The three verify rows in that set (0081, 0076, 0082) lose almost nothing
in practice — `./next verify` reads its own stage, so a verify session still takes the topmost of them
whatever sits above it at `develop` — and this is the reason the promotion is cheap. **0086 and 0078
genuinely wait**, and 0086 is `size: l`.

**Two rows this re-rank deliberately did not promote above 0039, and why.** 0082 (`claim` failing
open on two paths) and 0090 (the four contract gaps left in `claim`, `close` and `handoff`) are the
scripts a supervisor drives unattended, so there is a real argument for taking them first. It loses on
the prerequisite override running the other way: neither blocks *building* 0039, both block *trusting*
an unattended run, and 0040 already owns that hardening directly below 0039. 0082 is at `next: verify`
and closes on its own lane; 0090 unblocks the moment it does. **If a run is ever left unsupervised
before 0090 lands, that is the gap it is running over.**

**Reaffirmed 2026-09-02, and now partly overtaken by the note above.** Aaron confirmed the instruction
stood at that date — orchestrate (0039, blocked on 0038) waits for the cost figure to move first — and
named the four rows (0081, 0086, 0078, 0084)
that belong beside 0085 as the actual cost-reduction set, promoted above the rest of the
2026-09-01 sweep. He also described what 0039 must do: run a small, bounded chunk of work per
supervised session and minimise cross-session conflict so runs stay cheap. **No new ticket was
opened for this** — 0039 already specifies it: FR2 batches by *gate* (the topmost takeable row
plus every other takeable row sharing its `expects:` scope), not by an arbitrary count, so the
"small chunk" is scoped by file ownership rather than a number; FR11 has the supervisor claim no
row itself, and AC4 batches only rows that already share file scope into one session, which is the
conflict-minimisation ask; FR7 states the turn-budget-per-cycle that is the actual cost lever. The
sequence stands as written: 0038 → 0039 unblocks orchestrate, the rest of the backlog resumes
after.

## Where this ranking is arguable

Three placements were made by the regret operator against what the tie-breakers said, and a later
re-rank is entitled to disagree with any of them:

- **0050 and 0048 above 0049**, where tie-breaker 4 would have put `m` above `l` — preferring the
  compounding *rate* over size.
- **0065 below 0054**, where `s` and completely certain would have put it higher — 0054's failure
  needs only two sessions overlapping, which is the normal condition here.
- **0052 ranked Tier 1** although nothing is bleeding in the code: criteria that could not have
  failed have been closing tickets, so the record of what was verified is silently untrue.

## What would change the order

- **The 2026-10-31 re-measurement.** `MEASUREMENT.md`, *The turn budget*: re-run
  `tools/classify-turns.sh --since 2026-08-25 --until 2026-10-31` against the per-stage budget. Turns
  per session down and **dollars per session flat** is the result that says the protocol was never
  the binding constraint, and the rows resting on that premise need rethinking rather than
  re-ranking. This replaces `0037`, which was the forward-looking run and was withdrawn on
  2026-09-02.
- **Anything starting to consume `./next --findings`' count.** The promotion argument for 0038 was
  recorded and rejected only because nothing gates on that number today.
- **A second session working prose files concurrently.** 0050 is the open decision on file scope; a
  collision that actually costs work promotes it above the fixes queued around it.
- **A findings sweep of comparable size.** The 2026-09-05 sweep filed fifteen rows and left eleven
  entries in the buffer for `retro`; a further sweep
  should compare its clusters against these rows rather than inserting above them by default.

## 2026-08-26 — four capability tickets appended below 0041

0069–0072 were captured from a comparison against a third-party skills repo, not from this
project's own defects. None of them beat any existing row: nothing bleeds, nothing compounds, and
nothing queued above them is blocked on any of the four, so all four are **Tier 4 (Value)** at
best, sitting below every Tier 1–3 row already in the queue.

Against **0041**, also Tier 4 ("nothing degrades while it sits, and there is no row it beats"):
capture order decides, per tie-breaker 5 — 0041 was captured first and stays higher. None of the
tie-breakers separated 0041 from any of 0069–0071 on grounds other than capture order; the regret
operator was not needed.

**Among 0069, 0070, 0071:** the **prerequisite override** placed 0069 first — both 0070 and 0071
would, per their own *Notes & decisions*, revisit whether to call into whatever 0069 produces
(a shared vocabulary-recording mechanism) once it lands, so specifying 0069 first is not merely
convenient, it is what the other two are conditioned on being aware of. Between 0070 and 0071,
tie-breaker 4 (smaller and more certain) favoured 0070: 0071's open design question has real blast
radius (it may touch a mechanism four live projects already depend on), where 0070's worst case is
a net-new, self-contained skill file.

**0072** is mechanical polish, not a capability decision — it is `next: develop`, fully specified,
`size: s` — so it is **Tier 5 (Debt & polish)** and sits last of the batch, below the three Tier 4
rows, per the tier system itself rather than any tie-break among them.

Order added: 0069, 0070, 0071, 0072, all below 0041.

## 2026-09-01 — the release chain reported success and shipped nothing

0084 was captured from a live investigation rather than a sweep, and it is the first row placed
into the 0075–0083 block since that block was ranked.

**Tier 1 on the "silently wrong output" test**, the same test that put 0052 there: `claude plugin
update` printed a success line, wrote a fresh `gitCommitSha` into `installed_plugins.json`, and
re-extracted nothing, because the cache directory is keyed by version and the version had not
moved. The record named `219f507`; the bytes were `49371a4`. Nothing reports it, and the session
that then runs the stale copy cannot see it — this one did, resolving `queue` from that directory.

**Against 0075, 0076 and 0077 it loses on tie-breaker 4.** All three are `size: s`, are prose with
a grep behind them, and 0075 is the front half of the very chain 0084 completes. Shipping 0075
first also makes 0084 cheaper to build, since the fetch-and-derive rule it encodes is FR1 of the
script. The prerequisite override was considered and **not** applied: 0075 makes 0084 cheaper, not
possible, so it is a tie-breaker and not an override.

**Against 0078 it wins on tie-breaker 1.** 0078's blast radius is this toolset's own improvement
loop — real, and the reason eight rows sat in another project's buffer. 0084's is every machine and
every project that installs this plugin, and it is the one defect whose persistence means the fixes
in every row below it can be released and still not run anywhere. That last part is nearly the
prerequisite override, and was deliberately not called one: the chain does work when a version bump
happens, so the failure is conditional rather than structural.

**The regret operator was not needed.** The tie-breakers separated it from both neighbours.

**0061 was amended, not moved.** The same measurement is evidence in its design question — it kills
"trust the recorded version or sha" as an answer shape and narrows the question to what a session
with no source tree can read. That is an argument for promoting it out of the Tier 2 lower band,
and it is **left unmade here**: rows 1–10 sit under Aaron's standing token-efficiency instruction,
and a promotion into that region is his call rather than a capture session's. Recorded so the next
re-rank has it.

## 2026-09-02 — building what 0085's own cost record priced but did not build

`docs/decisions/002-matching-rigour-to-stakes.md` (built on 0073/0085's measurement) named a Light
QA tier and a ~10-turn inline-or-own-session break-even, both as pricing models rather than
mechanisms. Two tickets captured from asking what building each would actually take.

**0086 (the Light tier) is Tier 2, Compounding.** *(Amended — on 2026-09-02 `0079` merged into
0086, and the merged row took `0079`'s rank, one place above `0083` rather than immediately below
it. The tier argument below stands; the position sentence in its last paragraph does not.)* Decision 002's own *Consequences* section ranks
routing discipline — whether a ticket enters the full lifecycle at all — as worth more than any
single engineering fix under it ("30% of items routed Inline instead of Standard" is the single
largest lever in its cost table after the backlog-protocol change 0085 itself makes). Every ticket
that pays Standard's rate while a Light path is absent is the fix getting no cheaper while it
waits, which is the Tier 2 test.

**Against 0075–0083 it loses on tie-breaker 5, capture order — cleanly, not through the regret
operator.** Tie-breakers 1–4 do not separate them: comparable blast radius (this project's own
backlog machinery), no unblocking relationship either way, both freshly specified today, and 0086 is
`size: l` against that batch's mostly `s`/`m` — tie-breaker 4 actively favours the existing batch,
not 0086. It sits immediately below 0083, the last row of that batch, and above 0038, where the
older, still-blocked 0036 epic and the long tail of legacy `design`-stage debt begin — none of
which are compounding at 0086's rate; they are Value or Debt-tier decisions that have simply been
sitting.

**0087 (the turn-count signal) is Tier 4, Value.** *(Superseded — 0087 was closed not built on
2026-09-02; see `RANKING-HISTORY.md`, "Two rows withdrawn and one merged". The placement argument
below is kept because it is the reasoning the withdrawal disagreed with.)* The break-even test it instruments already exists
and is usable as a judgement call without it; building a live or calibrated signal makes that
judgement more precise, it does not close an active leak the way 0086 does — nothing degrades if it
waits. Compared against the 0069–0072 band (the same kind of process-instrumentation work, same
tier), tie-breaker 5 again decides it cleanly: that band was captured 2026-08-25 or earlier. It sits
last, below 0072.

**The regret operator was not needed for either placement.**

## The 0128 sprint cluster, at #8–#15

`0136`, `0131`, `0130`, `0129`, `0132`, `0133`, `0135`, `0134` sit as a block below the seven
operational fixes at the head of the queue and above `0080`, the first design row.

**Below the top seven.** Those are live correctness defects in `claim`, `close`, `--drift` and the
release chain — Tier 1 and 2 against a cluster that is mostly Tier 3 and 4. The sprint work makes
runs better; the rows above it stop the tooling being wrong.

**Above the design tail.** Tie-breaker 3, knowledge freshness: the whole cluster was specified on
2026-09-09 with `next`, `config.yml` and `MEASUREMENT.md` open, and the gate-composition evidence in
`0130` cost a session to derive. Re-deriving it in a month is a real cost the rows below do not carry.

**Within the block**, prerequisites first per the override: `0136` outranks `0130` because `0130`'s
proposal is built on the gate walk `0136` corrects, and a wrong partition makes a wrong depth line.
`0131` follows because it is small, certain and protects every future run from stranding built work
— tie-breaker 4. `0130` is the project's core outcome and leads the rest.

**The three blocked rows keep their rank** rather than sinking: `0129` on `0067` (the shape of a
cross-cutting rename), `0132` on `0059` (what the batching rule licenses), `0133` on `0060` (what
the findings gate counts). All three blockers are design rows already in this queue, and none was
promoted to clear the sprint work — sinking the dependents would mean rediscovering why they
mattered when the blockers clear, which is the judgement being stored.

**`0137` is at the bottom deliberately.** Parallel develop's only benefit is wall-clock, which is the
axis `0128` explicitly lets vary; its costs are tokens and tree safety, which rank above it.

**`0041` keeps its rank and gains a parent.** It was already specified and already ranked; adopting
it into `0128` changes what it belongs to, not what it is worth.

## 2026-09-12 — 0150 above 0134, and 0134 blocked on it

`0150` (design claims its row at Step 1) goes at row 1, directly above `0134`. It is placed there by
the rule that a prerequisite outranks the ticket that needs it: `0134`'s FR5 and AC8 are false
until `0150` ships and is installed. On the tiers alone it is Tier 3, *Blocking*, and size `s`.
Nothing else was compared against it, because `0134` was already row 1. `0134` keeps its rank as
`blocked` rather than sinking. `0147` returns to its row at `verify`: its code stands and only a
stale criterion was dropped, so its worth is unchanged.

## 2026-09-13 — 0151–0154 reopened at the top; the run-20260913T034946Z sweep below them

**0151–0154 are rows 1–4 by the user's instruction**, reopened for re-verification after a verify
pass returned `conventions_resolved: null` and a placeholder `session_id`. In-flight work closes
before new work starts, and these are already built.

**0158 and 0159 come next, above 0110**, because they decide how every later sprint selects work, in
every project that installs the plugin (tie-breaker 1). 0158 goes first. It is Tier 1: a driven gate
silently takes rank-94 rows ahead of rank 2, and a person approving the proposal cannot see what was
jumped. 0159 is a loud halt rather than a silent wrong answer, and it is Tier 3: every ready design
row stops a sprint that could take it.

**0160 then 0161.** 0160 is Tier 1, a verify pass closing tickets against no standard. It sits below
0158/0159 only on the user's stated emphasis. 0161, the scripted reopen, sits directly under it.
The two are related, but 0161 does not block 0160, since 0160's escalation can name tickets to
re-verify whether or not a script exists yet.

**0162 and 0163, the ledger's silently wrong figures, above 0110 on tier.** 0162 comes first because
an unpriced zero enters every later estimate's per-ticket mean, while 0163's inflated bound is only
ever read in a report.

**0164 goes directly above 0137.** It is Tier 4 value (active vs elapsed time, interruption counts),
below every defect row, and above the parallel-develop decision that is deliberately last in the
sprint cluster. Tie-breaker 3 applies: it is specified precisely today.

## 2026-09-21 — the findings sweep of 2026-09-21

Two entries, two rows, both about an **unattended** stage meeting an instruction written for an
attended one. Neither got a recency bonus; both were placed on tier.

**0176 goes to row 1, above 0161.** It is the tier table's *bleeding* case rather than a workflow
gap: a refused write does not merely stall the stage, it strands `.claude/backlog/.lock/`, and a
stranded lock blocks every claim and close in the repository until a person clears it — the same
failure mode `0038`/`0039`/`0040` were promoted for, and the reason `config.yml` carries
`lock_stale_seconds` at all. It also wins tie-breaker 1 outright: it fires on every dispatched
sweep in every project running this plugin, while 0161 adds one missing operation to this one.
0161 was not moved to make room and keeps its argument.

**0177 goes directly under 0161 and above 0162.** Tier 2, compounding: every dispatched retro from
now on drops its convention-level lessons on the floor whenever the conventions repo is behind, and
the lessons that go missing are exactly the ones worth the most — rungs 4 and 5 of Step 3's ladder.
It beats the ledger rows (0162, 0166, 0163, 0165) on the **regret operator**, flagged here as that
rule requires: a lost lesson is unrecoverable and a mis-reported cost figure is recomputable from
the same run logs. It sits below 0176 because 0176 strands a lock and 0177 reports and stops.

Both were routed to `develop` rather than `design`. 0176's fallback form was observed working in the
same session that was refused, and 0177's shape is already settled one step away, by Step 5's
*Nobody to ask* clause in the same file — unfamiliar is not undecided.

## 2026-09-21 - the top of the queue regrouped by file scope, and 0178 placed

**This section supersedes the two placement sentences immediately above it** - *"0176 goes to row 1,
above 0161"* survives, *"0177 goes directly under 0161 and above 0162"* does not. 0161 and 0177 keep
their arguments and their tier; what moved is where the file-scope grouping puts them.

**Why regroup at all.** A dispatch unit is a gate, and today a gate extends only through
rank-adjacent joining rows (`0158`). So two rows that share a file but sit either side of an
unrelated row are worked in two sessions, each paying its own startup floor. The rows at the top of
this queue cluster hard by file - six of them are sprint tooling - and the clustering was invisible
in the order. Aaron's instruction was to make them rank-adjacent, changing relative priority no more
than the grouping requires and changing no ticket content.

**The one gate this produces, and the join that holds each row in it.** Lead 0176
(`skills/sprint/SKILL.md`, `tests/sprint.test.sh`), then:

| Row | Joins on | Artefact or theme |
|---|---|---|
| 0165 | `tests/sprint.test.sh` | theme - it *is* a failure in that suite |
| 0163 | `skills/sprint/SKILL.md`, `tests/sprint.test.sh`; brings `tools/harvest-usage.sh` into scope | theme, and the bridge to the ledger rows |
| 0162 | `tools/harvest-usage.sh`; brings `tools/sprint-ledger.sh` into scope | theme - an unpriced harvest is a harvest-and-ledger defect |
| 0166 | `tools/sprint-ledger.sh`, `tests/sprint-ledger.test.sh` | theme. It also names `skills/sprint/SKILL.md`, which would have admitted it on the artefact alone; the ledger join is the real one |
| 0173 | `tools/sprint-ledger.sh`, `tests/sprint-ledger.test.sh` | theme |

**Six rows in one gate is at the edge of legible** and it is worth saying which join is load-bearing,
because `skills/sprint/SKILL.md` appears in four of these `expects:` lists and would have chained all
six on its own. It did not have to: every row above joins on the tool or the suite it actually
changes, so this gate is a theme - the sprint's measurement chain - rather than the
ten-rows-through-one-`SKILL.md` grouping artefact the proposal section warns about.

**0161 and 0177 sink to ranks 9 and 10, and this is the whole priority cost of the regroup.** Neither
joins the gate above (0161 is the `reopen` script and its own suite; 0177 is `skills/retro/SKILL.md`
and `tests/remote-anchor.test.sh`), so with 0176 leading, the rows that join it must be adjacent to
it and these two must go below. Their order relative to each other is unchanged. **0161 and 0174 are
a theme and not a join**: both are backlog scripts, they share no path, and each is a gate of one -
so nothing is bought by adjacency there and nothing is lost by 0178 sitting between them.

**0178 slots at rank 7, below 0173 and above 0174.** It is the gate model itself - what a driven
sprint selects - so its blast radius is every sprint in every project running this plugin
(tie-breaker 1), which is why it is not lower. It sits below the six above it because each of those
is Tier 1 output that is silently wrong (a measured USD 0.00, a phantom gate, a figure scoped to the
wrong session) while 0178 costs session floors, which is Tier 2 at worst. Above 0174 on the regret
operator, flagged as that rule requires: both edit `.claude/backlog/next`, and skipping 0178 leaves
every future sprint batching on the wrong rule, where skipping 0174 leaves one report line unclear.

**The position is also free.** 0178 is `next: design`, and a design row ends a gate under today's
contiguity rule - but 0173 and 0174 share no path, so the gate above already ended there. Placed one
row lower it would have split 0174 from nothing; placed one row higher it would have cut the
six-row gate in half.

**0179 and 0180 lead, on the author's word and on the baseline.** 0179 (session-id root cause and prevention) is first because the author asked on 2026-09-22 for it to be worked in the next sprint. 0180 (a red baseline) is second because the next sprint's proposal is only honest if its baseline is known green. 0181, 0182 and 0183 sit directly below the row each most relates to — 0063, 0172 and 0089 — so a design session answering one sees the other.

## 2026-09-23 - 0161 rises to row 3; 0184 and 0185 placed under it

**0179 and 0180 keep rows 1 and 2**, for the reasons the section above gives. Nothing here demotes
either.

**0161 rises from rank 9 to row 3, directly under 0180.** Three reasons, in the order they decide it.
It is **Tier 1**: a verify pass closing tickets on an untrustworthy envelope leaves closed rows nobody
can vouch for, and this has now happened twice (0151-0154 on 2026-09-13, reopened by hand in `ecc6a60`;
six tickets on 2026-09-22, accepted by hand). Each recovery is a by-hand write under a by-hand lock,
the shape `CONCURRENCY.md` records as leaking. It is **close to a prerequisite of 0179**: 0179 FR4
names *reopen via 0161* as one of the outcomes a supervisor may choose, so a design answer reached
before 0161 exists names an operation nobody can run. And it is **specified and takeable** at
`next: develop`, where both rows above it are design. It does not go above 0179, whose place is the
author's word, and it does not go above 0180, whose answer decides whether the next sprint's baseline
is honest. The regroup section's *"0161 and 0177 sink to ranks 9 and 10"* is superseded for 0161 only;
0177 keeps its place relative to 0174.

**0184 goes directly under 0161.** Tier 2, compounding: every sprint whose supervisor parks a finding
dispatches its next stage onto a dirty `FINDINGS.md`, and `tests/findings-buffer.test.sh` reads that
file, so the dirt reaches the next gate's evidence. Twice (`5ff9dbb`; the 2026-09-23 retro). It is
`s` and certain (tie-breaker 4). Below 0161 on tier.

**0185 goes directly under 0184 and above 0178.** Its question is the other half of the same
finding, and both name `skills/sprint/SKILL.md` and `tests/sprint.test.sh`. Above 0178 on the
**regret operator**, flagged: an untracked `runs/` means no sprint stage ever starts on a clean tree,
where skipping 0178 costs session floors, which the regroup section already calls Tier 2 at worst.

## 2026-09-25 - the retro's five rows, 0186-0190, placed

**0186 goes to row 1, above 0161.** Tier 1: output that is silently wrong, and the damage accrues. Every
dispatched session now running on a model the harvest's `RATES` does not list is dropped from the
harvest and from the ledger. Run-20260922T031109Z's figure cannot be recovered, and each further run
loses another. 0161 is not a prerequisite of it, so no override holds 0161 above it. 0161 keeps its
argument and moves down one.

**0187 goes directly under 0185, and 0188 directly under 0187, both above 0178.** Both are Tier 2 and
reach every project running the sprint skill. Both name `skills/sprint/SKILL.md` and
`tests/sprint.test.sh`, like 0184 and 0185, so adjacency keeps the file-scope grouping. 0187 is above
0188 on tie-breaker 4, because it is `s` and 0188 is `m`. Blast radius, what each unblocks and knowledge
freshness do not separate them. 0188 is above 0178 because it records a rule the user stated on
2026-09-24 that the shipped skill contradicts. 0178 costs session floors, which the regroup section
calls Tier 2 at worst. The two also share `next --propose`, so a design session answering one should
see the other.

**0190 goes directly under 0182 and above 0110.** It is Tier 2, because the sprint skill's context rent
is paid on every supervisor turn and each ticket that grows it passes against a stale reason. It sits
below the design rows 0175, 0172 and 0182 on tie-breaker 2, because those decide mechanisms that rows
above them cite. It sits above 0110 on tie-breaker 3, because the size measurements from 0180 are
fresh.

**0189 goes directly under 0110 and above 0041.** It is Tier 2 with a blast radius of one project: a
false red in a temp-directory worktree baseline, which *repair first* would turn into a phantom row. It
sits below every all-projects Tier 2 row above it on tie-breaker 1. It sits above 0041 on tier, because
release notes are Tier 4 value.

The regret operator was not needed for any of the five.

## 2026-10-06 - 0191 placed directly below 0041

Split from `0041` AC2 by the person in run-20261004T232135Z. A regression guard ranks with what it
guards, and this is the same rule applied to a split criterion: `0191` is `0041`'s release-notes
check, deferred only because no version section exists yet, so it sits immediately under its
parent row rather than at the bottom. It is the first `waiting` row in the queue, which is what puts
it at the top of `./next --waiting` and in front of a sprint's proposals once a release lands.

## 2026-10-08 - 0195 placed at row 1, above 0177

Tier 1, silently wrong output: a `verify` PASS recorded against criteria the author never wrote is a
close that reads as checked when the contract moved, and nobody counts that damage. Observed, not
hypothetical: quantum-catan `0003` AC8, rewritten by `develop` and passed twice as edited. It beats
`0177` on tier — `0177` is Tier 2, and its retro stop reports and halts rather than recording a wrong
verdict — and its blast radius is every project installing the plugin, since every close passes
through the gate it changes. Knowledge freshness also favours it: the owner settled the design today.
The regret operator was not needed.

- **Retro 2026-10-09 placements.** **0196** below 0195 and above 0177: every fresh scaffold cannot
  close a ticket until someone invents `DONE.md`, which is a broken first run on every new project.
  **0199, 0197, 0198, 0200** at the foot, in that order: a vacuous guard a design session trusts,
  then a release-time promise only memory keeps, then two design questions — 0198 carries an owner
  requirement, 0200 one instance — none blocking other work.

## 2026-10-25 - 0216 placed directly above 0177

**0216** (may an unattended stage fast-forward a clean, behind-only checkout) goes directly above
**0177**, below 0195 and 0196. Same tier as 0177 — Tier 2, compounding: every sprint tail that meets
a concurrent push loses its tools-buffer pass and pays it again, measured once in
run-20261024T195310Z. Above 0177 by the prerequisite rule: both rewrite retro Step 3's
behind-the-remote paragraph, and 0216's answer decides how much of 0177's text survives. It does not
block 0177, whose FRs hold either way. Below 0195 and 0196, which are integrity and scaffold defects
every project inherits; 0216 costs a second pass, never a wrong close.

## 2026-10-27 - 0221 placed at row 1, above 0189

**0221** (the 0182 release-note guard asserts `## Unreleased`, which every release empties) goes to
row 1, above **0189**, at the request of sprint run-20261027T185815Z, which found it. Tier 1: the
whole suite has been red since `b63e23c`. Every `develop` and `verify` session reads that red on
someone else's account, and `tools/release` step 5 uses the same suite as its gate, so no release
can ship until it is fixed. It beats 0189, which is Tier 2 with a blast radius of one worktree
layout. A fixed baseline is also a prerequisite: until it lands, no row below it can show a clean
before-and-after.

## 2026-10-27 - 0089 split; 0222, 0223 and 0224 placed directly below it

`0089` keeps its rank: a re-specify does not move a row. Its three children go immediately under
it, in the order they should land — `0222` (numeric needles) and `0223` (whole-file and
section-scoped guards) are the same tier and sweep as `0089`, separated by capture order; `0224`
(the standing guard, at `design`) goes last because it reds the tree until the three sweeps close,
and a prerequisite outranks its dependent. Kept together rather than ranked independently: they are
one class of defect, and splitting them across the queue would scatter the evidence `0089` carries.

## 2026-11-06 - 0227 placed directly below 0225

`0227` (a `./next` listing of findings entries) is a script-correctness fix to `next` of the same class and size as `0215` and `0225` above it: Tier 2, a defect every scaffolded buffer inherits, which has twice nearly truncated a header during a drain. Below `0225` on tie-breaker 5 (capture order); above `0214` and the design rows because it is `s`, certain and needs no decision.

## 2026-11-08 - 0229 placed directly below 0227; 0230 at the bottom

`0229` (a `--drift` class for a closed item keeping its claim token) is a `next` correctness fix of the same class and size as `0227` above it, and turns a warning `develop` carries as prose into a check. Tier 4, not 2: the stale tokens come only from by-hand closes that predate `close`, and one repo holds them, so nothing new accrues. Below `0227` on capture order; above `0214` and the design rows because it is `s`, certain and needs no decision. `0230` (a blank `ROW 1:` on an empty queue) is Tier 5 polish, cosmetic on a state only a new project's queue reaches, and beats no row above it.

## 2026-11-26 - 0240 and 0241 placed directly above 0137

`0240` (pin and log effort per sprint dispatch) and `0241` (price Sonnet 5.5 and Haiku 5.5) are the prerequisites of 0149's model-tiering trial, and a prerequisite outranks its dependent, so both sit above `0149`. They also go above `0137` on tie-breaker 4: each is `s`/`m`, certain and needs no decision, while `0137` is a design row. They sit below `0170` and the rows above it on capture order. `0240` is above `0241` because `0241` is blocked by `0192` and `0240` is takeable now.

## 2026-11-26 - 0242 placed directly below 0227

`0242` (every backlog write one script call) is Tier 2: every queue, retro and park step pays the by-hand lock today, and every project these tools scaffold inherits it. It sits below `0227` because a prerequisite outranks its dependent (its S4 drain acts on `0227`'s listing), and below `0066`/`0215`/`0225`, which fix the scripts it extends in the same files and on capture order. It goes above `0229`, which is Tier 4, and above every design row.

## 2026-11-26 - the backlog merged by outcome: 32 rows to 11

At the user's direction (*"group work by outcome instead of by feature … it is actually more effective and efficient to do a whole project at once instead of re-paying the context reads for pieces of the project over and over across different tickets"*), 22 tickets were absorbed into five outcome tickets and withdrawn, each id burned. Every absorbing ticket's *Notes & decisions* lists what it carries, and each withdrawn file names its new home.

The order now, top down:

- **`0234`, drive a whole outcome ticket unattended**, at row 1. Every other outcome ticket is worked through it: it routes a leg to whatever stage that leg needs mid-sprint. A prerequisite outranks its dependents.
- **`0242`, every backlog write one script call, and the scripts agreeing.** Tier 2: every session in every project pays the by-hand protocol and the script disagreements today. Part A, the existing scripts agreeing, comes first because Part B extends those scripts.
- **`0192`** at verify, directly above **`0240`**, which it blocks.
- **`0240`, sprint cost measured, estimated and tunable.** It sits below `0242` because a cost comparison is worth more once the protocol turns it would measure have been removed.
- **`0064`, the running copy is the released copy.** Tier 4: it has bitten, but it is caught when it does.
- **`0238`, prototype in a consuming project.** Tier 4, and both of its slices are at design.
- Then the four standalone design rows in their previous order, `0214`, `0069`, `0070`, `0138`, and `0239` (kept at the user's request) at the bottom.

Ranked directly below 0242 at the person's instruction (approved recommendation, sprint run-20261127T024025Z). 0243 changes the item storage 0242's scripts act on, and 0242 is rewriting those scripts now, so 0242 first; 0243 above 0244 because its slice statuses are evidence 0244's loop signals read, and it removes the design-behind-develop serialisation that cost this run the most sessions.

Ranked directly below 0243 (both directly below 0242, at the person's instruction). Replaces 0242 FR72's bounded design -> queue arm and every past_bound arm in --drive, so it follows 0242; below 0243 because 0243's slice statuses are an input to its loop signals.

- **2026-11-27 — the `xxd` claim-token row at the top.** Tier 1: `./claim` with no token is broken
  today on any host without `xxd`, which includes the cloud image these sessions run on, and every
  claim there needs a hand-minted token. Blast radius is every project that installs the backlog
  scripts. It is size `s`, so it also wins tie-breaker 4. Placed at the top at the person's direction
  in sprint run-20261127T024025Z.


### 2026-11-27 — sprint preflight placed directly below 0064

Placed at the user's direction below this run's confirmed scope (0245, 0064), which keeps its order.
On its own merits it is Tier 2: every sprint started on a stale checkout or install spends a stage
before failing, and run-20261127T205235Z lost develop 0245's dispatch that way. It sits under 0064
because both concern which copy of the plugin runs, and 0064 is already confirmed scope.


### 2026-11-27 — 0247 at the top (repair-first, sprint run-20261127T234238Z)

Tier 1, Bleeding: the unit baseline is intermittently red on a case nobody can name, so every gate
that runs the unit level can red, and a red that cannot be attributed is read as "the flake" — output
that is silently wrong about the tree. It sits above 0243 because nothing in the queue can be gated
cleanly until the baseline is green; a repair-first row for a red baseline goes first by the sprint's
own rule.


## 2026-11-29 — the `--drive --scope` step-over for develop and verify rows, at the top

Placed first, above 0240 and every other develop row, at the person's direction (2026-11-29). Tier 1,
Bleeding: `--drive` names a dispatch the person never confirmed, which is output that is silently
wrong about what the run should do — observed four times across three sprints, and twice in
run-20261129T153938Z alone, each time costing a supervisor a by-hand override that sprint Step 2
forbids.


## 2026-11-29 — the sibling-split rule (0256) between 0252 and 0128

0128 took 0240's rank in the 0240 restructure (`7c9be43`); its first open slice is 0240.

0256 goes below 0252 and above 0128. Tier 2, Compounding. Until it lands, every child that outgrows
one session is restructured by hand. That means a by-hand lock, a one-row `QUEUE.md` Edit, and a
hand-written `## Progress`, the class of write `CONCURRENCY.md` exists to keep rare, and it took five
commits for 0240 alone. And the person's direction is that a sprint finishes a parent's whole work in
one run, which needs this. It sits below 0252, a Tier 1 wrong dispatch. It sits above 0128's cost
work, which is Value: nothing degrades if it waits.

- 2026-11-30 queue — **The shared-branch / push-grade ticket slotted at #1, above 0252**, at the person's direction (sprint run-20261130T062412Z). On the merits too: Tier 2, compounding — every consumer sprint on a harness `claude/*` branch or a work branch whose `main` deploys either has its backlog writes refused, leaves work unpushed, or pushes to a gated `main`, and each re-sync of the scripts spreads the refusal to another backlog. Blast radius is every project using the toolkit, which beats 0252's one router path. It sits at `next: design`, so `./next develop` still offers 0252 first.


## 2026-11-30 queue — findings sweep (tail of run-20261130T062412Z): four rows from the consumer proposals file

- **Mutation mechanics below 0258, above 0128.** Tier 2, Compounding: each shape publishes a guard as holding when it does not — verify's evidence silently wrong — and every project's verify inherits it. Below 0259/0258, which kill or misroute sprints today; above 0128, which is Value.

- **Gap class in one round, directly below the mutation-mechanics row.** Tier 2: each extra round is a whole develop plus verify session (about USD 34 on one consumer slice). Below the mutation row because I would regret a false green more than an extra round.

- **AC dischargeable by its slice and stage, directly below the gap-class row.** Tier 4: a stuck AC strands one ticket, it does not spread. Above 0128 on tie-breaker 4: size `s`, all projects.

- **Conventions working-directory rung, below 0138.** Tier 5: unreproduced here, and the consumer doubts it still bites. At `next: design`, so it offers nothing to develop until decided.


## 2026-12-09 — retro hand-off U7 from Traitors-and-Allies (queue), after the open work

Tier 2: a stage killed mid-run by a wall-clock cap wastes the whole stage and the person directed the fix; first of the retro's rows, placed after the open work (supervisor's instruction).


## 2026-12-09 — retro hand-off U6 from Traitors-and-Allies (queue), after the open work

Tier 1-adjacent (a close on evidence that did not observe the change is silently wrong output), but needs the person's decision first; below U7 because U7 is decided and costs every sprint.


## 2026-12-09 — retro hand-off U8 from Traitors-and-Allies (queue), after the open work

Tier 2: stale vendored scripts break dispatches in every consuming project as releases add flags.


## 2026-12-09 — retro hand-off U1 from Traitors-and-Allies (queue), after the open work

Tier 4: an unsanctioned hand edit every develop session that widens scope; below the sprint-breaking rows.


## 2026-12-09 — retro hand-off U4 from Traitors-and-Allies (queue), after the open work

Tier 4: light-close tickets work today by an unstated accident; a decision clears it.


## 2026-12-09 — retro hand-off U5 from Traitors-and-Allies (queue), after the open work

Tier 4: rows gated twice lose one gate's machine-readability; a decision clears it.


## 2026-12-09 — retro hand-off U3 from Traitors-and-Allies (queue), after the open work

Tier 5: a misleading note, no refusal.


## 2026-12-09 — retro hand-off U9 from Traitors-and-Allies (queue), after the open work

Tier 5: one decision, seen once; last of the retro's rows.

- 2026-12-22 — queue (Traitors-and-Allies findings gate): handoff slice refusal slotted directly below 0274 — a silent wrong-state defect in every using project with a sliced ticket, cheap and certain; 0274 stays above, having recurred three times.

- 2026-12-22 — queue (Traitors-and-Allies findings gate): mid-slice contradiction routing decision slotted below 0281 — one recurrence, needs a design decision first; above 0277, whose own outcome may already be met by reopen --resume.

Tier 2: until it lands every release can put a platform-only break on other machines, and each such break costs a second release. The queue is otherwise empty, so it stands alone at the top.

Tier 1: main is red on Windows now, and 0284 would refuse every release while it is, so this goes first.

Tier 2: every sprint in every using project loses most of its hours to test runs that repeat each other, and the person asked for it by name. Below 0284, its prerequisite: no release can carry this to a project until that lands.

Tier 4: each of the four has a detour that works, and costs a few calls and a hand edit. Below the choice of tests, which costs hours; above the prototype's notes, since every project's backlog meets it.

Tier 4: useful once in a while, and built by hand in the meantime. Last, and it needs a design decision first.
