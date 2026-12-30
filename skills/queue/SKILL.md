---
name: queue
description: >
  Turn project feedback, bugs, and work items into a stack-ranked local backlog that any agent
  can pick up later and build without asking a clarifying question. Use whenever the user
  reports a bug, requests a feature, or says "queue this", "add this to the backlog", "log this
  bug", "we should fix X sometime", "park this for later", or invokes /queue. Also use to
  reorder, inspect, block, or import the backlog — "what's next to build", "show the queue",
  "move X to the top", "reprioritise", "sweep the findings". Use proactively when the
  user describes engineering work that is clearly not for right now. The executor is the agent,
  and the artifact is code. NOT for the user's own tasks, meetings, or notes — that is /capture,
  which keeps a personal knowledge base and where the executor is the user. When the input is a
  commitment to a person, a meeting outcome, or a dated follow-up, it belongs there instead. The
  backlog lives in .tickets/ inside the project.
---

# /ai-building-tools:queue

Turn something the user just said into a fully specified, stack-ranked ticket a cold agent can pick up
weeks later and implement without asking a single clarifying question.

**One skill per session.** Run this skill in its own conversation; the backlog carries the handoff — the
ticket's `next` field and `FINDINGS.md`, never a conversation. Measured **2026-08-22**: **85% of USD 15.11
went on context handling** at **191,752 tokens per turn**, modelling to **~USD 5.09** isolated. **No standard
is relaxed** — the rigour is all in the 15% that was output. Batch every related ticket into
one capture session: isolation is per skill, not per ticket, because reading the source material is a
shared cost paid once.

**The backlog is worked by more than one session at a time.** Read `references/CONCURRENCY.md` at the
plugin root before writing anything.

**This skill states no standards of its own.** Every rule about security, privacy, accessibility,
testing or documentation is cited from the project's conventions, never restated here or in a ticket.
Resolve them per `references/CONVENTIONS.md`; if none resolve, stop as that file directs.

---

## Storage layout

```
.tickets/
  config.yml     project settings, next_id, conventions path, test commands, optional tracker/cost blocks
  QUEUE.md       the stack rank — line order IS the rank. Header and table only.
  RANKING.md     why the order is what it is NOW. Standing reasoning, read only for re-ranks.
  RANKING-HISTORY.md  optional; the dated narrative, once it outgrows RANKING.md's current-state head
  FINDINGS.md    what sessions parked and could not place. A buffer, not a second queue.
  next           reader: `next <stage>` the takeable row · `next --waiting` who is waited on
  claim          claims a row: lock, edit, write frontmatter, commit, unlock — one atomic step
  close          closes a row: lock, tick ACs, move to DONE.md, reconcile dependents, commit, unlock
  DONE.md        completed tickets, newest first
  .lock/         transient; held for seconds during a claim or a close. Never committed.
  items/0007-rate-limit-feedback-endpoint.md
```

Templates are in this skill's `templates/`.

**`QUEUE.md` holds the header and the table, and nothing else** — standing reasoning lives in
`RANKING.md`. The queue is rewritten on every claim and close, by every window, so prose parked there is
re-read on each of those edits while changing perhaps once a week. `./next` goes further, answering
"what do I do next" in a handful of lines whether the queue holds ten rows or three hundred.

**Its header is a legend, not an essay** — the same argument, applied to itself. It names what the
columns mean and points at the reasoning; the reasoning is here, read when someone is about to change
the schema rather than on every claim.

### Why the columns are what they are

Each of these is a plausible-looking change away, and the header no longer carries the argument:

- **No priority column.** A priority and a position can disagree, and then nothing is unambiguous.
- **No position number.** Line order already carries the rank, and a `#` column has to be renumbered on
  every insert and close — turning each one-row change into a full-file rewrite, which is exactly how
  two windows silently overwrite each other (`CONCURRENCY.md`, *Never rewrite `QUEUE.md` by hand*).
- **Stage and state are two columns.** Merged into one, a reader cannot filter for "work I can start"
  without already knowing which values are stages and which are states.
- **`waiting` is not `blocked`, and the difference is who clears it** — a person, versus the ticket named
  in `blocked_by` closing. One value for both means opening the ticket to find out which kind of stuck it
  is, and there is nothing a session could do about either without knowing.
- **`blocked` is derived, never a judgement.** Two consequences, neither optional: **closing a ticket
  reconciles every row naming it in `blocked_by`, in the same commit as the close**, since a blocker that
  clears without touching its dependents is how the cache goes stale; and `./next` offers a row on the
  graph's answer whatever the column says. A stale `blocked` hides takeable work and no reader notices —
  it once left four rows unavailable for a whole session.
- **Something blocked by a non-ticket is not `blocked`.** If a person clears it the row is `waiting` with
  the question in its `## Waiting on` section; if an external event does, capture that event as a ticket
  and name it in `blocked_by`. **The one third case is the double gate** (0271): a row gated on an
  open ticket *and* a person is `blocked`, the ticket in `blocked_by` (which derives it), and carries
  the person's gate now, as the full `## Waiting on` brief `templates/item.md` lays out, dormant until
  the blockers close; `close` then frees it to `waiting`, and `./next` reads it as `waiting` if that
  reconcile never ran. Not a claim-time FR telling `develop` to hand back: `./next` offers that row
  and a session spends a claim learning it. Beyond that — a `blocked` the column cannot derive is a
  `blocked` nothing can ever clear.
- **A `design` row keeps its rank.** The work is worth what it was worth; sinking it means rediscovering
  why it mattered later.
- **No `Type`, `Size`, `QA` or `Item` column.** None changes a reader's behaviour at read time, and the
  ticket is a file they open anyway. **The `ID` resolves to `items/<id>-*.md` by glob**, so the path is
  not worth a column — it was the bulk of every row.

**Every backlog write is a script call, never a hand edit** — `./capture`, `./rank`, `./withdraw`,
`./park`, `./drain`, `./claim`, `./close`; the commit inside the lock is the point, and
`CONCURRENCY.md`'s *A claim must be durable the moment it is made* and *The five scripts* are why.

---

## Step 0 — Locate or create the backlog

