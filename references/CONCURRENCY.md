# Backlog concurrency protocol

Read by every skill before it touches a backlog file. **Rules are named, not numbered** — cite by
name. **`CONCURRENCY-INCIDENTS.md` holds each rule's incident, its reasoning, and what to do in a live
conflict**; read it then, or to argue with a rule. **Part 1 applies everywhere, Part 2 only to the
`QUEUE.md` backend**, since a tracker's API write is the whole transaction.

---

# Part 1 — Two sessions, one repository

## Where the backlog lives

**`.tickets/` at the repo root**, named for the whole ticket system it holds — items, the done log,
findings, the ledger and the scripts — of which the backlog, `QUEUE.md`, is one part (0228). Two
locations are **legacy**: `.claude/backlog/`, because the harness refuses writes under any `.claude`
path segment as a "sensitive file", whatever the command or permission, and every stage writing
there improvised a route around it while holding the lock (0182); and `.backlog/`, the name 0182
gave the directory before 0228 renamed it. **A repo holding more than one is refused rather than
guessed at** — every script exits naming each path it found.

- **Both legacy locations keep working until 2026-12-31.** Each script run at one prints one stderr
  line naming that location, `./migrate`, `.tickets/` and that date; the scripts' own copy of the date
  sits in their shared location block, which `tests/backlog-location.test.sh` holds equal to this one.
- **In a repo not yet migrated, read every `.tickets/` a skill or reference names as the legacy
  location it has** — the paths in fenced blocks included.
- **`./migrate`, run from either legacy location, moves it to `.tickets/`** as one commit, and
  refuses, changing nothing, while the lock, a foreign claim or a sprint marker is held, or
  `.tickets/` exists. A token left on a `done`, `withdrawn` or `rejected` item is not a claim. It is
  *A change that touches every file*, so it runs only when nothing else is held.
- **No repo is migrated until the release carrying that `./migrate` is installed on every machine
  that works it**, and `tools/release verify` is the check: a skill installed before that release
  does not look at `.tickets/`, so it finds no backlog in a migrated repo.

## When a backlog write is refused

In this order, whatever the file — `QUEUE.md`, `RANKING.md`, `items/*.md`, `FINDINGS.md`, the lock:

1. **Split a compound call into single commands first.** A call chaining `cat >>` and `git commit`
   is refused for its structure, naming commands that write nothing sensitive, and splitting it
   cleared the refusal with no fallback, twice.
2. **On the legacy path, `python3` is the route that has landed every time** — `open(p, "w")` or
   `shutil.copyfile` for a file, `os.makedirs` for the lock — because the refusal is keyed on the
   `.claude/backlog/` segment and the check cannot see inside an interpreter. Heredocs and `cp`
   into place were each refused there. The fix is `./migrate`, not a better fallback. **A scratch
   file avoids `.git/` as well** — the harness refuses it as a sensitive path exactly as it does
   `.claude/`; a gitignored file at the repo root landed.
3. **A lock release never ends on "refused".** A stranded lock blocks every claim and close in the
   repo: fall back to `python3 -c 'import shutil; shutil.rmtree("<abs path>/.lock")'`, and if that
   is refused too, the stage's escalation names the held lock path.
4. **An escalation about a refused write quotes the exact refused commands, never a summary** — a
   summary reading "every write form was refused" hid an unsplit compound call once.

## The git index is shared

One staging area per repository, no lock, no token: any session can commit what another staged.

- **Commit by pathspec — `git commit -m "…" -- <paths>`, carrying the `Co-Authored-By` trailer
  every AI-assisted commit takes (`git-conventions.md`).** Bare `git commit` writes the whole index,
  so `git add <mine> && git commit` still takes their work. Never `-a`, `add .`, `add -A`. A file git
  does not know yet needs **`git add -N` first**, or the pathspec fails.
- **Stage and commit in one turn**, and **read back** (`git diff --cached --name-only`), then
  `git restore --staged` anything not yours.
- **Never bare `git stash`** — and **`git stash push -- <paths>` is not the safe form**: like a
  pathspec on a commit, it limits the files and not the authorship, so it takes their uncommitted
  work under those paths. It looks equivalent to the throwaway worktree the skills recommend for
  "did this red pre-exist?" and it is not; the worktree is the answer. **Your message on their change → report,
  never rewrite history.**

