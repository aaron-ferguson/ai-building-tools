---
name: verify
description: >
  Verify a change against a backlog item's acceptance criteria and non-functional requirements
  at the QA level the item declares — unit, integration, or end-to-end. Use when the user says
  "QA this", "verify it", "check it works", "run the e2e tests on this", "does this meet the
  criteria", or invokes /verify. Runs in its own session on a ticket `develop` left at
  `next: verify`, and is the stage that closes it. Reads .tickets/items/ for the
  acceptance criteria and QA plan.
---

# /ai-building-tools:verify

Verify that a change satisfies what was promised. `/code-review` hunts defects in a diff; this checks a
change against a **written contract**.

**One skill per session.** Run this skill in its own conversation; the backlog carries the handoff — the
ticket's `next` field and `FINDINGS.md`, never a conversation. **Observed 2026-08-23/24** over 30 isolated
sessions: a `verify` turn is the suite's cheapest at **USD 0.0946 and 97,965 context tokens**, against a
baseline USD 0.1203 at 151,669 (`MEASUREMENT.md`). **No standard is relaxed** — the rigour is all in the
fifth of spend that is output.

**One gate per invocation, not one ticket.** A `verify` batch has its own condition, and it is not
`develop`'s: the tickets were **developed together in one gate**. Rows merely sitting at the stage —
`next: verify`, ready and unclaimed — are not thereby a batch. The conditions differ because the two
stages spend different things: `develop` batches to amortise a startup, which is a pure saving, while
what a verify batch spends is the gate's independence, which no startup saving amortises because it
is the property being traded rather than a cost. So nothing licenses widening the batch past the
membership a develop gate already fixed. **A batch does not license one verdict
covering several tickets.** Each ticket closes on its **own acceptance criteria** at its own declared
`qa_level`, and a failing AC fails that ticket alone — never the batch, and never the reverse: one
green ticket does not carry its neighbours. Claim and close each row individually
(`CONCURRENCY.md`, *A stage writes only the ticket it holds*). **Verify one ticket at a time, with
the tree at a clean committed state before the next ticket's first run.** Step 3 proves a check by
breaking it, and in a batch that mutation lands in the working tree the other tickets' runs share —
so a suite run taken for ticket B while ticket A's mutation is live reads as B's red, a verdict about
a tree that never existed as a commit. Ordering is what isolates it, not a worktree: Step 3's
commit → mutate → confirm red → restore-by-path → control-green cycle completes inside the ticket
that opened it (`testing-conventions.md`, restore before you assert). The dated figure `develop`
carries is capture-side and about that stage's startup; this side of the gate is still unmeasured
(`MEASUREMENT.md`).

**`verify` closes the ticket.** On green it ticks the ACs, sets it done, moves the row to `DONE.md` and
releases its claim. `develop` closes nothing: a verdict that must travel from the session producing it
to the session acting on it has nowhere to travel once each skill runs alone.

**What keeps two sessions off one ticket is the `next` field, not a read-only rule** — this skill acts
only on tickets whose `next` is `verify`, and nothing is developing those, so **refuse anything
addressed to another stage** (Step 1). Read `references/CONCURRENCY.md` at the plugin root, *A stage
writes only the ticket it holds*, first.

**This skill states no standards of its own** — secure, private, accessible and adequately tested are
cited from the project's conventions, never restated. Resolve them per `references/CONVENTIONS.md`. A unit
of work you notice goes to `queue`; an unplaceable finding goes in `FINDINGS.md` (Step 6).

---

## Step 1 — Get the contract, refuse what is not yours, then claim it

**A slice is a child ticket** (0243): verify and close it like any ticket, reading its epic (its
`parent:`) for the NFRs, and no other slice's file. `./close` ticks the epic's `## Progress` line, and
closes the epic when it ticks the last one.

With an ID: read `.tickets/items/<id>-*.md` and take the **Acceptance criteria**,
**Non-functional requirements** and **QA plan**. With no argument, `./next verify` prints the topmost
`next: verify` / `status: ready` row.

**`blocked_by` decides takeability, never the `Status` column**, which only caches it. A backlog
missing the scripts is re-synced by `queue` Step 0 first; there is no by-hand claim. The project that
*ships* these scripts is the one most likely not to have them installed.

**Refuse a ticket whose `next` is not `verify`, and name what you found instead.** A `develop` row is not
built yet; a `design` row has no acceptance criteria, so a verdict would be issued against a contract you
invented; a `queue` row is not specified enough for any stage. Checking one anyway means QA-ing work
another session is mid-way through, where a red means "unfinished" and looks like "broken".

**A `verify` row at `waiting` whose person has answered is resumed with `./reopen <id> --resume
verify` first**, as `design` Step 1 says of its own: `./claim` refuses a `waiting` row, and the
by-hand status flip a pass reached for instead (2026-12-18) is a write `CONCURRENCY.md` forbids.

No backlog ticket at all: verify against whatever the user stated as the goal, saying explicitly that
an unwritten contract is weaker. Nothing is closed on that path.

**Then claim the row, because this stage writes.** `./claim <id>` locks, edits the row, writes the token
into the frontmatter, commits and unlocks as one step, **the commit inside the lock**
(`CONCURRENCY.md`, *A claim must be durable the moment it is made*).

Read `config.yml` for the project's real commands and resolve the conventions per
`references/CONVENTIONS.md`. If none resolve, stop — a verdict against no standard is indistinguishable
from a real one, which is the failure this whole design prevents.

---

## Step 2 — Check whose tree you are testing, then run the declared level

