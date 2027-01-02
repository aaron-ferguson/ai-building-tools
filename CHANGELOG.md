# Changelog

What a session running these skills will do differently, by released version. It is written for
whoever installs this plugin: the sessions that run it, and the people who drive them.

**What to do:** update the plugin install and start a new session, since skills resolve once at
session start. An entry says so where anything more is needed.

Each entry is written by the `verify` session that closed its ticket, through `./close --note` — or
by `develop` where the ticket's criteria require the note before the close, and then verify passes
no `--note` — and leads with the behaviour; a ticket number in parentheses is provenance. `tools/release --bump` moves
`## Unreleased` under the version it bumps. Each version ends with `### Did not change`, written by
the release session, because only a whole-release view can say it.

## Unreleased

- `./claim <id> <token> --touches` with the paths already held says so and exits 0 (retro 2026-12-25).
- `./rank ... --ranking` keeps the reason when the row was already in place (retro 2026-12-25).
- `BACKLOG_COMMIT_TRAILER` replaces the co-author line the backlog scripts put on their commits (retro 2026-12-25).
- A stage outcome can carry `release_conditions`, which stop nothing, and a full-gate verify reports `gate`: the SHA, the exit code and the tallies (retro 2026-12-25).
- sprint's tail skips the queue sweep when every finding left waits for a push to another repo (retro 2026-12-25).
- develop guards what an FR states and no AC does, splits a journey AC into clauses, and hands a criterion that contradicts its own ticket to queue (retro 2026-12-25).
- sprint pushes the work branch when a build or a verify finishes and when the run ends, never for a claim, a hand-off or a finding alone, and never twice at one commit (retro 2026-12-26).
- A backlog script that cannot commit prints git's own words, not "git busy" (retro 2026-12-26).
- `./drain <date> amend --text <file>` adds a line to a findings entry that stays (retro 2026-12-26).
- `./capture` and `--restamp` note an acceptance criterion that cites a commit older than the last change to a path in `expects:` (retro 2026-12-26).
- retro carries a change for a repo it cannot push as one tested patch, not a description (retro 2026-12-26).
- preflight fetches the checkout `tools.path` names and says when it is behind its remote, so the findings gate no longer counts entries that were already drained there (retro 2026-12-27).
- develop greps the open tickets for the old words when it renames what people see, and queue checks a criterion that says "every" against each screen it covers (retro 2026-12-27).
- sprint's probe carries a real stage's tool grant, so a host whose permission check refuses the dispatch shows it before the proposal, which then offers one subagent per stage and says what that cannot measure (retro 2026-12-30).
- sprint sets a person's answer beside each clause of the criterion before it resumes a waiting ticket, and asks for everything missing in one message (retro 2027-01-02).
- verify lists every member of a quantified constraint it hands back, and starts no mutation batch while an earlier one runs (retro 2026-12-25).

## 0.9.70 — 2026-12-27

- A `waiting` row whose person has answered is resumed in one command that also records the answer: `./reopen <id> --resume [<stage>] --answer "<text>"`. `./claim` names that command when it refuses a waiting row. A resumed row whose `blocked_by:` is still open now lands `blocked` instead of `ready`, with its brief renamed `## Answered brief` so the person is not asked again (0277).
- A backlog script that is interrupted, or piped into something that stops reading (`./claim <id> | head -1`), now always releases the backlog lock, so the next claim or close is not refused by a lock nobody holds. Interrupted by a signal, it stops there with exit code 128 plus the signal number, where before it could go on writing without the lock (0278).
- Before a sprint hands a person a preview URL, it runs `skills/sprint/deploy-state <sha>`, which reads GitHub's record of that commit's deployment. A failed deployment is not relayed: the ticket that last touched the deploy config is sent back instead. An unfinished one is waited for, and one that could not be read is relayed with that said (0280).
- Seven gaps sessions had to improvise around are now written down. queue: a blocked sibling is amended unclaimed and re-stamped, an absence criterion is checked against the ticket's other criteria and the live code, and a ticket that only observes finished code enters at `verify`. design: a superseded brief is deleted with a note, a question that is part fact and part taste has its fact parts decided and only the rest sent to the person, and updating a prototype is expected scope. prototype: simulated phone chrome is kept clear of the product's own global styles (0283).
- A level-2 prototype built from the template now keeps keyboard focus when a click redraws the screen, and plays each enter animation once. The template ships a working modal with a stepper to copy: builders give controls a stable `data-key` and open modals and sheets through `state.layer`. Prototypes already built do not change; copy the blocks forward (0251).
- `conventions.path` in `.tickets/config.yml` may be a list, for a project worked on machines with different layouts. The first candidate holding `CONVENTIONS_CORE.md` is used and the session prints which one. A conventions clone the project does not declare is still never used. `tools.path` stays a single path (0264).

### Did not change

- `develop`, `verify` and `retro`, which stage runs next, and who confirms a sprint's scope, a gated push or a release are as they were. A `conventions.path` holding a single path resolves as before. No existing backlog needs migrating; re-copy its scripts when queue or sprint's preflight says they differ.

## 0.9.69 — 2026-12-27

- `./handoff <id> <token> verify` now refuses on a ticket with its own open `## Progress` slices unless `--slice S<n>` says where the leg ended. It lists the slices the leg could end at and the command to run, where before `./close` refused the ticket a stage later, after a green verify (0281).
- `./park --repo` now refuses when the other checkout is behind its upstream, and says to park locally with the entry prefixed `[for <repo>]`; a park that lands there says how many commits are waiting for a push. `./next --findings` and `--drive` leave out, and name, a tools buffer in a checkout no retro could bring up to date, so it no longer holds the findings gate crossed, and `--findings` reports unpushed commits there (0279).
- prototype level 3 now builds in place on a file the ticket pins in the current repo, with no `prototype:` block configured, and reports the path and branch it changed. A pinned path that does not exist yet still stops (0250).

### Did not change

- Who confirms a sprint's scope, a gated push or a release, and the backlog's file formats, are as they were. Prototype levels 1 and 2, and level 3 with a `prototype:` block configured, build as before. A `./park` into this repo's own buffer is unchanged. No existing backlog needs migrating; re-copy its scripts when queue or sprint's preflight says they differ.

## 0.9.68 — 2026-12-26

No behaviour change — internal guards and records only.

## 0.9.67 — 2026-12-26

- queue can park an idea without specifying it: say "just note it" and `./capture --park` writes a problem statement with an id and no row; `./next --parked` lists parked ideas, and `./capture --promote` gives one its place in the queue once it is specified (0138).
- sprint no longer runs the closing retro in the middle of a run when a ticket in the confirmed scope goes back to queue: `./next --drive` dispatches that repair first and holds the findings gate until the scope is finished (0274).
- A company profile can declare an artifact gate, a stage that a ticket may not leave until a named artifact exists: queue copies it into `config.yml` and asks its question on every new ticket, and `./handoff`, `./close`, `./capture` and `./reopen` refuse the move while it is unanswered. A project with no declared gate sees no change (0214).
- design keeps a glossary of a project's own terms in `docs/glossary.md`, starting it when the first term is settled, and develop reads it before building and stops on a ticket that uses a term against its entry (0069).
- develop has a written method for a bug that will not reproduce at first: get one command that fails on the reported symptom before testing any theory, then rank three to five causes, and record a null result rather than guess. It loads only on those bugs (0070).
- verify can pass a finished leg of a sliced ticket and send the ticket to queue in one step, when a later slice's criteria contradict what was built: `./handoff <id> <token> queue --slice S<n>`. A sprint then runs the queue repair before the next build, instead of building into the contradiction (0282).
- An older install no longer downgrades a newer backlog's scripts, whether through queue or sprint's `preflight --repair`: both run one `sync-scripts`, which copies only when every differing script is a version the install has replaced. Otherwise it copies nothing and prints `ASK`, so a script edited by hand is now reported, not overwritten; to take the template instead, `git rm` that copy, commit, and re-run (0276).