Find `.tickets/` at the project root, or a legacy backlog (`references/CONCURRENCY.md`, *Where the backlog lives*), which you use where it is rather than scaffolding beside it. If neither exists, scaffold `.tickets/` by copying every template
above (`chmod +x` every executable), writing `* text eol=lf` to the backlog's `.gitattributes` (a Windows
checkout otherwise gives the scripts CRLF endings, which `sh` cannot run; add it to a backlog that
lacks it), creating `items/`, and filling `config.yml` from what the repo
actually uses — read `package.json` scripts (or `Makefile`, `pyproject.toml`) for the real
test/lint/typecheck commands rather than guessing. Leave `tracker:`, `cost_tracking:` and
`external_feedback:` out unless the project's `CLAUDE.md` profile wires one in or the user asks
(`references/TRACKER.md`, `references/EXTERNAL-FEEDBACK.md`). Never invent a project key: a ticket
mirrored into the wrong project is noise on someone else's board.

**A backlog that already exists can still be missing the scripts — or be running stale copies of
them.** So each time you open one, not only when you create it, run the re-sync from the directory this
skill was loaded from, at the project root:

```sh
<this skill's directory>/sync-scripts --apply      # --backlog <dir> for a legacy location
```

It compares bytes, never a version string, and decides which side is newer from
`superseded-scripts.txt`, the list of versions this install has replaced (0276). Act on what it prints:

- **`OK`, or `REPAIR` then `APPLIED`** — carry on; it copied and committed exactly the paths it names.
- **`ASK`** — it copied nothing. Report the line as printed: the install is older than the backlog, a
  copy was edited by hand, or the branch is one the scripts would refuse to write on
  (`CONCURRENCY.md`, *The backlog is written on one branch*). Carry on with the backlog's own scripts,
  and never copy a script across by hand to clear it.
- **`FAILED`** — report the reason it gives.

**Which files that covers, and which it must never touch.** The executables and `item.md` belong to
the plugin and are replaced once this install has superseded them. `config.yml`, `QUEUE.md`, `DONE.md`, `FINDINGS.md`
and `RANKING.md` belong to the project — seeded once at scaffold, never overwritten, because they
hold the project's own content. **The templates are the source and a fix flows one way** — a copy
that needs to differ is a defect in the template, fixed there and re-copied. Editing the copy leaves
the project running one set of rules and shipping another, and nothing reports it.

**Resolve the conventions now**, per `references/CONVENTIONS.md`, and record the path in `config.yml`
under `conventions.path` so the next session doesn't re-derive it. **A `conventions.path` that already
holds a list stays exactly as it is**, never collapsed to the path that resolved: its other entries are
for other machines. If nothing resolves, do not scaffold —
report the missing wiring and stop. A backlog whose tickets cite no standard cannot be verified later.

**Where the project's `CLAUDE.md` names a company, bring `config.yml`'s `artifact_gates:` into line with
its profile**, per `references/ARTIFACT-GATES.md`, *The cache*: rewrite the block where it differs and
report the change. A profile that cannot be read, or whose gate block is malformed, stops this skill
there with `config.yml` as it was.

---

## Step 1 — Decide the operation

| User says | Do |
|---|---|
| describes a bug / feature / annoyance | **Add** (Step 2) |
| says outright that an idea is to be written down but not yet specified, sized or ranked ("just note it", "don't spec it yet") | **Park** it: a draft holding a `## Problem` and no criteria, then `./capture --park <draft>`. It takes an id and no row, and nothing about its size is decided here |
| wants a parked idea built: a rowless ticket at `next: queue` (`./next --parked` lists them) | **Promote** it: specify it in place (Step 2), walk it through Step 3 for the first time, then `./capture --promote <id> <position> --ranking <file>`. It then has a row like any other: `./claim <id>` and `./handoff <id> <token> <stage>` send it where Step 2 routed it. The scripts hold the lock (`CONCURRENCY.md`, *Lock every write to the backlog directory*) |
| "what's next", "show the queue" | `./next <stage>`, print it, stop |
| "move X up", "do Y first", "reprioritise" | **Rerank** (Step 4) |
| "X is blocked on Y" | Record `blocked_by:` in the item file; set the column to `blocked` **because** that derives it, never as a judgement of your own. Blocked on Y **and** a person: the double gate (0271) — `blocked` as above, plus the person's `## Waiting on` brief written now |
| "X needs an answer from someone" | Set `status: waiting` **and write the `## Waiting on` section** — the decision brief `templates/item.md` lays out, which `./handoff … waiting` refuses incomplete. A `waiting` row with no such section is a defect `./next --waiting` reports, being indistinguishable from a forgotten one |
| "sweep the findings", "import the reported feedback" | **Surface parked work** (Step 5) |
| a ticket with a `QUEUE.md` row sits at `next: queue` — bare `/queue`, or an ID | **Re-specify** it (Step 2), then **skip Step 3**: it already has a rank and keeps it |
| a ticket at `next: queue` whose Notes carry an unresolved `### Sibling consequences` (`design` Step 4) | Per entry: re-read the sibling against the source, since the entry is a cached claim; check the proposal against the other open tickets and their ACs, not only that sibling; then one of — **(a)** `./claim <id>`, amend, write `ac_digest:` from `./next --ac-digest <id>`, `./handoff <id> <token> <stage>` (a held sibling: wait for its release first; a `blocked` one, which `./claim` refuses: amend it unclaimed, then `./capture --restamp <id>`, which stamps and commits it); **(b)** a `done` sibling: `./reopen <id> <rank> "<reason>"`, `./claim <id>`, amend, write the stamp as in (a), `./handoff <id> <token> develop`, naming the reopen as intentional rework in both items' Notes; **(c)** it does not serve the outcome or conflicts with another ticket: restore an `## Open design question` naming the conflict in the held item. Mark each entry `resolved <date> queue <token>: <a\|b\|c and the commit>`, or "still needs" where unreached; then `./handoff <id> <token> develop`, or `design` if any entry took (c). The rule is `CONCURRENCY.md`, *A stage writes only the ticket it holds* |
| "add an FR to X", "this ticket also needs Y" | **Amend** an already-specified ticket (Step 2) |
| a new slice of an outcome (0243) | `./capture` a draft with `parent: "<epic>"` and no position: it gets a `## Progress` line, no row. Edit the epic itself under `./claim <epic>`; fold a sibling consequence into the child by id |
| an open single-file sliced item, or a child holding slices | `./capture --split <id>` while nothing is held. On a child it works too: its later slices become sibling children under the same parent, never grandchildren, and a rowless legacy parent gets its row |
| a ticket at `next: queue` whose Notes carry an unresolved `split requested:` line (develop or design, 0256) | On a child: `./capture --split <id>` with the row unheld, attended or not, since every AC keeps its pre-split digest or the script refuses. Then `./claim <id>`, mark the line `resolved <date> queue <token>: split into <ids>`, and `./handoff <id> <token> develop`. If `--split` refuses, write no piece by hand: `status: waiting` with a `## Waiting on` brief naming the refusal, and in a sprint dispatch report it in `escalation`. On an item with no `parent:` it is a parent split, the person's: the same waiting treatment, never `--split` |
| "fold X and Y into Z", several tickets serving one outcome | **Merge** them into one outcome ticket — see below |
| "drop X", "we're not doing X after all" | **Withdraw** it — see below. The work goes; the id never does |
| "re-verify X", "that close can't be trusted" — a `done` ticket | `./reopen <id> <top\|above:<row-id>> "<reason>"`. You pass the rank and the reason; it moves the row back from `DONE.md`, sets `next: verify`, unticks the ACs, keeps `## QA evidence`, re-blocks dependents and commits. Never by hand (`ecc6a60` did, and is what it replaces) |
| the user overturns the decision on an open ticket at `next: verify` | `./claim <id>`; a dated *Notes & decisions* line naming what was overturned; an `## Open design question` stating it again, for `design` Step 1 to read; then `./handoff <id> <token> design`. If `./claim` refuses — a verify pass holds the row — stop and report: wait for its release (`CONCURRENCY.md`, *A stage writes only the ticket it holds*), never write the row unheld. Not `./reopen`, whose target is always `verify` |