**Before running anything**, capture `git status --porcelain` — **in the same tool call as the first
level command below**, e.g. `git status --porcelain; <command>`, not a turn of its own. A second window
mid-edit means the suite covers a file set that never existed as a coherent state: its red may belong to
work half-written, its green may be luck. **Hold the output for Step 7** — it is the baseline that
step refreshes against, and neither capture is ever a turn of its own
(`docs/decisions/001-one-command-per-stage-boundary.md`, FR6).

- Changes confined to the ticket → proceed.
- Changes outside it → **still run**, and **record the unrelated paths as a set**. The label is not
  decided here: Step 7 derives it against the paths the verdict actually rested on, because at this
  point the pass does not yet know which files its ACs rest on.
  **Do not stash, revert or check out to tidy** — destroying another session's work is far worse than an
  imprecise verdict — and a pathspec on a `stash` does not make it safe (`CONCURRENCY.md`).

**At `qa_level: e2e` the working tree cannot be the subject** — the evidence set is the whole
application, so Step 7's intersection is never empty and no such ticket could close. Verify a named
commit in a worktree and report its SHA (`CONCURRENCY.md`, *The working tree is shared too*). **Take the
worktree before running anything**, rather than running in the checkout and reaching for one once a red
turns out to belong to nobody. The verdict has to be pinned to a SHA either way, so the ordering is the
whole saving: `git worktree add --detach <path> <sha>` plus a `node_modules` symlink costs about ten
seconds, against the twenty minutes a session spends attributing another window's in-progress edit to
its own ticket — or, worse, reporting a FAIL for it. Check `readlink -f node_modules` names the
checkout's before the first run: a link one level too high still resolves by Node's upward walk, and
reds only a handful of tests, in the shape of another session's in-flight work.
It is a second checkout (`CONCURRENCY.md`, *A second checkout never writes the backlog*).

**Holding more than one ticket, run the level so that every file reports rather than stopping at
the first red — and do it before any verdict is written.** A fail-fast command ends at the first red
file and nothing after it runs, so the rest of the batch is unverified while the output reads as
though the whole of it failed. That masking is an alphabetical accident: verifying `0084`, the
alphabetically-first of seventeen guards was red from another session's in-flight work, the run
stopped there, and the guard the verdict actually rested on never executed. Attribution is what a
batch owes and a single pass does not, and it has to exist *before* a verdict, not after one is
doubted. Where `config.yml` records the reporting form as `commands.unit_by_file`, use that form here and
leave the configured one alone — the fail-fast line is often a release gate too, and it is right
for that.

**A red that no ticket in the batch owns is not distributed across it — report it as unattributed,
and it closes none of them.** Another session's in-flight work is the ordinary cause, and the
tickets in your batch are not evidence about each other: charging such a red to whichever ticket
the output happened to name first is the `0084` failure repeated, now multiplied by the size of the
batch. Leave every affected row open and say which red you could not place.

**A whole-project gate takes the same treatment at every level, not only at `e2e`.** Typecheck and lint
compile or scan the entire project by construction, so they collect every foreign path in the tree
exactly as an e2e run does. Measured: a `qa_level: unit` pass ran 1365 unit tests green and had
`tsc --noEmit` fail on another window's half-written file that its ticket never mentions. **Whenever the
dirty set captured above is non-empty and the level's commands include a whole-project gate, run that
gate in a worktree at a named commit.** A session that stops at such a red sends a correct ticket back
to `develop` naming a file it never touched.
It is a second checkout (`CONCURRENCY.md`, *A second checkout never writes the backlog*).
- `in-progress` under a token **you did not mint in this conversation** → another session's. Say whose
  it seems to be and stop; Step 1's refusal normally prevents this, so reaching here means the field
  and the claim disagree.
- **Dirty paths with no `in-progress` row at all are still not necessarily yours.** A skill holding no
  ticket writes without a claim — `retro` does so by design, editing skills and conventions mid-pass —
  so the row-and-token check reads perfectly clean while the tree is not. `git status` is the authority
  here and the row is not; a clean queue is not evidence about the tree.
- **Dirty paths inside *this* ticket's own scope** are the previous stage's, not a second window's:
  `develop` requires its own paths committed before the hand-off (Step 5, *Then stop, in this order*).
  Commit nothing on its behalf; record them in the dirty set and name the hand-off defect in the verdict.

**And check which *copy* you are executing, when the change under test is a skill or a plugin file.**
Skills run from the pinned install under `~/.claude/plugins/cache/<plugin>/<version>/`, not from this
repo, so an edit committed here is not live until the version is bumped and the install updated
(`SOURCE`). The session verifying a skill change is therefore the least likely to be running it: treat
the repo copy as the authority, and say which copy executed.

The `qa_level` was set at queue time. Run **that** level and everything below it — levels are
cumulative, on the pyramid in `testing-conventions.md`.

**The frontmatter field is the authority when an item disagrees with itself.** An item can carry two
answers — `qa_level: e2e` in its frontmatter and `**Level:** integration` in its own QA plan, both
written by the same pass — and they can differ by a multi-minute browser suite. Run the frontmatter's
level and **report the disagreement as drift**. Do not quietly honour the prose on the grounds that it
is the more specific of the two, and do not split the difference; `queue` owns not writing the level
twice.

| Level | Run |
|---|---|
| `verify` | the scripted assertion the QA plan names, plus lint/typecheck if present. It must be *executed* and its output shown — read-and-eyeballed is not verified |
| `review` | every line of the checklist `config.yml`'s `review: checklist:` names, plus lint/typecheck if present. **Not on the pyramid, so not cumulative** — nothing else is implied |
| `unit` | lint, typecheck, and `config.yml`'s `commands.unit` **as configured** — never a substitute set of files chosen to match the change |
| `integration` | the above, plus the integration suite across the seams touched |
| `e2e` | the above, plus the journeys the QA plan names |

