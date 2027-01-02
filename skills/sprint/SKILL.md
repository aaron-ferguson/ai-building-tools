---
name: sprint
description: >
  Drive a project's backlog without a person typing the next command: dispatch each stage as its
  own `claude -p` session, read back one schema-validated outcome, and route on `./next --drive`
  until the queue runs dry or the findings gate ends the run in a retro. Use when the user says
  "work the backlog", "keep going until it's done", "run the loop", "drive it", "supervise this",
  "do the next few tickets", "run develop then verify", "run a sprint", or invokes /sprint. Also use
  when the user is about to hand-drive several cycles and would rather watch than type. Reads
  .tickets/ — created by the queue skill. NOT for building one ticket, which is /develop,
  and NOT for deciding anything: a design question, a gated push, a release and a narrowed contract are
  all escalations to the user, never automation.
---

# /sprint

Drive the loop the suite is already built for. Every stage skill ends by naming the command a
person types next; this runs that command instead, as a separate session, and routes on what comes
back until the backlog or the findings gate says stop.

**This skill drives sessions. It does not do their work.** It writes no code, runs no test, writes
no verdict, claims no row and closes no ticket — the stages do all of that, unchanged. A supervisor
that starts doing a stage's job has removed the separation the stages exist to provide, and its own
context is what pays for it.

**Nothing here changes what a hand-driven session does.** A `develop` or `verify` session run by a
person behaves exactly as it did before this skill existed. Every signal below is read from disk or
from a stage's stdout; none of it is a new obligation on a stage that no supervisor invoked.

**This skill states no standards of its own.** How to build, test, commit and review is the
project's conventions, resolved per `references/CONVENTIONS.md` at the plugin root. It states no
routing rules of its own either: `./next --drive` owns which stage runs next and why, and a second
copy of those rules here is how two answers diverge without either being wrong.

**Another session may be working this same backlog.** Read `references/CONCURRENCY.md` at the
plugin root before touching any backlog file — and note that this skill, like `retro`, holds no
row, so every ownership check built on claim tokens is blind to it.

---

## What this costs, and the one number you can move

The supervisor's own context is a floor times a turn count. The floor is what every turn re-sends
before any run state exists — the harness, this file, the project's `CLAUDE.md` and what it
imports — and it is fixed before the first stage runs, but **per host, never a constant**: about 20k
tokens where this was first measured, **76,019** on quantum-catan (run-20261008T023251Z), whose
`CLAUDE.md` imports the conventions core beside the MCP and skill listings. Read yours from
`tools/harvest-usage.sh --run` rather than assume the smaller figure. The growth is what a
cycle adds: one `--drive` decision, one stage outcome, and your own text, at **roughly 800 tokens
per cycle**. Cost is turns times floor, so **the turn count is the only term this skill can move**,
and one turn removed per cycle saves more than trimming every word in a stage's report.

So: **a budget of three turns per cycle** — dispatch, read back, route. By default the report turn
is conditional on a state change, because a report of no change still costs a floor; a report the
person asked for, or one at the end of a sprint when no more turns are expected, it makes anyway
(Step 8). A turn spent checking on a stage that has not
finished is a turn spent for nothing, and there is no state it can discover that the stage's own
return will not deliver.

---

## Step 1 — Five checks before anything is dispatched

All five happen before the first stage process; checks 2 and 3 can end the run, and check 1 never does.

**1. Preflight: is this run set up for its goal?** Every stage is a fresh process that resolves
skills from the install at its own start, so this runs **before** the probe, from the project root:

```sh
# step-1-preflight
<plugin root>/skills/sprint/preflight --repair --scope <id>,<id>,...   # one comma list, never space-separated
```

It reports and never refuses (0246): one `FINDING` per state — branch, fetch, currency against
`origin/<shared>`, the reasons a repair is unsafe, and in this plugin's own checkout the install's
version and bytes and any `## Unreleased`, and in a consuming project its backlog scripts and
`item.md` against this install's `queue` templates, by bytes (0268) — then `REPAIR`, `ASK` or `OK`.
`--repair` applies only `git merge --ff-only` and `queue` Step 0's `sync-scripts --apply`, which
re-copies only scripts this install has superseded and commits only those paths (else `ASK`, 0276); it never switches branch: a `claude/*` branch is the session's own (0257), so
it is `OK` unless the shared branch holds backlog commits it lacks, then `ASK git merge <ref>`
(0258). Every `ASK` is the person's, carried to the proposal. A `SCOPE` line names a rule the scope expects that the stages will not be running.

**2. Probe the CLI, by actually dispatching.** `command -v claude` is not the check: an
unauthenticated CLI and a nested session that may not spawn one both look like a present binary,
and whether a nested dispatch works at all is the premise everything below rests on. Run a trivial
one — using the real schema file, so a schema the CLI rejects stops the run here rather than at
the first real dispatch. The schema carries no top-level `$schema` key: the CLI rejects that key
with *"no schema with key or ref https://json-schema.org/draft/2020-12/schema"* and every dispatch
fails, so the key must stay absent.

```sh
# step-1-probe
mkdir -p .tickets/runs
claude -p \
  --model opus \
  --session-id "$RUN_PROBE_UUID" \
  --json-schema "$(cat <plugin root>/skills/sprint/outcome.schema.json)" \
  --setting-sources user,project \
  --allowed-tools '<the tools a develop stage needs>' \
  --output-format stream-json --verbose \
  'Return a minimal valid stage outcome: stage "retro", empty arrays for commits and tickets, 0 for cost_usd and findings_parked, null for conventions_resolved and escalation.' \
  < /dev/null > ".tickets/runs/$RUN_ID.probe.out"
```

`tools/sprint-ledger.sh outcome --stream` on that capture yields a schema-valid outcome, or this
host cannot drive a loop. Append `reading --stream <it> --stage probe --session "$RUN_PROBE_UUID"`'s
line to the run log: the run's first headroom reading (Step 2). **A probe that answers only without
the stream flags still drives**: dispatch every stage without them and say once in the run log that
the headroom gate runs blind; Step 7's `limit_hit` pause is then the only limit catch. **Where it cannot, say so plainly
and fall back to naming the commands for a person to run** — today's behaviour, which is a working
answer. The one wrong answer is appearing to drive a loop you are not driving.

**The probe carries a real dispatch's tool grant, so a host that refuses one says so here.** A probe
without it passed twice, and the harness's permission check then refused the first stage, once after
the person had confirmed the scope. **A refusal is put in the proposal, never re-worded and retried.**
The route to offer there is one fresh subagent per stage, given the same prompt and told to return the
outcome schema's fields. It runs under the same permission check, and a using project's sprint ran
whole that way (2026-12-27). Say what it cannot measure: no transcript of the stage's own for the
ledger's `record` to price, no headroom reading, and an outcome the supervisor checks by hand. With
nobody to choose, name the commands for a person instead.

**The probe also resolves the run's model, once.** It runs on the `opus` alias with a pre-assigned
session id, and the resolved id is read from the probe's transcript, not its stdout — the outcome
carries no model field, and each assistant turn of the transcript carries `message.model`:

```sh
# resolve-run-model
python3 - "$RUN_PROBE_UUID" <<'PY'
import glob, json, os, sys
sys.stdout.reconfigure(newline="\n")
paths = glob.glob(os.path.expanduser("~/.claude/projects/*/" + sys.argv[1] + ".jsonl"))
models = set()
for path in paths:
    for line in open(path, encoding="utf-8"):
        msg = json.loads(line).get("message")
        # "<synthetic>" marks a turn the CLI wrote itself, such as an API error; no model answered it.
        if isinstance(msg, dict) and msg.get("role") == "assistant" and msg.get("model") not in (None, "<synthetic>"):
            models.add(msg["model"])
if len(models) != 1:
    sys.exit("probe %s names %d models %s; stop the run" % (sys.argv[1], len(models), sorted(models)))
print(models.pop())
PY
```

What it prints is `$RUN_MODEL` for the whole run (Step 3), logged on `scope_confirmed` (Step 5). A
probe whose transcript names no model, or more than one, stops the run before the first stage, as any
other failed probe does — there is then no single id to pin.

**3. Refuse to be the second supervisor.** One supervisor per backlog, and the marker is a
directory because `mkdir` is atomic. **The run id is minted once, at the run's start —
`RUN_ID=run-$(date -u +%Y%m%dT%H%M%SZ)` — and names the run log and the first field of `held-by`.**
A supervisor continuing a run reuses that id and that run log; `/sprint resume <run-id>` adopts it
in a new conversation, taking `RUN_MODEL` from that log's `scope_confirmed`. Re-minting it is how a
resumed conversation turns one interrupted sprint into two (0175). Pass `$RUN_ID` into each call:

```sh
# step-1-marker
RUNS=.tickets/runs; HELD=$RUNS/.active/held-by; NOW=$(date -u +%Y-%m-%dT%H:%M:%SZ)
grep -qs '"sprint_ended"' "$RUNS/$RUN_ID.jsonl" && { echo "refused: $RUN_ID has ended"; exit 1; }
mkdir -p .tickets/runs                       # the parent, which a fresh backlog lacks
[ -f .tickets/runs/.gitignore ] || printf '*\n' > .tickets/runs/.gitignore
if ! mkdir .tickets/runs/.active 2>/dev/null; then
  read -r held_run held_at < "$HELD" && [ -n "$held_at" ] || { echo "busy: no held-by yet"; exit 1; }
  if [ "$held_run" = "$RUN_ID" ]; then             # our own run, suspended: retake at any age
    printf '{"event":"supervisor_resumed","run":"%s","at":"%s","suspended_at":"%s","resumed_at":"%s"}\n' \
      "$RUN_ID" "$NOW" "$held_at" "$NOW" >> "$RUNS/$RUN_ID.jsonl"
  else
    stale=$(sed -n 's/^lock_stale_seconds: *//p' .tickets/config.yml)
    then_s=$(date -u -j -f %Y-%m-%dT%H:%M:%SZ "$held_at" +%s 2>/dev/null || date -u -d "$held_at" +%s)
    age=$(( $(date -u +%s) - then_s ))
    [ "$age" -gt "$stale" ] || { echo "busy: $held_run, heartbeat ${age}s ago"; exit 1; }
    grep -qs '"sprint_ended"' "$RUNS/$held_run.jsonl" || printf \
      '{"event":"sprint_ended","run":"%s","at":"%s","reason":"superseded","by":"%s"}\n' \
      "$held_run" "$NOW" "$RUN_ID" >> "$RUNS/$held_run.jsonl"
  fi
fi
printf '%s %s\n' "$RUN_ID" "$NOW" > "$HELD"
```