### Did not change

- Which stage runs next, who confirms a sprint's scope, a gated push or a release, and one build at a time per outcome are as they were. A project whose `config.yml` has no `artifact_gates:` block sees no change from the gates, and no existing backlog needs migrating: its scripts are re-copied when queue or sprint's preflight says they differ.

## 0.9.66 — 2026-12-25

- The backlog scripts and `preflight` refuse to count missing backlog commits in a shallow clone, and name `git fetch --unshallow` as the fix; before, they could report thousands missing where none was (retro 2026-12-25).
- `./next --findings` counts apart the entries that carry their exact change and wait for a push to another repo, so they no longer hold the findings gate crossed (retro 2026-12-25).
- `./next --waiting` lists a slice that waits on a person even while an earlier slice is open, and no longer calls its outcome malformed (retro 2026-12-25).
- `./next --drive` names a ticket in the confirmed scope that a ticket outside it blocks, and ends at the findings gate when all that is left in scope waits on a person (retro 2026-12-25).
- `./next --drive` no longer reads a sliced ticket as a build in progress when only a design session has started it (retro 2026-12-25).
- `./close` updates the epic's row when closing a ticket frees one of its slices, and `./next --drift` reads the blockers of the slice that the row stands for (retro 2026-12-25).
- `./reopen <id> --resume queue|design` also takes an unheld `ready` ticket, so a design or queue pass can claim one already at `next: develop` (retro 2026-12-25).
- An `expects:` path the build will remove is marked `# deleted` and is not reported as missing (retro 2026-12-25).
- A stage outcome can report a ticket as `withdrawn`, with no `next` (retro 2026-12-25).
- sprint records the checks sent to a person in the ticket before sending them, and asks with the proposal whether design stages may search the web (retro 2026-12-25).

### Did not change

- Which stage runs next and who confirms a sprint's scope, a gated push or a release, and the backlog's file formats, are as they were. No existing backlog needs migrating; re-copy its scripts when queue or sprint's preflight says they differ.

## 0.9.65 — 2026-12-22

- develop says `./claim <id> <token> --touches` replaces the declared scope, so a session widening it passes every path already held plus the new one (retro 2026-12-15).
- queue runs Step 5's still-true check on every FR taken from a finding, amended or minted, and retro runs it before filing a row (retro 2026-12-15).
- verify checks that a worktree's `node_modules` link resolves to the checkout's before the first run, and treats a reused e2e server as shared between worktrees when mutating (retro 2026-12-15).
- prototype names `references/PROTOTYPE-ARTIFACT.md` as sitting at the plugin root (retro 2026-12-15).
- sprint's stage prompts point at where a fact is recorded instead of restating it: a person's device reply is quoted clause by clause or not at all, a baseline SHA is read at dispatch, and no prompt offers a route the stage's own skill decides (retro 2026-12-22).
- sprint never skips the full gate in silence: with `commands.full_gate` absent the checklist's first line says so and blocks the push to `main`; and the release checklist adds a line for each change the run's diff ships by its own step, such as a schema migration (retro 2026-12-22).
- verify resumes an answered `waiting` row with `./reopen <id> --resume verify` before claiming, as design already did (retro 2026-12-22).
- verify probes a port with `curl` rather than `ss`, runs mutation batches on a free port with reuse off, and records a deferred slice clause already seen falling short as owed against the AC's text (retro 2026-12-22).
- design reads the FRs queue wrote against the item's verbatim problem statement, not only against the open question (retro 2026-12-22).

## 0.9.64 — 2026-12-14

- verify treats a ticket's qa_level as a floor only its own pass discharges: at e2e it runs just the QA plan's named journeys, and a sprint whose config sets commands.full_gate runs that full gate once in a ticketless verify before its tail, escalating a red and blocking the push to main without reopening any ticket (0275).

### Did not change

`design`, `develop`, `retro`, `prototype`, `queue`'s skill text, and every backlog script (`./next`, `./claim`, `./close`, `./handoff`, `./park`, `./rank`, `./reopen`, `./withdraw`) are as they were; `queue`'s `config.yml` template gains only the optional `commands.full_gate` key.

## 0.9.63 — 2026-12-13

- On Windows, `./migrate` can move a legacy backlog to `.tickets/`, and the sprint ledger can run `harvest-usage.sh`; both failed there.
- On Windows, `tools/release` and the sprint preflight can read a file at a git revision, which Git Bash rewrote into a path, and the skills' Python reads and writes UTF-8 with LF line endings.

### Did not change

`design`, `develop`, `verify`, `retro`, `prototype`, `./next`, `./claim`, `./close`, `./handoff`, `./park`, `./rank`, `./reopen` and `./withdraw` are as they were.

## 0.9.62 — 2026-12-13

- On macOS, `./park` no longer drops a `t` from the start or end of an entry.
- On Windows, `queue` gives a backlog a `.gitattributes` that keeps its scripts' line endings LF, and this plugin's own checkout does the same.
- On macOS, `./claim` no longer exits 2 when an item's `expects:` or the `--touches` paths number two or more, and `./reopen` now runs at all: it did not parse under macOS `/bin/sh`, and a reason spanning lines is accepted. A project takes the fix by re-syncing its backlog scripts.
- Every stage and the `sprint` supervisor name the repo's own files — tickets, references, skills, tests — as paths from the repo root, with `:<line>` where a line is meant, in status, escalation and notification lines as well as reports.
- A sprint that kept no estimate can still record its actuals in LEDGER.md: `tools/sprint-ledger.sh record --no-estimate '<reason>'` writes each estimate as `absent` with the reason as its source, and later estimates learn from those actuals. Leaving out an `--estimate-*` flag without that declaration is still refused (0260).

### Did not change

`design`, `develop`, `verify`, `retro`, `prototype`, `./next`, `./close`, `./handoff` and `tools/release` are as they were.

## 0.9.61 — 2026-12-12

- verify passes a non-final leg of a sliced ticket on its scripted half and defers a person-only AC to the closing verify, instead of holding the whole row at `waiting`.
- verify asks a person each device check as the AC's own observable outcome, word for word.
- queue's Step 0 re-sync copies nothing when the backlog holds a script the install lacks (the install is older), and reads the source with `cat`, not `cp`.
- queue writes an AC on one step of a chained gate against that step's own command, cites only convention filenames that exist, and reads a findings marker naming a closed row as unmarked.
- develop checks a spec it cannot run by passing its helper inputs through the validators they will meet.
- sprint's preflight example shows `--scope` as one comma list.

## 0.9.60 — 2026-12-12