**`qa_level` is the floor, and only this pass discharges it.** A ticket closes on evidence produced at
its declared level in its own pass. No later run — a sprint-end full gate, a pre-push hook, a CI job —
discharges a ticket's level, and no ticket closes on the promise of one. **At `e2e` the discharge is the
named journeys, not the suite:** run the narrowest invocation of `commands.e2e` that executes every
journey the QA plan names (a spec path or a grep filter), record that exact command in the QA evidence,
and do not run the full e2e suite for the ticket. A QA plan naming no journey runs `commands.e2e` as
configured, never less. **Above the floor is extra evidence, never a substitute:** where the change
touches something only a higher level observes (a real database, a change signal, browser layout, a
multi-device flow), you may also run one slice of that level, recording which slice and why. It
replaces no declared-level command and does not raise `qa_level`.

**Dispatched with no ticket as `full-gate <sha>`** (`sprint` Step 6), run `config.yml`'s
`commands.full_gate` once, in a worktree at that SHA (the whole-project gate rule above), stop every
server it started, and report green or red with the SHA: `stage: verify`, an empty `tickets` array, and `gate` holding the
SHA, the command's exit code and each suite's tally.
Claim, close and reopen nothing — each ticket closed on its own evidence. On red, name the SHA and the
failing specs in `escalation` and park one finding naming the failing specs, for a queue sweep to file.

**`verify` and `review` are two levels, not one word for the same thing.** `verify` is *no runner
applies, but a mechanical check does* — the grep or path check the item names. `review` is *no
runner and no mechanical check either*, for a repo whose artifact is prose: its checks are judgement,
and the checklist is where they live.

**At `qa_level: review`, record one checkbox per checklist line** in a `## Review checklist` section
of the item, the way Step 3 records an AC's evidence — the line, then what you concluded about this
change. **`close` refuses a checklist of bullets with not one box ticked**, on the same grounds as its
refusal for unticked ACs: a review declared and never performed closes with a full list of bullets,
and `DONE.md` cannot tell it from a performed one. That refusal is the one mechanical assertion
standing behind this whole level, so do not tick a line you did not read.

**If the declared level has no command in `config.yml`, stop and say so** — substituting a lower level is
the silent downgrade the per-ticket declaration exists to prevent. **`review` is not exempt: with no
`review:` block configured, stop.** It is the level most likely to look like it needs no command, and
allowing that would mean a level can legitimately resolve to nothing — after which this refusal can
never fire again, for any level.

**A configured level with no tests yet is an empty set, not a red.** Levels being cumulative, an
`integration` ticket on a young project runs a unit command over an empty directory, and most runners
exit non-zero on "no test files found" — failing-looking when nothing failed. Report `no tests at this
level`. The genuine red is the opposite: a level that *had* tests and now collects none.

Scope to the change and keep output lean. **For e2e:** drive the real entry point against a local or
staging target with synthetic data — never production credentials — and stop every server, container or
browser you started, this same turn.

---

## Step 3 — Check the acceptance criteria literally

**Before checking any criterion literally, run `./next --ac-digest <id> --check`.** Literal checking
reads whatever text is on disk, so it cannot see a criterion that moved; a digest mismatch is a stale contract:
write the named `ACn` into *Notes & decisions* and `./handoff <id> <token> queue` (Step 5's branch).
It never passes a criterion whose text the author did not write, however right the new text is.
An absent stamp is not a match: record `ac_digest absent — unverifiable` in the QA evidence (0195).
**`unknown stage: --ac-digest` is not an absent stamp — it is a backlog running stale copies of the
scripts.** Re-sync them per `queue`, *A backlog that already exists can still be missing the scripts*,
then run the check; only a refused re-sync records `unverifiable`. Recording it instead let two verify
sessions in one AetherWorks run proceed without a check the project could not run, while the sync rule that
fixes it lived only in a skill neither session loaded.

Walk each AC and record how you verified it — which test, which behaviour, which screenshot — **and
where**: the repo paths that verification read or executed, the files asserted over, the fixture, the
script run. Those paths are the run's **evidence set**, and Step 7 derives the advisory label from
them; **a path in doubt is in the set**, because a missed one costs a re-run and the other direction is
a wrong close. "Looks right" is not a verification, and an AC you cannot verify is a **fail**.

**A device AC is verified where it was observed, and nowhere else** (0267). An AC naming several
surfaces (platforms, devices) is verified on the surfaces actually observed and on no others. A
person's acceptance of a surface nobody observed is not evidence: it ticks nothing and is never closed
on. Where the item records that acceptance explicitly (dated, in *Notes & decisions* or an answered
`## Waiting on`), the contract the person now wants is narrower than the written one → `queue`,
`ready`; with none recorded → `waiting`, its `## Waiting on` naming the surfaces nobody observed.
Evidence observed in a different environment from the one the AC's Given names (a staging preview,
for a Given naming production) is not closing evidence for that AC, and you record it as not closing.
Where that environment is out of this session's reach (production, from a sprint confined to a shared
branch), the outcome is `waiting`, naming the person and the environment: never a close and never a
fail. In each case what is missing is a person's action, not the behaviour, so the fail above does
not apply.

**Never trust a tick you did not write.** A ticket that has been round the loop arrives with ACs
already ticked by an earlier pass — but a tick is evidence about the contract *as it then stood*, and
anything that sent the ticket back changed either the contract or the code under it. Re-check every AC
and re-tick from your own evidence. The opposite reading, that verified stays verified, is how a real
regression closes unchecked, and `verify` closes on ticked ACs.