The `.gitignore` line makes `runs/` ignore itself in every project this drives, with no edit to
that project's own root `.gitignore` (Step 5, *`runs/` is machine-local*).

**The `-p` line is not tidiness.** Without it, a backlog that has never been driven has no `runs/`,
the marker's `mkdir` fails on the missing parent, and the run is reported busy — on the first run,
with no second supervisor anywhere. An absent parent and a busy marker have to be distinguishable,
and one line is what distinguishes them.

**The block refuses a run whose log already carries `sprint_ended`, and dispatches nothing**: an
ended run is never continued, under its own name or any other.

**Busy, the run id is checked before the age.** A marker naming this run's own id is this run,
suspended — an account limit, the wrapper's ceiling, a sleeping host — and is retaken whatever its
age, logging `supervisor_resumed` with the gap's bounds; it is never reported as another supervisor
or as stale. Any other id is aged, and **a pid cannot serve as a liveness signal here: each Bash
tool call runs in a fresh shell, so the recorded pid is always dead the moment it is written.**
Instead, a live supervisor keeps `.active/` fresh with a heartbeat that rewrites the timestamp every
60 s for the whole of each dispatch (Step 3), so it stays fresh however long a stage runs. Fresh →
say who holds it rather than double-driving the queue. Older than `lock_stale_seconds` → stale: say
so, name the run id and age, and take it over — which ends the run it names, once, as `superseded`
(Step 6). Remove the directory when the run ends.

**4. Report the depth, in one line, from the read you make anyway.** `./next --drive` prints how
many takeable gates deep the backlog is and where it runs dry. Say it before dispatching anything:

> *"Nine develop gates takeable; runs dry at 0080, which is `next: queue` and needs a person."*

This is what stops the first run reading as broken when it halts. It costs nothing — the decision
line and the depth line come from the same call. A `next: design` row is not where a run runs dry:
design is autonomous work and `--drive` dispatches it.

**5. Run the baseline: the unit suite at `HEAD`, in a throwaway worktree.** `git worktree add
--detach` it as a **sibling of the checkout** (`../<repo>-baseline`), never in a scratch directory,
because `config.yml`'s relative paths must resolve from it: placed in the session scratchpad,
`conventions.path: ../ai-building-conventions` resolved nothing and a green `HEAD` read red.
It is removed in the same turn, and never the shared working tree — an untracked file another
window is still writing reds that tree without being the baseline, and stages build on what is
committed. Run `commands.unit_by_file` from `config.yml`; where it is unset, run `commands.unit` and
say its tally may be a lower bound, because a fail-fast command stops at its first red. Redirect the
output to a file and poll it, never pipe it: a timed-out pipe delivers nothing (`config.yml`). Report
the tally — each red file and case, or `green` — on the depth line, and the proposal quotes it.
run-20260922T031109Z confirmed a six-ticket gate over a red nobody had looked for, and every new red
that run met had to be separated from the old one by hand.

---

## The proposal — what a person confirms before any stage runs

**Dispatch no stage session until a person has confirmed the scope.** The five checks above still
happen first — the preflight, the probe, the marker, the depth read, the baseline — and what is gated is the first *stage*:
`--drive`'s exit 0 is a decision, not permission. The gate behind it is a **conflict** unit, and
presenting a conflict unit as a plan is how a person approves thirteen tickets meaning to approve
four.

**One call produces it: `./next --drive --propose`** — the read Step 1 already makes, with the flag
on. Made **once per run**, before the first stage; every later cycle drops it, because re-sending the
block each cycle spends the one term the cost model above can actually move.

The proposal states, all of it from that one call:

- **The outcome** the sprint drives toward, and how many tickets it expects to work for it.
- **Which tickets**, by id and title.
- **What the work is** for each, in one line drawn from the ticket rather than invented.
- **Why these** — and where a gate is held together by a shared file, *which* file and how many rows
  join through it. Ten rows joining through one `SKILL.md` is a grouping artefact, not a theme; a
  count alone reads as a large sprint and hides that. `--propose` ranks those joins by how much of
  the gate each explains, and names the parent slice too, which is the gate's other join mechanism.
  A join decides batching and never selection: rank picks the lead, and a gate holds at most
  `gate_max_rows` rows, joiners nearest the lead in rank first however far down they sit (0178).
- **An estimate in real-world time, tokens and dollars.** One call produces it:

  ```sh
  tools/sprint-ledger.sh estimate --ledger .tickets/LEDGER.md \
    --measurement MEASUREMENT.md --config .tickets/config.yml \
    --tickets <n> --develop-gates <n> --verify-sessions <n>
  ```

  It derives each figure from `.tickets/LEDGER.md`'s recorded actuals where the ledger holds
  any, and from `MEASUREMENT.md`'s per-skill table and `config.yml`'s gate model where it holds
  none — so the estimate improves as the ledger fills instead of staying the first guess forever.
  Quote no figure from here, which would be a cache of another file. **A figure with no prior is
  labelled as having no prior rather than presented as derived** — `MEASUREMENT.md` records no
  time at all, so active time, elapsed time and interruptions have none until a ledger block does,
  and a proposal showing three derived figures where one is invented is worse than one showing two
  and an admission. **The estimate is a forecast the run is scored against (Step 6's `record`),
  never a ceiling.**
- **Each planned stage session and its two estimates** — spend from `stage_budget_usd` and time from
  `stage_time_estimate_min`, each scaled for its gate (Step 3) — so the person sees every point the
  supervisor will judge at before the first dispatch. Neither is a limit.

**A sprint is planned from its develop head: plan from the first develop-ready row, and take the
related design rows and the next sprint's head, nothing else** (the user's rule, 2026-09-24,
run-20260924T050130Z). `--propose` passes `design ready` rows above the head rather than proposing
one of them as the sprint, and names the design rows it takes as `DESIGN` lines: `related to this
gate` where the row joins the gate as a develop row would, by file or parent, and `heads the next
sprint` for the one row the next sprint would open on, so design stays a sprint ahead of develop.
Confirm those ids as scope with the rest. The decision line still names the top design row: design
goes first, then build, and a related row comes out of design and joins the gate rather than being
built and rebuilt (the *Design beside other stages* section).

**A sprint is run to drive toward an outcome, not to a date, a time or a budget** (the person's
direction, 2026-11-26): **no sprint-wide budget or deadline is proposed or enforced.** Offer the top
outcome ticket as the default scope; `--propose`'s `SPRINT` and `SHORT` lines say what else the rank
holds, not a floor to reach. Work is taken in rank order within the confirmed scope; tickets beyond
the top one, and continuing past the scope, only where the person said so. Record in
`scope_confirmed` the tickets named and any leave to continue. A `scope_confirmed` from an older run
carrying `budget_usd` or `deadline` is read as that forecast; nothing reads either as a stop.

**Where the confirmed scope is only part of a gate, name the rows left behind and what resuming them
costs.** They were un-takeable while the rest is in progress anyway, so the real price is one
additional session floor later, at the develop mean. That is usually a fine price for not doing nine
tickets nobody chose — and it is a decision a person can only make if they are shown it.

**Three answers, and two of them are not yes.** Confirm it · **amend** it, where the rule above says
what the amendment leaves behind · or **decline**, which ends the run with no stage session and
releases the marker: remove `.tickets/runs/.active`, exactly as the end of a run does.

**The proposal quotes every preflight `FINDING`, `SCOPE` and `ASK` line, with the supervisor's
recommendation per `ASK` for this scope** — update the install before the first dispatch when a
`SCOPE` line names a skill the stages will run; proceed when the only finding is unreleased work no
scope ticket touches — and takes the person's answer with the confirmation, so nothing staler than
they chose is dispatched. A stale checkout or install never refuses the run: a confirmation over an
unanswered `ASK` is recorded in `scope_confirmed` as `preflight_waived` with the lines.

**A red baseline blocks the proposal. It does not end the run** — ending it sends a person to fix
the red by hand, which is how `da524ce` landed under `0176`'s claim with no row. The proposal then
leads with the red: each red file and case, and who owns it, from `git log -1 -- <path>` and the
in-progress rows. It offers four answers instead of three:

- **repair first** — recommended, and the default the proposal states;
- **waive** — go ahead over the red. The waiver is recorded in `scope_confirmed` as
  `baseline_red`, the case list and the `HEAD` SHA, and every dispatch prompt quotes it (Step 3);
- **amend** or **decline**, as above.

**A red no open ticket owns gets a row, never an out-of-scope repair.** On the answer repair first,
dispatch one `queue` session whose prompt gives the red cases, the introducing commit, and "rank first"; it
mints a `type: bug` row whose `relates:` names the ticket that introduced the red. That row runs as
its own gate to `next: done`, and the supervisor then runs the baseline again; nothing else in the
confirmed scope is dispatched until it is green. **A red whose introducing commit belongs to an open
ticket is owned**: the proposal names that ticket, the run mints no row, and the choices left are
waive or decline.

**That estimate is written to the ledger before the first dispatch, and it is what makes it an
estimate at all.** Keep the six figures and the source line the call printed; they are the
`--estimate-*` arguments Step 6 pairs with the actuals. Recorded afterwards it is a memory of a
guess, and the one thing nobody can reconstruct from the backlog is what this run *expected*.