Adding is the default when the intent is ambiguous — but only where there is something to capture. A
bare invocation with nothing new to record is the **re-specify** case, not an Add: `next: queue` is the
one stage this skill owns, and every other stage's skill opens by taking the row at its own stage. Those
rows exist by design — captured half-baked, or sent back by a later stage that found the contract stale
— so a session that cannot see them hands the work back to the user to find by hand.

**Re-specifying and amending both reuse Step 2 and both skip the ID claim.** Two things they also
change, and neither is optional:

- **Re-specify** (a ticket bounced back to `next: queue`): read the stage's recorded reason first — it
  says which part of the contract failed — and **skip Step 3 entirely**, because the rank is already
  set and the work is worth what it was worth. **Un-tick every AC the re-specification touches**: a
  tick is evidence about the contract as it then stood, and a ticket returning with ACs still green
  from a pass against the *old* contract is how `verify`, which closes on ticked ACs, closes over a
  real regression. **A re-specify repairs or narrows. Unattended, it writes a repair, and a narrowing
  only when the person has already made it explicitly and dated it in the item.** It **repairs** when it corrects a contradictory, unmeetable or drifted statement of an outcome the
  ticket keeps — a wrong path, a fixture that cannot reproduce the case, two ACs that contradict,
  figures that cannot discriminate — and records one line in *Notes & decisions* saying what was
  corrected. It **narrows** when it removes an AC, weakens what an AC's outcome asserts, or moves an
  FR's scope to *Out of scope*. **A narrowing the person has already made explicitly in the item** (a
  dated acceptance in *Notes & decisions* or an answered `## Waiting on`) **is written even when no
  person is in the session**: the AC rewritten to what was observed, the accepted remainder moved to
  *Out of scope* citing that dated acceptance (0267). A narrowing nobody has made yet, in a session
  with no person in it (a sprint's `claude -p` dispatch), is not written: set `status: waiting`, leave
  `next: queue`, write `## Waiting on` naming the AC and the narrowing a person must choose between,
  and report the same sentence in the outcome's `escalation`.
- **Amend** (a new FR on an unclaimed, fully-specified ticket): widening the scope invalidates whatever
  was sized *against* the old scope, so re-check **`size`, the ACs, the QA plan's named checks and
  *Out of scope*** against the new shape, and record the reason in *Notes & decisions*. That re-check
  is where the work actually is; the FR itself is the cheap part — and on a sliced ticket, the slice
  plan with it. **Never amend a claimed ticket** — its session is building against the contract you
  are changing. **The wait is bounded instead**: every leg releases at a slice boundary
  (`./handoff --slice`), so wait for the release, `./claim` the row, amend, and hand it back with
  `./handoff <id> <token> develop` — one writer per item file, and a wait of at most one leg
  (`CONCURRENCY.md`, *A stage writes only the ticket it holds*).

**Every path that writes or edits criteria — Add, Re-specify, Amend — ends the same way:**
`ac_digest:` stamped in the same commit as the criteria. `./capture` stamps an Add; `./capture
--restamp <id>` stamps and commits an unclaimed item's edits; on a row you hold through `./claim`,
write `ac_digest:` from `./next --ac-digest <id>` before `./handoff`; it prints the whole line, key included, so it replaces the item's `ac_digest:` line rather than following the key. It is the author's stamp: `--drift` and `close` refuse criteria that no longer match it,
which is what stops a later stage rewriting the contract it is held to (0195).

### Withdrawing a ticket — the work goes, the id is burned

A withdrawal is the one operation that can make an existing citation resolve to the **wrong**
ticket rather than to none, so it has two rules and neither is optional:

- **`next_id` only ever rises. A withdrawn id is burned, never recycled.** An id is a stable
  identifier, and `product-readiness-conventions.md` puts those among the decisions that cannot be
  retrofitted once anything cites one. A citation left pointing at nothing is a dead link the
  reader can see; a citation silently re-pointed at unrelated work is one nobody can.
- **Keep the item file as the record** — `status: withdrawn`, `next:` emptied, and a dated line in
  *Notes & decisions* saying why. It is the record a citation resolves to instead of nothing, and
  it is also what actually burns the number: ids are minted as `max(items on disk) + 1`, so the
  counter alone cannot hold a gap the disk has re-opened.

**`./withdraw <id> "<reason>" [--into <absorbing-id>]` writes both**, removes the row, re-points
every open `blocked_by:` naming the id, and commits; it refuses a claimed item.

Neither rule was written down until 0105, and `3b72d38` broke both at once — it deleted the item
file *and* decremented the counter, queueing up a reissue of an id two guards already cited.

### Merging tickets into one outcome

Absorbing tickets into one outcome ticket: amend the absorbing ticket (above), carrying each one's
work as an FR and its ACs where they still hold, its NFR rows in the template's current shape (a row
written before the *How it would red* column needs that cell, or `tests/item-nfr-red.test.sh` reds), and **quote any user-reported evidence verbatim** in
its Problem — a paraphrase loses the evidence. Then withdraw each absorbed ticket per *Withdrawing a
ticket* with `--into <absorbing-id>`, its reason pointing at the FR that now carries it. Record the merge in the absorbing ticket's
*Notes & decisions*. Worked example: `0231`'s second amendment (0212, 0220, 0226, 0071).