**A green check is only evidence if it could have been red, and confirming that is your job rather than
the implementer's** — they have already convinced themselves, and distrusting that is why this pass is
separate. For each AC resting on an automated check, break the behaviour it exists to catch, confirm it
goes red, then restore it.

**No mutation starts while a Step 2 reader of the same tree still runs** — a dev server, a watcher,
an e2e `webServer` serves the mutant mid-run. Stop it first, or mutate in a second worktree. **Nor
while an earlier mutation batch in that tree runs**: its restore puts the file back over your mutant.
Wait for that batch's sentinel line; its log existing is not the sentinel. **A
second worktree isolates files, not a port**: under `reuseExistingServer`, the mutant tree's e2e run
reuses the server the first run left up, serves the unmutated tree, and every mutation reads green.
**Probe the port by asking it, not by listing sockets**: `ss` and `netstat` are absent from some
images, where `ss -ltn | grep :8000 || echo free` printed `free` over a live server and a whole batch
read green against the wrong tree (2026-12-20). `curl -s -o /dev/null -w '%{http_code}'
http://localhost:<port>/` answering anything but `000` means taken. Run a mutation batch on a port
nothing else holds, with reuse off.

**Mutate only what is committed.** `git checkout -- <path>` restores that file to `HEAD` — not to the
state you found it in — so running it over a fix you have not yet committed **deletes the fix**,
silently and with no error. The mutation run that follows then reports unrelated reds, which read as a
surprising finding rather than as self-inflicted damage, and get chased as a signal. Commit first, then
break it. Restore **by the path you mutated and no other**; a bare `git checkout -- .` additionally
destroys the other window's uncommitted work in the tree Step 2 warned about. Where something genuinely
cannot be committed first, copy it to a scratch path and restore from that copy — and end the sequence
with a control run, because it is that run's **green** that licenses every red before it.

The failure mode is not a check wired to nothing, which is obvious. It is a check that runs, asserts,
and measures something *adjacent* to the defect — a drag ending off the element under test, so the click
never lands there and it passes against deliberately broken code. Budget this for the checks you would
cite when closing; **a check that cannot be made to fail leaves its AC unverified.**

**Mutate at the altitude the AC is written at, not the altitude of the test you would cite.** "Break the
behaviour the check exists to catch" invites mutating *inside* the module under test, and the gap
between those two altitudes is exactly where an adjacent measurement hides: an AC reading "mute, reload,
still muted" rests naturally on a storage module's round-trip test, and deleting the **call site** one
layer up leaves 945 unit tests green while the AC is broken end to end. Ask what the AC claims, then
break that, wherever it lives.

**Before any clause mutation, enumerate every AC into a clause table** — one row each for
the Given condition and each qualifier that scopes it,
each predicate (the action), and each object or destination the AC names.
**Where an AC quantifies over a code surface — *every caller*, *each site* — every guard in that
surface is a row of the round-one table**, found mechanically, never by reading; the quantifier-sweep
rule below then settles it. Found by sample, one gap class took five rounds (0262).
A Given row is the whole Given clause, verbatim, and its guard asserts all of it,
qualifier and predicate together, never the predicate half: 0180's AC5 row is
"whose introducing commit belongs to an open ticket", not "belongs to an open ticket".
**A plural or quantifier row — *every*, *each*, *those*, *per X* — needs a fixture of at least two
items that differ in the value under test.** With one item a per-item figure equals the total and a
running count equals a per-session one, so a mutation keeping only the first item stays green:
five such clauses in 0041 and the unpriced count in 0186 all passed that mutation.
Record the table in QA evidence. Without it each round divides the ACs its own way: 0180 went four
rounds — guard phrases, then predicates and objects, then qualifiers — each hand-back listing only
what that round found. **The gap test:** a clause mutation that stays green is a gap only if the
phrase the AC names no longer occurs anywhere in that section after the mutation —
the AC's own words, verbatim, matched case-insensitively and whitespace-tolerantly;
a different phrase stating the same concept does not stand in for them.
Where the phrase survives elsewhere in the section, the outcome holds, and that is not a gap.
**The gap test is for an AC over prose.** Over code the AC's phrase lives in the ticket, never in
what was mutated, so the test has no reading: there a green mutation that changes the outcome the
AC names is a gap.
**A FAIL hand-back lists every gap under that test across all ACs, never a sample.**
Where the constraint you hand back is itself a quantifier ("any", "every"), list beside it each member
of the space it covers (each control, on each screen), or `develop` guards only the members it thinks
of (a using project, 2026-12-22).
A re-entry verify reuses the prior table — `develop`'s in the build notes, or the last round's.
A phrase the table omitted is reported as a table omission; verify never chooses a new way of dividing the sentences.

**Never trust a mutation you did not run.** A ticket arrives with a mutation table in its build notes —
"render only the active panel → reddens *travels as one unit*" — and such a table reads as discharged
evidence, which makes it the cheapest thing in a handoff to accept on faith. It is a *claim about* the
guards, not the guards. Re-run any mutation whose result you would cite: one recorded table named the
wrong AC as the one that reddened, and three file headers recorded a measurement that was **inverted in
both directions**, which is what hid an AC having no behavioural guard anywhere. "Never trust a tick you
did not write" extends here without exception, and a confident tone in a header is not evidence.

**A carve-out from a categorical constraint — "no route to X", "cannot reach Y" — passes only on a
recorded probe that tried the route**; a reasoned absence is not evidence, and one taken twice broke
on the next feature.