**Write the confirmed scope to the run log before the first dispatch**, as one `scope_confirmed`
event (Step 5). A resuming supervisor then reads what was agreed rather than re-deriving a scope the
person never saw, and the **ordering** is the requirement rather than the logging: the case that
loses it is the first stage killing the supervisor that had not written it down yet.

---

## Step 2 — The cycle

**A sprint is outcome-oriented, and it never returns to a task-ranked queue** (the person's
constraint, 0243). It ranks and drives only outcomes. `--drive` dispatches an outcome's slices as
child tickets, in slice order and one build leg at a time, and may dispatch `design` or `queue` on a
sibling beside that leg. Legs advance the outcome and never alternate between siblings.

One call decides everything:

```sh
.tickets/next --drive --completed <stage>[:<id>] --started <id> --started <id> \
  --scope <id> --scope <id>
```

`--completed` says which stage just finished on which ticket, and it is what tells a `verify` bounce
from a fresh `develop` row. Give it at most once per call, and omit it on the first call of a run.

**`--scope` is every id the person confirmed at Step 1, on every call** — the whole scope, not what
is left of it, since the script decides what is finished by reading the rows. It is what holds the
findings gate off until the work is done (Step 6), and it is a different fact from `--started`: a
confirmed ticket nobody has opened yet is invisible to `--started` and is exactly what the gate must
wait for.

**`--started` is how the run keeps its promise that work it opens gets finished.** The property the
supervisor relies on is that a ticket this run has already built does not sit unverified while the
run opens more work; `--drive` is what enforces it, and which row wins is its answer alone — do not
reason about the rank here. What only the supervisor can supply is the set, because the script
cannot see a run log it is not handed: **`--started` is the union of `tickets[].id` over every
outcome the run has read so far, plus every id it has dispatched, and it is cumulative over the
whole run rather than over the last call.** Send the whole set on every call. A gate's non-lead
ticket is two calls old by the time its verify row would be stepped over, so a supervisor sending
only what it just dispatched loses exactly the ticket the rule exists for. Omitting it entirely is
not an error and not an escalation — the run simply gets the old rank-only behaviour, which is why
the set is composed once and resent rather than rebuilt per call.

**Route on the exit code, never on your own reading of the queue.** `0` dispatch what it named ·
`3` the run is complete, nothing takeable · `4` escalate, a person decides · `5` the findings gate
is reached, dispatch `retro` · `6` wait for the named design session's outcome, then re-call with `--completed`, never dispatch past it:
the develop gate names a file that design session is reading (the *Design beside other stages* section). `1` and `2` are a malformed config and a usage error, and both stop
the run. **`--drive` runs the same drift check `./next --drift` runs, before it picks a gate, and
exits `4` on drift** — so a row disagreeing with its own item reaches this loop as *a person
decides* rather than as *nothing takeable*, and the report names the same rows and classes the
by-hand mode names. A `3` therefore means the queue is consistent AND spent; before item `0142` it
meant only the second, and a drifted backlog read to a driver as a finished one.
**A `4` on a row a running design session holds is that session mid-write** — it adds an AC before
re-stamping `ac_digest:`. Wait for its outcome and re-call with `--completed` before escalating.

**Route every stage the confirmed outcome needs — a `design` session, a `queue` repair, a
re-develop, a verify — and escalate only what needs a person's judgment** (Step 8 names it). A
person's by other rules: a row a stage left `waiting`, an aged lock (Step 7), and new work outside
the confirmed scope. An account-headroom `WAIT` is neither an escalation nor a stop.

**A re-entry is routed, never counted** (0244). A verify fail handing a row to `next: develop`
gets `DISPATCH  develop <id>`; an in-scope row a verify, a develop or a design hands to `next:
queue` (the contract is wrong, or a design decision has sibling consequences to fold in, `design`
Step 4) gets `DISPATCH  queue <id>`; report its finish as `--completed queue:<id>` and `--drive`
routes on as usual. A scope row sent to `next: design` mid-run — by verify, by develop, or a design
question a develop session found — is dispatched to `design`. `--drive` reads no count and is
passed no `--bounces`, which it ignores with a NOTE. A repair handed to `waiting`, or left at `next:
queue`, is a person's; a `next: queue` row outside the scope stays an escalation.

**Whether a ticket is looping is your judgement, never a count's.** After every outcome, run
`tools/sprint-ledger.sh loops --run <run log>` and read what it says about the tickets you are about
to dispatch. Default guidance, not a ladder:

- On a `LIKELY-LOOP`, address it: re-dispatch with every listed diagnosis and the loop evidence in
  the prompt, or route the ticket to `queue` (the contract is wrong) or to `design` (the question was
  never settled), whichever the diagnoses point to. Log what you did as `loop_addressed` (Step 5).
- Escalate a likely loop that recurs after an `ADDRESSED` for that ticket, unless you can name what
  will make the next attempt differ.
- Escalate any loop whose only remaining fix is a person's: a narrowed contract, a design question
  on taste, a scope change.
- Weigh `REVIEW` (re-entries past `bounce_max`) and spend; neither is an ending by itself.

Every escalation names the ticket, the evidence lines and what was tried. **A fixed rule the person
states** — in the scope confirmation or the project's `CLAUDE.md`, e.g. "escalate any ticket past
three re-entries" — is followed: fixed rules are allowed where they earn their place, and they are
not the default.

**Before every dispatch, ask the headroom gate**: `tools/sprint-ledger.sh envelope --run <run log>
--stage <stage>`. It reads the run log's `headroom` readings (Step 4), not spend. `CONTINUE` (exit 0)
dispatches, including `headroom not visible`, which stops nothing. `WAIT … resume after <iso>` (exit
3) logs a `headroom_wait` event (`windows`, `until`), waits to that time — Monitor with an until-loop,
never a foreground sleep — asks again, and dispatches on `CONTINUE`: **a WAIT never ends the run**.
Exit 1 is an unreadable log and stops it.

**A sliced ticket is its own dispatch unit, a leg per session** (`templates/item.md`, `## Progress`).
A leg ending in `progressed` gets the next leg's `develop`; one returning `built` gets one `verify`,
whose `pass` with `next: develop` sends the next leg. A `pass` with `next: queue` (a later slice's
criteria are wrong) sends a `queue` repair, then the next leg. A started sliced ticket is finished first.

**Every outcome leaving a row `waiting` sends one notification line** — ticket, decision, and where
the brief is — never in place of the brief. Every escalation the run reports is that brief
(`templates/item.md`, `## Waiting on`): outcome, where it stands, what needs the person, two or more
options, a recommendation, what to do, and what waits if no answer comes.
**Checks sent to a person in other words than the brief's go into each ticket's `## Waiting on` as
sent, before sending**, with every step of the brief accounted for; the answer is recorded under them.
**Set the answer beside each clause of the criterion before `./reopen --resume`**, a value it asks to have
written down included, and ask for every one missing in one message: two short replies once cost two more
questions the same day.

**Before relaying a preview URL to a person, run `<plugin root>/skills/sprint/deploy-state <sha>`** on
the SHA that URL serves (0280): every preview once failed for ten hours, and the person sent to check
one found out. Its one line opens with the state:

- `READY` — relay the URL.
- `PENDING` — wait, and ask again before relaying.
- `ERROR` — relay nothing. Route the ticket that last touched the deploy config
  (`git log -1 -- <file>`) with the line quoted: open, to `develop`; closed, to a `queue` session that
  reopens it.
- `UNKNOWN` — relay the URL and say its state was not read, with the reason the line gives.

**The dispatch unit is a gate, not a row.** `--drive` prints the whole gate — the topmost takeable
row plus every other takeable row sharing its `expects:` scope or its parent slice, capped at
`gate_max_rows` rows nearest in rank (0178) — and all of it goes to **one** stage session. That is the saving the suite is built on: a stage pays for the
conventions, the project's `CLAUDE.md`, the concurrency protocol and its orientation before it
writes a line, and those are shared across tickets touching the same files. Splitting a gate across
sessions re-pays that per ticket while every test still passes.

**`develop` is followed by `verify`, and you verify nothing yourself.** A ticket left at
`next: verify, status: ready` gets a **new** process running `verify` on it, and `--drive` names
which tickets go into it. **A verify batch does not follow develop's condition, and widening it to
match is the one mistake to avoid here.** The only rows that share a verify session are the ones
this run **developed together in one gate** — because what a verify batch spends is that gate's
independence, and no startup saving amortises it the way one amortises a develop batch. Rows merely
sitting at the stage are not thereby a batch, however much scope they share. The envelope that
comes back carries one entry per ticket with its own verdict, **never one verdict spread over
several ids**.
**A stage must not self-certify** — that is the whole reason there are two stages, and a supervisor
that reads a green and closes the ticket has become the self-certification it was avoiding.
**A `close_by: develop` item is the declared exception, not that case:** its develop outcome reports
`closed` (0086). Read the item's `close_by:` before dispatching a re-verify over it — one such
re-verify cost a floor, and `./close` then refused it.

**Stay answerable while a stage runs, and by default wait on its return rather than polling.** The
user can ask what is happening, redirect the run to a specific ticket, hold it or stop it at any
point. Answer from the run log and the backlog — both are on disk and current — rather than waiting
for the cycle to end. The default is a cost rule: a turn spent asking a running stage whether it has
finished usually reports no change and costs a full floor. A single check it judges will tell it
something the stage's return will not, such as whether a stage that has run far past its usual time
is still alive, it makes itself (Step 8).

---

## Design beside other stages

