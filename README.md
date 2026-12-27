# AI Building Tools

A suite of skills that give a project a **stack-ranked local backlog any agent can work
from**: queue a piece of feedback once, and weeks later a cold session can pick it up, build
it, and verify it without asking a single clarifying question.

**Invoke each skill by its plugin-qualified name** — `/ai-building-tools:develop`, never bare
`/develop`. A bare name can resolve to a built-in skill or another plugin's skill of the same name,
silently: the wrong skill answers, does something plausible, and the backlog row never moves. Each
skill's first heading is its qualified name, so the transcript shows which one loaded.

| Skill | Does | Phase |
|---|---|---|
| `/queue` | Turns something you just said into a fully specified item — amending the open ticket whose outcome it serves before minting one, and merging tickets that serve one outcome — and inserts it at a considered rank | Define |
| `/design` | Answers a design question and records the decision — no artifact. Unattended, it prepares a person's decision as a brief and leaves the row `waiting`, never deciding it | Design |
| `/prototype` | Builds something to look at — a flow diagram, a clickable mockup, or a real component | Design |
| `/develop` | Takes the top `ready` item, builds it TDD, and stops at `next: verify` — on a sliced ticket, one leg of slices at a time | Build |
| `/verify` | Checks a change against the item's written acceptance criteria, then closes it or sends it back — once per leg on a sliced ticket | Check |
| `/retro` | Sweeps the parked findings of many sessions and lands the lessons where they get read again | Learn |
| `/sprint` | Drives the loop inside a budget and end time you confirm: dispatches each stage as its own session and routes on what comes back | Drive |

`/orchestrate` is a **deprecated** alias for `/sprint`: it still resolves, and is removed in the
first version released on or after 2026-12-10.

`/design` and `/prototype` split the Design phase by output: **tell me** versus **show me**.
Default to `/ai-building-tools:design` — escalation is cheap, a prototype you didn't need is not. `/design` never
invokes `/prototype`; it names what a prototype would have to settle and leaves the call to you.

**No skill invokes another, and `/sprint` is not an exception.** `/develop` stops at
`next: verify` and names the command; `/verify` closes; `/retro` runs on its own cadence over what
many sessions parked. `/sprint` *dispatches* the others as separate processes rather than
pulling them into its own context — which is the same rule, honoured by a different mechanism, and
why a supervised stage costs what a hand-typed one costs. Building an item, checking
it, and learning from it are three jobs, and the last two are the ones that get cut short when one
session owns all three — so the handoff travels on disk, through the ticket's `next` field and
`FINDINGS.md`, rather than in a conversation that is about to end. `/retro` is the only skill here
that routinely edits *these skills*, since "the workflow misled me" is a finding like any other.