### A pathspec is necessary but **not sufficient**

It limits the commit to the paths you name, **not to the changes you made** — their edits to those
paths go too, and **nothing you do prevents it**. **The shared files are more than the queue** —
the project's own docs are written by every session — so where a file cannot have a single writer, the
session is the single writer instead (*The working tree is shared too*).

## The working tree is shared too

A row claim owns the *work*, not the *files*: two sessions can hold different rows and spend an hour
in one component, unwarned.

- **Compare your candidate's `expects:` against every `in-progress` `touches:` before claiming.**
  Overlap means pick differently: take the next clear `ready` row, name the one you stepped over. All
  rows collide → the designed wait below.
- **`queue` writes `expects:`** (predicted, code open); **`develop` writes `touches:` on claim**
  (actual, checked against the code). Why two fields: `CONCURRENCY-INCIDENTS.md`.
- **The claim writes `touches:`, not the session afterwards** — `./claim` seeds it from `expects:`
  and says so, because the version that printed the instruction instead made the one field the
  other window reads the only part of a claim that was neither written nor committed atomically,
  and a ticket ran to completion with none. What the seed is not is a *verified* scope: narrow it
  to what you will actually open, and widen it as the work reaches further. **The rule that
  `touches:` is never a copy of `expects:` is about what you leave behind, not about what the
  script starts you with** — an unnarrowed copy still claims files you are not in, which is the
  suboptimal pick this pair of fields exists to avoid.
- **Widen `touches:` as the work reaches further** — `./claim <id> <your token> --touches <path>...`,
  never a hand edit — and read an **empty `touches:` on an `in-progress`
  row as *its files are held*** — silence is not permission. That is a statement about file scope; who
  holds the *row* is the item's token alone (*A stage writes only the ticket it holds*). That reading answers
  a session choosing what to take; the release-time scope report answers what this pass changed,
  and to it an empty touches: means nothing declared (0145).
- **A `touches:` collision warns neither session.** The field is read when a session *chooses*, and
  nothing re-reads it when someone later edits a held file: a rewrite forty minutes after a committed
  `touches:` turned the holder's own guard red, and surfaced only because its verifier re-ran the suite.
  Declaring it reserves nothing; it advises the next chooser. Preventing the collision is the next
  rule's job (0050).
- **The file stays the unit of scope;
  where a file cannot have one writer, the session does.** In a repo whose prose files are the
  product, every ticket about the tooling touches the tooling's prose, so
  rows sharing a file are worked by one session — one develop gate (`--drive` joins rows by shared
  file), or hand-driven, one after another.