- Sprint preflight, in a consuming project, compares the project's backlog scripts and item.md byte for byte with the installed release's queue templates, reports each file that differs or is missing, and under --repair re-copies and commits exactly those paths when the branch check allows it, or asks naming both branches (0268).
- On a close_by: develop ticket, the build session cites the guard it wrote on a column-0 'Guard: `path`' line directly under the criterion, which leaves ac_digest unmoved; close reads that line as the criterion's citation, and its uncited refusal now points there instead of at the criterion's own line (0270).
- A row gated on both an open ticket and a person is written blocked, with blocked_by and its Waiting on brief already in place; ./next reads such a row as waiting once its blockers are done, even if close's reconcile never ran, so it is not offered, and --drift reports it as 'written blocked, derived waiting' (0271).
- Device and environment ACs now route by what was observed: `verify` never pushes to build a preview and leaves such an AC `waiting` naming the push; a person's acceptance of an unobserved platform sends the ticket to `queue` to narrow (an unattended `queue` writes a narrowing the person already recorded and dated); evidence from an environment other than the one the AC's Given names, such as staging for production, is never closing evidence; `qa_manual:` names each AC's environment (0267).
- A session holding a row now widens or narrows its touches: with ./claim <id> <token> --touches <path>... instead of a hand edit, and each --touches argument is one entry, so 'path  # note' keeps its note and the note is never read as a path (0269).
- `queue` amends a row inside a confirmed sprint scope only with the person's say; otherwise it mints a sibling that cross-references the served row, so a findings sweep no longer widens a running sprint silently.
- `retro` commits a person-directed hand-off file before draining the findings it carries, so drained work is never held only in an untracked file.
- A develop gate's hand-off no longer names the next row's item file as undeclared scope: `handoff` and `close` leave a backlog script's own commits' backlog paths out of the scope note, while still naming an undeclared source path (0272).
- `design` checks an external fact the answer rests on (platform behaviour, a vendor's price or fee, a store or API policy, a library's current interface) with a tool it has, and marks one it cannot check as `unverified — <fact> — model knowledge, not checked <date>; …`. If the choice turns on such a fact, an attended pass asks, and an unattended one writes a `## Waiting on` brief listing the check and records no decision. If it does not, the decision is recorded and the fact is listed in *Notes & decisions*. No stage gains web access (0273).

## 0.9.59 — 2026-12-10

- **`sprint` dispatches every stage with no spend or time ceiling**: no `--max-budget-usd` on any dispatch or the probe, and `stage_budget_usd` is a spend *estimate*. Reaching it, the new `stage_time_estimate_min`, or a waiter stopping is a Step 7 checkpoint where the supervisor extends or diagnoses and acts, logging one `checkpoint` event; `cap_raised` is gone (0266).
- **`sprint` launches a stage with `setsid -f` and a pidfile beside its capture**, so it survives the launching Bash call (the `setsid nohup … &` form was reaped at ~25 s); a waiter that stops is re-armed on the pidfile and never kills the stage (0266).
- **A stage that dies with a dirty tree is resumed with the diagnosis** rather than escalated outright; the run escalates only when it cannot be resumed (0266).
- **`tools/sprint-ledger.sh spend <capture> --estimate <usd>`** prints a stage's live spend (exact from `result`, else deduped tokens at a rate calibrated from the project's completed captures), whether it crossed the estimate, `quiet_s` and the open tool call (0266).
- **The queue template ships `stage_time_estimate_min`**, seeded from this repo's ledger; re-seed it from your own runs. Existing configs need no migration: without it, judge time from the run log (0266).

- **`design` deletes an answered `## Waiting on` brief on a resumed row**, after moving the person's answer into *Notes & decisions* and anything the decision still needs into the FRs; a brief answered in part records that part and re-briefs only the rest (retro 2026-12-09).
- **`verify`'s gap test applies to ACs over prose only**: over code, a green mutation that changes the outcome the AC names is a gap (retro 2026-12-09).
- **`sprint`'s re-develop prompt after a bounce names verify's pointer as the spec** and no longer summarises the verdict (retro 2026-12-09).
- **A prototype in an unattended stage records the refused artifact publish in `field-reference.md`** and reports it owed, leaving the repo file as the deliverable (retro 2026-12-09).
- **The item template asks a `## Waiting on` step that has a person run something to pin the branch and commit** and to ask for every red run's failure block, and says to append notes inside *Notes & decisions* rather than at end of file (retro 2026-12-09).

## 0.9.58 — 2026-12-03

- **`tools/harvest-usage.sh` now prices `claude-sonnet-5-5` and `claude-haiku-5-5` turns** instead of counting them `UNPRICED` (0254). Sonnet 5.5 is USD 2.00 in, 10.00 out and 0.10 cache read. Haiku 5.5 is priced by the turn's whole prompt (input plus cache read plus cache write): 100,000 tokens or fewer at 0.10 / 0.50 / 0.01, above that at 0.50 / 2.50 / 0.05. The `RATES per million:` header names both Haiku tiers. `tools/cost-by-category.sh` keeps its own rate table and does not price either model yet.

### Did not change

No skill changed: every stage, `./next`, the backlog scripts and `tools/sprint-ledger.sh` behave as in 0.9.57. Turns on every model priced before are priced at the same rates.

## 0.9.57 — 2026-12-02

- `prototype` publishes a level 1 or 2 build as an artifact as well as writing the HTML file, by default, from a copy adapted to the viewer's limits, and republishes it to the same link on every change. The artifact starts private and the tool cannot widen it, so the report asks the user to set Share to their organization and never claims it is open until it has read it back. Level 3 builds get no artifact.
- The sprint supervisor treats its hand-off rules as cost defaults rather than bans: a change small enough for one call, or one at the end of a sprint, it makes itself, and when unsure it parks a finding asking the person; only a gated push, a release action and deleting work stay absolute (0265).
- The sprint ledger now records active time, elapsed time and interruptions as separate figures. A session-limit wait (from `limit_hit` to `resumed`, or to the last event when no `resumed` follows) counts as elapsed time but not as active time. `estimate` forecasts all three from history, or labels them `no prior`. Older `wall_clock_min` blocks are read as elapsed time. `record` now takes `--estimate-active`, `--estimate-elapsed` and `--estimate-interruptions` in place of `--estimate-wall` (0253).

## 0.9.56 — 2026-12-01

- A push to `main` in this repo now runs `tests/*.test.sh` on the pushed commit and refuses it on a red (`.githooks/pre-push`); a push to any other branch is untested. `tools/release` installs the hook (`core.hooksPath=.githooks`) before its first step and refuses where another `core.hooksPath` would bypass it, so the commit the release pushes, bump included, is the commit tested. A SessionStart hook installs it in every new session here.

## 0.9.55 — 2026-12-01

- A `verify` clause table now gets one row for every guard in a code surface an AC quantifies over (*every caller*, *each site*), found mechanically in the first round. `queue` now makes a rule-plus-list constraint say which one is the contract, and name the grep when the list is exhaustive. `develop` sweeps every entry of a site-to-guard map before each hand-off and records the tally. In both `develop` and `verify`, a carve-out from a categorical constraint is accepted only with a recorded probe that tried the route (0262).
- `queue` now names an AC on a `## Progress` slice line only when every clause of it can be true at the end of that slice. `verify` defers a clause that only a later slice can make true to the closing verify and records it in *Notes & decisions*, so the leg neither fails nor ticks on it. An AC that only a person's action can discharge (a push, a deploy, a release) now goes in `qa_manual:` naming that person, or is phrased so that a stage allowed to take the action owns it (0263).
- Verify confirms a mutation broke its guard in the right direction — a refusal guard made to admit more, a state rewrite probed per prior state — never starts a mutation while a Step 2 reader of the same tree runs, and after a killed sweep re-reads the mutated paths against HEAD before another run counts; testing-conventions.md carries the rules (0261).

## 0.9.54 — 2026-12-01