**A `design` session may run beside `develop`, `verify` or `design`, and the check is one
relation: a design row's `expects:` against a develop session's files.** The rule was widened on the
user's call (2026-09-24) from develop alone. It rests on two facts. A design session writes one item
file and one `QUEUE.md` row, both under the lock and the claim scripts, so its writes are
**disjoint** from every other session's and conflict with nothing. And it is token-neutral, because a
design session is its own session either way. What can conflict is what it *reads*: a design cites,
line by line, files a running develop is editing, and its citations go stale under it. So `--drive`
enforces it: a design row naming a file a running develop session touches is stepped over with a
`NOTE`, and a develop gate naming a file a running design session names exits `6` and waits for it
rather than being stepped over, which would build rank-2 work ahead of the head. Design beside design
or verify never conflicts. Parallel develop fails the token fact, which is why `0234` S6 declines it
— `./claim` refuses a second develop holder and `--drive` waits on a running develop (exit `6`) — and
where the prose files are the product `0050` settled file scope as one session per shared file
(`CONCURRENCY.md`, *The working tree is shared too*).

**`DISPATCH  design <id>` on an in-scope row is a dispatch, not a halt.** Design is autonomous
work, so `--drive` routes it rather than escalating. Given `--scope`, a design row outside the
confirmed scope is never dispatched — `--drive` steps over it — and every in-scope design row is
dispatched before any develop gate. For an in-scope row:

1. Dispatch `/ai-building-tools:design <id>` as its own process (Step 3), log its `dispatch` event, and add the id to
   the run's design set.
2. **Wait until that row reads held** — the item's `claimed_by:` non-empty, or the session's outcome
   arrived first — with one backgrounded `until` loop, then re-call `--drive`. It steps over the held
   row and names what comes next: another design row, the develop gate, or exit `6`. Re-calling before
   the claim lands names the same row again, and acting on it starts a second session on one ticket:
   **never a second design session for an id the design-windows check lists**, open or closed.
3. **Report a design finish through `--completed design:<id>`**, like any other stage. `--drive`
   carries on to the rank walk from there — and escalates only if the row is *still* at `next:
   design`, which is a design session that changed nothing rather than a stage to re-dispatch.

**A designed ticket the confirmed scope does not name is not added to the running gate.** A related
row the person confirmed comes out of design at `develop ready` and joins the gate it was taken for.
Given `--scope`, `--drive` leaves every other row out: a develop gate admits only rows the scope
names, and a develop or verify row outside it is stepped over with a NOTE, as a design row is (0252),
so the `DISPATCH` line is dispatched as printed and never trimmed by hand. A row `--started` names is
finished whether or not the scope names it. Nothing left in scope ends the walk at the findings gate
or `COMPLETE`. Step 9 names the designed tickets.

**Retro and queue run alone: design runs never beside `retro` or `queue`**, which rewrite the skills
and scripts every other session executes, and Step 6 enforces that with this check before the tail.
Both stages still write the backlog, each under the lock; a stage finding it busy retries, since
`./claim` refuses a busy lock rather than waiting (`CONCURRENCY.md`, *Lock every write to the
backlog directory*).

```sh
# design-windows: every design session this run dispatched, open until its outcome is logged
python3 -c '
import json, sys
sys.stdout.reconfigure(newline="\n")
state = {}
for line in open(sys.argv[1], encoding="utf-8"):
    try:
        e = json.loads(line)
    except ValueError:
        continue
    if e.get("stage") != "design" or e.get("event") not in ("dispatch", "outcome"):
        continue
    for t in e.get("tickets") or []:
        tid = t.get("id") if isinstance(t, dict) else t
        if e["event"] == "dispatch":
            state.setdefault(tid, "open")
        else:
            state[tid] = "closed"
for tid in sorted(state):
    print(state[tid], tid)
' ".tickets/runs/$RUN_ID.jsonl"
```

---

## Step 3 — How a stage is dispatched

```sh
CAPTURE=".tickets/runs/$RUN_ID.$RUN_STAGE_UUID.out"
PIDFILE="${CAPTURE%.out}.pid" setsid -f sh -c 'echo $$ > "$PIDFILE"; exec "$@"' sh claude -p \
  --model "$RUN_MODEL" \
  --effort "$STAGE_EFFORT" \
  --session-id "$RUN_STAGE_UUID" \
  --json-schema "$(cat <plugin root>/skills/sprint/outcome.schema.json)" \
  --add-dir ../ai-building-conventions \
  --setting-sources user,project \
  --allowed-tools '<the tools that stage needs>' \
  --output-format stream-json --verbose \
  '/ai-building-tools:develop 0039 0086' \
  < /dev/null > "$CAPTURE" 2> "${CAPTURE%.out}.err"
sleep 1; STAGE_PID="$(cat "${CAPTURE%.out}.pid")"
```

Where the Step 1 probe fell back, drop the stream flags and the gate runs blind.

**A `design` stage gets `WebSearch` and `WebFetch` only where the person allowed them for the run**, so
ask with the proposal: without them a question that turns on an outside fact reaches the person unchecked.

**The stage is launched detached and waited on by a separate waiter, never run as the harness
background task itself**: a background task is stopped silently at the harness's 2-hour limit, and in
Traitors-and-Allies run-20261128T041347Z that killed three develop and verify stages mid-mutation-run.
**`setsid -f` forks before the launching call returns**, so the stage outlives that Bash call; the
`setsid nohup … &` form was reaped with it at ~25 s (run-20261202T013757Z). The inner `sh` writes
its own PID to the **pidfile** beside the capture and then `exec`s the CLI, so the pidfile names the
stage itself. Every later step reads the pidfile, never `$!`; record the PID as `pid` in this stage's
`dispatch` event, beside `estimate_usd` and `estimate_min`. Then wait with a re-armable waiter on that
PID, as the background task, with the heartbeat below in the same call:

```sh
until ! kill -0 "$STAGE_PID" 2>/dev/null; do sleep 30; done
```

**The waiter is not the stage.** A waiter that stops — the harness limit, the supervisor's turn
ending — leaves the stage running, and the supervisor **re-arms** a waiter on the same pidfile and
capture; the stage is never re-dispatched and never `stage_killed` for it. **No step puts a
wall-clock limit on a stage process.** A waiter stopping, or the stage reaching either estimate, is a
**checkpoint** (Step 7). **A dead PID whose capture holds no outcome is a killed stage**: Step 7's
host-kill path, logged `stage_killed`.

Every flag earns its place, and two of them are load-bearing in a way that is not obvious:

- **A model is stated on every dispatch, resolved from `opus`, because every stage is thinking
  work** — queue, design, develop, verify and retro alike. Left out, a stage runs on whatever the
  CLI defaults to: run-20260913T034946Z's stages ran on claude-sonnet-4-6, and its verify closed four
  tickets with `conventions_resolved: null`. A stage may plan on Opus and hand mechanical
  implementation to Haiku where quality holds; the supervisor never downgrades a stage's model for cost.
- **`--model "$RUN_MODEL"` is the concrete id the Step 1 probe resolved, never the alias.** The
  alias is resolved server-side, and in run-20260922T031109Z the alias moved between dispatches of one
  run: the gates ran `claude-opus-5`, the queue sweep all 42 turns `claude-opus-5-5`, and every
  per-session cost comparison assumes one model. The id lives in the run log only — no committed file
  carries one to dispatch on — so `opus` stays the single statement of which model is current.
- **`--effort "$STAGE_EFFORT"` is what `tools/sprint-ledger.sh effort --stage <stage> --config
  .tickets/config.yml` prints, read before each dispatch (0240).** Unpinned, a stage inherits the
  host's `effortLevel`, and the same sprint costs differently on two hosts with nothing recording
  why. Where it prints `inherit` the config has no `stage_effort:` block: **omit the flag**, as
  before. A refusal (a stage missing from the block, a level the CLI rejects) stops the dispatch:
  fix the config, never guess a level.
- **A `--resume` of the run passes the run's resolved id too** (Step 7), so a resumed leg cannot
  re-resolve the alias: the retro legs of run-20260922T031109Z ran 50 turns of `claude-opus-5-5`
  beside 29 of `claude-opus-5`.
- **The prompt names the stage plugin-qualified, `/ai-building-tools:<stage>`, never bare.** A
  host command of the same name takes a bare one: design 0179, dispatched bare, reached the host's own
  command and the stage escalated having done nothing (run-20260924T050130Z).
- **`--json-schema` takes inline JSON, not a path.** Passing the filename fails with *"--json-schema
  is not valid JSON"*. `"$(cat …)"` is the form that works, and it keeps FR13's actual requirement:
  the shape is declared in **one file**, supplied by the invoker, so no stage skill describes it.
- **`--session-id` is pre-assigned here, not read back afterwards.** That makes the transcript path
  a dispatch-time fact in the run log rather than something a dead supervisor has to hunt for. The
  outcome schema asks the stage for no id: it was never told one, so it composed a placeholder or a
  plausible fabrication with no transcript behind it, three times in two runs (0179).
- **`--add-dir`** reaches the conventions repo. Without it the narrow scoping below blocks the very
  files `config.yml` points the stage at, and the stage stops — correctly, and confusingly.
- **`--setting-sources`** is stated rather than inherited, so a stage's settings are a property of
  the dispatch and not of whatever shell the supervisor happened to start in.
- **`< /dev/null` is load-bearing, not tidiness.** Without it the nested CLI waits on stdin and
  then prints *"Warning: no stdin data received in 3s"* **into the stream you are parsing as
  JSON** — so a perfectly good stage reads as one that failed the schema, and Step 4 escalates on
  it. Redirect stdin on every dispatch, the probe included.
- **Capture stdout beside the run log**, as `.tickets/runs/<run-id>.<session-id>.out` — the
  stream, one JSON object per line — which must outlive the supervisor: run-20260913T222409Z captured into the supervising session's
  scratchpad, the harness withdrew that directory mid-run, and the outcome survived only because the
  file was already open. **The same holds for any dispatch helper you write** — keep it under
  `.tickets/runs/` too: run-20261101T172121Z kept one in the scratchpad, paused five days on an
  escalation, and the next dispatch exited 127 with nothing started.