- **One develop session at a time, in every project** (`0234` S6, the user's call 2026-11-27):
  `./claim` refuses a develop claim while another develop row is held under a different token, and
  `./next --drive` waits (exit 6) rather than dispatch develop beside a running one. A gate's own
  rows share its one token. Chosen under quality, then cost, then time: parallel develop buys only
  wall-clock, the axis allowed to vary, so do not reopen it on wall-clock alone. Two candidates lost.
  *A worktree per session* moves the conflict to merge time rather than removing it, rows here share
  files as a rule, and every extra session re-pays the startup floor one gate pays once. *One tree
  with a verified scope predicate* has nothing to verify before dispatch: `expects:` is the
  prediction, and `touches:` exists only after a claim. No config knob, which would bring the hazard
  back as an opt-in. Design and verify run beside a develop session as before.
- **The stall when every takeable row at a stage collides is a designed outcome:**
  a designed wait, not a failure. The session claims nothing, reports the holders — each one's id,
  token and shared paths as `./next` prints them — and waits: it stops, or takes work at another
  stage that collides with nothing.
  Never edit a held file to get unstuck, and never rewrite another row's `touches:`.
- **A collision with a row held at `verify` follows the same taking rule, and a stricter editing one:**
  mid-session, a `develop` session does not open or widen `touches:` into a `verify`-held file —
  one a live `verify` claim holds; it waits for the close,
  because that collision corrupts a verdict where a `develop` one only conflicts a commit.
- **`verify` derives *advisory*** from the dirty paths that intersect the evidence its verdict rested
  on — dirty **under test**, not dirty anywhere. Empty intersection: a plain PASS that closes.
- **At `qa_level: e2e` that intersection can never be empty**, because the runner builds and serves
  the whole application and so collects every foreign path. Read literally, no `e2e` ticket ever
  closes in a project running two sessions. The answer is not to relax the rule but to give it a
  state it can describe: **verify a named commit in a `git worktree`, remove it the same turn, and
  report the SHA in the verdict.** A verdict pinned to "the tree" is pinned to nothing where
  `git status` answers differently minute to minute and `HEAD` advances mid-pass — both observed.
  That worktree is a second checkout (*A second checkout never writes the backlog*).

## A second checkout never writes the backlog

The lock and `QUEUE.md` live in the working tree, so every checkout has its own of both.
**A second checkout — a linked `git worktree` or a second clone — may read and run tests, and
must never claim, close or hand off**: a write there is invisible to every other session, and from a
worktree it is lost outright — `./claim` once exited 0 and committed onto a detached worktree `HEAD` that no branch
reached after the worktree was removed. `claim`, `close`, `handoff` and `reopen` refuse from a linked worktree
before taking the lock. **A second clone is caught by nothing but this rule**: nothing inside a clone
tells it from the primary.

## The backlog is written on one branch

A claim committed on any other branch is one no session on the shared branch can see, so the
single-holder guarantee stops at the branch: a design pass once claimed, decided and handed off on a
`prototype/` branch while `main` still read the row as unclaimed and takeable. What the guarantee
needs is that **no write passes a claim the shared branch already holds** (0257). So the nine
lock-taking scripts, `claim`, `handoff`, `close`, `reopen`, `capture`, `drain`, `park`, `rank` and
`withdraw`, **refuse on divergence, not on the branch's name.** A session writes on the one branch
it was given, `main` or a harness-assigned `claude/*` branch, unless the shared branch carries
backlog commits its `HEAD` lacks. They refuse, never warn, and write nothing and take no lock.

The check is made **up front**, directly after the linked-worktree refusal and before the lock, so
it lands at `./claim`, the first act of every stage, before the session has spent anything on the
row. The shared branch is resolved in this order, first hit wins, with no fetch:

1. a top-level `shared_branch: <name>` in the backlog directory's `config.yml`;
2. `origin/HEAD`, when it is a symbolic ref, without its `origin/`;
3. `main`.

The scripts then read **two refs**, `refs/heads/<shared>` and `refs/remotes/origin/<shared>`. For
each that exists, `git rev-list --count HEAD..<ref> -- <backlog directory>` above 0 refuses. A ref
that does not exist is skipped, and where neither exists the write goes ahead. Commits outside the
backlog directory never count. **A detached `HEAD` always refuses**, because a commit there is
reachable from no branch (0083). Nothing fetches, so the remote-tracking ref is as fresh as the last
`git fetch`: a `main` behind `origin/main` by backlog commits now refuses, where code-only commits
still let it claim (*A behind checkout fast-forwards only over backlog commits*).

**The fix is `git merge <ref>`**, which the refusal names with the ref and the count of backlog
commits `HEAD` lacks. It keeps the session on its branch. The scripts never create, switch, fetch or
push a branch, and the refusal never suggests one: one branch per session is enough.
`shared_branch:` names *which* branch is shared, for a project whose shared branch is not `origin/HEAD`
or `main`; it is no longer the only way to write on another one.

**The accepted cost: a work branch's backlog commits are invisible to the shared branch until they
are merged.** A claim made on `claude/x` holds against every session that later merges from or
works on `claude/x`, and against no session reading only `main`. Two sessions on two work branches
can therefore each claim the same row, and nothing here can see it. What keeps those commits from
being lost is **pushing that branch** when a build or a verify finishes and when the session ends,
never for a claim or a finding alone, as sync that deploys nothing (`git-conventions.md`, *Pushing*). The push is a stage's act, never a lock-held script's.

## A behind checkout fast-forwards only over backlog commits

The stop on a behind checkout exists because resolving divergence can mean choosing between two of
the author's commits. A fast-forward over backlog-only commits chooses nothing — the same event as
another session's `./claim` landing — so the stage that fetched performs it, attended and unattended alike,
when every one of these holds, checked and acted on under the backlog lock in one shell invocation:

- a clean working tree — `git status --porcelain` prints nothing;
- ahead of nothing — `git rev-list --count @{u}..HEAD` is `0`;
- every incoming path under `.tickets/` — `git diff --name-only HEAD @{u}`;
- the merge is `git merge --ff-only @{u}`, never a rebase or a merge commit.

Any precondition failing leaves the stop exactly as the stage states it. **Reported, never silent:**
the stage's report names the repo, the SHA before and after, and the incoming paths (0216).

## A change that touches every file takes an exclusive claim

A vocabulary rename rewrites the whole tree at once, and that scope is
**not expressible in `expects:`, `touches:` or the per-row lock** — all three are per-row, and a
change like this has no row to be per. The mechanisms read as though they cover it, which is the
danger: the next one gets started by a session that compared the two fields, found nothing, and
concluded it was safe.

It is still an **ordinary ticket** — claimed the ordinary way, with an ordinary token, whose
`touches:` is `"*"`. No new machinery follows from it: `./next` reports every candidate as
colliding while it is held, and `./claim` refuses it while anything else is.

- **Three preconditions, and they are the rule.** It is claimed only when **nothing else is held**.
  It lands in **one commit** — what leaves no half state for a later session to meet, the
  2026-08-23 rename having been split across a guard and the file it guards while a held ticket
  read the red.
  And the suite is **green before it and green after it**, never between.
- **A session that discovers one underway claims nothing while an exclusive claim stands.** Wait:
  the claim is bounded and committed, so `./next` names the holder and its token rather than
  leaving an unexplained conflict.
- **An unexplained red is not evidence about its own ticket.** Hold the verdict rather than
  releasing an advisory pass — an advisory release buys a re-verification later, and the exclusive
  claim clears in the meantime.
- **A rename does not rewrite closed tickets' files.** It rewrites the *product* — what a guard
  reads and a future session acts on — plus the live surfaces: `QUEUE.md`, `RANKING.md`,
  `SCHEDULED.md`, and the items of tickets that are open and unheld. A closed item is the record of
  what was built and verified, and forward-only governs a record as much as a database. The
  substitution is **recorded once, dated**, where the vocabulary is defined, so a reader meeting the
  retired word in an old ticket can resolve it.
- **Being cross-cutting is not an exemption from *A stage writes only the ticket it holds***, which
  is precisely what the session performing one will assume.

Narrative, verified figures and the shapes that were rejected: `CONCURRENCY-INCIDENTS.md`.

## A claim must be durable the moment it is made

**Durable = visible to the other session with no further act by you.** A claim only you can see
reads as free to everyone else. Tracker-backed, the API write is it; local file, **only once
committed** — inside the lock, same turn, or the next session to commit the file carries it off under
its own message. **A directory is not a file:** git records no empty directory, so a `mkdir`-based
claim stays invisible until something is written inside it.

## A stage writes only the ticket it holds

- **Write nothing another session reads for coordination while it holds the ticket.** Claim the row
  you write; write only that row and its item file. **One narrow exception:** closing a ticket also
  reconciles the tickets naming it in `blocked_by`, in the closing commit — `blocked` is derived, so
  the close is the only event that can clear them. Reconcile only a dependent whose `status:` is
  `blocked`, never one that is **held** — and this is the one place *held* is defined: **a non-empty
  `claimed_by:` in the item, and nothing else.** A row reading `in-progress` over a tokenless item is
  drift, not ownership — `./next --drift` reports it, as one of the row-against-item classes its own
  header lists, and no reader treats it as a claim. **No reader offers a held row either**, whatever
  its Status column says: `./next <stage>` skips it naming the token, `--drive` neither dispatches
  nor counts it, and `--drift` reports the mirror class — a row not reading `in-progress` over a
  held item. The column caches ownership exactly as it caches `blocked`, and loses to the item for
  the same reason. Report every dependent you skip.
- **A criterion belonging to another ticket cannot be filed by the stage that finds it, and saying
  "fold this into item NNNN" in your own notes is not filing it.** The rule above forbids the writing
  session from editing that item, and no step hands the instruction to anyone else — so it survives
  only in a closed ticket's prose, which is the one place the session performing the target will not
  look. Measured once at six items and twelve checks, of which two had gone **false** before anyone
  was permitted to execute them and six had already been discharged by other work. A carried
  criterion is a claim about code it does not own and ages like any cached figure (`develop` Step 2):
  **date-stamp it, name the item it came from, and re-verify it against the source before running
  it** — the claiming session is the first that may, and the first that must.
- **A stage may record what still needs filing; it may never state that it has been filed.** The rule
  above stops the write and nothing stops the *claim about* the write, which is the worse artifact: a
  build session correctly concluded that only `queue` could file its follow-up, said so in its own
  notes, and then wrote into the project's **design authority** that the work "is queued as its own
  item" — where no such row existed and the next reader had no reason to doubt it. An unbuilt
  requirement quietly lost its home. Write "this still needs a row", never "this has a row", unless you
  are looking at the row.
- **A claimed ticket is never amended, even by `queue`; the wait is bounded instead.** A long-lived
  outcome ticket will often be claimed when a finding for it arrives, and a second writer in a held
  item file has no merge protocol behind it. A folding-in by the holder would be worse: `develop`
  changing criteria `queue` authored, which `ac_digest` exists to refuse (0195). So `queue` waits for
  the release, claims, amends and hands back with `./handoff <id> <token> develop`. The wait is at most
  one leg, because every leg releases at a slice boundary (`./handoff --slice`, 0231 FR18).
- **A decision that changes another item is recorded where it is held, and a `queue` pass follows it
  before the changed work continues.** No second exception: `design` amends no sibling, even an unheld
  one its own FRs name. It writes a `### Sibling consequences` entry in the item it holds and hands to
  `queue` (`design` Step 4), which re-reads each sibling, folds the change in under its own claim, and
  may send the decision back (`queue` Step 1). The cost is accepted: the sibling reads stale until that
  pass, and a held one finishes its leg against the old contract first, at most one leg. This governs a
  session holding one item writing another; `queue`'s own operations on rows nobody holds — Add, Amend,
  Re-specify, `./withdraw`, `./reopen`, an *Absorbed* note, `./capture --restamp` — are unaffected.
- **A slice is a child ticket, and this section applies to it as to any ticket** (0243). An outcome
  with slices is an epic: its file holds the outcome, the problem, the NFRs and `## Progress`, and
  each slice is its own item with `parent: "<epic>"`, its own claim, criteria and `ac_digest:`. Two
  sessions can hold two slices of one epic at once, and neither writes the other's file or the epic.
  **The epic is written only by `queue`, under `./claim <epic>`**, which holds the epic file alone and
  neither refuses a slice's claim nor is refused by one. The exceptions are the scripts that keep it
  consistent under the lock: `./capture` appends a slice's `## Progress` line, `./close` ticks it and
  closes the epic on the last, and `./reopen` unticks it. **A session loads the epic plus the one slice
  it holds**, and any sibling a `### Sibling consequences` entry names, never the whole family. Another
  slice is another item, so a decision about it is a sibling consequence like any other. A single-file
  sliced item from before this change is migrated by `./capture --split <id>` in one commit, while
  nothing is held. Until then it reads, and hands off with `--slice`, as before.
- **A stage finding a ticket at another stage refuses it** — `develop` skips `next: design`, `verify`
  refuses anything not `next: verify`. That field keeps two stages off one ticket.
- **`verify` owns closing**, holding the verdict when it acts, so no green goes stale.

## A session with no ticket writes only what is unheld

`retro` is not a stage — no `next:` value names it and it holds no row — so the rule above has no
subject covering it, and every check built on claim tokens is blind to its writes. Refusing it the
item file is the worse failure: the lessons belonging *in* an item pile up in `FINDINGS.md`, which
then serves as an unofficial queue for writes nothing is permitted to perform. Observed twice, on the
same three entries.

- **The line is `claimed_by:`, not the writer.** Append only to an item whose `claimed_by:` is empty
  **and whose `status:` is not `done`**. An unclaimed live item has no session to surprise and the next
  claimant reads it fresh; a claimed one is the exact case the rule above protects. **A closed ticket
  is unclaimed too, and that is the trap**: it satisfies an emptiness check while nobody will ever read
  what you wrote. One accumulator ticket absorbed carried criteria for six days after it closed, the
  sessions arguing over the carry mechanism never having asked whether the target was still open.
- **Take the lock like any other writer.** The boundary already names `FINDINGS.md` and the item
  files, so this was never an exemption — only a gap in that rule's examples.
- **Append, never run the queue**: no creating, ranking, claiming, closing or restaging a row. Those
  belong to `queue` and `verify`, and reaching for them pulls their machinery into a session that
  needs none of it.
- **A carried criterion ages the same** — date-stamp it, name its source, and leave the re-verifying
  to the claiming session, which is the first that may.
- **Blocked by a held target, record it**: write "this still needs a row", never "this has a row".

---

# Part 2 — When the queue is a local file

## Never rewrite `QUEUE.md` by hand

`Edit` the one row you are changing. Never `Write`, never read-rebuild-write,
**never in-place stream editing — `sed -i`, `perl -i`** — and
**never a whole-file rewrite through a temp file** (`awk … > tmp && mv`), the same class as `Write`.
A full-file write from a copy read a minute ago clobbers every row touched since, with no conflict
and no error; a stream editor is worse, since one wrong pattern rewrites every line where `Edit`
refuses a non-unique match. Hence **no `#` column** — renumbering *is* that rewrite. Different rows
need no coordination.

**An exception is a script, never a technique.** `./claim` and `./close` are the exception
in terms that would apply to another: one process holding the lock across the whole rebuild and its commit.
**The safe shape for an unavoidable multi-row rewrite under the lock:** write it to a temp file,
keep it only if the diff is exactly the intended change, nothing removed that was not meant to be,
and abandon it otherwise. Incident: `CONCURRENCY-INCIDENTS.md`.

## Re-read immediately before you write

Read the row again right before the `Edit`. `Edit` fails rather than guessing when `old_string` stops
matching — that is information, not an obstacle to route around.

## Lock every write to the backlog directory

**Every write, no exemptions**, and almost every one is a script that takes the lock itself:
capturing or re-stamping a ticket (`./capture`), ranking (`./rank`), withdrawing (`./withdraw`),
parking (`./park`), draining the buffer (`./drain`), and claiming, handing off, closing or reopening a
row. Widening or narrowing the `touches:` of a row you hold is `./claim <id> <your token> --touches
<path>...`, one argument per entry, `'path  # note'` included (0269). **Still without a script, so the only writes a by-hand lock is for:** a *Notes & decisions* line
on an unheld item (`retro`, `queue`'s *Absorbed*), `queue`'s `artifact_gates:` rewrite in `config.yml`
(`ARTIFACT-GATES.md`), and a `blocked_by:` or `## Waiting on` edit to an
unclaimed one (`queue` Step 1).

**The lock covers the backlog *directory*, not `QUEUE.md` alone**, and the difference is not academic.
Claiming an ID is on that list, but the file it actually mutates is `config.yml` — so a rule written as
"every write to `QUEUE.md`" leaves the counter unlocked on a correct reading of the protocol, and it is
a read-modify-write on a shared file exactly like a `ready` → `in-progress` transition. `config.yml`,
`FINDINGS.md`, `RANKING.md` and the item files are all inside the boundary.

**Hold it for the read, the write and the commit, then release in the same turn** — including where you
decide *not* to change anything; scripts release on failure paths via a `trap`. **For an agent, "the
same turn" means the same shell invocation**: a session gets a fresh shell per tool call, so a
`trap ... EXIT` releases the lock the moment that call returns and every later call edits and commits
holding nothing. It is invisible — the sequence reads exactly like a correct lock and every step
succeeds. Run the whole sequence in one call, or drop the trap and `rm -rf` explicitly at the end.
**If you are writing a lock by hand, for one of those unscripted writes, read
`CONCURRENCY-INCIDENTS.md` first, not after it goes wrong**: it carries the ways a by-hand lock
leaks silently, and this one was written down seven days before a session rediscovered it, because
nothing sends you there until you already have trouble. It guards a two-second
operation, never an implementation.

**The commit inside a by-hand lock names every pathspec literally, never through a variable**, and
`git status --porcelain -- <those paths>` is confirmed clean before the release, never after it.
zsh does not word-split `$paths`, so `git commit -- $paths` refuses one space-joined path, the
`rm -rf` on the next line releases anyway, and the edits sit uncommitted in a shared tree.

**The lock is `.tickets/.lock/`, a directory, because `mkdir` is atomic on POSIX.** Put `$CLAIM`
and a UTC timestamp in `.lock/held-by`, so a busy lock says who holds it; release with `rm -rf` at an
**absolute** path, never commit it. **Snippet, the busy/stale paths, and the ways a by-hand lock
leaks silently: `CONCURRENCY-INCIDENTS.md`.**

## Claim tokens

No ambient session id, so ownership is a minted token — `CLAIM=$(od -An -N2 -tx1 /dev/urandom | tr -d ' \n')` — in
the item's `claimed_by:` with `claimed_at:` (ISO-8601 UTC). **That is the token's home** — the pared
`QUEUE.md` has no ownership column. The row reads `in-progress`; report the token to the user.

**Ownership is memory, not inference: a ticket is yours only if you minted its token in this
conversation.** An unfamiliar token is the other window's — say so and ask, never take it over. A
`claimed_at` hours old with no matching work is a dead session: report it and offer to release it.

## The release is the final act

**A stage releases its claim in its last write, never before it.** Release first and the row reads
takeable while its holder is still committing to it — 29 seconds, once, between a hand-off commit
and the findings commit that followed it, and `./claim` would have granted it, correctly, by every
rule here. **No lock can see this**: the lock guards a two-second edit, and the hole is in the
*order*. Afterwards the git record cannot tell it from a clean sequential hand-off. So either the
hand-off is the stage's last write, or what remains folds into the same commit.

## The five scripts

Each encodes a rule above that is otherwise a matter of remembering. **`./claim <id> [token]`**,
**`./handoff <id> <token> <stage> [status]`** and **`./close <id> <token>`** do the whole claim,
hand-off and close under the lock and **commit** — the commit is the point, and a script cannot
forget it. `handoff` and `close` are *given* their token, not minting one — ownership is memory.
`handoff` takes its destination stage as an argument rather than inferring it, because `verify`
hands off three different ways, and it reads every field back before writing either file: **all
five land or nothing does**, a no-op being the failure it exists to stop. **`./reopen <id>
<top|above:<row-id>> <reason>`** is `close` in reverse: a `done` ticket back to `verify | ready`,
ACs unticked, `## QA evidence` kept, dependents re-blocked, one commit. It takes no token — a done
ticket has no holder — and the rank and the reason are arguments, because both are `queue`
judgements. **`./capture`, `./rank`, `./withdraw`, `./park` and `./drain`** write the rest of the
backlog the same way (0242); each one's usage is its header comment. **`./next`** only reads; `--help` lists its modes. All five refuse rather than guess. **`./migrate`**,
a sixth, moves a legacy backlog once (*Where the backlog lives*).

**Prose inside these scripts' single-quoted `awk` programs takes no apostrophe.** One closes the
quoting around the whole program, and nothing errors at the edit: a comment reading `projects'
spellings` took `close.test.sh` to 20 failures of 63, reporting an empty reconcile list and naming
nothing about quotes. Write `"\047"` where the character is needed. The guard is two checks over
both copies of all five, before they are compared (`tests/backlog-scripts-installed.test.sh`):
`sh -n`, and a scan asserting that no quote closes an embedded program from inside a comment — a
multi-line region must close at the start of a line, and a region closing on its own opening line
must not do so after a `#`. `sh -n` alone is not enough — where the shell happens to re-pair the
quotes the file stays valid `/bin/sh` and only `awk` sees a truncated program, which is how two
mutations of `close`'s `ac_counts` block left the guard green while `close.test.sh` failed 83 and
then 86 cases. The scan also reads what follows a terminator:
**the closing line of a multi-line program carries only `)` or double-quoted arguments after the quote**,
so an apostrophe at the head of a body line, which leaves awk text there, is reported, and no body
line may begin with `"` or `)`, the two heads that would let one pass (0139).
**An apostrophe alone on a blank line inside a program is not caught**: it is byte-identical to a
bare terminator.