Read-only operations don't need the conventions resolved; anything that writes a ticket does.

---

## Step 2 — Add an item

Read `templates/item.md`. That template is the contract — every section exists because something
downstream reads it.

**Amend first: before minting, ask which open ticket's outcome this serves.** Search the open
tickets' outcomes; where one is served, **Amend** it (Step 1) rather than minting. Mint only for work
with an outcome of its own, and record in *Notes & decisions* which test you applied. An FR taken
from a finding gets Step 5's still-true check too (2026-12-13). **A served row
inside a confirmed sprint scope is amended only with the person's say**, since amending it widens the
sprint silently; otherwise mint a sibling that cross-references it (2026-12-09). A new ticket
states its outcome first and is one outcome ticket even across many sessions: give it ordered slices
in `## Progress` (`templates/item.md`), each about one develop session's work, folding adjacent small
slices that touch the same files into one, and split off a ticket only where a part has an outcome
of its own (`product-definition-conventions.md` → "Slice Vertically and Thinly").
**A slice line names an AC only when every clause of it can be true at the end of that slice**; an AC
with a clause only a later slice makes true is named on that later slice (0263).
**Write no FR directing another stage to write an item it will not hold.** Work that must land in
another item is an Amend you perform yourself, or, found by `design`, a *Sibling consequences* entry.

**Write the ticket as a draft from `templates/item.md` (`id: "NNNN"`), then `./capture <draft>
<top|above:<row-id>|below:<row-id>> --ranking <file>`** — one call. It mints the id under the lock
**from the disk, not from the counter: the id is `max(items on disk) + 1`, and `next_id` is then
corrected to match**, writes the item, stamps `ac_digest:`, inserts the row at your rank, appends your
ranking reasoning, commits, and prints the id last. Never mint by hand: a stale counter once reissued
`0094` beside the closed `0094-…`, committed before anyone noticed, and every prose "item 0094" stayed
ambiguous until renumbered.

**Write the Problem section from evidence, not paraphrase.** A repro, error text, a screenshot path goes
in verbatim; details living only in this conversation are lost the moment it ends.

**Derive functional requirements.** What would a reviewer check to say "yes, this is done"? Each FR
independently verifiable; two vague FRs are worse than one sharp one. Where the ticket changes
something this repo also **ships** — a template, a script, a scaffold — write the FRs *and* the Out of
scope about the shipped artifact, never about this repo's copy of it. A scope line reasoned from the local
instance ("ours already has no such column") leaves the template losing whatever that copy lacked.

**An FR stating what a mechanism *is* needs a sibling FR naming the code that implements it.**
Otherwise the ticket verifies its own documentation: one ticket replacing an ownership protocol
specified the mechanism, the concurrency reference and the ignore file, but named neither of the two
scripts that actually implement ownership — so closing it as written would have left the prose
describing the new protocol and the code still running the old one, the exact defect it existed to
remove. Where an FR describes a rule, ask what executes it, and give that its own FR.

**A constraint that states a rule and then a list says which is the contract**: either the list is
examples and the rule governs every site, or the list is every site and the ticket names the grep
that found them. Left open, the build covers the list only: two sites a rule-plus-list missed
surfaced across five `verify` rounds (0262).

**Fill the NFR table by elimination, not by default.** Read the conventions core's index first — it names
which file governs each dimension and when it is triggered — then decide row by row whether it applies to
*this* change. Mandatory triggers, the ones most often missed: auth, credentials, data visibility or
untrusted input → **Security**; personal data, a new log field, a new egress destination, or data sent to
a model → **Privacy**; user-facing UI → **Accessibility**; schema change or backfill → **Migration**;
real users already on this path → **Progressive delivery**.

For each row you keep, write **what this ticket must satisfy** and cite the governing convention by bare
filename — one that exists under the resolved conventions directory, since nothing later checks it
and a `verify` pass handed a name that resolves to nothing has to guess the rule; read that file if you are not certain what it requires, because the row must be a commitment
rather than a guess. Delete rows that don't apply — a table of nine "N/A"s trains everyone to skip the
table. **Never restate a convention's rules inside a ticket**: the ticket says what *this change* must
do, the convention says what the rule *is*, and a copy drifts the first time either is edited, after
which `verify` checks the stale copy. The same holds for any **set** the ticket does not own: enumerate
it in an FR and the FR is false the day the set grows, having read green the whole way. The core's
always-on rules apply to every ticket and need no row.

**Each row names how it would red** — the check, mutation or observation that would fail if the
requirement were not met — and a row for which none can be named **is not a commitment and does not
ship**. Measured across all six NFR rows of `0039` on the pass that closed it, a row is guarded
exactly when an AC happens to cover it: four of the six reddened only by that coincidence,
Observability had no guard of any kind, and Security's authority clause stayed green when deleted.
An unfalsifiable row costs two QA passes rather than one, because only whichever pass reads it
carefully catches it. Where nothing exists yet to assert against, write **`prose only — no artifact
yet`** — a permitted answer, and **An empty cell is an unanswered row**, which is the state this
rule refuses. Which checks read as a check and are not is `testing-conventions.md`'s subject, not
restated here.

**Ask each `artifact_gates:` question `config.yml` holds, and write its answer into the draft's
frontmatter** (`references/ARTIFACT-GATES.md`, *Answering a gate*). Skipped, the item is refused at the
gate later, by a session without your context.