The executor here is the **agent**, and the artifact is code. Its sibling
[`ai-context-tools`](https://github.com/aaron-ferguson/ai-context-tools) is the other half —
there the executor is you, and the artifact is a decision or a record. `/queue` is for work an
agent will build; `/capture` over there is for your own tasks, meetings, and notes.

---

## One skill per session

**Run each skill in its own conversation.** The backlog is the handoff: a ticket moves
`queue → design → develop → verify` through its `next` field on disk, and anything a session
learned is parked in `FINDINGS.md`. Nothing travels in a conversation, so nothing is lost when one
ends.

**This is measured, not a preference.** An end-to-end run of the suite against a new project on
**2026-08-22** cost **$15.11** over 95 turns. **85% of that was context handling** — 59%
re-reading context, 26% loading it — and only 15% was output. The price of a turn doubled across
the run, $0.12 in `queue` to $0.25 in `retro`, for work of the same kind: nothing got harder, the
context got bigger, reaching an average of **191,752 tokens per turn**.

**Measured again, isolated, and the saving is real but partial.** 30 one-skill sessions over
**2026-08-23/24** closed 20 tickets at **$0.1028 per turn and 106,139 context tokens per turn**,
against a recomputed baseline of $0.1203 and 151,669: **context per turn fell 30%, cost per turn
14.5%**. The projection of a two-thirds cut assumed a 60k average context and did not survive
contact — isolation resets context per *session*, not per *turn*, and a cheap cache read at 0.1x
input is replaced by a fresh cache write at 1.25x to 2x. Full figures, method and caveats:
[MEASUREMENT.md](MEASUREMENT.md).

**Measured a third time, turn by turn, and the weight is not where anyone guessed.** Classifying
every one of those 1,112 turns by its tool calls (`tools/classify-turns.sh`, 2026-09-02):
**41.9% of turns are the backlog protocol and the git bookkeeping around it**, against 34.0% spent
on the work itself, 15.7% reading to orient, and **3.8% narration**. A session's end-of-session
context is roughly 44% the floor it started from, 25% its own prior turns and 30% what it read on
the way; the prose this project controls is **10.2%** of it. So the lever is turns, not words: a
turn budget per stage is declared, due 2026-10-31, and `0085` carries the reduction.

**One skill per session, not one ticket per session.** This is the counter-intuitive half and the
one most easily lost. A `queue` session should batch every related ticket it can: the expensive
part is understanding the domain once, and reading the source material is a shared cost paid once
however many tickets come out of it. Writing five related tickets in one capture session was
measurably cheaper per ticket than five sessions would have been. Isolation is per *skill*, not
per unit of work.

**The same holds for `develop` and `verify`, with more force.** A develop session pays for the
conventions, the project's `CLAUDE.md`, the concurrency protocol and its orientation in the code
before it writes a line, and every one of those is shared across tickets that touch the same
files. So the unit there is a **gate** — tickets whose `expects:` overlap or that share a parent
slice — and not a ticket. What does *not* batch is ownership or judgement: each row is claimed and
closed on its own, each ticket closes on its own acceptance criteria, and the batch stops at the
first ticket whose contract turns out wrong. The figure above is capture-side. No batched `develop`
or `verify` session exists to measure yet — `0026` looked and found none, and named the run that
would produce one.

**What does not change.** No standard is relaxed and no quality gate is removed — TDD, the separate NFR
pass, mutation testing in `verify`, the `design` gate, `qa_level` chosen at queue time. That
rigour is what caught a real zip-bomb vulnerability every acceptance criterion in the measured run
passed over, and a test that stayed green with the guard it existed for deleted. Both live in the
15% of spend that was output. What moved is *where* work happens, not what is required of it.

**Who types the next command — a person, or `/sprint`.** Every stage ends by naming the
command that follows it, and for most of this suite's life a person typed it. `/sprint` runs
that command instead: it dispatches each stage as its own `claude -p` process, reads back one
schema-validated outcome, and routes on `./next --drive` until the queue runs dry or the findings
gate ends the run in a retro. **Isolation is unchanged, which is the point** — a supervised stage is
a separate session with its own context, exactly as a hand-typed one is, so nothing above is traded
away for the automation.

**Both paths are first-class, and a hand-driven session cannot tell the difference.** No stage skill
knows whether a supervisor invoked it; the outcome shape is supplied by the invoker rather than
described by the stage, so running `develop` by hand behaves as it always did. What a supervisor
adds is that the steps with no visible output of their own — parking a finding, running the full
suite, releasing a claim — stop depending on a person remembering them.

**One outcome is one ticket, even across many sessions.** A ticket carrying `## Progress` is worked
in slices: each `develop` session ends a leg with `./handoff --slice`, a leg that discharges an
acceptance criterion gets one `verify`, and the leg holding the last slice is the closing verify. A
run drives toward an outcome, not a date or a budget: each stage session carries a projected cap as
a runaway catch, and `tools/sprint-ledger.sh envelope` waits on the account's usage headroom before
a dispatch rather than stopping the run. A verify bounce is re-developed, or repaired by `queue`, and
no re-entry count ends a run: the supervisor judges loops from `tools/sprint-ledger.sh loops`.

**What it will not do on its own**: answer a design question, narrow a contract, queue work outside the confirmed scope,
push, bump a version, install, or release. Those are escalations, and every one reaches you as a
decision brief — the outcome, where it stands, what needs you, two or more options, a recommendation,
what to do, and what waits if you do not answer. A `waiting` row does not halt a run that has other
work in scope.

Full reasoning: *The Context Tax* and *Splitting the Suite* (2026-08-22/23). Observed figures and
the verdict: [MEASUREMENT.md](MEASUREMENT.md).

---

They're also designed to be run by **two sessions at once** — one developing, another queueing
feedback and verifying — without either destroying the other's work.

---

## Relationship to `ai-building-conventions`

These tools **own workflow**: how work is queued, ranked, claimed, verified, and closed.

They **own no principles about code or product**. Every claim about what good software looks
like — TDD, secrets handling, input validation, PII in logs, accessibility, migration safety —
lives in [`ai-building-conventions`](https://github.com/aaron-ferguson/ai-building-conventions)
and is cited, never restated. A restated rule is a rule that drifts.

The test for any line in this repo is not "is this a principle?" but:

> Would this still be true if the backlog didn't exist?

Yes → it belongs in the conventions and gets cited. No → it's workflow and lives here. That's
why the five-tier ranking model *is* in this repo (it's meaningless without a queue) while the
TDD cycle is *not* (it's true regardless).

**The dependency runs one way.** These tools require the conventions; the conventions know
nothing about these tools and need no changes to work with them. You can adopt the conventions
alone. You cannot usefully adopt these tools alone — with no standard to check against, `verify`
would issue verdicts that look identical whether or not anything was actually verified, and
that silent equivalence is worse than being blocked. So the skills stop and tell you how to
wire it up instead.

---

## Requirements

**Every skill but one needs nothing beyond the harness it already runs in.** The skills are
markdown, the backlog is text, and the scripts under `.tickets/` and the guards in `tests/`
are POSIX `sh` with `grep`, `awk` and `python3` — all of which a machine running Claude Code
already has.

**macOS, Linux and Windows are all supported; on Windows the scripts run under Git Bash** (Git for
Windows), not PowerShell or `cmd`, and need `python3` on its PATH. Keep the backlog's line endings
LF: `queue` writes a `.gitattributes` there for that. `.github/workflows/tests.yml` runs every suite
on all three.

**`/sprint` is the exception, and it is a real dependency: it requires the `claude` CLI on
PATH**, authenticated, and able to be dispatched from inside the session doing the supervising. It
drives the loop by launching each stage as its own `claude -p` subprocess, so there is no fallback
binary and nothing bundled — an unauthenticated CLI and a nested session that is refused
permission both fail here exactly as an absent one does.

**Where that dispatch cannot be made, `/sprint` fails closed and says so**, rather than
appearing to drive a loop it is not driving: before the first real stage it dispatches a trivial
no-op and checks the answer, and on anything other than the fixed object coming back it degrades
to **the hand-driven loop** — naming the command for you to run in a new session, which is what
every other skill in the suite does anyway. Nothing else is affected, and no other skill notices
the CLI is missing.

---

## Install

```
/plugin marketplace add aaron-ferguson/ai-building-tools
/plugin install ai-building-tools
```

Then wire each project to your conventions — either is enough:

**Option A — the project's `CLAUDE.md`** (this is the wiring the conventions repo already
prescribes, so most projects already have it):

```markdown
## Conventions
@../ai-building-conventions/CONVENTIONS_CORE.md
```

**Option B — `.tickets/config.yml`**, once the backlog exists:

```yaml
conventions:
  path: ../ai-building-conventions
```

Then say *"queue this: <the thing>"* in any project. `/queue` scaffolds
`.tickets/` on first use, reading your real test commands out of `package.json` (or
`Makefile`, `pyproject.toml`) rather than guessing.

### Cloud and mobile sessions

Cloud sessions run on claude.ai/code, and the mobile app uses them too. They start in a fresh
container, so your machine's plugin install and `~/.claude/settings.json` do not reach them. The
setup below was verified on 2026-11-18 with Claude Code 2.1.327. Configure it on the environment
at claude.ai/code (environment selector → settings):

- **Repositories: list only the project repo.** With two repos listed, the session starts in the
  folder that holds both checkouts, not in the project. It then never reads the project's
  `.claude/settings.json`, and the skills cannot find `.tickets/`. With one repo listed, the session
  starts inside it.
- **Network access:** the default ("Limited · no domains · package managers on") is enough.
  Public GitHub reads go through the session's git proxy.
- **Setup script:**

  ```bash
  #!/bin/bash
  set -eu

  # Conventions repo next to the project. Use a relative path: $HOME is /root here, not the
  # checkouts folder, and the script runs in the folder that holds the checkouts.
  if [ ! -d ai-building-conventions ]; then
    git clone --depth 1 https://github.com/aaron-ferguson/ai-building-conventions ai-building-conventions
  fi

  # Cloud sessions ignore enabledPlugins in project settings, so install the plugin here
  if ! claude plugin marketplace list | grep -q 'ai-building-tools'; then
    claude plugin marketplace add aaron-ferguson/ai-building-tools
  fi
  claude plugin install ai-building-tools@ai-building-tools --scope user
  ```

**Cloud sessions apply a project's `permissions.deny` list but ignore its `extraKnownMarketplaces`
and `enabledPlugins`.** The plugin entries in this repo's `.claude/settings.json` only take effect
locally, where trusting the folder offers the install. That is why the setup script installs the
plugin itself.

**The setup script runs only when a container is built**, after the repos are cloned and before
Claude starts. Start a new session after changing it, because a resumed session keeps its old
container. Each new container installs whatever is on `main` at that moment, which can be newer
than the copy installed on your machine.

**To check a new environment**, ask the session to run `pwd` (it should print the project repo), to
quote a rule from `CONVENTIONS_CORE.md` from the context it started with, and to list its
`ai-building-tools:` skills. Invoke the skills by their qualified names, such as
`/ai-building-tools:develop`.

---

## What lands in your project

```
.tickets/
  config.yml     project settings, next_id, conventions path, test commands
  QUEUE.md       the stack rank — line order IS the rank
  DONE.md        completed items, newest first
  .lock/         transient, held for seconds during a claim or a close. Never commit it.
  items/
    0007-rate-limit-feedback-endpoint.md
```

Plain markdown, committed with the project. **`QUEUE.md` is readable and editable on its own** —
if the skills are unavailable, or you just want to reorder something by hand, nothing is locked
behind tooling. That's deliberate: the queue file is the product, and the skills are a wrapper
over it.

Add `.tickets/.lock/` to `.gitignore`.

**A backlog from an earlier release lives at `.claude/backlog/`**, where Claude Code refuses writes
as a sensitive file, **or at `.backlog/`**, the name 0.9.44 to 0.9.47 used. Either keeps working
until 2026-12-31; once this release is installed on every machine that works the repo, run its
`migrate` (`.claude/backlog/migrate` or `.backlog/migrate`) to move it to `.tickets/`
(`references/CONCURRENCY.md`, *Where the backlog lives*).

**Release notes land in `CHANGELOG.md` at the project root.** `verify` closes a ticket with
`./close <id> <token> --note "<text>"`, which appends the note under `## Unreleased` in the close's
own commit; a ticket with no observable change gets none. In this repo `tools/release --bump`
promotes `## Unreleased` to the version it bumps, and refuses an empty one unless given
`--no-behaviour-change`.

---

## Design notes

A few decisions that look odd until you know why:

- **No priority column, and no position number.** Line order is the rank. A priority field and
  a line position can disagree, and then nothing is unambiguous. A `#` column would need
  renumbering on every insert and close — turning each one-row change into a full-file rewrite,
  which is exactly how two concurrent sessions silently clobber each other.
- **Rank by pairwise comparison, never a score.** Five tiers, then ordered tie-breakers. False
  precision produces ties, and ties are the thing the queue exists to eliminate.
- **`qa_level` is set at queue time, not develop time.** This is what stops QA rigor quietly
  sliding session to session — the moment the level is chosen by whoever is doing the work, it
  drifts down to whatever is convenient today.
- **`verify` closes the item, not `develop`.** The stage holding the verdict is the stage that
  acts on it, so there is no window in which a green can go stale. What keeps two sessions off one
  ticket is the `next` field, not a read-only rule: every stage refuses a ticket addressed to
  another one.
- **Three operations take a lock** — claiming an ID, claiming an item, and closing one. Everything
  else is a single-line edit, which two sessions can do concurrently without coordination. A close
  needs the lock because the *commit* takes `QUEUE.md` whole even though the edit is one row.

Full protocol in [`references/CONCURRENCY.md`](references/CONCURRENCY.md), with each rule's incident
in [`CONCURRENCY-INCIDENTS.md`](references/CONCURRENCY-INCIDENTS.md); the conventions lookup in
[`references/CONVENTIONS.md`](references/CONVENTIONS.md);
[`ARTIFACT-GATES.md`](references/ARTIFACT-GATES.md) is how a company profile declares an artifact a stage
cannot be left without, and applies to no project whose profile declares none. Two more are read only when
`config.yml` opts in: [`TRACKER.md`](references/TRACKER.md) for mirroring to an external tracker and
recording cost, [`EXTERNAL-FEEDBACK.md`](references/EXTERNAL-FEEDBACK.md) for sweeping feedback
other people reported. Which product holds those reports is a profile preference, so the suite
ships no default and prompts for none.

---

## What this costs to run

The suite measures itself, and the figures are published rather than estimated. From the pinned
30-session run of 2026-08-23/24: **$5.71 per closed ticket**, $3.81 per session, 37.1 turns.

Two things are worth knowing before planning a lot of work with it:

- **A token held in context costs $0.50 per million, per turn it survives** — every turn re-reads
  the whole conversation, so the startup floor is paid 37 times, not once. This is why 10,000 tokens
  off the floor is worth 6.5% of a session, and why *when* something is read matters more than how
  big it is.
- **The expensive decision is whether something becomes a ticket, not how thorough the ticket is.**
  Skipping the independent QA pass saves 32%; fixing it inline in the session that found it saves
  87%. Tier by blast radius and detection latency — and never by dropping a principle, which is the
  one thing that does not get cheaper.

**What one run delivered and cost** is the sprint's block in `.tickets/LEDGER.md`, which
`tools/sprint-ledger.sh record` writes from the run log: one row per context window with its elapsed
minutes, context and dollars, the tickets the run closed with each one's `DONE.md` title and the
verdict that closed it, and cost per closed ticket beside
`MEASUREMENT.md`'s figures. A hand-driven backlog has no run log; `tools/harvest-usage.sh
<transcripts> --by-session --since <date> --until <date>` gives the same per-window rows over a date
range, and says it attributes no run and no closed tickets.

The measurements are in [`MEASUREMENT.md`](MEASUREMENT.md) — how they were taken, what reproduces
them, and what they cannot see. The decisions built on them are in
[`docs/decisions/`](docs/decisions/): [`001`](docs/decisions/001-one-command-per-stage-boundary.md)
collapses the backlog protocol to one command per stage boundary, and
[`002`](docs/decisions/002-matching-rigour-to-stakes.md) prices the rigour tiers and records which
cost theories the measurement has already killed.

---

## Licence

MIT.

## Testing

Two things carry guards: the shipped scripts, and the prose files' own contract where a command can
measure it. Run every guard:

```bash
tests/claim.test.sh        # ./claim — locking, row parsing, refusals
tests/capture.test.sh      # ./capture — minting, ac_digest stamping, rank, --restamp, refusals
tests/park.test.sh         # ./park — the dated append, --repo, the public-repo screen, refusals
tests/rank.test.sh         # ./rank — one row moved, every other line kept, in-progress refused
tests/withdraw.test.sh     # ./withdraw — the record kept, the row removed, blocked_by: re-pointed
tests/drain.test.sh        # ./drain — one listed entry removed, marked or held; the header never touched
tests/close.test.sh        # ./close — ticking ACs, DONE.md, reconciling dependents
tests/next.test.sh         # ./next — takeability, --waiting, --drift, --findings, --drive's first rules
tests/next-design.test.sh  # ./next --drive — design rows, planning from a develop head, a sliced ticket's legs
tests/next-outcomes.test.sh # ./next --drive — re-entries, held rows, expects: drift, child slices, --parked
tests/next-proposal.test.sh # ./next --drive --propose — which rows join a gate, and when the findings gate fires
tests/batching.test.sh     # develop and verify state the batching rule, not the old prohibition
tests/skill-size.test.sh   # every skills/*/SKILL.md within its byte goal, or over it with a reason
tests/reference-size.test.sh     # the same soft goal over references/*.md
tests/external-feedback.test.sh  # no shipped file names a specific feedback product
tests/measurement.test.sh        # the harvest and classifier arithmetic, and what MEASUREMENT.md must state
tests/reporting.test.sh          # every stage skill cites references/REPORTING.md, and that rule holds its shape
tests/last-line.test.sh          # every stage skill ends on the hand-off line naming the next stage
tests/abort-announce.test.sh             # every suite says ABORTED with its counts when it dies before its tally
tests/ac-digest.test.sh                  # ./next --ac-digest, the --drift class it feeds, and close refusing a changed contract
tests/artifact-gate.test.sh              # close, handoff, capture and reopen refuse a move past an unmet artifact gate; next names it
tests/backlog-scripts-installed.test.sh  # this repo's installed backlog scripts still match their templates
tests/citations.test.sh                  # cited CONCURRENCY.md rules and conventions files resolve, and this block names every suite
tests/by-hand-lock.test.sh               # a by-hand backlog write takes the lock and proves its commit; a busy lock at close keeps the verdict
tests/backlog-location.test.sh           # .tickets/ and both legacy locations, ./migrate, the refused-write section
tests/changelog-entry-guards.test.sh     # no test reads the repo changelog's Unreleased section; a note is found by its entry
tests/close-by.test.sh                   # close_by's two branches in develop, and verify's review level
tests/cost-by-category.test.sh           # the by-category cost measurement
tests/cross-cutting-change.test.sh       # a change touching every file takes the exclusive claim
tests/declared-copies.test.sh            # every copy-begin/copy-end block matches its copies; no template helper is copied undeclared
tests/deploy-state.test.sh               # what GitHub records of a deployment, read before a preview URL is relayed; unread is never READY
tests/design-hold.test.sh                # design holds its row while it reasons over it
tests/falsifiable-acs.test.sh            # the falsifiability rules in queue and verify, and the shared clause table
tests/findings-buffer.test.sh            # what the findings gate counts and what each sweeper does with the buffer
tests/findings-routing.test.sh           # a parked finding goes to the repo it is about
tests/floor-probe.test.sh                # the startup-floor probe behind MEASUREMENT.md's harness-floor figures
tests/gate-ticket.test.sh                # the gate-ticket shape: a measurement that can kill the rest goes first
tests/graph-fields.test.sh               # the ticket template carries parent, blocked_by and relates
tests/handoff.test.sh                    # ./handoff — all five fields land or none do
tests/item-ac-form.test.sh               # every item's criteria are in the one form close can tick
tests/item-nfr-red.test.sh               # every open item's NFR rows say how they would red, not a bare file
tests/money-in-skill-prose.test.sh       # no skill file writes a dollar figure that argument substitution would eat
tests/lock-release.test.sh             # a signal ending a backlog script releases the lock and stops it
tests/main-push-gate.test.sh             # a push to main runs the suite on the pushed commit; tools/release installs that hook
tests/outcome-schema.test.sh             # a progressed outcome must name its next slice; the validator's if/then
tests/prototype-template-render.test.sh      # the level-2 template keeps focus and animates once; SKIP where there is no Chrome
tests/qa-level-once.test.sh              # the QA level is written in one place in the item template
tests/release.test.sh                    # tools/release verifies the install against the pushed commit
tests/remote-anchor.test.sh              # a session editing a tool repo anchors to the remote first
tests/reopen.test.sh                     # ./reopen — a done ticket back to verify, ACs unticked, dependents re-blocked
tests/retro-lock-citation.test.sh        # retro Step 4 cites the by-hand lock forms, never restates them
tests/retro-tool-edit.test.sh            # retro runs the target repo's suite before committing a tool edit
tests/run-suite.test.sh                  # the parallel runner: timed files run alone, and no red is lost
tests/scaffold-close.test.sh             # a backlog scaffolded from the queue templates alone can close a ticket
tests/self-sufficient-refusal.test.sh    # develop requires a script refusal that precedes its skill to explain itself
tests/shared-dirty-tree.test.sh         # a suite result over a shared dirty tree is attributed before it is believed
tests/sprint-ledger.test.sh              # the sprint estimate ledger
tests/sprint-preflight.test.sh           # the sprint preflight: stale checkout and install
tests/sprint.test.sh                     # the sprint skill and the stage outcome schema
tests/sync-scripts.test.sh               # queue's script re-sync copies only what the install has superseded; the list behind it
tests/transient-mutation.test.sh         # develop declares a file it breaks on purpose and restores
```

Each case scaffolds a throwaway git repo with one `QUEUE.md` shape, runs the script against it,
and asserts on the exit code, the message and the resulting files — then removes the fixture,
including on failure. Refusals are asserted on the *message* and on *files unchanged*, never on the
exit status alone: "exits non-zero" is satisfied by the silent refusal the guard exists to forbid. There
is no runner and no framework; a guard is a `sh` file that exits non-zero.

The script suites — `tests/claim.test.sh`, `tests/close.test.sh` and the four `tests/next*.test.sh` —
print one line per case and the tally, and nothing else. Set `SHOW_MATCHED=1` to make every
assertion also print the text it matched against:

```bash
SHOW_MATCHED=1 tests/next.test.sh   # every ok line followed by what that assertion saw
```

That is what a mutation sweep needs and a green run does not: when a case stays green against
deliberately broken code, this is what says what it matched *instead*. A **failing** case prints
the same line with the flag off — a failure with no evidence is the case bare output serves worst.
Turn it on for the one run and leave it off otherwise (`testing-conventions.md`).

A guard on the skills only asserts what a command can measure — a phrase present or absent, a byte
count. Everything else about a skill's behaviour is prose, and is checked by `/verify` against a
ticket's acceptance criteria instead.

## Editing this plugin

**Do not edit the installed copy under `~/.claude/plugins/cache/`.** A plugin is installed from
this repository at a pinned commit, so anything changed in the cache is silently reverted by the
next update — no error, no conflict. Edit here, commit, and **push**: the installer resolves the
plugin from the remote, so a local commit alone still loses the change.

The `SOURCE` file at the repo root ships with the plugin for exactly this reason. It lands in the
install cache and marks that copy as disposable, which is what lets tooling warn before the work
is lost rather than after.

**Pushing is not the last step — updating the install is.** A `/ai-building-tools:*` invocation
runs the version in the plugin cache, pinned at the commit it was installed from. Until you update
it, your pushed change is live for everyone except you, and the session you are testing in is
running the old skill while you read the new one. That failure is quiet by construction: nothing
errors, the skill just behaves like the version you stopped looking at.

So the loop is four steps, not two:

```bash
git push origin main                        # 1. the installer resolves from the remote
# 2. bump "version" in .claude-plugin/plugin.json
claude plugin update ai-building-tools      # 3. pull it into the cache
```

**Bump the patch digit.** A skill edit, a rule change, a new template script — patch. `0.5.0` went
minor for shipping `./claim`, and that was hasty: the version then advertises a scale of change the
plugin has not made, and a reader deciding whether to update cannot tell the releases apart. Reserve
minor for a change to how the skills are *used* — a new skill, a renamed stage, a backlog layout an
existing project has to migrate.

**And a fifth step you cannot skip: restart.** A running session resolves its skills once, at
start, from whatever was installed then — so `claude plugin update` changes nothing for the
session you are sitting in. This is measurable: a `/capture` invocation in the session that
wrote this was still executing the **0.6.1** copy while **0.8.2** was installed. Three
versions behind, no warning, in the session that had just done the release.

So the honest chain is: **push → bump → update → restart.** Skip the last one and you are
reading new docs while running old code, which is the same failure as the first three, one
layer further in.

Then **use the plugin copy** — same as everyone else, and the only way packaging mistakes surface
before someone else finds them.

To see whether the copy you are running matches the one you are editing:

```bash
diff -rq skills ~/.claude/plugins/cache/ai-building-tools/ai-building-tools/*/skills
```

Silence means they agree. Any output is work you have written and are not running.