**Confirm the break landed before a green run means anything.** A `sed` that matched nothing, a
substitution of a string the file does not contain, or a mutation applied to the copy you have been
reading rather than the one the harness runs all return a clean pass — indistinguishable from a guard
that holds, and the rule below then publishes it as a gap that is not there. Check that the diff is
non-empty, that it breaks **in the direction** `testing-conventions.md` *Philosophy* sets for a
refusal guard and for a state rewrite, that it reached **the copy the harness runs** (`testing-conventions.md` carries this where a
project keeps two), and that the tool's **observable output** moved, not merely that the substitution
applied. Where the guard under test mutates its own copy, an external mutation collides with its
internal cases and the run exits **with no tally**; that missing tally is the tell, and it reads as a
broken harness rather than as the red it is.

**A non-empty diff is not evidence the break landed when the guard matches case-insensitively.** A
mutation replacing the literal `echoed` changed the file, left the guard's actual target —
`Echoed, never authoritative`, capitalised, matched by a `grep -qiE` — standing, and the suite stayed
green with no error anywhere (`tests/sprint-ledger.test.sh`, 2026-09-22). That reads exactly like a
guard that holds, and the rule below would then publish an unguarded row. **Mutate the phrase the
guard's own pattern would match**, read off the guard, rather than a phrase you remember being nearby.

**A mutation that does not redden is a result to publish, not a gap to paper over.** When nothing
catches a change, the tempting move is to invent an assertion narrow enough to make it load-bearing — a
threshold chosen precisely so the thing under test becomes necessary. That manufactures a guard for a
decision taken on other grounds and tests nothing. Record the gap in the item and in the close note, and
leave it uncovered.

**Where the AC is a quantifier, named mutations sample it and only a sweep settles it**
(`testing-conventions.md`). An AC reading *anywhere inside* is a claim over a space, and hand-picked
cases test the cases you thought of — one such AC bounced back twice, each pass finding one more
uncaught shape by hand and each hand-back costing a whole `develop` session for a one-clause change.
Enumerate the space mechanically instead. A sweep of that size outruns the tool's default timeout,
so it has to print a sentinel line last and be waited on with an `until grep -q` over its output
file, which means **planning the sentinel before you start it** rather than discovering the need
once it is already running in the background. **Split a sweep so each part finishes inside the
tool's background limit**, and after any killed or timed-out run re-read the mutated paths with
`git diff --quiet -- <paths>` before another run counts (`testing-conventions.md`, *Restore in a `finally`*).
**Put that output file inside one of the session's working directories, never `/tmp`**: in a driven
session `Monitor` refuses to `grep` a path outside them, so the wait cannot be armed on the file. If
it still cannot be armed, poll in a bounded foreground loop inside **one `python3` call** that checks
the file and `time.sleep(10)`s up to a fixed count — not a shell `for …; sleep 10` loop, because the
harness blocks a foreground `sleep` and a driven retro saw `Monitor` refuse both quoted forms of the
wait (run-20261004T232135Z) — and never an unbounded wait: under host load one mutation slice ran 40 minutes against a 14-second
control (0178).
**In a driven `claude -p` session, wait inside the turn, never by ending it**: an ended turn is the
session's end, and the harness then forces the outcome while the sweep still runs — 0180 returned
`blocked` and closed the ticket afterwards, so the supervisor read a verdict its history contradicts.

**Then ask what the mutation changed: the AC's named outcome, or only the message.** If the outcome
the AC names still holds against deliberately broken code, **the AC is unverified** and that is the
red this step exists for. If the outcome moved and only the wording differs — a deleted branch
dropping through to a vaguer escalation with the same exit code — that is a **message assertion**
worth adding, not a failure; `testing-conventions.md` asks for the message rather than the status in
exactly that case. Read the other way round, this step condemns every mutation-silent branch and
pushes a QA session into asserting wording everywhere, which is how these guards became tied to
prose in the first place.

**And a check can only see what its runner can represent** — a headless browser has no compositor and
no finger, a fake clock has no drift. If the defect lives in what the runner *substitutes*, no result
counts in either direction: fall back to the level that can observe it, even when that is a human on a
device. **A higher test level is not automatically stronger**, and promoting a ticket to one that
structurally cannot see the bug buys a green light meaning nothing.

---

## Step 4 — Check the NFRs that the ticket declared

**First, ask what the change made newly *reachable*.** The ACs enumerate what the change must do;
nothing in them covers a path the change **creates**, because there was nothing to write an AC about
when the ticket was queued. Any change to routing, visibility, permissions, or the conditions under
which a screen or endpoint is offered adds previously unreachable states — and a destructive or
privileged action on one is now available by a route nobody reviewed. Walk those states against the
rules the project holds elsewhere — one change put an unconfirmed discard one tap away this way, with
every written AC passing.

For each filled NFR row, confirm the requirement holds and **load the cited convention file** — the row
says what this ticket must satisfy, the convention says what the rule is, and you check against the
rule. Record each checked row's paths into Step 3's evidence set on the same terms.

**Then ask of the table what Step 3 asks of the criteria.** **Ask of each filled row how it would
red** — run the check the row names, or perform its mutation and watch it fail. A row can be **true
today and guarded by nothing**, and that is a different verdict from one that holds and is pinned:
the second still catches the requirement being broken tomorrow, the first never will. Where the row
names no check, **flag the row as unguarded** in the evidence rather than ticking it. Mutate the
**requirement**, never the guard: a named check that stays green under a mutation of the requirement
is recorded as unguarded, never ticked — the same verdict as a row naming no check. A filename that
exists reads as an answer, and one row named a test with no way to see the defect (0183). A row reading
**`prose only — no artifact yet`** is answered rather than unanswered — check that prose against the
cited convention and say so.

Then the always-on pass regardless of the table: **read `CONVENTIONS_CORE.md` for the current always-on
rules and check the diff against them.** This skill deliberately does not list them; a copy here would
drift and you would check the stale version.