**Set `qa_level` now, at queue time** — the decision that stops QA rigour quietly sliding session to
session. **It must be a level the project's `config.yml` can actually resolve to a command**, checked
against that file rather than recalled: a level with no command leaves the QA session nothing to run,
and it is discovered at the far end of the pipeline by the one stage that cannot fix it. **And write it
exactly once, in the frontmatter.** A QA plan that also states a `Level:` line can disagree with the
field — both written by the same pass, differing by a multi-minute suite — and `verify` then has to pick
between two answers the ticket gave with equal confidence. The plan describes *what* to exercise; the
frontmatter says at which level. The levels are `testing-conventions.md`'s pyramid; what this skill adds is where each one lands.
**`unit`** for pure logic, no wiring changed. **`integration`** where it crosses a seam. **`e2e`** for a
critical journey whose breakage is unacceptable, or a change only manifesting through the real build —
needs a one-line justification of why integration can't cover it, and there should be few. **`verify`**
where no test runner applies (docs, config, tooling), requiring a **scripted assertion** the ticket names
explicitly — a grep, a path check, a schema validation; if you cannot write one the ticket needs sharper
ACs, not this level. **`review`** where there is no runner **and no mechanical check either**, because
the artifact is prose and every check is judgement — does the rule earn its context rent, is it a
principle or a preference, does it contradict a rule stated elsewhere. It is not on the pyramid and so
is **not cumulative**, its content comes from `review: checklist:` in `config.yml`, and a ticket
declaring it where nothing is configured is refused on exactly the same ground as `unit` with no
command. **`verify` and `review` are different levels and both are live** — `verify` is *no runner but
a mechanical check*, `review` is *neither* — so collapsing them loses the refusal that tells them
apart; renaming either is `0067`'s subject and not a side effect of a ticket. **A grep over prose must survive reflow** — match a phrase short enough to stay on
one line, or collapse newlines before matching; rewrapping a paragraph moves a phrase across a line break
and reds an assertion whose text still says the right thing. **The same break defeats an `Edit`**,
which matches literally: a replacement quoting a phrase the file happens to wrap between two words
matches nothing, and it reads as the text being absent rather than split across a newline. Quote within
one line, or anchor on a line you have just read.

**Write `qa_manual:` where some ACs can be observed by no runner** — a physical device, a person's eye
— naming which ACs, on what surface and who: `AC1-AC3 — iPhone Safari on the branch preview, the
author`. **The surface names the environment the check runs in (branch preview, staging or
production), and it is the one the AC's Given names** (0267). **An AC discharged
only by an action reserved to a person — a push, a deploy, a release — goes there too, naming that
person, or is phrased so a stage that may take the action owns it**; a consumer's AC needing CI on a
pushed branch was dischargeable by neither develop nor verify (0263). It does not replace
`qa_level`, which keeps naming the runner for the scripted half; a split ticket carries both, and a
split is the common case. **Do not reach for a `device` level instead**: a level names a command, and
one resolving to none leaves the *scripted* ACs unrun — the same defect mirrored. Measured on a ticket
whose first three ACs needed an iPhone, authored `e2e` with *"then device"* in the QA plan's prose, so
QA was directed at a browser suite structurally unable to see the behaviour while the device half
survived only in a section the frontmatter contradicted.

**Set `close_by` now too, and this skill is the only one that may.** It answers *who closes*, which is
a different question from `qa_level`'s *what is checked* — two orthogonal fields, because one enum
holding both drifts. **`verify` is the default and an absent field means it.** **`develop`** is the
light tier: the session that built the ticket closes it, paying no second session's startup floor,
worth about **−26%** against the measured cost per ticket (`docs/decisions/003-who-may-close-a-ticket.md`).

**Write `close_by: develop` only where every acceptance criterion is discharged by a committed
automated assertion, named on the AC line, which the build session will prove red before green.**
**A citation sits in one of two places, one owner each** (0270): on the criterion's own text, which
`ac_digest` covers, where `queue` cites a guard whose path it knows at capture; or on column-0
``Guard: `path` `` lines directly under the criterion's last line, no blank line between, which the
digest excludes, where the build session cites the guard it wrote or named — never by editing the
criterion, which moves the digest and is refused as drift. No
criterion whose verdict is a reading, a judgement or an eyeball — this is the *"name what would make
each AC red"* rule promoted from advice to a precondition, and `close` enforces it mechanically:
a criterion citing no committed guard refuses the close by name. **The path has to name an
assertion, not merely a tracked file** — a criterion citing a prose document is the self-attested
tier this field exists to avoid, and `close` refuses it, naming the shapes it accepts rather than
making you guess.

Two consequences worth knowing here rather than discovering at the far end. A light ticket with
**no** criteria is refused too, since "every criterion is an assertion" is vacuously true of none.
And **`qa_level: review` can never carry `close_by: develop`** — a review's checks are judgement, so
the pair is refused.

**Estimate `size`** — `s` one sitting, `m` a focused session, `l` multiple sessions or needs a design
decision first. Input to tie-breaker 4 only, never moving a ticket between tiers.

**Record `expects:` — the files this ticket is likely to reach — while the code is still open**, since
it cannot be reconstructed later at the same price. Name the implementation files *and* the tests that
exercise the behaviour being changed: a change altering what a behaviour *means* reaches every spec that drives it,
and those are the ones a later reader misses. Its job is **triage, not protection** — it locks nothing, a
best guess beats an empty field, and `develop` verifies it against the code on claim.