- **In a run whose baseline red was waived, every stage prompt quotes it** as "baseline red at
  <sha>, not yours", with the `baseline_red` case list from `scope_confirmed`. Without it each stage
  re-separates a waived red from its own by hand, which is the cost the waiver exists to remove.
- **A dispatch after a bounce carries verify's `detail` pointer for that ticket and the failed AC
  named from it** (Step 4), so the develop is pointed at the diagnosis rather than rediscovering it.
  **It names the pointer as the spec and does not summarise the verdict**: a re-develop prompt that
  restated a FAIL listing four gaps as "two AC11 clauses have no guard" built two of them.
- **Every stage prompt points at where a fact is recorded and restates none of it.** The bounce
  rule above is one case of a general failure, seen five times in one using project's run
  (2026-12-20 – 21): a person's device reply that answered one clause of four relayed as "observed
  AC<n> passing", twice; a baseline "green at HEAD" naming a SHA ~217 commits old; a release stage
  ("hand it to `develop`") the design skill had to overrule for a sibling consequence; a split
  route ("hand off for `queue` to split it") the design skill forbids on an outcome; a "record it as
  a recommendation" path the design skill does not have. So a person's observation is quoted from
  the item section that records it, clause by clause against the AC's outcomes, or not at all; a
  SHA is read with `git rev-parse HEAD` at dispatch; and the release stage, a split or any other
  route the stage's own skill decides is left to that skill, never offered. A stage that trusts the
  prompt over the item closes on a report nobody gave.
  A bounce's `queue` prompt carries the same two, names the work as a re-specify of `<id>` that
  repairs the failed criteria and returns the row to `develop`. Where only a narrowing would make them
  meetable, it says the session writes that narrowing if the person has already made it explicitly
  and dated it in the item (an answered `## Waiting on` or a *Notes & decisions* line), and
  otherwise writes no criteria and hands off: `status: waiting`, `next: queue`, `## Waiting on`
  naming the AC and the narrowing to choose, the same sentence in its outcome's `escalation` (`queue`
  Step 1, *Re-specify*).
- **The stage prompt names the write rule and the path form.** A refused backlog write follows
  `references/CONCURRENCY.md`, *When a backlog write is refused* — split a compound call first,
  `python3` on the legacy path, never leave the lock held, quote the exact refused commands — and
  the stage says so in its stdout, since a refusal nobody explains reads later as a broken stage.
  The refusal is the harness's protected `.claude` path segment, so **no permission setting
  substitutes for it** — three dispatched probes on 2026-09-17: a `Write(<backlog>/**)` allow rule
  is rejected as a shape, on the ground that only `Edit(path)` rules are matched against files; an
  `Edit(<backlog>/**)` rule parses and the write is still refused, and `--permission-mode
  acceptEdits` is refused identically. Nor does the *supervisor* leaving auto mode reach the stage:
  `claude -p` runs as its own process with no channel to anyone's terminal. By default it does not
  re-probe these, since the three results are recorded and a re-probe spends a dispatch relearning
  them; the fix is `./migrate` (*Where the backlog lives*). When something those probes rested on has
  changed, such as a new CLI version, one re-probe is its own call, and it parks what it finds
  (Step 9).
  And evidence carries repo-relative paths — a verify asked to "report the path in
  conventions_resolved" copied the absolute path into three items' public QA evidence.

**Keep `.active/` fresh for the whole wait, not only before it.** Step 1's staleness check reads the
timestamp in `.active/held-by` against `lock_stale_seconds` (900 s), and `config.yml` itself puts that
age *under* a stage's runtime — a `queue` stage took 860 s — so one write before the call hands a
live run to a second supervisor. Run the waiter inside the same Bash call as this heartbeat, and
re-arm both together:

```sh
beat() {
  while kill -0 "$$" 2>/dev/null; do
    printf '%s %s\n' "$RUN_ID" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" > .tickets/runs/.active/held-by
    sleep 60
  done
}
beat & BEAT=$!
# ... the waiter on the stage dispatch above ($STAGE_PID), in this same Bash call ...
pkill -P "$BEAT"; kill "$BEAT"
```

Sixty seconds fits fifteen times inside the stale age, so no single wait the skill permits reads as
stale. `kill -0 "$$"` is a check inside one call, not a recorded pid: if the dispatching shell dies
the loop stops, and a dead supervisor's marker ages out as it should. The `pkill -P` comes first
because killing the loop alone orphans the `sleep` it is blocked on (0234, was 0170).

**`--bare` is disqualifying and appears nowhere.** It skips CLAUDE.md auto-discovery, which means
**no conventions** — and a stage that builds without them passes every test in `tests/`, because
nothing greps a subprocess's loaded context. It also forces API-key auth, putting a secret in an
unattended loop's environment on a separate billing path.

**No stage has a hard ceiling on its duration or its spend** (the person, 2026-12-03 and
2026-12-10, 0266). `--max-budget-usd` kills rather than pauses, and a kill mid-work leaves a held
claim, a dirty tree and possibly a taken lock — the very problems a limit was meant to catch. So each
stage carries two **estimates**: spend, `stage_budget_usd`, and time, `stage_time_estimate_min`,
each plus its `per_extra_ticket` figure per ticket beyond the first in a gate. Reaching one is a
checkpoint at which the supervisor judges (Step 7), never a kill. Size them against this repo's
observed per-session figures, never a guess at how small the work is: an estimate under the startup
floor is crossed at every stage's first turn. The supervisor **may set a larger estimate for a
dispatch** — a larger gate, a re-dispatch after a bounce — **and may add sessions the proposal did not
forecast** (a design, a queue repair, another develop) when the confirmed outcome needs them, logging
each before that dispatch with its reason and naming it in the next report. The sprint as a whole has
no budget or deadline either (Step 2).

**Authority is the narrowest that works, and it does not outlive the process.**
`--dangerously-skip-permissions` appears nowhere. Each stage gets the tools it needs, granted per
dispatch. An unattended loop is standing authority to run commands, commit, and
replace the tooling it is running on; it acquires none of that beyond the cycle it is in.

---

## Step 4 — Read the outcome, and nothing else

The outcome is one JSON object satisfying `skills/sprint/outcome.schema.json`, or the stage
failed. That object is **all you read**: not the transcript, not the skill file, not any other
output of that process. **Read it as `tools/sprint-ledger.sh outcome --stream <capture>`'s line** —
the stream's last `result` line's `structured_output` — and validate that; a blind run validates the
last stdout line that opens `{`. Never parse the whole capture: the CLI prints its own warnings into
it, and one — *"Warning: this sign-in ends between …"* — `< /dev/null` cannot prevent; a
whole-stream `json.loads` read a schema-valid stage as failed in run-20261101T172121Z. The stream's
other lines are read only by `reading`, never as the stage's report: **after every stage, append
`reading --stream <capture> --stage <stage> --session <id>`'s `headroom` line to the run log beside
its `outcome`** — that stage's *after* and the next one's *before*, from which `envelope` learns
what each stage costs. That warning also predicts every later dispatch failing, so relay it to the
person. A CLI line is not the stage's prose; the rule below against parsing prose still holds. The envelope carries the stage, the session id, the commits, the cost, the
findings-parked count, which conventions resolved, and an escalation or null; the array carries one
entry per ticket, each with its id, verdict, resulting `next:` and `status:`, and a pointer to where
its detail landed.

**It is an array because a gate is several tickets.** Three tickets with three different verdicts
is the ordinary case, and all three route independently.

**Push the work branch once per finished build or verify and once at the run's end, where
`git-conventions.md` *Pushing* grades that push as sync**: the project's Environments block says the
branch deploys nothing, and no one else works from it. A claim, a hand-off or a finding alone waits for
the next one, whatever a Stop hook asks, and a commit about to be merged and pushed goes up once, not
twice. Hosts count pushes and cut off a project that makes too many (`infrastructure-conventions.md`,
*Hosted Services Have Limits*): 87 in a day cost one every deployment for 24 hours. A branch that
can deploy, that others work from, or that no Environments row grades is gated: push nothing,
escalate once per run naming the branch and its unpushed count, and keep dispatching.

**A stage that will not produce the shape fails loudly.** Record an escalation, start nothing
further, and stop. Do not parse prose, infer a verdict from an exit code, or proceed on a partial
object — an inferred verdict is indistinguishable from a real one afterwards, and it is the one
failure that corrupts the backlog rather than merely halting.

**Nor does a background wrapper's exit fail a stage.** In run-20260913T222409Z a detached dispatch
reported exit -1 (its message: process exited while detached) after the supervisor's environment changed,
while the stage completed and wrote a valid outcome. The captured outcome and the commits are the
evidence; the wrapper's exit is the supervisor's plumbing, not the stage's result.

**An outcome can be stale.** A stage that ends its turn to wait on background work is forced to
answer early and may keep working: 0180's verify returned `blocked` and then closed the ticket.
`--drive` reads the rows, so routing survives it; the report does not. Where a ticket's `next:` or
`status:` in the outcome disagrees with its row, the row wins and the report names both.

**`release_conditions` stops nothing**: copy each onto the release checklist and keep dispatching.

**`conventions_resolved: null` is an escalation, not a pass.** The project makes conventions
mandatory; a stage that resolved none built against no standard.

**A malformed outcome, or one returning `conventions_resolved: null`, having reported tickets as
`closed`, `pass` or `next: done`, is an escalation that names those ids as closed on an untrusted
pass and due for re-verification.** The closes are already committed inside the stage session — the supervisor reads
the outcome afterwards, so it can detect this and never prevent it, and a closed ticket has no path
back to verify on its own. Four were closed that way and a person reopened them by hand; naming the
ids is what makes that possible without re-reading the run.