The privacy pass in `data-privacy-conventions.md` runs on any change adding or moving a log field, an
analytics event, or an egress destination, row or no row. A change touching auth, credentials or data
visibility with no Security row is a **gap in the ticket** — flag it and run `security-conventions.md`
anyway; same for a UI change with no Accessibility row. A missing row is an oversight at queue time,
not permission to skip the check.

---

## Step 5 — Act on the verdict

This is the stage that closes, and it happens in the session that produced the verdict — so no durable
verdict file exists or is needed. **Banking one was considered and rejected**: a banked verdict is a
tick the next session did not write, and a file hash certifies which bytes were read, never that the
earlier pass mutated the right behaviour and saw it go red.

**A sliced ticket is verified once per leg, never once per slice.** A ticket carrying `## Progress`
arrives with `slice:` naming the last slice of the leg `develop` handed you (`templates/item.md`).
Check **that leg's ACs literally, plus the whole suite**, and tick no AC. **A clause only a later
slice can make true is deferred to the closing verify** and recorded in *Notes & decisions*: the leg
neither fails on it nor ticks it. **A deferred clause a leg already observes falling short of the
AC's own text is recorded as owed against that text**, with the observed figure — never explained in
QA evidence: one leg did, and the closing verify had to FAIL on it a develop and an e2e round later
(2026-12-19). A pass hands back with
`./handoff <id> <token> develop --slice S<n>`, S<n> equal to `slice:`, which ticks the leg's slices;
report `pass` with `next: develop`. A fail hands back without `--slice`, unchanged, ticking nothing.
**A leg that passed while a later slice's criteria contradict it** goes to `queue` instead, with
`./handoff <id> <token> queue --slice S<n>`, which ticks the leg the same way: first write a *Notes &
decisions* entry naming both `ACn`, why they cannot both hold, and the proposed text; report `pass`
with `next: queue` (0282). Sent to `develop`, the next leg would build into the contradiction.
**The leg holding the last slice is the closing verify, and it checks every AC**, since an earlier
leg's pass cannot survive a later regression; `./close` ticks the ACs and that leg's slices once, and
refuses while an earlier slice is unticked. A leg discharging no AC never reaches you. It is a gate's
rule too: what was developed together is verified in one session.

**An AC only a person can clear, in a leg that is not the last, is deferred to the closing verify**
like a later-slice clause, not held as `waiting`: `waiting` stalls every later slice, and a device
check on a build a later slice rewrites does not cover what ships. Record the deferral in *Notes &
decisions* and pass the leg on its scripted half; the closing verify gathers every person-only AC
into one `## Waiting on` (two sliced tickets, 2026-12-09 and 2026-12-11, each had to improvise this).

**On green, close it with `./close`** — one step, and the supported path:

```bash
.tickets/close 0007 8a04        # lock → re-read → tick ACs → move row → reconcile → commit → unlock
```

It does the whole sequence below under the lock and **commits it**, which is the step a session under
load forgets (`CONCURRENCY.md`, *The five scripts*). It refuses rather than guessing on four grounds:
a table shape it cannot read, a row not at `next: verify`, a token that is not the one holding the
claim — you pass the token because ownership is memory and no script can check memory — and **an
acceptance-criteria list it cannot tick**. That last one is yours to fix before you can close:
`close` ticks `- [ ] AC1 — …` and nothing else, so a ticket whose criteria are written
`- **AC1** —` once closed with zero of eight ticked, and the record that each criterion was checked
was simply absent. Rewrite them in the checkbox form and close again — never hand-tick around it,
because the tick is the evidence your run produced.

**A refusal naming an artifact gate** is not a red: the field it names is empty or was never answered
(`references/ARTIFACT-GATES.md`). Fill it where this pass produced or can point at the artifact; where a
person must supply it, take the `waiting` branch below, naming the artifact.

**A busy lock at close is not a refusal to stop on**: `./close` exits on it, but the verdict exists
only in this session, so retry, per the close-time case in
`CONCURRENCY-INCIDENTS.md`, rule *Lock every write to the backlog directory*.

**Write the release note with the close: `--note "<text>"`** (0041). It lands under `## Unreleased`
in `CHANGELOG.md`, in the close's own commit, and `tools/release` promotes it to the version it
bumps. You have just read the ACs and the evidence, which makes this the cheapest moment the note
exists. Voice it as what a session running these skills will do differently, in plain language,
leading with the behaviour: the ticket ID never leads, and may follow in parentheses as provenance.
**A ticket with no observable change gets no note** — close it without `--note`, because a padded
entry is noise every release then carries. **A note `develop` already wrote** under `## Unreleased`,
because the ticket's criteria required it before the close, **is the note**: check it and close
without `--note`, or the entry lands twice.

There is no by-hand fallback: a backlog missing the script is re-synced by `queue` Step 0 first.
`./close` reconciles every dependent itself, and writes nothing that is held; diff `./next --drift`
before and after it, and report what was already there rather than owning it.

**Then** record this session's cost share if `cost_tracking:` is configured, and mirror the close if a
tracker is (`references/TRACKER.md`) — outside the lock, since a network call must never be made
while holding it. Failure is logged in the notes, never a blocker.

**On anything but green the ticket is handed back rather than closed, and `./handoff` is how** — one
step, and the supported path. It takes the destination stage because this stage has three of them, and
it sets `next` and `status` and clears `claimed_by:`, `claimed_at:` and `touches:` **all five or none**,
reading the result back first:

```bash
.tickets/handoff 0007 8a04 develop           # red — back to the bench
.tickets/handoff 0007 8a04 queue             # stale contract — re-specify it, not you
.tickets/handoff 0007 8a04 queue --slice S2  # the leg passed; a later slice's criteria contradict it
.tickets/handoff 0007 8a04 develop waiting   # a person is needed
```