**Write acceptance criteria as given/when/then**; `verify` checks these literally. **An AC must be
provable within the ticket's own scope** — one whose reproduction needs something the same ticket sends
to *Out of scope* cannot be met, and `verify` is right to fail it, leaving a finished ticket stuck between
a red it cannot fix and a scope it must not grow. Write that as the observation it is ("the run reports
X, whose fix is ticket NNNN"). **State any size or budget target absolutely** — bytes, a count, a
ceiling — never as a percentage of a baseline a sibling ticket in the same project is still moving: two
independently-written targets over a shifting baseline leave the second one unclosable.
**An AC on one step of a chained gate names that step's own command**, never the whole gate: "`npm
run test:all` exits 0" ties this ticket's close to every other ticket's red, since a `&&` chain stops
at the first. Name the step, and guard that the gate still runs it with a unit check.

**Pin a declared success threshold in a test**, so moving it is a visible diff rather than a quiet
edit — `develop` iterates toward it and never edits it (quantum-catan 0008). **And before writing a
contended-run AC** ("passes N of N under load"), read the file's other timing assertions: a frozen
wall-clock ceiling reds at exactly the load that reproduces the flake, which made quantum-catan 0032's
AC unmeetable by any build. Phrase it as "no <named failure> in N runs", not "N/N green".

**Name what would make each AC red** — the input, change or mutation that turns it from green to
red, and an AC for which none can be named **is not a criterion yet**. It cannot be *met*, only not
contradicted, and `verify` closing on it records a check nobody ran. The underlying rules are
`testing-conventions.md`'s; three shapes have each closed a ticket here while reading as criteria:

- **A tolerance wider than the effect it measures** — "within the stated tolerance" over a per-cycle
  growth orders below the per-turn floor is a green light dressed as a measurement.
- **A cardinality claim over a set the ticket does not own** — "names exactly one operation that
  takes the lock" goes quietly false the day a sibling adds a second, and reads as correct prose
  while it does. The enumerated-set rule above is the same failure in an FR.
- **A mutation applied on the far side of the boundary under test** rather than across it — a phrase
  added *after* the paragraph a window should stop at leaves every presence assertion satisfied by
  the real paragraph, so the suite is green under bug and fix alike. The discriminating mutation
  **moves** a phrase across the boundary.
- **Figures that cannot tell the old rule from the new one.** An AC asserting a display does *not*
  change is only a criterion if its own numbers disagree under the two rules: `12.02` rounding to `12`
  under both is green before the change and after it. Pick the values deliberately, and check the
  figure against **every formatter that renders it** — one AC pinned a source's yield as unchanged
  while the same number reached the screen through a second formatter as the pool readout, where it
  moved visibly, which made the criterion unsatisfiable rather than merely weak.
- **A criterion quantifying over a whole screen** — "the panel contains no `<value>`" — is unverifiable
  wherever that value arrives by more than one path, and it fails in the direction that looks fine: the
  clause only bites when someone reads the entire rendered panel, so it passes by default. Name the
  element instead ("the Yield row shows…").
- **An input the ticket does not hold** — a glob over a tree other sessions are editing, a
  whole-project gate carrying someone else's committed red, another ticket's frontmatter. Each moves
  under the criterion, and one was false the moment it was written. Pin the bytes into a fixture the
  test builds, or name the files.

**An AC set can span every FR and still miss the defect, because every AC measures the same instant.**
Where an FR describes a *state* — "the subject is visible", "where the player is looking is theirs" —
at least one AC must **act again afterwards and re-assert**. Persistence is a separate claim from
establishment. One ticket's five ACs all asserted against the moment a panel opened; each was
mutation-proved able to fail, all five genuinely held, and an 8px drag immediately afterwards put the
subject back under the panel — the item's own problem statement returning, with no criterion able to
see it.

**Check a QA plan's absence assertions against the guards already shipped**, or the plan demands the
removal of a phrase an existing test requires and the next session must choose between its own
ticket and another's guard. **Check an absence criterion against the same ticket's other criteria and
the live code as well**: one forbidding what another criterion, or code the ticket keeps, needs present
can never pass. **A criterion saying "every" or naming several screens is checked against each one
before it is ranked**: one asked for one-line titles on two screens whose titles take two lines at the
width it named, and came back unbuilt (a using project, 2026-12-27). **Compute an absence assertion's expected wrong answer
from the fixture rather than estimating it**, or name no value at all: an estimated constant that
never appears reddens through some generic branch instead, so the message that would have named the
cause never fires. **A secret's absence is asserted against the value's shape, never its name** —
a token prefix, a long run after `token=` or `Bearer` — because the correct fix, reading it from a
store, puts the variable's name in tracked files and a name grep can then never pass.

If the report genuinely doesn't contain enough to write FRs or ACs, ask — once, batched, with your
proposed defaults.

**Where work should exist only if a measurement clears, file the measurement alone as a gate ticket**
carrying the template's `## Kill criteria` section (`docs/decisions/004-a-gate-ticket-and-the-work-it-decides.md`).
The work it decides is not filed —
neither as FRs in the gate ticket nor as a ticket `blocked_by` it — because
`close` frees a dependent whatever the verdict. Its criteria
assert the verdict was recorded against every criterion,
never that it was favourable, so the ticket closes `done` on a kill. It carries an FR requiring,
on `cleared`, one `FINDINGS.md` entry pointing at its *If it clears* outline, so the follow-on reaches
this skill through Step 5's sweep; on `killed`, nothing else is written.

### Set `next` now — this skill routes, and `design` does not screen

**Every ticket this skill writes with something to decide or build leaves with `next: design` or
`next: develop`; a new ticket that only observes code already built and verified elsewhere enters at
`next: verify`**, since `develop` would claim it and find nothing to build. Each carries its reason in
*Notes & decisions*. Never leave it blank for a later stage to work out: deciding whether
acceptance criteria can be written **is** the design question, and you answer it here with the code
already open. The recorded reason lets a later reader tell a considered skip from an oversight.

**Those exits govern a ticket *entering* the pipeline. A ticket re-entering it can also leave for
`verify`, on a different test.** A row
sent back from `verify` because its *contract* was wrong arrives with its code already built and green,
and the first two exits are then wrong: `design` has no open decision to settle, and `develop` would
claim the row, re-run a green suite and hand it straight back. **Where the re-specify changes only
criteria and leaves every FR's code standing, set `next: verify`** and say why in the note. Where any FR
gains code, it is a `develop` row like any other.

**And a re-specify that leaves code standing owes `develop` a one-line state-of-the-code header** — the
SHA and the verdict, opening the *Re-specified* note: *"The code at `3c3a93b` is right and stays."* This
is not decoration. `develop`'s re-entry guidance reads a `verify` verdict as "what turned out to be
wrong", and a session opening a ticket whose feature is already built must otherwise re-derive whether
the diff is another window's mid-work — which costs exactly the orientation the batch rule exists to
save. Measured on the return leg: that one sentence was what made the ticket cheap.

**Two triggers send a ticket to `design`:**

1. **A decision blocks writing acceptance criteria** — which pattern, which flow, one step or several.
2. **A person will look at the surface** — a screen, a layout, an interaction, an empty or error state.
   The ACs may be writable, but what they should *say* turns on a judgement about the look.

**Everything else with something to build routes to `develop`, and this is the case most often mis-sent.** No surface and no open
decision goes straight to `develop` however unfamiliar it is — unfamiliar is not undecided. Concretely:
**a parser** (the input format is the contract), **a migration** (the schema before and after is the
contract), **a schema change**, **an API contract**, a config reader, a build script, a CLI flag. Each
has a right answer discoverable by reading the code.

For a `design` ticket: write the *Open design question* section, set the stage, and **rank it normally** — the work is worth
what it was worth. A real stage, not a euphemism for vague: the test is whether a *decision* is missing, not whether detail is. Guessing acceptance criteria
to avoid the stage is how a ticket gets built to a contract nobody agreed to.

**Clearing a `design` ticket:** `design` writes the answer into *Notes & decisions*, adds the FRs and ACs
it unblocks, deletes the *Open design question* section, and sets `next: develop` itself when the ticket
is unclaimed. It hands off here only when the ticket is already claimed.

---

## Step 3 — Insert at the right rank

**Every new ticket is placed at a considered position. Not optional, and there is no default slot** —
appending to the bottom or dropping it on top both destroy the property the queue exists for: that
`develop` can take row 1 without a judgement call. The capturing session decides; it has the context, and
a cold agent weeks later will not.

Rank is a **total order produced by pairwise comparison**, never a score. False precision produces ties,
and ties are what the queue eliminates. The only operator is:

> If I could ship exactly one of these two before the other, which would I regret skipping more?

### The coarse sort: five tiers

| Tier | Name | The test |
|---|---|---|
| 1 | **Bleeding** | Damage accrues while it sits: live user-visible breakage, security or privacy exposure, data loss, or output that is silently wrong, which is the worst case because nobody is counting the damage |
| 2 | **Compounding** | Nothing bleeding, but the fix gets more expensive every day: a wrong pattern being copied into new code, a migration costing more per row that accrues, a foundation defect each new project inherits |
| 3 | **Blocking** | Queued work cannot start until this lands. Its value is mostly the work it releases |
| 4 | **Value** | Someone asked for it and it makes something better. Nothing degrades if it waits a month |
| 5 | **Debt & polish** | Real, inert, known. Accepted trade-offs, cleanups, ergonomics, speculative hardening |

Tier 2 is mis-ranked most often, because nothing looks wrong today.

### Tie-breakers within a tier, applied in this order

Stop at the first one that separates them; do not average them.

1. **Blast radius** — all projects > one project > one path in one project.
2. **Unblocks more** — releasing two queued tickets beats releasing none.
3. **Knowledge freshness** — a ticket you can specify precisely today and would have to re-derive in a
   month wins over an equal one that stays cheap.
4. **Smaller and more certain** — clears the deck, returns feedback sooner, costs less if what you learn
   changes the plan below it.
5. **Capture order** — otherwise the earlier ticket stays higher. A queue that reshuffles on every
   capture stops carrying signal.

### Rules that override the tiers

- **A prerequisite outranks its dependent.** If A makes B possible or materially cheaper, A goes above B
  even when B sits a tier higher — otherwise row 1 is something that cannot be started.
- **An external deadline promotes** to the top of its tier, and above its tier if the date is close.
- **A regression guard ranks with the bug it guards.** Never split a fix from the test that stops it
  returning and let the test drift down the queue.
- **A blocked or waiting ticket keeps its rank.** Set the status and leave the line. Sinking it means
  rediscovering why it mattered when the blocker clears, which is exactly the judgement being stored.

### Never rank by

- **Recency.** The append-to-top reflex is the single most common way a stack rank rots.
- **The session's current budget.** Rank is absolute; matching work to the session you actually have is
  `develop`'s problem, and `size` informs that without touching the order.
- **How interesting it is to build**, or **a number** — if two feel equal they aren't, so apply the
  tie-breakers until one wins.
- **An imported label.** A reported `Priority: Urgent` is one input to tier selection and nothing
  more; whoever set it was not ranking this queue.

### Procedure

Compare the new ticket against row 1. If it doesn't beat row 1, walk down to the first row it beats and
insert above that. **Insert; do not re-sort** — rows you aren't comparing against stay where they are.

**The placement is `./capture`'s position argument**, never an `Edit` to `QUEUE.md` (`CONCURRENCY.md`,
*Never rewrite `QUEUE.md` by hand*); a refused anchor means the queue moved under you — re-read and
re-check the placement.