**The detail pointer is the guarantee that the trim moved the detail rather than deleting it.**
Everything the stage worked out — the diagnosis behind a bounce, the red that turned out to be
another session's, the mechanism that surprised it, and a verify pass's per-AC evidence table — is
on disk in the item file, `FINDINGS.md`, or the run log, and the pointer says which. **Nothing about
this run is learnable from anywhere else**, because the stage narrative you would otherwise have
read is exactly what was trimmed. Surface it: a cycle's report carries the findings-parked count,
and a pointer worth opening gets named.

**Open the `detail` pointer of every `fail` before presenting it to a person or re-dispatching the
ticket**, and name the failed AC from it; both go into the bounce's prompt (Step 3). The outcome carries no fail reason, and `escalation` may hold a separate open question: in
run-20261004T232135Z it was relayed as the cause of 0041's fail, the person decided on it, and the
real cause, AC1, was only in the item's Notes.

---

## Step 5 — The run log

**One JSON line per event, appended as it happens, under `.tickets/runs/<run-id>.jsonl`.**
The confirmed scope as one `scope_confirmed` event, then every stage started, every outcome, every
gate decision and every escalation, each with a UTC timestamp and the run id. A design `dispatch`
and its `outcome` carry `stage` and its ticket id in `tickets`, which is what the ledger pairs a
design window by.
**The `outcome` event's `session_id` is the dispatched UUID, written by the supervisor, never read from the stage's stdout.**
It is copied from the `dispatch` event the outcome answers, because the stage returns no id; the
ledger drops an outcome event without one. The supervising conversation is what dies; a decision
that reached only the transcript is unrecoverable.

**`scope_confirmed` also carries `supervisor_session`, the supervising process's own
`CLAUDE_CODE_SESSION_ID`** — read it in the same Bash call that writes the event. Step 9's bound is
computed over that one session's transcript, and with no id in the log it has nothing to narrow by:
`--run` then spanned the whole transcript directory and reported **4,249 turns for a single run**,
which is not a wide figure but a different quantity wearing the run's name. The id belongs in the
log rather than in a flag on the harvest, because the log is where every other session id is already
pinned, and a bound that depends on someone remembering a flag goes back to spanning the directory
the first time they forget.

**`scope_confirmed` also carries `model`, the id Step 1 resolved, and every `dispatch` event carries the `model` it passed**, and the `effort` it passed: the level, or `inherit` where the flag was omitted (0240). `record`'s window table reads it as its `Effort` column.
A captured stdout carries no model, so without these a session's model is recoverable only by
re-reading its transcript, and a cost comparison cannot tell whether two sessions ran on one model.
The read, which fails on a dispatch that carries none rather than reporting one model:

```sh
# model-per-session
python3 - "$RUN_LOG" <<'PY'
import json, sys
sys.stdout.reconfigure(newline="\n")
missing = []
for line in open(sys.argv[1], encoding="utf-8"):
    event = json.loads(line)
    if event.get("event") != "dispatch":
        continue
    if not event.get("model"):
        missing.append(str(event.get("session_id")))
        continue
    print(event.get("session_id"), event.get("stage"), event["model"])
if missing:
    sys.exit("dispatch events with no model: " + ", ".join(missing))
PY
```

**A run supervised from a conversation that already drove an earlier run says so.** Its
`scope_confirmed` event carries `supervisor_context`, naming that earlier run id or `fresh`: the
supervisor's floor, growth and turns then include the earlier run and everything discussed since,
and are not comparable with a fresh run's. Stage sessions are new processes either way, and their
figures stay comparable.

**The log is provenance. It is not state, and this is the point of it.** A resuming supervisor —
after a crash or after the planned ending — derives what to do next from `./next --drive` and
`./next --findings` alone. The backlog *is* the state. Delete the log between two sessions and the
next action does not change at all; what is lost is the record, not the position.

**`runs/` is machine-local and never committed — logs, captures and hand-written files alike — and `LEDGER.md` is the committed record.**
Nothing under it is ever screened for publication, because nothing under it is published: the captures are unfiltered stage output.

**`.tickets/LEDGER.md` is the opposite, and the two are not interchangeable.** The log is
per-run, uncommitted and deletable; the ledger is one committed row per sprint pairing what the run
was estimated to cost with what it did, and deleting it sends every future estimate back to being a
guess. `tools/sprint-ledger.sh` derives the ledger's actuals **from this log** — elapsed time from the
first and last event timestamps, active time as elapsed less each `limit_hit` to `resumed` wait (an
unmatched `limit_hit` runs to the last event), interruptions as the count of `limit_hit`, and the session-id set the harvest is pinned to from the dispatch
events — which is why the log's timestamps and `session_id` fields are load-bearing beyond this run
even though the file itself is not.

**Three events carry a `tickets` array of ids, because `loops` reads them.** `loop_addressed`
names one ticket and carries `signal` (the line's prefix, e.g. `LIKELY-LOOP`), `action` (one word,
e.g. `redispatch`, `queue`, `design`) and `reason`; write it whenever you act on a signal.
`escalation_answered` records a person's answer and `scope_amended` a change to the confirmed scope;
either one naming a ticket counts as its progress.

**It is read for exactly three things**: what already escalated, what the run has spent, and
`--drive`'s completed-outcome input, which needs to know a stage finished in between. What already
completed, never what to do next. `loops` reads that same record of what completed; its signals
inform your judgement and place nothing, so deleting the log still moves no ticket.

**One fact crosses runs, and it is named here because it is the exception.** `findings_max_sprints`
counts `sprint_ended` events across the whole of `runs/`, so the *history* of completed runs is an
input to the findings gate (`./next`, `sprints_since`) — counted in completed sprints on this machine,
since `runs/` is never committed: a fresh clone starts at zero completed sprints, so its age half fires later, never earlier. Everything above still holds for the
supervisor: it reads no log to place itself, and deleting the history moves no ticket. What deleting
it does move is the age half of the findings gate, which resets — the count half is untouched, and
the direction of the error is a tail that fires later rather than one that fires on nothing. By
default the supervisor keeps this fact nowhere else: a counter in `config.yml` beside `next_id`
would be a backlog write on every sprint, which Step 8 leaves to stages.

**A supervisor killed mid-cycle leaves a backlog a hand-driven session can pick up**, and that
falls out of holding no row: `./next` offers a takeable row, `./next --drift` exits zero, and any
claim belongs to a stage process that made it and is responsible for releasing it. If a killed
stage did leave a claim behind, that is a dead session to report — `CONCURRENCY.md`, *Claim
tokens* — never a row to take over.

---

## Step 6 — The findings gate, and the end of the run

**The gate defers the tail to the end of confirmed scope, and fires once per run.** A crossed limit
does not stop dispatch while any `--scope` ticket is still dispatchable: the run finishes the work it
confirmed, and `--drive` prints one `NOTE` saying the gate crossed and is deferred. The user's rule
is that retro and queue run at the very end of the working session whatever the count says. Once no
scope ticket is left, exit `5` decides ahead of any further dispatch — dispatch the tail then, and
log the crossing as one line naming which limit crossed.

**Two limits, whichever comes first.** The count against `findings_threshold`, and the oldest
unswept entry's age in **completed sprints** against `findings_max_sprints`. The second is not
redundant: a project parking two findings a sprint never reaches a threshold of eight, so without
it that buffer is never swept and the lessons in it are never landed. `./next --findings` reports
both and `--drive` spends exit `5` on either, saying which.

**A `waiting` row does not end a run that has other work.** Given `--scope`, `--drive` steps over an
in-scope `waiting` row with a `NOTE` while other in-scope work is takeable, exiting `4` only when none
is; an out-of-scope `waiting` or `next: queue` row is stepped over with a `NOTE`, as an out-of-scope
design row is, so it never masks exit `5` (`templates/next`).

**An uncrossed gate dispatches neither tail stage, and the findings carry forward untouched** to be
swept by a later sprint alongside its own. A sprint that parks nothing ends with no tail at all: the
tail is roughly USD 6.75 — `retro` plus `queue` at `MEASUREMENT.md`'s per-session means, which is
a cache of that file and is recomputed from it rather than quoted — against a one-ticket sprint that
may itself cost less, and an unconditional one spends that on a buffer with nothing in it. **Mark nothing on the way past** — an
entry the sprint did not process is not the sprint's to disposition, and a marked one makes the next
gate read low.

**The full gate runs once, at the end of confirmed scope** (0275). When `config.yml` sets
`commands.full_gate` and the run closed at least one ticket, dispatch exactly one ticketless `verify`
— `/ai-building-tools:verify full-gate <sha>`, the work branch's head SHA — after the last scope
ticket and before the tail, or before stopping when no tail is due. Never one per ticket, and none
with the key absent or nothing closed. **The key absent is never a silent skip**: the checklist's
first line reads `full gate: not run — commands.full_gate absent from config.yml`, outstanding, and
the push to `main` blocked on it. `config.yml` is project-owned, so `queue` Step 0's re-sync never
adds the key, and a run that skipped it without a word reached RUN COMPLETE and handed the person a
suite the project already required (a using project, 2026-12-19). It runs the gate once in a worktree at that SHA and returns
`stage: verify` with an empty `tickets` array. **A red reopens nothing**: each ticket closed on its
own evidence at its own level, which no later run discharges (verify Step 2). Write the red as an
escalation naming the SHA and the failing specs; the release checklist marks the push to `main`
outstanding and blocked on it. A green is a done line on that checklist, with its SHA and tallies
from the outcome's `gate`; no `gate` means no proof it ran, so escalate.

**The tail is `retro`, and then `queue`.** Dispatching only the retro is the asymmetry `0060` opens
on, arriving as a dispatch: `retro` is the terminal sweeper for the *lesson* half and only a `queue`
sweep can take the *work* half, so a tail of one leaves the buffer holding what it came to clear.
**Each runs with no other stage session running**, and a design session is one: dispatch no design
after the gate crosses, and run the design-windows check (the *Design beside other stages* section) before each
tail stage, waiting while it prints any `open` line. Including each other — both rewrite the skills
and the backlog scripts every other session is executing, and a stage that resolved its instructions
before the rewrite is running a version nothing else in the repo agrees with. **Skip the `queue` half,
and report it, when every entry left is marked `[for <repo>]` and holds `**Exact change`.**