A `waiting` hand-off over a `## Waiting on` that is not the whole decision brief `templates/item.md`
lays out is refused, naming what is missing; write the brief, then hand off.

There is no by-hand fallback: a backlog missing the script is re-synced by `queue` Step 0 first.

**Whichever branch, the reason goes in *Notes & decisions* first**, before any field moves — what
failed, the actual output, which AC. Flipping the field without the reason makes the next `develop`
session re-derive the failure from nothing, and it is the half most easily skipped because the red is
still fresh in a conversation about to end.

**Name the constraint, never a menu.** A note reading *"either narrow it … or widen that paragraph to
say so"* offers `develop` two opposite products, and Step 2 there is told this section *is* the
specification on a re-entry. Where the ACs settle which remedy is meant, say which and cite it; where
they genuinely do not, the ticket owes a decision rather than a choice — hand it to `design`.
**Where the guarded artifact is an executable snippet, the constraint is that the guard must execute
the snippet**, named on the first FAIL. A send-back that dictates grep shapes invites the next shape:
0153's prose guard bounced three rounds, each naming one more pattern to catch.

- **Red** → `develop`, `ready`.
- **A stale contract** — the ACs no longer describe reality, so neither pass nor fail is honest →
  `queue`, `ready`. Do not re-specify it yourself. On a sliced ticket, add `--slice S<n>` only where
  the leg passed and the wrong criteria are a later slice's; a leg that did not pass goes without it.
- **ACs only a person can clear** → the stage that resumes, `waiting`. The fourth branch, routinely
  forced into one of the three above: a ticket green on its scripted half whose rest needs a device or
  the author's eye is not closeable, is owed no code, and has no stale contract, and sending it to
  `develop` only buys another suite run and a hand-back. **Name who must do what in the item's
  `## Waiting on`** and tick what you cleared. **`qa_manual:` declares this split at queue time** —
  read it rather than inferring the branch from the QA plan's prose, and build `## Waiting on` from
  what it names. Absent where the ACs plainly need a person anyway, take the branch and say so in the
  verdict: the field is optional, so its silence is not evidence that every AC is scripted.
  **Ask each check as the AC's own observable outcome, word for word**: an AC reading "sounds on
  ring, silent on silent" answered "works on ring and silent" answers nothing, and costs a second
  trip to the device.

**The release is the final act** (`CONCURRENCY.md`, *The release is the final act*). `./close` and
`./handoff` both commit, and from that commit the row is takeable and `./claim` will grant it — a stage
that released before its last write once left a row claimable for 29 seconds while it was still
committing to it, which no lock can see and which the git record cannot tell from a clean hand-off. So
the notes, the ticks, the findings and the cost share all land **before** it.

**Where that person needs the code somewhere they can reach it, the deploy belongs to this branch.** A
device-only AC is not waiting on anybody until the fix is on the surface they will actually look at, and
a ticket resting at `waiting` beside a URL that does not carry the change cannot be cleared by anyone.
**Deploy from a clean worktree at the verified SHA, never from the checkout** — the checkout can hold
another session's uncommitted work, and shipping that to the only environment there is, under a commit
message about your ticket, is precisely the action a concurrent session must not take. The measured
recipe costs about a minute: copy any gitignored project link into the worktree first (`cp -R .vercel
<worktree>` or the equivalent — a fresh worktree has none, and this step is **not** optional), deploy
from there, then confirm by **content rather than status code**, since a protected or cached URL answers
200 regardless. Building the worktree afterwards and comparing the emitted asset filename against the one
the live alias serves is the cheap check that works: a content-hashed filename is a fingerprint of the
input, so a match is real evidence the alias carries that commit. Record the SHA and that evidence in
`## Waiting on` beside the person and the check.

**A deploy that is a push is not this branch's** (0267). Where the surface a `qa_manual` AC names is
built only by pushing a branch, `verify` does not push it: a push that builds a preview is a push that
can trigger a deploy, which `git-conventions.md` *Pushing* gates on the person's approval every time,
attended or not. "The deploy belongs to this branch" does not cover a deploy that is a push. The AC
goes `waiting`, and `## Waiting on` names the person, the push (the branch and the verified SHA), the
surface it builds and the check to make there.

**On a red whose cause is another ticket's landed change, `next: develop` — and say so in as many
words.** The fifth shape, and the one that reads as each of the other four in turn. The mechanism under
test is correct; its *fixture* is not. A sibling ticket retired a refusal, so two selections a spec
relied on being different became byte-identical, and the check went red with nothing wrong in the
component it names. That is not a stale contract — the AC still says the right thing — and it is not the
code failing. Re-anchoring a spec is code work, so it routes to `develop`; what makes it cheap rather
than expensive is that the send-back must **name the commit that moved the ground and state that the
mechanism was cleared**. Without that line the next session opens a correct component and debugs it.

**Do not push** unless `git-conventions.md` *Pushing* grades the push as sync, the project's
conventions say a close should, or the user asks.

---

## Step 6 — Park what surprised you

Before reporting, park what surprised you in `.tickets/FINDINGS.md` — one dated line, while the
context is still hot.

Triggers: **a template or skill step that had no correct answer for your case**, a configured command that
behaved unexpectedly, a scaffolding step you had to invent.

**An explicit "nothing surprised me" is a complete result** — never manufacture one, since an invented
entry is paid for by every later session. Anything whose home is obvious goes there instead.
**Park it with `./park "<entry>" [--repo <checkout>]`, never by hand.**
The append takes the backlog lock inside the script and is committed by pathspec in the same call
(`CONCURRENCY.md`, *Lock every write to the backlog directory*).