Then re-read rows 1–3: if the new ticket makes the existing row 1 look wrong, that's real information, so
say so and propose the rerank. **The reasoning goes to `RANKING.md` through `--ranking`** — the pared
table cannot carry it, and a re-rank a month from now is an argument from nothing without it.

If you cannot justify the placement in one sentence, the problem statement is too vague to rank. Sharpen
it first.

### Report the placement

One line naming the neighbours and the reason: *"Slotted at #3 — above the export tidy-up because it
blocks 0009, below the auth fix which is Tier 1."* Assert it rather than asking permission; if the user
disagrees they will say so, which is cheaper than a question every time.

---

## Step 4 — Rerank

Move whole rows. There is nothing to renumber — line order is the rank. Never add a priority field to
resolve a tie; the tie is resolved by which line is higher.

A move is `./rank <id> <top|above:<row-id>|below:<row-id>> --ranking <file>`, which moves that one
line, appends why to `RANKING.md` and commits. It refuses a row `in-progress` under any token: another
session is working it, and its rank is no longer the interesting fact about it.

---

## Step 5 — Surface work that was parked somewhere else

**One step, two sources.** Both hand you a report rather than a work item, so both get the same
treatment.

| Source | Availability | What it holds |
|---|---|---|
| `.tickets/FINDINGS.md` | always, no config | what a session noticed while working and could not place |
| an external feedback source | only if `config.yml` has `external_feedback.enabled: true` | what other humans reported |

### The buffer — `FINDINGS.md`

**`queue` takes the entries that are units of work; `retro` takes the lessons.** Two sweepers, one file,
neither waiting for the other. **An entry that is both is taken by both**, so nothing has to be
classified at the moment of noticing.

**File only confirmed work** — the confirmation test is `retro` Step 4's *Filed*. An unconfirmed
unit of work is left for `retro` to hold in `FINDINGS-HELD.md`, which this sweep never reads.

For each entry that is a unit of work:

1. **Do the Step 2 work properly.** A parked line is one sentence and a pointer: no FRs, no NFR
   citations, no ACs, no QA level. Write them.
2. **If you cannot specify it, do not rank it.** Park it with `./capture --park <draft>` (Step 1):
   `QUEUE.md` holds only specified, ranked tickets, since an unspecified row costs every reader a look
   and gives `develop` something it must refuse.
3. **Rank per Step 3** once specified. A parked finding gets no rank bonus for having been noticed
   recently; that is the recency trap.

**A buffer holding more than one sweep can finish is worked in clusters, and the clustering comes
after the reading.** Read the entries first, then cluster them after reading by the defect they
share: the cross-entry view is what tells you that six entries are one ticket, and it does not exist
until the reading is done. **An entry and a ticket are not one-to-one** in either direction — one
entry can be two rows, and eight entries routinely become one. A sweep of 86 entries clustered by
root cause, took two tiers and left the rest, and every one of those decisions had to be invented
because this step was silent on all of it.

**Then name what you left behind in the report** — how many entries, and what they were about. A
sweep that reports only what it took reads as a sweep that emptied the buffer, and the next one
re-derives the triage this one already did.

**Check the entry is still true before specifying it.** The buffer is where staleness is most likely —
an entry sits for weeks while the code moves under it — and a fully-specified row describing behaviour
that no longer exists is worse than no row. Two entries in one sweep had been discharged by later work:
a missing test file that now exists, and a click-swallowing bug whose cause a later change had removed.
`develop` Step 2 has the right instrument and it applies here unchanged — **grep the symbol the entry
names, not just `DONE.md`**, because a fix that landed outside the lifecycle leaves no row behind.