**Once per run, and a completed retro does not re-arm it.** `retro`'s own closing step parks what
surprised *it*, so a supervisor that re-derives statelessly afterwards can read a count and
dispatch again, which parks more. The run is over at the tail either way; evaluating the gate once
is what makes that true in the unplanned case too. **This covers the whole tail**, not the retro
alone: re-reading the count between the retro and the queue sweep asks the same question a second
time and gets the retro's own parkings for an answer.

**Scale the tail estimates before dispatch.** `stage_budget_usd` and `stage_time_estimate_min` carry
base estimates for `retro` and `queue`, sized for a typical buffer; one grown far past
`findings_threshold` holds more entries per sweep. Scale both by `config.yml`'s `TAIL SCALING` rule —
spend shown, and time the same way from `stage_time_estimate_min`:

```sh
findings="$(./next --findings | sed -n '1s/^FINDINGS *\([0-9]*\).*/\1/p')"   # the count, not the whole line
threshold="$(sed -n 's/^findings_threshold: *//p' .tickets/config.yml)"
retro_base="$(grep -A30 'stage_budget_usd:' .tickets/config.yml | grep -E '^\s+retro:' | sed 's/.*retro: *//' | cut -d'#' -f1 | tr -d ' \t')"
queue_base="$(grep -A30 'stage_budget_usd:' .tickets/config.yml | grep -E '^\s+queue:' | sed 's/.*queue: *//' | cut -d'#' -f1 | tr -d ' \t')"
retro_usd="$(tools/sprint-ledger.sh tail-cap --findings "$findings" --threshold "$threshold" --base-cap "$retro_base")"
queue_usd="$(tools/sprint-ledger.sh tail-cap --findings "$findings" --threshold "$threshold" --base-cap "$queue_base")"
```

Record each on its tail stage's `dispatch` event; Step 7 judges at them.

**Score the estimate before the run ends, in the same turn as the ending event.** One call:

```sh
tools/sprint-ledger.sh record --ledger .tickets/LEDGER.md \
  --run .tickets/runs/<run-id>.jsonl --transcripts <transcript-dir> \
  --measurement MEASUREMENT.md --config .tickets/config.yml \
  --estimate-tickets <n> --estimate-active <n|no-prior> --estimate-elapsed <n|no-prior> \
  --estimate-interruptions <n|no-prior> \
  --estimate-tokens <n> --estimate-usd <n> --estimate-source '<the source line>'
```

The `--estimate-*` values are the ones the proposal printed and nothing else; re-deriving them here
scores the estimate against itself. Where the run kept no estimate (resumed or hand-scoped, so
there is no proposal to read), pass `--no-estimate '<reason>'` in place of every `--estimate-*`
flag: the actuals are recorded, each estimate reading `absent` with the reason as its source (0260).
**`record` replaces its own block** — the one headed with this
run id — and appends only when there is none, so the latest call wins: call it at any halt you see
coming, a `limit_hit` wait included, and always at the terminal end. It writes one block pairing all six figures, the develop
gate's observed cost against `config.yml`'s linear prediction for that ticket count, verify cost per
ticket for each session batched or unbatched, and what the run parked. **Commit it** — uncommitted
it is one `git stash` from gone, and a sprint that is not recorded is a sprint the next estimate
cannot learn from. This is the only moment the attribution exists: aggregate spend is recoverable
from the transcripts later, which run it belonged to is not.

**Write the run's ending as a `sprint_ended` event** (Step 5) at its terminal end, carrying
`reason`: `completed`, `stopped` (an escalation or a person), or `superseded` (written by the run
that took over its stale marker, Step 1, with `by` naming that run). It is written never at a suspension: a run
interrupted and resumed under its own id is one sprint. That event is what `findings_max_sprints`
counts — a completed sprint is a run log carrying one, never a run log file, because a supervisor
killed mid-run offered the buffer no opportunity to be swept. Unwritten, this run does not count
and the age limit silently measures one sprint short.

**The run ends at the tail, and the release chain is handed over as a checklist.** See the retro's
and the queue sweep's edits committed, then stop. **No gated push, no version bump, no install, no restart, and no further
stage** — report every remaining step of the chain `retro`'s durability step names, each marked
done or outstanding, so no step can go silently missing. Where the full gate ran, its line comes
first: green with its SHA, or red and the push to `main` blocked on it. **Derive the rest from the
run's diff as well as from its escalations**: a change that ships by its own step and not by the
push — a schema migration, above all — is a line of its own, done or outstanding per environment. A
run that added a migration listed only what stages escalated, and the preview then showed every
screen the new schema's "being updated" banner (a using project, 2026-12-16). A chain reported as a sentence is a chain
with a step missing; the installed copy diverging from source at the same version number is exactly
what a prose summary hides.

**An unattended retro cannot answer its own "propose, then wait".** That gate exists so a rejected
finding costs nothing to have proposed, and it is right when a person is driving. Dispatched here,
**the retro proceeds on its own recommendation and reports what it chose**, and every choice it
made goes into the checklist as an outstanding item for review. Do not silently accept them on the
user's behalf.

**Development resumes as a new run, started by a person.** There is no automatic resumption across
a release.

---

## Step 7 — A held lock, a stage checkpoint, and a dead stage

**A checkpoint is a judgement, read from the capture and the pidfile** (0266). One comes when a
waiter stops, when a stage's time since its `dispatch` passes its time estimate, or when
`tools/sprint-ledger.sh spend <capture> --estimate <usd>`, read at each check, prints `crossed=yes`.
Read that line and whether the pidfile's PID is alive, then one of two outcomes:

- **Extend** — the stage is working: events advancing, new tool calls or test output, `quiet_s`
  short. Set a new estimate for whichever was reached and re-arm the waiter.
- **Diagnose and act** — it is not. **Stalled** is `quiet_s` past a quiet period of **10 minutes with
  `open_tool=-`**. Quiet with a tool open is a long call — an e2e or mutation run sits inside one Bash
  call — judged by whether that call's child processes are alive under the pidfile's PID
  (`pgrep -P`), never by the quiet time alone: none alive is a **hung process**. A **dead PID with no
  outcome**, or **spend climbing with no progress** — the same failing call repeated, a loop — is the
  same branch. Act: **resume** the session with the diagnosis (`--resume`, below; end a hung PID
  first), **re-route** the ticket, or **end the stage** and take the dead-stage path below.

`crossed=unknown` — no completed capture yet for that model — is logged as the checkpoint's reason,
and the judgement rests on events and time alone. **Every checkpoint writes one `checkpoint` event
before the action it records**: `stage`, `ids`, `session_id`, `estimate` (`time`, `spend` or
`waiter`), `from` and `to` on extend or `action` on act, and `reason`, named in the next report.

A held lock and a dead stage strand the whole repository rather than one ticket, and neither is
anything `./next --drift` can see.

**The supervisor never breaks a lock** — breaking one deletes work (Step 8): every `claim` and
`close` in the repo waits behind a broken one, including sessions this run knows nothing about, and
the tempting answer is a driver stealing a lock from a stage that is still working. It takes the
lock only for a backlog write of its own (Step 8), through the script that takes it. Age it from
the **directory**, never from `held-by`: `claim` writes no timestamp there where `close` and
`handoff` both do, so the commonest holder is the one a timestamp read cannot see.

```sh
LOCK=.tickets/.lock
[ -d "$LOCK" ] || exit 0
stale=$(sed -n 's/^lock_stale_seconds: *//p' .tickets/config.yml)
mtime=$(stat -c %Y "$LOCK" 2>/dev/null || stat -f %m "$LOCK")
age=$(( $(date -u +%s) - mtime ))
[ "$age" -gt "$stale" ] && echo "aged $age" || echo "fresh $age"
```

**Fresh** — it **waits rather than escalating**. A lock in use is the normal case and is held for
seconds. **Aged** — it escalates, naming the age and the ticket `held-by` records, joined through
the **run log** to the stage process that should have held it, and **dispatches nothing**.