- **`./capture --split <id>` now works on a child** (0256). A child its parent's `## Progress` lists, with two or more unticked slice lines, keeps its id and its first unticked slice; each later slice becomes a sibling child under the same parent, never a grandchild, its line inserted directly after the child's and the unticked lines after it renumbered. Every AC keeps its number and digest, the pieces name each other in `relates:`, each carries a dated note of the split, and the child loses its `## Progress`. It refuses a held or closed child or parent and a child with fewer than two unticked slice lines; a child its parent's Progress does not list still meets the two-level refusal.
- **A rowless legacy parent is converted rather than left unreachable** (0256). When `--split` on its child, or a `./capture` draft with `parent:`, names a parent with no `QUEUE.md` row and no `parent:` of its own, the same commit gives it a row where its highest-ranked child's row was, removes its children's rows, and writes every child into its `## Progress`, closed and withdrawn ones ticked first, so `./next --drift` reports none of them. It refuses, changing nothing, when another open child holds its own row (naming it) or when no child holds one (asking for a position).
- **A sprint now splits a child mid-run and carries on through the pieces** (0256). A `develop` or `design` session holding a child that is more than one leg writes its slice lines, a dated `split requested:` note, and hands it to `next: queue`; `./next --drive` dispatches that as the existing `queue` re-entry, `queue` runs `./capture --split` unattended and hands the child back to `develop`, and the new siblings join the run through the confirmed epic's scope expansion. A split of an outcome (no `parent:`), of an out-of-scope ticket, or one `--split` refused stays an escalation: an outcome's contents are the person's.
- **`design` Step 1 names `./reopen <id> --resume` for an answered `waiting` row**, so a design pass no longer flips `status:` by hand when `./claim` refuses the row.
- **`develop` scopes a slice leg from every "goes in S<n>" / "until S<n>" assignment in the item**, not the `## Progress` line alone.
- **`retro` Step 4 drains only the local buffer's lines** from a `--findings-list` that interleaves the tools buffer, since `./drain` addresses only its own.
- **The backlog scripts no longer refuse a write because the checkout is on another branch** (0257). `claim`, `close`, `handoff`, `reopen`, `capture`, `drain`, `park`, `rank` and `withdraw` now refuse only when the shared branch (`shared_branch:`, then `origin/HEAD`, then `main`) has backlog commits `HEAD` lacks, read from its local ref and its `origin/` ref without a fetch, or when `HEAD` is detached. The refusal names the ref, the count and `git merge <ref>`, and never suggests a branch switch. A session on its assigned `claude/*` branch, or a project's work branch, writes there with no `shared_branch:` key; one on `main` behind `origin/main` by backlog commits now refuses until it merges. Backlog commits on a work branch stay invisible to the shared branch until merged, so that branch is pushed.
- **Stage push rules now defer to `git-conventions.md` *Pushing*** (0257). Sprint Step 8, `develop`, `verify` and retro's durability rule no longer forbid a push that rule grades as sync; a push to a deploying branch, a shared one, or one no Environments row grades still needs the user's approval.
- **A sprint now pushes the work branch after each outcome that carries commits** (0257), where `git-conventions.md` *Pushing* grades the push as sync, so a harness Stop hook demanding pushed commits is satisfied. Where the branch is gated, the supervisor pushes nothing and escalates once per run, naming the branch and its unpushed count.
- **`queue` Step 0 checks the branch before re-syncing the backlog scripts** (0257). Where the current scripts would refuse on this checkout, it re-copies nothing and escalates naming the current and shared branches, instead of breaking a sprint mid-run; otherwise it re-copies as before.
- **A sprint now pins each stage's effort on its dispatch** (0240). New `stage_effort:` in `config.yml`, one level per stage (`develop`, `verify`, `queue`, `design`, `retro`; shipped at `medium`), is read by new `tools/sprint-ledger.sh effort --stage <stage> --config <config.yml>` and passed as `claude -p --effort`; a `--resume` reuses the dispatched level, every `dispatch` event carries `effort`, and `record`'s window table gains an `Effort` column (`unrecorded` for a dispatch without one). `effort` refuses a stage missing from the block or a level the CLI rejects. **A project whose `config.yml` has no `stage_effort:` block dispatches exactly as before**: `effort` prints `inherit` and the flag is omitted.
- **`./next --drive --scope` now steps over develop and verify rows the confirmed scope does not name**, with one `NOTE … outside the confirmed scope — stepping over it` line each, as it already did for design, waiting and `next: queue` rows, and a develop gate formed under `--scope` admits only in-scope joiners. A row `--started` names is still finished first, and a scope with nothing left ends at the findings gate (exit 5) or `COMPLETE` (exit 3) rather than dispatching unconfirmed work. A supervisor no longer drops out-of-scope rows from a `DISPATCH` line by hand. With no `--scope`, dispatch is unchanged (0252).
- **Sprint preflight no longer moves a session off its `claude/*` branch** (0258). The branch check prints `OK` for a `claude/*` branch, and `ASK git merge <ref>` only where the shared branch (local or `origin/`) holds backlog commits it lacks; `--repair` applies only `git merge --ff-only` and never `git switch`, superseding the switch the 0246 note above describes. A non-`claude/*` branch reports as before.
- Sprint now launches each stage detached (`setsid nohup … &`), records its PID in the `dispatch` event and waits on it with a separate `until ! kill -0` waiter. A waiter stopped at the harness's 2-hour background limit is re-armed on the same PID, so a long stage is no longer killed silently; a dead PID with no outcome is still logged `stage_killed` (0259).

## 0.9.53 — 2026-11-29