**Route it by subject, not by where you are standing** — a finding about a skill, a reference file, a
backlog script or a convention belongs in that repo's buffer, not this project's. The destinations, how
each is resolved, the marked-local fallback and the privacy bar on crossing into a public repo are in
`references/CONVENTIONS.md`, *Routing a finding to the repo it is about*.

**Write and commit it *before* Step 5's close or hand-off, whatever its number here says.** Neither
script commits `FINDINGS.md`, so the append cannot ride along in either — and after them the claim is
gone. The steps are numbered by what they are for, not by what must be committed last.

---

## Step 7 — Verdict

What belongs on the screen and what belongs on disk is `references/REPORTING.md` at the plugin root.
**The evidence table is not narrative and is not routed away by it**: it is the paragraph that forces
enumeration against real output rather than against memory, and a verdict without it is a smaller
check wearing the same word.

State **PASS** or **FAIL** plainly, then that table: each AC and NFR row, how it was checked, the
result, with the actual failure output for anything red.

**A suite tally in that table is pasted from the command that produced it, never summed by hand.**
One verdict recorded "23 files, 1,134 assertions" for a byte-identical suite totalling 1,034, and
the next pass had to rule out a deleted guard before it could trust its own baseline. A hand-added
tally is the one number in an evidence table that looks like measurement and is arithmetic, and it
fails silently in the direction a lost guard would.

**Write that same table into the item file, under `## QA evidence`, before Step 5 closes or hands
off the ticket.** It is the QA record of the ticket, and the item is where a reader looks for it a
month later; on the screen alone it dies with the session, which for a closed ticket means the
evidence that each criterion was actually checked is gone while the ticks that assert it remain.
Append the section if the item has none — older tickets predate it. **Before, not after**: `./close`
and `./handoff` commit the item, so a table written afterwards needs a second commit, and after
either of them the claim is gone (`CONCURRENCY.md`, *The release is the final act*).

**Write a line `Conventions: <resolved path>` into that section, from the resolution Step 1
performed, and `./close` refuses a `close_by: verify` ticket without it.** A pass that resolved none
checked the ticket against no standard, and its outcome reads exactly like a real one: four tickets
closed that way, on a run returning `conventions_resolved: null`, and were reopened by hand. Nothing
in the tree recorded that the resolution had happened, so nothing could refuse on it. **Record the
command line that ran, verbatim, beside it** — a level is what the project configured, not what the
session decided the change needed.

**Paths in the table are repo-relative**, the resolved conventions directory included, whatever the
dispatch prompt asked you to report: a pass wrote an absolute home path into three items' public
evidence after its own suite run, so the privacy guard redded where no session saw it. Run the suite
again after the evidence commit.

**In a batch, every ticket gets its own table under its own `## QA evidence` — never one table
covering the batch.** A shared table cannot be read back against one ticket's criteria, which is
the whole thing the section is for, and it is the shape a session under load reaches for after
running the same suite three times. The rows differ even where the commands did not: each table
names *that ticket's* ACs and the mutation that reddened each one.

This is a hand-driven improvement and not a supervised-only one — it costs one write, and it is
what makes a closed ticket auditable by anyone who was not in the room.

**Advisory is derived, never authored:** intersect the dirty set with Step 3's evidence set. No
session applies the label as a judgement about whether the dirt *looks* relevant.

**Take a fresh capture after your last evidence-gathering command** — fused onto that command,
`<last check>; git status --porcelain`, and never a turn of its own. Step 2's capture is current only
while nothing has run since it. **Clean at Step 2 is not a statement about the tree at verdict time:**
a second session starting mid-pass is the normal case here (`CONCURRENCY.md`, *The working tree is
shared too*), and `0085`'s own verification is what falsified the premise this step used to carry —
that the tree is either clean throughout or Step 2 already said so. It was clean at Step 2, and six
files were dirty by the verdict, two of them inside the evidence set.

**That prohibition is on re-deriving the label, not on ever reading the tree again**, and one read is
legitimate — the one Step 3 requires, confirming a mutation was restored without collateral. `HEAD` can
advance mid-pass and the tree go clean underneath you, because the other sessions commit their own work;
a `git status --porcelain` printing nothing is then ambiguous between *they committed* and *I destroyed
their uncommitted work*, and nothing but a fresh read separates those. Read it for that purpose, and do
not let what it shows move the label: the intersection is computed from Step 2's capture, whatever the
tree says now.

- **Empty intersection → not advisory.** A plain PASS, closing by Step 5's normal path. The verdict
  names the dirty paths it excluded and states that the intersection was empty.
- **Non-empty intersection → advisory, and it does not close the ticket.** Leave the row at `next:
  verify, status: ready`, release the claim, and name the intersecting paths. **"I checked both the
  committed and the working copy and they agreed" is not grounds to close** — agreement across two
  snapshots is not independence, because the other session's edit is unfinished and the state it will
  commit does not exist yet.

A partial pass is a FAIL with a list. Never soften a red or report a skipped check as though it ran. State
what Step 5 did — closed, or sent back to `develop` or `queue` — and name the commit. Unrelated problems
go to `queue` as new tickets.

**End every response with a one-line verdict summary — the very last thing printed:**

```
<ID> — PASS | FAIL | ADVISORY — next: <stage>, status: <status>
```

Example: `0042 — PASS — next: done, status: done`
Example: `0042 — FAIL — next: develop, status: ready`
Example: `0042 — ADVISORY — next: verify, status: ready`

This line appears after the evidence table and after any commit or FINDINGS note. Every stage ends on
one in this shape; the verdict words above are the ones this stage can reach.