**A stage stopped by an account session limit is a pause, not a recovery** — the reactive fallback
behind Step 2's headroom gate, and what still catches a limit where the gate could not see headroom
(API-key auth, a host that emits no `rate_limit_event`) or a stage ran over its expected cost. Its stdout reads
*"You've hit your session limit · resets <time>"* where the outcome should be, and it leaves the
claim, the dirty tree and possibly the lock exactly as a dead stage does. The difference is that here
the work is local and unpushed and no other session starts while one waits, so the same session
picks it back up. Log a `limit_hit` event carrying the reset time the message names, wait for the
reset or for the person to say tokens are back, then log `resumed` and dispatch
`claude -p --resume <session-id>` with the same schema, flags, `--model "$RUN_MODEL"` and the `--effort` that session's `dispatch` event recorded (none where it reads `inherit`), its spend estimate what that session
has left. **The resume prompt names what to check, never what is held:** a session limited before
its claim left no claim and a clean tree, so the prompt asks it to read the row's `claimed_by:` and
`git status` first. Every resume re-pays the session's context floor — a cost of being interrupted, not of
scope — so the estimate excludes it: `tools/harvest-usage.sh <transcript-dir> --legs <session-id> --run
<run-log> --stage-cap <estimate>` prints its `CAP`, the stage estimate less the spend net of `repaid` (each
resumed leg's first priced turn) plus `repay_next` (the largest first turn so far), and the
`resumed` event carries `cap`, `repaid` and `repay_next`. Where that
harvest shows the session wholly or partly unpriced, nothing is subtracted: resume at the full stage estimate
and log `resumed` with `cap_basis: "unpriced"`, because a guessed allowance is a figure nobody
measured. The resumed
outcome's `cost_usd` covers only the resumed leg, so the harvest and never the outcome is that
session's cost. A resume that returns no valid outcome is Step 4's failure, and a stop that names no
session limit is the dead-stage case below.

**A host kill recovers the same way when it left a clean tree and a held claim.** In
run-20260913T222409Z the host killed a background verify for low memory, and `--resume` on that
session finished it with a valid PASS. The notice is the waiter finding the PID dead with no outcome
in its capture (Step 3), so check the tree and the claim before choosing: clean and held is this case, logged as
`stage_killed` then `resumed`; dirty is the case below. It recurs while memory stays tight, so
dispatch one stage at a time until it does not.

**A dead stage with a dirty tree is worse than a killed supervisor**, whose tree is at least clean:
the claim is held, the tree is dirty and the lock may be taken. The session that holds them is the
one that can finish them, so it is **resumed with the diagnosis** — its own claim and tree, no work
taken over. Where it cannot be resumed, or a resume dies the same way, the run escalates naming **the
claim token**, **the dirty paths** and **the lock state**, so nothing needed to recover it lives only
in the dead stage's transcript, logged before it reaches the user, and dispatches nothing that touches
them. Releasing that claim, cleaning that tree and removing that lock are a human's (Step 8).

**The default spend estimate is `stage_budget_usd` in `config.yml`, derived from `cost_tracking:`
history and recorded with the derivation beside it**, never rounded later; a larger one for a
dispatch is logged (Step 3), never chosen silently.

---

## Step 8 — What it hands off, and what it never does

**The supervisor is an autonomous agent working within parameters, not a rulebook that forbids it
from making changes** (the person, 2026-11-30): effective first, efficient second. Its defaults
exist for one reason, which is cost: every action it takes enlarges the context it re-sends on every
later turn, so by default it hands work to a stage session. That is a judgement, not a ban. **A change
small enough to make in one call, or one made at the end of a sprint when no more turns are expected,
it makes itself; a change that is large, or would bloat its context, goes to a stage.**

**Only a harmful action is hard**, because its cost is not context:

- **It never bumps a version, installs, restarts, or makes a gated push** without the user approving
  that specific action in that session. "Ship it" earlier in the session is not that approval,
  however clearly the loop was asked to keep moving. Which push is gated is `git-conventions.md`
  *Pushing*'s call, never this skill's: a deploying branch, a shared one, and one no Environments
  row grades. A push it grades as sync is Step 4's, and needs no approval.
- **It never deletes work**, its own or another session's: it never breaks a lock (Step 7), takes
  over another session's claim (Step 5), discards uncommitted changes in the shared tree, or removes
  a working tree it did not create.

**Its defaults, each with the reason behind it:**

- **Stage sessions claim and release their own rows; the supervisor holds none and mints no claim
  token** — `CONCURRENCY.md`, *Claim tokens*. A row it held would be one no stage could take: the
  scope reservation *The working tree is shared too* forbids, and every `in-progress` row during a run
  should correspond to a stage process that is actually running.
- **It escalates a design question or a narrowed contract rather than answering it, and by default
  dispatches `queue` rather than writing a ticket.** It escalates only
  what needs a person's judgment — narrowing the outcome, a release action, a loop it cannot address
  (Step 2), a dead stage it cannot resume — and routes every stage the confirmed outcome needs itself, because an
  unattended run stalls on every question until the person checks in and the goal is the confirmed
  outcome, not the least spend (Step 2). A `waiting` row with nothing else in scope takeable, a
  `next: queue` row no in-scope bounce or design hand-off sent there, a repair that would narrow the outcome, a stale FR
  and a split of an outcome, of an out-of-scope ticket, or one `--split` refused are escalations: name what must be decided and stop.
  An in-scope child's `split requested:` hand-off is not: `--drive` dispatches it as the `queue` re-entry, `queue` runs
  `./capture --split`, and the pieces join the run through the confirmed epic's scope expansion (0256). An in-scope design row is answered by the `design`
  session it dispatches, never by the supervisor; on taste, architecture or security that session
  prepares a brief and leaves the row `waiting`, never deciding (`design` Step 3). Queuing work
  outside the confirmed scope is an escalation; designing or re-specifying an in-scope ticket is routed.
  There are two cases where a ticket is written without that escalation. The proposal's repair first: the person choosing it
  has answered that escalation, so the `queue` session minting the repair row is dispatched. And a
  bounce's contract repair (Step 2), which the person answered in advance by confirming the scope.
  A repair is not narrowing: it corrects a contradictory, unmeetable or drifted statement of an
  outcome the ticket keeps; where repair ends and narrowing starts is `queue`'s *Re-specify*.
- **It runs one stage session at a time, except a design session beside a develop, verify or design session**
  (the *Design beside other stages* section). Otherwise the loop is sequential by decision (`0234` S6),
  which the scripts enforce for develop — `./claim` refuses a second holder, `--drive` waits — and what
  it parallelises is *tickets*, through the gate.
- **It drives one backlog**: its run log, ledger and findings gate are per backlog.
- **Backlog writes go to a stage by default, and parking findings is always its own** — entries in
  `FINDINGS.md` for what this run learned about its own tooling (Step 9). A small write it makes
  itself — the person's example is removing a one-line config key after the tail, when no further
  turns are expected — under the lock (`CONCURRENCY.md`, *Lock every write to the backlog
  directory*) and committed by pathspec; a write that is large, or that a stage owns by its rules,
  is dispatched.

**When it is unsure whether a change is its own to make**, it does the sprint's work and parks a
finding asking the person after the sprint (`./park`, Step 9), so the toolkit is refined with them
rather than the run stalling on the question.

---

## Step 9 — Report

What belongs on the screen and what belongs on disk is `references/REPORTING.md` at the plugin
root. Three things it cannot say, because they are specific to a run rather than to a stage:

- **The cost per closed ticket, with your own spend in the numerator.** Not total spend, which a
  longer run always wins. This repo's observed figures, across all stages and then counting only
  develop and verify, are **USD 5.71** and **USD 4.23** — but recompute both from `MEASUREMENT.md`
  rather than quoting these, because a quoted figure is a cache of another file and this
  particular pair has gone stale once already. The denominator moves every time a ticket closes.
  **The supervisor attributes to no ticket's `cost_tracking:`**, so a figure summed from the stage
  outcomes alone omits the one cost this skill adds and reports a win that is partly unmeasured
  overhead.
- **The bound, as three figures rather than a ratio.** `tools/harvest-usage.sh <transcript-dir>
  --run .tickets/runs/<run-id>.jsonl` prints the per-turn **floor**, the per-cycle
  **growth** as an absolute number, and **turns per cycle** against the budget in the section
  above. A ratio of supervisor to stage spend cannot go red — a longer run improves it while the
  supervisor gets steadily worse — which is why none of the three is one. All three land in the
  run log. **The bound is computed over the `supervisor_session` the log names** (Step 5), so no
  flag is needed here; where the log names none it prints `no supervisor session named` and reports
  no bound at all, and an explicit `--session <prefix>` still overrides it for a log written before
  that field existed.
- **What the run learned.** Every cycle's findings-parked count, and the pointers worth opening.
  This is the only signal left that the run is learning anything.
- **What the run designed.** Every ticket a design session this run moved to `next: develop`, named
  as available for the next sprint rather than as work this one did.

**Every ticket the report names is a link**, in this report and every escalation or proposal before
it: the item's path from the repo root, with `:<line>` of the AC where an AC is named —
`.tickets/items/0032-stop-the-monte-carlo-odds-tests-timing-out.md:57` for 0032 AC2 — which
the terminal opens on a click. A bare id sends the person searching for the file to read the
criterion the report is asking them to judge (the user's request, 2026-10-10). The supervisor's
status and notification lines name tickets the same way, and every other repo file it mentions too.

**The supervisor parks findings about its own tooling with `./park`, before the hand-off
line.** Every other stage parks what surprised it; this run is no different. An escalation about
the supervisor's own behaviour (a misconfigured dispatch flag, a schema rejection, a probe that
never came back) names a defect worth investigating, and that defect is lost when the conversation
ends unless it is parked here. Route it by subject per `references/CONVENTIONS.md`, *Routing a finding to the repo it is about*:
a finding about the supervisor, its scripts or this skill is about the tools repo, so it goes to
the `FINDINGS.md` of the checkout `tools.path` resolves to, never this project's buffer unless the
two are the same repo: `./park "<entry>" --repo <that checkout>`, which takes its lock and commits
the append in one call (`CONCURRENCY.md`, *Lock every write to the backlog directory*), so the next
stage dispatched onto the tree never inherits a dirty buffer it did not write. **The one exception is
that section's fallback**: where that checkout does not resolve, is not writable, or is behind its
upstream so that `./park --repo` refuses, park in this project's buffer with the entry prefixed
`[for <repo>]`, and a later retro forwards it. After a park in that checkout, run that
checkout's privacy guard where it ships one, as `queue` Step 7 says. Do not park findings discovered and already recorded by a stage session
this run dispatched: those belong to the stage, and duplicating them inflates the next gate.

**End on the hand-off line, the very last thing printed:**

```
- — <VERDICT> — next: <command>
```

The ID slot is a dash: this session holds no row, so there is no ticket to hand off, and the
`next` slot names the command a person runs rather than a stage.

Example: `- — RUN COMPLETE — next: restart, then /sprint` — the queue ran dry or the retro ended it.
Example: `- — ESCALATED — next: /ai-building-tools:queue 0080` — a person decides, and the run stopped there.
Example: `- — DEGRADED — next: /ai-building-tools:develop 0039` — no CLI to dispatch with; the commands are named for a person.
Example: `- — REFUSED — next: nothing, another supervisor holds this backlog`.

`RUN COMPLETE` closes no ticket and never means `done`: the tickets this run touched were closed by
the `verify` sessions it dispatched, each on its own verdict.