- **A sprint now runs `skills/sprint/preflight --repair --scope <ids>` before its CLI probe** (0246). It reports a stale checkout or install and never refuses the run: a `claude/*` branch or a checkout behind `origin/<shared>` is repaired with `git switch` or `git merge --ff-only` only when nothing gives a reason not to (uncommitted tracked changes, a held `.tickets/runs/.active`, an `in-progress` row, local-only commits, a person's branch); everything else — ahead, diverged, an install older than the release or not holding its bytes, unreleased `## Unreleased` work, and which of the scope's `expects:` those unreleased rules reach — is an `ASK` the proposal quotes with a recommendation, and a confirmation over one is logged as `preflight_waived`. Step 1 is now five checks.

- **A slice of an outcome is now its own ticket** (0243). The outcome (the epic) keeps the outcome, the problem, the NFRs and `## Progress`, whose lines read `- [ ] S<n> — <child id> — <what lands>`; each slice is an item with `parent: "<epic>"` and its own `next:`, `status:`, claim, criteria and `ac_digest:`. Only outcomes have a `QUEUE.md` row, which shows the first open slice's stage and status. Two levels only: `./capture` refuses a grandchild.
- `./next` and `./next <stage>` take an outcome through its first takeable slice, and `--drift` reports a slice its epic does not list, a listed id with no item, a slice holding a row, and a third level (0243).
- `./claim`, `./handoff`, `./close` and `./reopen` act on a slice by its id, and a claim on one slice never refuses a claim on its sibling or on the epic. `./claim <epic>` holds the epic file alone, for `queue`. `./close <slice>` ticks its `## Progress` line and closes the epic on the last one (0243).
- "Needs revisiting" is `./reopen <slice> <queue|design> "<reason>"`: one slice goes back, open or done, with no rank position and no sibling changed. `./reopen <id> --resume [<stage>]` takes any `waiting` item back to `ready` in one commit, replacing the hand edit (0243).
- One build leg per outcome: a slice at develop or verify is not offered while an earlier sibling is at develop or verify. `design` or `queue` on a sibling may run beside it, and `--drive` dispatches per slice in slice order, so a passed slice whose next sibling is unspecified goes straight to `design` (0243).
- New `./capture --split <id>` migrates an open single-file sliced item into an epic and one child per slice, in one commit, every AC keeping its digest. It refuses a held, closed or mismatched item and an AC on no slice line or on two. **On upgrade:** run it once per open sliced item while nothing is held, after `queue` re-syncs the scripts. An item you do not split keeps reading, and handing off with `--slice`, as before. A sliced item that is itself a child (it has a `parent:`) cannot be split under the two-level cap (0243).
- `queue`, `design`, `develop`, `verify` and `sprint` now say a session loads the epic plus the one slice it holds, and any sibling a `### Sibling consequences` entry names. A consequence for another slice is a sibling consequence naming the child's id. A sprint ranks and drives only outcomes (0243).

- New `tools/sprint-ledger.sh loops --run <run log> [--repo <checkout>] [--config <config.yml>]` prints the loop signals a supervisor can judge: per ticket, its re-entries since its last verify pass, a `LIKELY-LOOP` line for two or more in a row from one stage with no criterion change, no slice ticked and no approval between them (each one's `detail` pointer listed), its last `PROGRESS`, each `loop_addressed` event as `ADDRESSED`, and `REVIEW` past `bounce_max`. It is read-only and decides nothing (0248).
- **`./next --drive` no longer escalates on a re-entry count.** A verify bounce, an in-scope hand-off to `next: queue` and a return to `design` are always routed; the out-of-scope, no-`--scope` and after-queue stale-contract escalations stay. `--bounces <id>=<n>` is still accepted and ignored, with one NOTE, so an older supervisor does not stop; malformed `--bounces` and a malformed `bounce_max:` no longer stop `--drive` (0249).
- **`sprint` now judges loops itself.** After every outcome it runs `tools/sprint-ledger.sh loops`, addresses a `LIKELY-LOOP` (re-dispatch with every diagnosis, or route to `queue` or `design`) and logs a `loop_addressed` event, and escalates only a loop that recurs after being addressed or whose fix is a person's. A fixed rule you state, in the scope confirmation or `CLAUDE.md`, is followed. The run log's `loop_addressed`, `escalation_answered` and `scope_amended` events now have a named shape (0249).
- **`bounce_max:` keeps its name and default (2) and now means attention, not a cap**: `loops` prints `REVIEW` past it, and nothing ends a run on it. A project's existing key keeps working with no edit (0249).

- When the sprint suite's clean child copy goes red, its FAIL now names the child's own failing case instead of saying only that the file is red. The intermittent heartbeat-survivor red, a zombie that `kill -0` read as alive, is gone (0247).

## 0.9.52 — 2026-11-27

- `./claim` with no token now mints its token with POSIX `od` instead of `xxd`, so it works on hosts without vim's `xxd`. `references/CONCURRENCY.md` *Claim tokens* shows the same form (0245).
- Each stage skill now opens with its plugin-qualified name as its heading (`# /ai-building-tools:develop`), so a session can see which skill loaded, and every command a stage names for the next session is qualified the same way: `next: /ai-building-tools:queue`, `/ai-building-tools:verify <id>`. A bare `/verify` or `/design` can resolve to a built-in or another plugin's skill. `README.md` and this repo's `CLAUDE.md` say to invoke the stages qualified (0064).
- `tools/release verify` with no `--commit` now compares each install against the commit it was released at — the record's `gitCommitSha`, or the bump commit for its version — instead of `HEAD`, so backlog commits and unreleased work after a release no longer red a correct install. It excludes the backlog directories (`.claude/backlog/`, `.backlog/`, `.tickets/`) and prints which commit it compared against and why (0064, was 0157).

## 0.9.51 — 2026-11-27

- `queue` and `design` now say that `./next --ac-digest <id>` prints the whole `ac_digest:` line, key included, so it replaces the item's line; substituting it after the key doubled the key.
- `queue`'s *Merging tickets into one outcome* now says to carry an absorbed ticket's NFR rows in the template's current shape, adding the *How it would red* cell a row written before that column lacks.
- New `./capture <draft> <top|above:<row-id>|below:<row-id>> [--ranking <file>]` mints the id from the disk, writes the item, stamps `ac_digest:`, inserts the row, appends the ranking and commits, as one call; `./capture --restamp <id>` re-stamps and commits an unclaimed item's edited criteria. `queue` Step 2 (Add), Step 1 (Re-specify, Amend) and Step 3 (the placement), and `retro` Step 4 (Filed) now call it instead of minting and editing by hand.
- New `./rank <id> <top|above:<row-id>|below:<row-id>> [--ranking <file>]` moves one row, appends the reasoning to `RANKING.md` and commits, refusing a row in progress. `queue` Step 4 (Rerank) now calls it instead of two hand edits.
- New `./withdraw <id> <reason> [--into <absorbing-id>]` marks the item withdrawn, removes its row, re-points every open `blocked_by:` naming it and commits, refusing a claimed item. `queue` Step 1's *Withdrawing a ticket* and *Merging tickets into one outcome* now call it.
- New `./park "<entry>" [--repo <checkout>]` appends one dated `FINDINGS.md` entry and commits it, refusing an entry holding a home path when the destination repo is public. The park step of `queue` (Step 7), `develop` (Step 7), `verify` (Step 6), `design` (Step 5), `prototype` (Step 8) and `retro` (Step 6), and the supervisor's park in `sprint` Step 9, now call it instead of a by-hand lock.
- New `./drain <date> <removed|marked:<row-id>|held> [<row-id>] [--line <n>]` removes, marks or holds exactly the `FINDINGS.md` entry `./next --findings-list` names, and commits. `queue` Step 5 (removing and marking swept entries) and `retro` Step 4 (emptying the buffer, *Held*) now call it.
- `queue` Step 7 and `retro` Step 6 now tell a session whose commit lands in a public repo to run that repo's privacy guard, `tests/measurement.test.sh` in this plugin's, before reporting. `develop` Step 1 and Step 5 and `verify` Steps 1 and 5 no longer describe a by-hand claim, close or hand-off, and `references/CONCURRENCY.md` names the writes still made by hand under the lock.
- `./handoff` with status `ready` on an item whose `blocked_by:` still names an open ticket now writes `blocked` to the row and the item, as the cache `next` derives, and says so; `--drift` no longer reports the row and `--drive` no longer escalates on it. `blocked` is still refused as an argument (0242 S4).
- `./next --ac-digest` now ends a criterion's text at the first line that is neither blank nor indented, so a note written at column 0 below the last criterion no longer changes that criterion's digest, and an indented line after a blank one still counts. `--check`, `close` and `--drift` accept a stamp in either the new or the old form, key by key, so upgrading reports no drift; every new stamp is written in the new form (0242 S5).
- `./reopen` on an item recording `close_by: develop` now writes `close_by: verify` in the same commit and names the change in the dated reopen note, so the verify pass the reopen is for can `./close` it instead of being refused as the wrong stage. `close_by: verify`, or no key, is left as it was (0242 S6).
- `./next --drift` and `--drive` now report an open row whose `expects:` names a path that exists nowhere in the repo, one line per entry, unless the entry carries a `# new` comment; a glob counts when it matches at least one path. **After upgrading, `--drive` escalates on every open row whose `expects:` names a missing, unmarked path: correct the path, or mark it `# new` if the ticket creates it** (0242 S15).
- `./claim`, `./handoff`, `./close` and `./reopen` now refuse, before taking the lock and writing nothing, when the checkout is not on the branch the backlog is shared on, or has a detached `HEAD`. That branch is `shared_branch:` in the backlog's `config.yml` if set, else `origin/HEAD` if it is a symbolic ref, else `main`. **After upgrading, a project that shares its backlog on a branch other than `main` and has no `origin/HEAD` needs one `shared_branch: <name>` line in its `config.yml`**, or its first claim refuses and names that line (0242 S7).
- A `design` decision that changes what another item must say now records it under `### Sibling consequences` in the item it holds and hands that item to `queue`, never editing the sibling; `queue` re-reads each sibling, folds the change in (reopening a `done` one), or sends the decision back to `design`. `./next --drive` dispatches that queue pass on an in-scope row rather than escalating it as a stale contract, under the same `bounce_max` (0242 S13).

## 0.9.50 — 2026-11-27

- `next --drive` re-dispatches `develop` when a verify fail hands a row back to `next: develop`, instead of exiting 4, printing a `NOTE` that names where verify's diagnosis is. The bound is `bounce_max:` in `config.yml` (absent means 2; `0` restores escalate-on-every-bounce), counted from the supervisor's `--bounces <id>=<n>`; past it the bounce escalates (0234).
- `next --drive` dispatches a `queue` repair when a verify or develop session hands an in-scope row to `next: queue`, under the same `bounce_max` and count; an out-of-scope row, or one with no `--scope`, still escalates as a stale contract. A re-entry into `design` spends the same allowance (0234).
- `/queue`'s Re-specify tells a repair (correcting a contradictory, unmeetable or drifted criterion of an outcome the ticket keeps) from a narrowing (removing or weakening an AC, moving scope out); a narrowing in a session with no person in it is not written but handed off as `waiting` (0234).
- `/sprint` is run to drive toward an outcome, not to a date, a time or a budget: no sprint-wide budget or deadline is proposed or enforced (the person's direction, 2026-11-26), superseding 0.9.49's `budget_usd`/`deadline` envelope. Each stage session carries a projected cap, shown to the person in the proposal before dispatch, as a runaway catch; the supervisor may raise one or add a session the outcome needs, logging `cap_raised` first. A cap kill is still an escalation (0234).
- `tools/sprint-ledger.sh envelope` no longer stops a run on budget or deadline: it is an account-headroom gate printing `CONTINUE`, or `WAIT … resume after <iso>` (exit 3), from the run log's `headroom` readings, and stops nothing when headroom is not visible. `/sprint` dispatches stages with `--output-format stream-json --verbose`, reads the outcome through the new `outcome --stream` mode and logs `reading --stream`'s `headroom` line after every stage; a `WAIT` waits and resumes, never ending the run (0234).
- One develop session at a time, in every project: `./claim` refuses a develop claim while another develop row is held under a different token, naming the holder (a gate's later rows pass the first claim's token), and `next --drive` waits (exit 6) instead of dispatching develop beside a running develop. Design and verify still run beside it (0234, was 0137).
- `/sprint` Step 3's marker heartbeat stops with `pkill -P "$BEAT"; kill "$BEAT"`, so it no longer orphans the `sleep` its loop was blocked on (0234, was 0170).
- `tools/release` updates every install recorded for the plugin at its own scope — `user`, and each `project` or `local` entry from its own directory — where it used to run one bare `claude plugin update` that, inside a checkout enabling the plugin, moved only that project's entry. `tools/release verify` checks every recorded install and fails naming the scope and path of any that is stale; an entry whose project directory no longer exists is skipped and reported.

## 0.9.49 — 2026-11-19

- `design` hands a decision-only ticket (`qa_level: verify` or `review`, nothing to build) to `verify` rather than `develop`.
- The `config.yml` template's `review: checklist:` example now points inside `.tickets/`, the only place `queue` commits, so a `review` ticket's checklist can be created by the stage that files it.
- A ticket can be one outcome worked across many sessions: `templates/item.md` gains a `## Progress` section of ordered slices (each `— discharges AC…`, `— discharges none` or `— unspecified`) and a `slice:` field. `./handoff <id> <token> <stage> --slice S<n>` ends a leg: develop → develop ticks AC-less slices, develop → verify ticks nothing, and a verify pass handed back with `--slice` ticks the leg. It refuses a leg holding an AC on develop → develop, an `unspecified` slice (naming `design`), and any dirty path in the item's `touches:`. `./close` on a sliced ticket refuses while an earlier slice is unticked and ticks the closing leg with the ACs. A ticket with no `## Progress` behaves as before (0231).
- `develop` works a sliced ticket a leg at a time: it commits each slice as it lands, continues into the next only when that slice shares open files and the leg is short of the break-even `MEASUREMENT.md` prices, and reports `PROGRESSED` (outcome verdict `progressed`, with `slice: {done, next}`) when a leg of AC-less slices ends with slices left (0231).
- `verify` checks a sliced ticket once per leg — that leg's ACs plus the whole suite, ticking no AC — and hands a pass back with `--slice`; the leg holding the last slice is the closing verify and checks every AC (0231).
- The stage outcome schema accepts verdict `progressed`, which requires `slice.next`, and `tools/validate-json-schema.py` supports `if`/`then`/`else` (0231).
- `next --drive` routes legs: after a leg ends it dispatches the next leg's `develop` or the leg's `verify` instead of escalating, finishes a started sliced ticket before opening another row, and names every row one develop gate built in a single `DISPATCH verify` line (0231).
- `next --drive` no longer halts a run on a `waiting` row while other in-scope work is takeable — it prints a `NOTE` and moves on, exiting 4 only when nothing in scope is — and steps over out-of-scope `waiting` and `next: queue` rows, so they no longer mask the findings gate's exit 5. A develop gate or leg waits (exit 6) on a running design session holding any of its files in `touches:` or `expects:` (0231).
- `./handoff … waiting` refuses a `## Waiting on` that is not a whole decision brief — Outcome, Where it stands, What needs you, Options with two or more `#### Option` entries, Recommendation, What to do, If no answer — naming what is missing. Rows already waiting are not re-checked, and `./next --waiting` prints the brief's *What needs you* line (0231).
- `/sprint` sizes a run by a budget and an end time the person confirms instead of a three-to-five ticket count, recorded as `budget_usd` and `deadline` on `scope_confirmed`, and asks `tools/sprint-ledger.sh envelope` before every dispatch, ending at a clean boundary on `STOP`. Every outcome that leaves a row waiting sends a one-line notification pointing at the brief, and every escalation is written as that brief (0231).
- `/design`, run where no one can be asked, prepares a decision that turns on taste or is an architecture or security choice — spikes, options, a recommendation as a decision brief — and leaves the row `waiting`; it never records the decision (0231).
- `/queue` amends the open ticket whose outcome new work serves before minting an id, gains a Merge operation (withdraw each absorbed ticket with a pointer, quote reported evidence verbatim, re-point `blocked_by:`), and waits for a claimed ticket's leg to release rather than amending it (0231).
- The sprint supervisor's lock-age check now works on Linux: it reads the lock's mtime with GNU `stat -c %Y` first and falls back to BSD `stat -f %m`, where it used to error before deciding aged or fresh (0232).

### Did not change

`retro` and `prototype`, `./claim`, `./migrate` and `tools/release` are as they were. A ticket with no `## Progress` section is worked, handed off and closed exactly as in 0.9.48, and rows already `waiting` are not re-checked against the new brief rule.

## 0.9.48 — 2026-11-08

- `verify` re-syncs a backlog's stale scripts when `./next` answers `unknown stage: --ac-digest`, rather than recording the digest as unverifiable and passing.
- `sprint` validates the last stdout line opening `{` rather than the whole stream, so a CLI warning printed ahead of the outcome (the sign-in expiry notice) no longer reads as a failed stage, and relays that warning to the person. Dispatch helpers live under `.tickets/runs/` beside the captures, so a paused run can still dispatch.
- The ticket directory is `.tickets/` at the repo root, named for the whole ticket system it holds — the backlog is `QUEUE.md` inside it. `.backlog` (0.9.44 to 0.9.47) is now a second legacy location beside `.claude/backlog/`: the scripts work at either until 2026-12-31, printing one stderr line naming that location and `./migrate`, and refuse a repo holding more than one. `./migrate` moves either to `.tickets/` as one commit, and no longer counts a `claimed_by:` left on a `done`, `withdrawn` or `rejected` item as a claim. `next` resolves a tools repo's findings buffer at `.tickets/` first. **Install this release on every machine that works a repo before migrating it**, and check with `tools/release verify` (0228).

## 0.9.47 — 2026-11-01

- `retro` has a fifth disposition, *held*: a finding that needs work but has not been confirmed by a project that uses these tools moves to `.backlog/FINDINGS-HELD.md` instead of becoming a row. Nothing counts, reviews or expires that file; a later pass greps it when a confirmed finding matches and files the two together. Both `retro` and `queue`'s findings sweep now file a row only on that confirmation, or when the user asks.
- This repo's own sessions no longer add guards that grep prose: a rule that must hold exactly goes in a script that refuses, and an existing prose guard that reds on a correct rewording is deleted rather than re-anchored (`CLAUDE.md`, *Tests*; `testing-conventions.md`).

## 0.9.46 — 2026-10-31

- prototype now starts generic and loads the company profile once the work is clearly a company project, then settles a Step 0 before drawing anything: the base product (or none, for a net-new idea), design system, product needs, tech stack, release phase, scope, and the tickets the prototype must match.
- prototype now builds every level mobile-first with nothing on screen without a reason, uses the design system first, calls out any departure from it or from the product's rules in the ticket, keeps the prototype and its tickets in lock step, and asks before pressure-testing load or volume.
- prototype level 2 now says whether it starts from a base product (copying that product's shell and patterns) or net new (the template); level 3 builds in the base product's own stack rather than assuming Angular.

## 0.9.45 — 2026-10-28

- The citations guard now resolves the conventions path from the main checkout, so running the suite in a worktree outside the checkout's parent directory (a temp directory, say) no longer reports a conventions red that no ticket owns (0189).
- The rule against rewriting `QUEUE.md` by hand now names in-place stream editing (`sed -i`, `perl -i`) and whole-file rewrites through a temp file as the same prohibited class as `Write`, says a script is an exception only by being one process holding the lock across the rebuild and its commit, and gives the safe shape for an unavoidable multi-row rewrite under the lock: keep it only if the diff is exactly the intended change, abandon it otherwise (0065).
- Where a file cannot have one writer, the session is the single writer: rows sharing a file are worked by one session (one develop gate, or one after another), a stage where every takeable row collides is a designed wait — claim nothing, report the holders, stop or take non-colliding work at another stage — and a `develop` session never opens or widens `touches:` into a `verify`-held file mid-session (`references/CONCURRENCY.md`, *The working tree is shared too*; 0050).

## 0.9.44 — 2026-10-27

- `sprint` reads an item's `close_by:` before re-verifying a ticket its develop session closed: a `close_by: develop` close is the declared exception, not self-certification. It waits out a drift exit on a row a running design session holds, and a resume prompt asks the session to check its claim and tree rather than asserting them.
- `design` cross-checks the criteria it writes against each other and the tree before handing off: no AC may forbid what an FR requires, and a detector an FR specifies is run over the tree before an AC requires the tree green.
- `verify` closes without `--note` when `develop` already wrote the ticket's note under `## Unreleased` because the criteria required it before the close.
- `tests/backlog-scripts-installed.test.sh` now fails when an embedded awk program's closing line carries anything after its quote but a `)`, whitespace and a double-quoted argument, or nothing, and when a line inside such a program begins with `"` or `)`. An apostrophe pasted at the head of an awk body line used to break `close` under a green guard; rewrap a body line that trips the second rule (0139).
- A helper copied between backlog scripts or test suites is now a declared copy, wrapped in `# copy-begin: <name>` / `# copy-end: <name>` lines in place of the old "Change one, change N" comments. A session editing a marked block must edit every copy: `tests/declared-copies.test.sh` reds on any copy that differs and says where they all are, and it also reds on a function defined in two or more script templates with any definition outside a marked block. `next`'s header-reading helper is renamed `name_row_column`, since it is not a copy of `claim`'s and `handoff`'s `column_named` (0146).
- `close` and `handoff` now report scope on a claim whose `touches:` is empty, which is the normal shape for a `verify` or `design` pass: every path the pass changed outside backlog bookkeeping is named as undeclared, or the report says only bookkeeping changed. `touches: "*"`, inline or as a list entry, prints as the exclusive claim covering every path. Only commits naming the ticket id or carrying its `[token]` are counted, and the report says how many others it left out. `claim` now tells a non-building stage that `touches:` stays empty rather than asking it to fill the field (0145).
- `develop` Step 4 now requires a refusal a ticket adds to a backlog script template, which a skill change in the same ticket satisfies, to be self-sufficient: its stderr names what is missing and the fix, it refuses before anything is written, and the ticket's test runs the script into it — so a session whose installed skill predates the refusal can still act on it (0172).
- The backlog moves to `.backlog/` at the repo root, out of `.claude/`, whose path segment the harness refuses writes under as a sensitive file. Every skill and reference names `.backlog/`; the scripts still work at the legacy `.claude/backlog/` until 2026-12-31, printing one stderr line naming `./migrate` there, and refuse a repo holding both. `./migrate`, a new script installed beside the others, moves a legacy backlog as one commit and refuses while the lock, a foreign claim or a sprint marker is held. **Install this release on every machine that works a repo before migrating it** — a skill from an earlier release finds no backlog in a migrated repo — and check with `tools/release verify`. A refused backlog write now follows one section every stage reads, `references/CONCURRENCY.md` *When a backlog write is refused*: split the call first, `python3` on the legacy path, never leave the lock held, quote the exact refused commands (0182).
- A freshly scaffolded backlog can now close its first ticket: `queue` ships a `DONE.md` template whose columns are the ones `close` fills, so no project has to invent one (0196).
- A sprint-dispatched retro no longer stops when a repo it would edit is behind the remote: it carries on over the repos that are current, leaves findings bound for the stale repo in FINDINGS.md rather than re-routing them, and reports each skipped repo, its divergence and the outstanding pull (0177).
- The skill-size guard now fails when a skill already recorded as over the size goal grows more than 5,000 bytes past the size its reason was argued at. The fix is to re-argue the reason at the new size, or relocate content. The sprint skill's reason has been re-argued at its current size. (0190)
- Verify records an NFR row as unguarded, never ticked, when its named check stays green under a mutation of the requirement; the item template says a filename alone is not a How it would red answer; and a new guard, tests/item-nfr-red.test.sh, fails any open item whose filled NFR row leaves that cell empty or a bare file reference (0183).
- A sprint that is interrupted and resumed now keeps its run id. Step 1 retakes the supervisor's own marker at any age and logs `supervisor_resumed`. A run whose stale marker is taken over is ended once, as `superseded`. The resume cap gives back the re-paid context floor, read from `harvest-usage.sh --legs`. `sprint-ledger.sh record` replaces the run's block instead of appending a second one (0175).
- Every skill's park step now says the FINDINGS.md append takes the backlog lock, and a by-hand lock's commit must name its paths literally and confirm `git status` clean before releasing (0091).
- At a busy lock during a close, verify now keeps retrying instead of stopping, holding its evidence in the item's QA evidence section until the lock clears or goes stale (0047).
- When a whole-suite result comes back, `develop` now reads `git status --porcelain` before trusting it. It names three causes of a red that are not the session's own: another session's uncommitted work, another session's deliberate red, and a measurement that moved mid-run. The fix it names is a run in a throwaway worktree at the session's own last commit. A red the tree is supposed to have is handed on with evidence, and a ticket that measures the machine records the snapshot it pinned. Before handing off, `develop` confirms none of its own paths are still uncommitted, and `verify` Step 2 points back at that rule. `CONCURRENCY.md` now says plainly that a `touches:` collision warns neither session (0054).
- A retro session now takes the by-hand backlog lock in whichever form `references/CONCURRENCY.md` permits, including holding it across several reviewable calls, instead of being told the whole write must be one shell invocation (0126).

## 0.9.43 — 2026-10-25

- `develop` and `retro` now fast-forward a behind checkout whose incoming commits are backlog-only — clean tree, ahead of nothing, every incoming path under `.claude/backlog/` — and report the repo, the SHA before and after and the incoming paths, rather than stopping the pass; any other behind state still stops (`CONCURRENCY.md`, *A behind checkout fast-forwards only over backlog commits*) (0216).
- `develop` no longer edits a criterion it finds wrong or impossible, even to correct it: it records which `ACn`, why and the proposed text in *Notes & decisions* and hands the ticket to `queue` (0195).
- `queue` and `design` now stamp `ac_digest:` from `./next --ac-digest <id>` wherever they write criteria, and `./next --drift` (so `--drive`, on exit 4) reports a stamped digest the criteria no longer match, naming each criterion changed, added or removed (0195).
- `close` and `verify` refuse criteria that differ from their `ac_digest:` stamp — `verify` sends the ticket to `queue` as a stale contract — and an item with no stamp closes with an `ac_digest absent — unverifiable` line rather than reading as a match (0195).
- `queue` now files work that should exist only if a measurement clears as a gate ticket alone, carrying the template's new `## Kill criteria` section (thresholds, a `**Verdict:**` line, an `**If it clears:**` prose outline). The decided work is not filed as FRs or as a `blocked_by` dependent, and the gate's criteria assert only that the verdict was recorded, so it closes `done` on a kill (0110).
- README's "Run every guard" block now names every tests/*.test.sh with a description, and tests/citations.test.sh fails on a suite the block omits, a name with no suite behind it, or a line with no description (0046).

## 0.9.42 — 2026-10-25

- A finding about a skill, reference file or backlog script now routes to the tools repo's `.claude/backlog/FINDINGS.md` with the root explicitly ruled out, so a session no longer falls back to a local park because the tools root has no buffer.
- `develop` now sends an item whose Problem section contradicts its own FRs or ACs to `design`, rather than building half to each side and calling it a deliberate asymmetry.
- `sprint`'s tail-cap snippet now passes `tail-cap` the findings count alone, so scaling the retro and queue caps no longer dies with a `ValueError`.

## 0.9.41 — 2026-10-18

- design Step 4 no longer tells a session to bank `tests/item-ac-form.test.sh` before the handoff as a check of its own item — the test skips `next: design` rows and reads its own repo's items — and now has it re-read `qa_level` and `close_by` against the criteria it just wrote.
- develop's live-run check now matches the runner's run subcommand (`'playwright test|vitest run'`), so a running Playwright MCP server no longer reads as a test run.
- queue now writes a secret-absence check against the value's shape, never the variable's name.

## 0.9.40 — 2026-10-11

- develop now treats a declared success threshold as a goal to iterate toward or escalate, never a number to edit; queue pins such a threshold in a test and checks a file's other timing assertions before writing a contended-run AC, phrasing it as "no <named failure> in N runs".
- develop's mutation-check rule now says to `git add` an untracked file before committing it and to chain the mutation run on the commit with `&&`, and its hand-off step says never to batch `./handoff` in one parallel tool call with the notes writes it must follow.
- prototype now builds at a path the ticket pins rather than the default, and resolves a level 1 or 2 path from the repo root when no `prototype:` block is configured.
- A sprint's report, proposal and escalations now name every ticket as a clickable path to its item file, at the AC's line where an AC is named, instead of a bare id.

## 0.9.39 — 2026-10-10

No behaviour change — internal guards and records only.

## 0.9.38 — 2026-10-10

- A sprint's Step 1 probe now runs at --max-budget-usd 1.00, since 0.25 fell below a fresh host's startup floor and failed like a broken CLI; the skill states the supervisor's per-turn floor as per host (76k measured on one) and says to read it from harvest-usage.sh --run.
- harvest-usage.sh prices claude-opus-5-5 (USD 4.00 in, 20.00 out, cache read 0.20 per million, which is 0.05x input), holds each model's cache-read rate in RATES rather than as one 0.1x multiplier, and derives its `RATES per million:` header from that table, naming every model.
- harvest-usage.sh's per-skill table now has a row for a skill whose turns all went unpriced, and any skill row with unpriced turns ends `unpriced turns: <n>`.
- sprint-ledger.sh record writes `unpriced` (or a figure plus `partial: <n> unpriced turn(s)`) on GATE, RATIO and DESIGN lines where it used to write USD 0.00, and the wall_clock_min row names the run log's event timestamps as its source.
- sprint Step 7 resumes a session-limited stage that the harvest cannot price at the full stage cap, and logs `resumed` with `cap_basis: "unpriced"`.
- verify's fallback wait for a long sweep is now a bounded loop inside one python3 call with time.sleep, rather than a shell sleep loop the harness refuses.

## 0.9.37 — 2026-10-07

- A sprint now resolves the opus alias once, at its Step 1 probe, and dispatches every stage and every resume on that concrete model id, recording it on scope_confirmed and on each dispatch event, so one run can no longer mix two models and a run log names the model each session ran on (0187).
- A sprint is now planned from the first develop-ready row rather than from a design row that outranks it: the proposal names the design rows related to that gate and the one design row that will head the next sprint, and under a confirmed scope those are designed first and then built. Design may now run beside develop, verify or design; ./next --drive steps over a design row whose files a running develop is editing, and exits 6 (wait) when a develop gate names a file a running design session is reading. Retro and queue still run alone (0188).
- When the findings buffer crosses on a run that confirmed no scope, ./next --drive now says the retro waits until the run is out of work, instead of naming a confirmed scope the supervisor never passed. With a scope, the wording is unchanged (0174).
- A sprint's ledger block now lists every ticket the run closed, each with its title and the verdict that closed it, beside per-window elapsed time and cost, totals, averages and cost per closed ticket against MEASUREMENT.md's pair. ./close takes --note to write a release note under ## Unreleased in CHANGELOG.md, and tools/release promotes those notes to the version it bumps, refusing an empty ## Unreleased unless --no-behaviour-change is passed. tools/harvest-usage.sh --by-session prints one row per context window (0041).
- verify now gives every plural or quantifier clause in its clause table (every, each, those, per X) a fixture of at least two items that differ, and puts a sweep's output file inside the session's working directories rather than /tmp, polling in a bounded loop where Monitor cannot be armed.
- A sprint now builds its baseline worktree beside the checkout, so config.yml's relative paths resolve and a green HEAD no longer reads red, and opens a fail's detail pointer to name the failed criterion before presenting it, instead of relaying the escalation as the cause.
- A new item's acceptance-criteria section says how to strike a criterion: as a non-list ~~ACn~~ line, since a struck bullet reds tests/item-ac-form.test.sh.