**Remove only the entries you processed, each with `./drain <date> removed`**, which commits it.
Leaving a processed entry is re-read by the next sweep; removing an unprocessed one loses `retro`'s half.
**Enumerate the entries with `./next --findings-list`**, never the header's pattern by hand: the
header's fenced example matches that pattern, and `./drain` acts only on an entry the listing names.

**Where a ticket was bundled from several entries, the removal list comes from the ticket's FRs, and
never the cluster that produced it.** A cluster is how you got there; the FRs are what the row
actually promises, and the two are not the same set. Sweeping one buffer's second batch, three of
forty-six entries read as covered because a neighbouring concern in the same bundle was — caught
only by a check nothing asked for. Skipped, they would have left the buffer with no ticket, no
trace, and a sweep reporting success. Walk the FRs and tick the entry each one discharges; an entry
no FR covers is not swept, whatever the bundle was called.

**Absorbed — a swept entry whose work half an existing row already carries.** This is the third
disposition, and without it a sweep has only two bad options: a new row that splits one decision
across two, or a `next: queue` stub that `develop` must refuse. Instead — **name the row**, append
**one dated line to its *Notes & decisions*** saying what this entry establishes, and mark the entry
`[->NNNN]` with `./drain <date> marked:NNNN`. **It is not a new row** and not a stub. Remove the entry only if it
holds no lesson half; if it holds one, the marker hands it to `retro` exactly as above.

**For an entry that is *both* work and lesson, annotate it in place rather than choosing.** Deleting it
loses `retro`'s half; leaving it untouched makes the next sweep pay to read it again, which on a large
buffer is the dominant cost. Neither is acceptable, so **mark it with the head token the buffer's own
header specifies**, through `./drain` as above — `- 2026-09-05 [->0108] — **what happened.**` — and
hand the entry to `retro`.
The token goes immediately after the date, so a large buffer partitions with one `grep` on `\[->`
and both entry shapes still count. Trailing prose was tried in practice and bought the next sweeper
nothing: partitioning the file still meant reading every entry to its end.

**The marker hands the entry over; it does not make it a resident.** `FINDINGS.md` is transit for every
entry in it, and `retro` is the terminal sweeper: the next pass to read this one gives it a disposition
and removes it, whether or not it writes anything new (`retro` Step 4). So the marker says what *you*
established — the row the work became — and never that the entry is finished with. Earlier wording
asked the next sweeper not to re-file it, which read as *leave it alone* and left eight entries sitting
in the buffer through two sweeps because no outcome existed for *"the row already carries the lesson"*.
**A marker naming a row now in `DONE.md` is read as unmarked.** Its row closed without the work
half being discharged, or the entry would have left with it; nothing at close checks the buffer, so
the marker is the only trace of work no open row carries.

### The external source (opt-in)

Only if `config.yml` has `external_feedback.enabled: true`. Most projects won't; **skip silently
otherwise and never prompt** — *which* product holds other people's reports is a profile question, not
one this skill answers for every project it scaffolds. When it is on, read
`references/EXTERNAL-FEEDBACK.md`: the flow is one-way, source → local, and it holds what a source must
provide, the de-duplication log and the field mapping.

---

## Step 6 — Commit the backlog, and only the backlog

`queue` writes backlog files and never source. **The scripts commit their own paths**; what is still
written by hand — a `blocked_by:` or `## Waiting on` edit, a *Notes & decisions* line on an unheld item
— commits only paths under `.tickets/`, by pathspec, under the lock (`CONCURRENCY.md`, *Lock every write
to the backlog directory*):

```bash
git commit -m "Block 0007 on 0009" -m "Co-Authored-By: <model> <noreply@anthropic.com>" -- \
  .tickets/QUEUE.md .tickets/items/0007-*.md
```

The `--` and the explicit paths are the whole safety feature; **`git add` then a bare `git commit` is not
a substitute** (`CONCURRENCY.md`, *The git index is shared*): `queue` usually runs in the window that is
*not* developing, so the other window's half-finished work is in the same tree and frequently the same
index.

Source paths already staged when you arrive are the other window's: `git restore --staged <path>` takes
them out of *your* commit without touching their working tree. Never `git stash` to tidy.

---

## Step 7 — Park what surprised you

Before reporting, park what surprised you in `.tickets/FINDINGS.md` — one dated line, while the
context is still hot.

Triggers: **a template or skill step that had no correct answer for your case**, a configured command that
behaved unexpectedly, a scaffolding step you had to invent.

**An explicit "nothing surprised me" is a complete result** — never manufacture one, since an invented
entry is paid for by every later session. Anything whose home is obvious goes there instead.
**Park it with `./park "<entry>" [--repo <checkout>]`, never by hand.**
The append takes the backlog lock inside the script and is committed by pathspec in the same call
(`CONCURRENCY.md`, *Lock every write to the backlog directory*).
**Where a commit lands in a public repo that ships a privacy guard, run it there before you report**
— this plugin's repo ships `tests/measurement.test.sh`, which exits non-zero naming each tracked file
holding a home path; `./park` screens only the entry it writes (0118).

**Route it by subject, not by where you are standing** — a finding about a skill, a reference file, a
backlog script or a convention belongs in that repo's buffer, not this project's. The destinations, how
each is resolved, the marked-local fallback and the privacy bar on crossing into a public repo are in
`references/CONVENTIONS.md`, *Routing a finding to the repo it is about*.

---

## Step 8 — Report

What belongs on the screen and what belongs on disk is `references/REPORTING.md` at the plugin root.
The instance of it that bites this stage: the item file is the detail, so name its path rather than
echoing it back — everything a session would quote from it, it just wrote there.

**End on the hand-off line, the very last thing printed:**

```
<ID> — QUEUED | RE-SPECIFIED | PARKED — next: <stage>, status: <status>
```

Example: `0107 — QUEUED — next: develop, status: ready`
Example: `0107 — QUEUED — next: design, status: ready` — specified, with one decision still open.
Example: `0108 — RE-SPECIFIED — next: develop, status: ready` — bounced back and now specified again.
Example: `0109 — PARKED — next: queue, status: ready` — captured unspecified, deliberately out of `QUEUE.md`.

**A sweep that wrote several rows prints one line each, in rank order, with nothing between or after
them.** That block is the only place a reader sees what the whole sweep produced without opening
`QUEUE.md`, and one summary line covering five tickets hides the four that are not the interesting one.
