#!/bin/sh
#
# Behavioural guard for skills/queue/templates/next: what `--drive --propose` shows a person, which
# rows join a gate, and when the findings gate fires or is deferred. Split from tests/next.test.sh
# so the two can run at once; fixtures and assertions are in tests/next-fixture.sh.
#
# Usage:  tests/next-proposal.test.sh
#
# Requires: git, sh, awk.

set -eu
# Announce an abort instead of exiting silently (0169): a death under `set -eu` otherwise prints the
# passes reached and no tally. TALLIED=1 follows the tally; exiting without it says ABORTED and never
# exits 0. Byte-identical in every tests/*.test.sh, which tests/abort-announce.test.sh asserts.
TALLIED=""
announce_abort() {
  abort_status=$?
  if [ -z "$TALLIED" ]; then
    printf '\nABORTED before the tally: %s passed, %s failed so far (exit %s)\n' \
      "${PASS:-0}" "${FAIL:-0}" "$abort_status"
    [ "$abort_status" -ne 0 ] || abort_status=1
  fi
  if [ "$#" -gt 0 ]; then "$@" || true; fi
  exit "$abort_status"
}
trap announce_abort EXIT

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
PASS=0
FAIL=0
WORK="$(mktemp -d)"
trap 'announce_abort rm -rf "$WORK"' EXIT
trap 'rm -rf "$WORK"' INT TERM
. "$ROOT/tests/next-fixture.sh"

# --- 0130 — --drive --propose, the gate made legible before a person approves it ----------------
#
# WHY THESE ARE NOT PROSE CASES. Every other requirement of 0130 is an instruction to a supervisor
# and can only be greped for (tests/sprint.test.sh carries those). AC2 is the exception: it
# says the proposal NAMES the file a gate is held together by and the COUNT of rows joining through
# it, and that is an arithmetic answer about a real backlog. So it is asserted here, against the
# real script.
#
# AGAINST A FIXTURE, NEVER THE LIVE QUEUE, and the ticket says why in as many words: a guard reading
# the real QUEUE.md changes meaning every time a ticket closes. The live gate that motivated 0130
# was thirteen rows on 2026-09-09 and is forty-one today, so a case pinned to either number would
# have been wrong within a day of being written.
#
# The fixture is the SHAPE of that defect rather than a copy of it (testing-conventions.md, the
# fixture rule): one hub file that most of the gate joins through, one pair joining through a
# different file, and one row joining by `parent:` and naming no shared file at all — because the
# gate has two join mechanisms and a proposal that explains only the file one mislabels the other.


echo "0130 AC2 — the proposal names the file a gate is held together by, and how many rows join through it"
propose_fixture
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_rc       "exits 0 — still a dispatch decision"   "$rc" 0
assert_contains "still prints the decision line"        "$out" 'DISPATCH  develop 0101 0102 0103 0104 0105'
# The count is the CLAIM, so it is asserted as one string with the path. `3 of 5` alone would be
# satisfied by any line carrying those digits, and the path alone says nothing about how much of the
# gate it explains — which is the whole difference between a theme and a grouping artefact.
assert_contains "names the hub file and its share of the gate" "$out" 'JOIN      hub/shared.md | 3 of 5 rows'
assert_contains "names the lesser shared file too"             "$out" 'JOIN      edge/other.md | 2 of 5 rows'
assert_contains "names the parent join as a join"              "$out" 'JOIN      parent 0091 | 2 of 5 rows'
# The denominator is the GATE, not the queue. 0109 is takeable and develop and shares nothing, so a
# proposal counting it has counted the backlog instead of the gate.
assert_not_contains "does not count the row outside the gate" "$out" '0109'
# A file only the lead names explains no grouping, and listing it invites reading a one-row
# coincidence as a theme.
assert_not_contains "says nothing about a file only one row names" "$out" 'unrelated/own.md'

echo "0130 AC3 — the proposal carries the count, the ids, and a line of work per ticket"
propose_fixture
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_contains "states how many tickets the gate holds"  "$out" 'PROPOSE   develop | 5 ticket(s)'
assert_contains "names each ticket by id and title"       "$out" 'TICKET    0101 | size s | Lead of the gate'
assert_contains "and the last of them, not only the lead" "$out" 'TICKET    0105 | size s | Joins by parent only'
# FR4 — drawn from the ticket rather than invented. Asserted on the lead's own Problem line, with
# its markdown emphasis stripped, so the assertion cannot be satisfied by the title.
assert_contains "carries a line of work drawn from the item" "$out" 'WORK      The lead ticket problem statement, whose first paragraph is what WORK carries.'

echo "0130 AC2 — the JOIN lines are capped, and the tail is counted rather than dropped"
# The live backlog on 2026-09-10 produced 34 JOIN lines over a 41-row gate, of which the top one
# was the entire story and the other 33 were pairs. A block that long is the unreadable thing FR5
# exists to remove, arriving one level down: a person who has to read 34 lines to find the hub is
# back where the bare count left them. So the block is capped at the files that actually explain
# the gate — and the remainder is COUNTED, never silently dropped, because a proposal that quietly
# stops listing is a proposal whose numbers cannot be reconciled against the gate.
#
# The cap is raised to 8 because this case needs an 8-row gate to have 8 shared files to cap; at
# the default gate_max_rows of 5 (0178) the gate itself would stop at 5 rows first.
scaffold
set_gate_max_rows 8
i=1
while [ "$i" -le 8 ]; do
  add_row "010$i" "Row $i" develop ready ''
  # Each row names the hub plus a file it shares with exactly one neighbour. That is seven shared
  # pairs (pair/1 … pair/7; pair/0 and pair/8 are named once each and so explain nothing) plus the
  # hub — eight shared files, of which a cap of five must leave three unlisted.
  add_ticket_expects "010$i" develop ready '[]' '' "
  - hub/shared.md
  - pair/$i.md
  - pair/$((i - 1)).md"
  i=$((i + 1))
done
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_rc       "exits 0"                          "$rc" 0
assert_contains "the hub leads the block"          "$out" 'JOIN      hub/shared.md | 8 of 8 rows'
assert_contains "counts the shared files it did not list" "$out" 'JOIN      3 further file(s) shared by 2 or more rows, not listed'
# pair/0 and pair/8 are each named by exactly one row, so neither is listed NOR counted in the tail:
# the cap hides shared files, and a file nothing shares was never part of the block.
assert_not_contains "counts no file that only one row names" "$out" 'pair/0.md'
# Ranked by how much of the gate each explains, so the cap keeps the hub and drops a pair — the
# reverse of that ordering keeps five pairs and drops the one line worth reading.
assert_not_contains "drops a pair rather than the hub" "$out" 'pair/7.md'

echo "0130 AC2 — a single-ticket gate is proposed with no JOIN line to explain"
scaffold
add_row 0101 'The only takeable row' develop ready ''
add_ticket 0101 develop ready '[]' '' a/one.md
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_rc       "exits 0"                               "$rc" 0
assert_contains "states the count"                      "$out" 'PROPOSE   develop | 1 ticket(s)'
# The negative half of AC2. A proposal that manufactures a grouping reason for a gate of one is
# reporting a theme where there is not even a grouping, and it is the shape that would make every
# JOIN line above unfalsifiable — print one always and the count is the only thing being read.
assert_not_contains "invents no grouping reason for a gate of one" "$out" 'JOIN'

echo "0130 — the proposal is opt-in, so a cycle after the confirmed one pays nothing for it"
propose_fixture
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc       "exits 0"                            "$rc" 0
assert_contains "still dispatches the same gate"     "$out" 'DISPATCH  develop 0101 0102 0103 0104 0105'
assert_not_contains "prints no proposal unasked"     "$out" 'PROPOSE'
assert_not_contains "and no per-ticket lines"        "$out" 'TICKET'

echo "0130 — --propose describes a verify dispatch too, so the first cycle of any run can be confirmed"
scaffold
add_row 0101 'A built ticket awaiting QA' verify ready ''
add_ticket 0101 verify ready '[]' '' a/one.md
add_problem 0101 'What this ticket was built to do.'
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_rc       "exits 0"                          "$rc" 0
assert_contains "states the stage and the count"   "$out" 'PROPOSE   verify | 1 ticket(s)'
assert_contains "names the ticket"                 "$out" 'TICKET    0101 | size s | A built ticket awaiting QA'

echo "0130 — a retro dispatch is proposed too, holding no ticket of its own"
# The findings gate dispatches `retro`, which holds no row. It is still a STAGE SESSION, so it is
# still something a person is being asked to approve — a stage that silently skipped the proposal
# would be the one hole in "no stage runs unconfirmed", and it is the hole nobody would look for.
scaffold
set_threshold 2
add_row 0101 'Work the gate will not reach' develop ready ''
add_ticket 0101 develop ready '[]' '' a/one.md
add_findings "$(printf -- '- 2026-01-02 — one entry.\n- 2026-01-03 — and a second, which reaches the threshold.')"
seal
out="$(run_next --drive --scope 9999 --propose)" && rc=0 || rc=$?
assert_rc       "exits 5 — the findings gate"        "$rc" 5
assert_contains "dispatches retro"                   "$out" 'DISPATCH  retro'
assert_contains "proposes the retro as a stage with no ticket" "$out" 'PROPOSE   retro | no ticket of its own'
# The develop gate it displaced is NOT described. A proposal naming tickets beside a retro dispatch
# is a scope a person would approve believing those tickets are about to be built.
assert_not_contains "describes no ticket the retro will not touch" "$out" 'TICKET    0101'

# 0159: the non-dispatching decision here is a `next: queue` row. A design row was the old example
# and is now a dispatch, which would have measured the opposite of this case's subject.
echo "0130 — --propose adds nothing to a decision that dispatches no stage"
scaffold
add_row 0105 'An unspecified ticket' queue ready ''
add_ticket 0105 queue ready '[]' '' a/one.md
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_rc       "exits 4 — escalate, unchanged"    "$rc" 4 "$out"
assert_contains "escalates on the unspecified row" "$out" 'ESCALATE  0105'
# There is nothing to confirm: no stage would run. A proposal printed here is a scope a person
# could approve that dispatches nothing, which is the one reading of a confirmation that misleads.
assert_not_contains "proposes nothing"             "$out" 'PROPOSE'

echo "0130 — --propose is rejected where it cannot mean anything"
scaffold
add_row 0101 'Anything' develop ready ''
add_ticket 0101 develop ready '[]' '' a/one.md
seal
# Asserted on the MESSAGE, not on the status: a silent refusal exits non-zero too
# (testing-conventions.md).
out="$(run_next --propose)" && rc=0 || rc=$?
assert_rc       "exits 2 — a usage error"          "$rc" 2
assert_contains "names the flag it could not place" "$out" '--propose'
out="$(run_next --drive --propose extra)" && rc=0 || rc=$?
assert_rc       "exits 2 — --propose takes no value" "$rc" 2

echo "0130 — --help lists --propose as a mode of --drive"
scaffold
seal
out="$(run_next --help)" && rc=0 || rc=$?
# Anchored to the usage line rather than the bare flag, the way 0038's own --help case is: the
# explanatory paragraphs below it also name the flag.
assert_contains "the usage line carries it" "$out" '--drive [--propose]'

# --- 0131 — a started ticket is verified before a new develop gate is opened ------------------
# The rule is a STAGE PREFERENCE at the gate, not a re-ranking: rank still decides among verify
# rows and among gates. Each case here pins one half of that, because a rule written as "verify
# always wins" passes the positive case and breaks every run whose backlog carries a stale verify
# row somebody else left behind.

echo "0131 AC1 — a started verify row is dispatched ahead of a new develop gate below it in rank"
scaffold
add_row 0103 'A new develop row' develop ready ''
add_row 0102 'A built ticket'    verify  ready ''
add_ticket 0103 develop ready '[]' '' b/two.md
add_ticket 0102 verify  ready '[]' '' a/one.md
seal
out="$(run_next --drive --started 0102)" && rc=0 || rc=$?
assert_rc           "exits 0 — dispatch"                  "$rc" 0 "$out"
assert_contains     "dispatches the started verify row"   "$out" 'DISPATCH  verify 0102'
assert_not_contains "and not the develop gate above it"   "$out" 'DISPATCH  develop'

echo "0131 AC2 — with no --started, rank decides and the develop gate goes first"
scaffold
add_row 0103 'A new develop row' develop ready ''
add_row 0102 'A built ticket'    verify  ready ''
add_ticket 0103 develop ready '[]' '' b/two.md
add_ticket 0102 verify  ready '[]' '' a/one.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc           "exits 0 — dispatch"                    "$rc" 0 "$out"
assert_contains     "dispatches the develop gate"           "$out" 'DISPATCH  develop 0103'
assert_not_contains "the stale verify row does not jump it" "$out" 'DISPATCH  verify'

echo "0131 AC3 — rank still decides among the started verify rows"
scaffold
add_row 0103 'A new develop row'   develop ready ''
add_row 0102 'The first built one' verify  ready ''
add_row 0104 'The second built one' verify ready ''
add_ticket 0103 develop ready '[]' '' b/two.md
add_ticket 0102 verify  ready '[]' '' a/one.md
add_ticket 0104 verify  ready '[]' '' c/three.md
seal
# Given in the order they would NOT be chosen in, so a reader of the ids rather than of the rank
# dispatches 0104.
out="$(run_next --drive --started 0104 --started 0102)" && rc=0 || rc=$?
assert_rc       "exits 0 — dispatch"                "$rc" 0 "$out"
assert_contains "dispatches the higher-ranked one"  "$out" 'DISPATCH  verify 0102'

echo "0131 AC5 — a started ticket that has left QUEUE.md does not stop the run"
scaffold
add_row 0103 'A new develop row' develop ready ''
add_ticket 0103 develop ready '[]' '' b/two.md
add_ticket 0102 verify done '[]' '' a/one.md
seal
out="$(run_next --drive --started 0102)" && rc=0 || rc=$?
assert_rc       "exits 0 — dispatch"        "$rc" 0 "$out"
assert_contains "dispatches the gate"       "$out" 'DISPATCH  develop 0103'

echo "0131 AC6 — a started id nothing recognises is reported, and the run continues"
scaffold
add_row 0103 'A new develop row' develop ready ''
add_ticket 0103 develop ready '[]' '' b/two.md
seal
out="$(run_next --drive --started 0102)" && rc=0 || rc=$?
assert_rc       "exits 0 — dispatch"          "$rc" 0 "$out"
assert_contains "names the id it could not place" "$out" '0102'
assert_contains "as a NOTE rather than a stop"    "$out" 'NOTE'
assert_contains "and still dispatches the gate"   "$out" 'DISPATCH  develop 0103'

echo "0131 AC7 — a --started value that is not a four-digit id is a usage error"
scaffold
add_row 0103 'A new develop row' develop ready ''
add_ticket 0103 develop ready '[]' '' b/two.md
seal
out="$(run_next --drive --started 12)" && rc=0 || rc=$?
assert_rc       "exits 2 — usage"                 "$rc" 2 "$out"
assert_contains "and says which value it refused" "$out" '12'
out="$(run_next --drive --started)" && rc=0 || rc=$?
assert_rc       "a --started with no value is a usage error too" "$rc" 2 "$out"

# 0159: the escalating row above the gate is now a `next: queue` row. A design row no longer
# escalates, and this case is about the finish-before-start preference NOT preempting something a
# person must answer — which a queue row states exactly as well.
echo "0131 AC8 — the preference applies at the gate, so an escalation above it still stops the run"
scaffold
add_row 0105 'An unspecified row' queue   ready ''
add_row 0103 'A new develop row'  develop ready ''
add_row 0102 'A built ticket'     verify  ready ''
add_ticket 0105 queue   ready '[]' '' d/four.md
add_ticket 0103 develop ready '[]' '' b/two.md
add_ticket 0102 verify  ready '[]' '' a/one.md
seal
out="$(run_next --drive --started 0102)" && rc=0 || rc=$?
assert_rc           "exits 4 — escalate"                  "$rc" 4 "$out"
assert_contains     "escalates on the unspecified row"    "$out" 'ESCALATE  0105'
assert_not_contains "the started verify row does not jump it" "$out" 'DISPATCH'

echo "0131 AC9 — --completed stays singular"
scaffold
add_row 0101 'A verify row' verify ready ''
add_ticket 0101 verify ready '[]' '' a/one.md
seal
out="$(run_next --drive --completed develop:0101 --completed verify:0101)" && rc=0 || rc=$?
assert_rc "a second --completed is still a usage error" "$rc" 2 "$out"

echo "0131 — --help lists --started as a mode of --drive"
scaffold
seal
out="$(run_next --help)" && rc=0 || rc=$?
assert_contains "the usage line carries it"      "$out" '--started <id>'
assert_contains "and says it is cumulative"      "$out" 'cumulative'

# ==============================================================================================
# 0142 — the driver sees the drift classes that stop a human reader
#
# The defect: `--drift` exits non-zero on every class precisely so that a row disagreeing with its
# own item stops the work, and `--drive` — the one reader that is never a person — ran no drift
# check at all. Driven on the 0084 shape, `--drift` exited 1 while `--drive` printed
# `COMPLETE nothing takeable` and exited 3 over the same queue, so a drifted backlog read as a
# FINISHED one to a driver.
#
# The code is 4, the escalate code, reused rather than minted: the outcome is *a person decides*,
# which `sprint` already routes. 3 is forbidden by FR2 — 3 is what the bug is.

echo "0142 AC1 — --drive reports drift, names the row, and exits non-zero and not 3"
scaffold
add_row 0101 'Ready by the column, blocked by the graph' develop ready ''
add_row 0102 'A perfectly takeable row'                  develop ready ''
add_ticket 0101 develop ready '["0102"]' '' a/one.md
add_ticket 0102 develop ready '[]'       '' b/two.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc_nonzero   "exits non-zero"                  "$rc" "$out"
assert_rc           "exits 4 — a person decides"      "$rc" 4 "$out"
assert_contains     "reports the drift"               "$out" 'DRIFT     0101'
dline="$(printf '%s\n' "$out" | grep '^DRIFT     0101 ' || true)"
assert_contains     "and the drift line names the open blocker" "$dline" '0102'
# The dispatch is what a driver would have acted on. A drift report printed beside
# `DISPATCH develop 0102` leaves the run going, which is the same silent failure by a slower route.
assert_not_contains "and dispatches nothing"          "$out" 'DISPATCH'

echo "0142 AC2 — a drift-free backlog with a takeable row dispatches and exits 0 as today"
scaffold
add_row 0101 'A takeable row' develop ready ''
add_ticket 0101 develop ready '[]' '' a/one.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc       "exits 0 — dispatch"     "$rc" 0 "$out"
assert_contains "dispatches the gate"    "$out" 'DISPATCH  develop 0101'
# Running the check unconditionally fatal is the mutation this pins: it would red every clean run.
assert_not_contains "and reports no drift" "$out" 'DRIFT'

echo "0142 AC3 — with drift and nothing takeable, the drift exit wins over COMPLETE"
scaffold
add_row 0101 'Ready by the column, blocked by the graph' develop ready ''
add_row 0102 'Held by another session'                   develop in-progress ''
add_ticket    0101 develop ready '["0102"]' '' a/one.md
add_item_held 0102 in-progress '[]' '"tok9"' b/two.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc           "exits 4, not 3"                    "$rc" 4 "$out"
assert_contains     "reports the drift"                 "$out" 'DRIFT     0101'
# The current shape's failure is ordering the check after the takeability walk, which reaches
# COMPLETE first and exits 3 with the drift never printed.
assert_not_contains "never says the run is complete"    "$out" 'COMPLETE'

echo "0142 FR3 — --drive and --drift name the same rows and classes, because they share the check"
scaffold
add_row 0101 'Ready by the column, blocked by the graph' develop ready ''
add_row 0102 'A row whose Next disagrees with its item'  verify  ready ''
add_row 0103 'A row whose item vanished'                 develop ready ''
add_ticket 0101 develop ready '["0102"]' '' a/one.md
add_ticket 0102 develop ready '[]'       '' b/two.md
seal
drift_out="$(run_next --drift)" || true
drive_out="$(run_next --drive)" || true
assert_eq "the DRIFT lines are identical, line for line"   "$(printf '%s\n' "$drive_out" | grep '^DRIFT ' || true)"   "$(printf '%s\n' "$drift_out" | grep '^DRIFT ' || true)"
# Not vacuous: the fixture really does carry three classes, so an empty-against-empty comparison
# cannot be what passed above.
assert_eq "three rows drifted"  "$(printf '%s\n' "$drift_out" | grep -c '^DRIFT ' || true)" 3

echo "0142 compatibility — a clean queue still spends 3, 4 and 5 exactly as today"
scaffold
add_row 0101 'Held by another session' develop in-progress ''
add_item_held 0101 in-progress '[]' '"tok9"' a/one.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc       "nothing takeable still exits 3" "$rc" 3 "$out"
assert_contains "and still says so"              "$out" 'COMPLETE'
scaffold
# 0159: exit 4's example is a `next: queue` row. A ready design row is dispatched now, so it is no
# longer an instance of this code — the CODE is what this case pins, and it is unchanged.
add_row 0101 'An unspecified ticket' queue ready ''
add_ticket 0101 queue ready '[]' '' a/one.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc "a queue row still escalates with 4" "$rc" 4 "$out"
scaffold
set_threshold 2
add_row 0101 'A takeable row' develop ready ''
add_ticket 0101 develop ready '[]' '' a/one.md
add_findings "$(printf -- '- 2026-01-02 - one entry.\n- 2026-01-03 - two entries.')"
seal
out="$(run_next --drive --scope 9999)" && rc=0 || rc=$?
assert_rc "the findings gate still exits 5" "$rc" 5 "$out"

echo "0142 AC4 — sprint's routing paragraph names every code --drive can emit"
orch="$ROOT/skills/sprint/SKILL.md"
route="$(awk '/Route on the exit code/, /^$/' "$orch")"
assert_contains "names 0 — dispatch"        "$route" '`0`'
assert_contains "names 3 — run complete"    "$route" '`3`'
assert_contains "names 4 — escalate"        "$route" '`4`'
assert_contains "names 5 — the findings gate" "$route" '`5`'
assert_contains "names 1 and 2 as the stops"  "$route" '`1` and `2`'
# The clause this row adds, and the wording is what pins it. A guard on the codes alone stays green
# over the OLD paragraph, which named every one of them while saying --drive checks no drift; and a
# bare `drift` is satisfied by that same sentence. So the assertion is the code the drift outcome
# spends, which the old text could not have carried.
assert_contains     "ties drift to the escalate code"       "$route" 'exits `4` on drift'
assert_not_contains "no longer says it cannot report drift" "$route" 'cannot report it'
assert_not_contains "and no longer says it does not check"  "$route" 'does not check for drift'

# --- 0133 — the findings gate's second limit: an unswept buffer aged past N completed sprints ----
#
# WHY A SECOND LIMIT AT ALL. The count alone strands a low-yield project: a repo parking two
# findings a sprint never reaches a threshold of eight, so its buffer is never swept and the
# lessons in it are never landed. The age half fires on TIME SERVED rather than on volume.
#
# WHY THE UNIT IS COMPLETED SPRINTS AND NOT CALENDAR DAYS (0133 FR3). The gate is only ever
# evaluated when a sprint ends, so a calendar window and a sprint count fire identically on the
# next sprint whenever it comes — and a dormant project's calendar clock runs while nothing is
# there to read it. What a sprint count measures is opportunities missed, which is the thing.
#
# WHERE THE COUNT COMES FROM. `.tickets/runs/<run-id>.jsonl`, one file per run, each
# carrying a `sprint_ended` event when its run finished. That directory is the ONLY durable record
# a supervisor may write: `sprint` Step 7 forbids it the backlog lock, so config.yml — where a
# counter would otherwise live beside `next_id` — is closed to it.


# A run that ENDED: $1 the run id, $2 the UTC date of its `sprint_ended` event.
add_ended_run() {
  mkdir -p "$FIX/.tickets/runs"
  printf '{"event":"sprint_ended","at":"%sT12:00:00Z","run":"%s"}\n' "$2" "$1" \
    > "$FIX/.tickets/runs/$1.jsonl"
}

# A run that started and never ended — provenance, and not a completed sprint.
add_open_run() {
  mkdir -p "$FIX/.tickets/runs"
  printf '{"event":"scope_confirmed","at":"%sT12:00:00Z","run":"%s"}\n' "$2" "$1" \
    > "$FIX/.tickets/runs/$1.jsonl"
}


echo "0133 AC1 — a buffer under both limits runs no tail"
scaffold
set_findings_limits 8 2
one_takeable_row
add_findings "$(printf -- '- 2026-01-02 — one entry.')"
seal
out="$(run_next --findings)" && rc=0 || rc=$?
assert_rc       "exits 0"                          "$rc" 0
assert_contains "reports the age against the limit" "$out" 'findings_max_sprints'
assert_contains "and says it is under it"           "$out" 'under the limit'
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc           "dispatches the ticket rather than the tail" "$rc" 0 "$out"
assert_not_contains "no retro is dispatched"                     "$out" 'DISPATCH  retro'

echo "0133 AC3 — an entry that has survived the configured number of sprints crosses the gate"
scaffold
set_findings_limits 8 2
one_takeable_row
add_findings "$(printf -- '- 2026-01-02 — one entry.')"
add_ended_run r1 2026-01-03
add_ended_run r2 2026-01-04
seal
out="$(run_next --findings)" && rc=0 || rc=$?
assert_rc       "exits 0"                     "$rc" 0
assert_contains "counts the two sprints"      "$out" '2 completed sprint'
assert_contains "and says it is at the limit" "$out" 'at or over the limit'
out="$(run_next --drive --scope 9999)" && rc=0 || rc=$?
assert_rc       "spends the findings-gate code on age alone" "$rc" 5 "$out"
assert_contains "names the sprints served"                   "$out" 'completed sprint'

echo "0133 AC2/FR5 — the tail the gate dispatches is retro AND THEN queue"
# The count half and the age half both end in a tail, so both lines carry it. A gate naming only
# the retro leaves the buffer's work half unswept, which is 0060's asymmetry arriving as a dispatch.
scaffold
set_findings_limits 2 2
one_takeable_row
add_findings "$(printf -- '- 2026-01-02 — one.\n- 2026-01-03 — two.')"
seal
out="$(run_next --drive --scope 9999)" && rc=0 || rc=$?
assert_rc       "the count half still fires"       "$rc" 5 "$out"
assert_contains "and names both tail stages"       "$out" 'retro, then queue'

echo "0133 FR1 — an empty buffer runs no tail however many sprints have ended"
scaffold
set_findings_limits 8 2
one_takeable_row
add_findings ''
add_ended_run r1 2026-01-03
add_ended_run r2 2026-01-04
add_ended_run r3 2026-01-05
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc "a sprint that parks nothing ends without a tail" "$rc" 0 "$out"

echo "0133 — a run that never ended is not a completed sprint"
# The falsifiable half of \"completed\": count the FILES and this case is green while a supervisor
# killed mid-run counts as an opportunity the buffer was offered and missed.
scaffold
set_findings_limits 8 2
one_takeable_row
add_findings "$(printf -- '- 2026-01-02 — one entry.')"
add_ended_run r1 2026-01-03
add_open_run  r2 2026-01-04
seal
out="$(run_next --findings)" && rc=0 || rc=$?
assert_contains "counts one, not two" "$out" '1 completed sprint'
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc "and the gate stays shut" "$rc" 0 "$out"

echo "0133 — a sprint ending the day the entry was parked is not counted"
# An ACKNOWLEDGED OVER-STRICTNESS (testing-conventions.md). An entry carries a date and a run an
# instant, so on the shared day there is no fact saying which came first. Not counting it delays
# the gate by at most one sprint; counting it fires the tail on a finding parked minutes earlier.
scaffold
set_findings_limits 8 1
one_takeable_row
add_findings "$(printf -- '- 2026-01-02 — one entry.')"
add_ended_run r1 2026-01-02
seal
out="$(run_next --findings)" && rc=0 || rc=$?
assert_contains "counts nothing on the shared day" "$out" '0 completed sprint'

echo "0133 — the oldest entry decides, not the newest"
# A buffer that keeps receiving entries would otherwise reset its own clock every sprint, which is
# exactly the low-yield project the age half exists for.
scaffold
set_findings_limits 8 2
one_takeable_row
add_findings "$(printf -- '- 2026-01-02 — old.\n- 2026-01-09 — new.')"
add_ended_run r1 2026-01-03
add_ended_run r2 2026-01-04
seal
out="$(run_next --findings)" && rc=0 || rc=$?
assert_contains "measures from 2026-01-02" "$out" '2026-01-02'
out="$(run_next --drive --scope 9999)" && rc=0 || rc=$?
assert_rc "and the gate is crossed" "$rc" 5 "$out"

echo "0133 — a non-numeric findings_max_sprints fails loudly rather than defaulting"
# The same rule read_threshold already holds to: a driver silently gating on a default where the
# project wrote something else is wrong with nothing to notice it by.
scaffold
set_findings_limits 8 'a couple'
add_findings "$(printf -- '- 2026-01-02 — one entry.')"
seal
out="$(run_next --findings)" && rc=0 || rc=$?
assert_rc       "exits 1"                     "$rc" 1
assert_contains "names the key and the value" "$out" 'findings_max_sprints'


# ==============================================================================================
# 0132 — a verify batch is the develop gate that produced it, and nothing wider
#
# The condition is NOT develop's (0059): a verify batch spends the gate's INDEPENDENCE, which no
# startup saving amortises, so the only thing licensing several tickets in one verify session is
# that a develop gate already fixed the membership. Rows merely sitting at `next: verify` are not
# thereby a batch — that is the halo-and-misattribution risk 0132's Problem records, and AC2's red.
#
# The run's own `--started` set is what carries "this run developed these": it is an INPUT, never
# derived, for 0131 FR5's reason — a stale verify row somebody else left behind must not join a
# batch because it happens to name one of the same files. Within that set the membership is
# recovered by `gate_from`, the same grouping that formed the gate at dispatch, so the two ends of
# the cycle agree by construction rather than by a second rule that can drift from the first.
#
# Every DISPATCH assertion here is an EXACT LINE. `assert_contains "DISPATCH  verify 0102"` is
# satisfied by `DISPATCH  verify 0102 0103 0104`, so it cannot tell a batch from a single row —
# which is the only distinction this whole ticket makes.


echo "0132 AC1 — three tickets developed in one gate are dispatched as one verify session"
scaffold
add_row 0102 'First built'  verify ready 0100
add_row 0103 'Second built' verify ready 0100
add_row 0104 'Third built'  verify ready 0100
add_ticket 0102 verify ready '[]' 0100 a/one.md
add_ticket 0103 verify ready '[]' 0100 b/two.md
add_ticket 0104 verify ready '[]' 0100 c/three.md
seal
out="$(run_next --drive --started 0102 --started 0103 --started 0104)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                      "$rc" 0 "$out"
assert_eq "names all three in one verify session"   "$(dispatch_line "$out")" 'DISPATCH  verify 0102 0103 0104'

echo "0132 AC1 — the same batch is chosen on the --completed hand-off out of develop"
# The path a driven run actually takes: develop reports, and the very next call routes the gate it
# just built. Batching only in the rank walk would leave this branch dispatching one id forever.
scaffold
add_row 0102 'First built'  verify ready 0100
add_row 0103 'Second built' verify ready 0100
add_ticket 0102 verify ready '[]' 0100 a/one.md
add_ticket 0103 verify ready '[]' 0100 b/two.md
seal
out="$(run_next --drive --completed develop:0102 --started 0103)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                    "$rc" 0 "$out"
assert_eq "batches the gate it just developed"    "$(dispatch_line "$out")" 'DISPATCH  verify 0102 0103'

echo "0132 AC2 — rows that merely sit at next: verify are NOT a batch"
# The whole of AC2. Same three rows, same shared parent, no --started: nothing says this run
# developed them, so they are three independent verdicts and get three sessions.
scaffold
add_row 0102 'First built'  verify ready 0100
add_row 0103 'Second built' verify ready 0100
add_row 0104 'Third built'  verify ready 0100
add_ticket 0102 verify ready '[]' 0100 a/one.md
add_ticket 0103 verify ready '[]' 0100 b/two.md
add_ticket 0104 verify ready '[]' 0100 c/three.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                       "$rc" 0 "$out"
assert_eq "dispatches the topmost row alone"         "$(dispatch_line "$out")" 'DISPATCH  verify 0102'

echo "0132 AC2 — a stale verify row does not join the batch by sharing the gate's files"
# The 0131 FR5 hazard arriving through the new code path. 0104 names the same file as 0103 and
# shares the parent, so `gate_from` over the WHOLE stage would swallow it; it was not started, so
# it is not this run's to verify and must be left where it is.
scaffold
add_row 0102 'First built'   verify ready 0100
add_row 0103 'Second built'  verify ready 0100
add_row 0104 'Somebody else' verify ready 0100
add_ticket 0102 verify ready '[]' 0100 a/one.md
add_ticket 0103 verify ready '[]' 0100 b/two.md
add_ticket 0104 verify ready '[]' 0100 b/two.md
seal
out="$(run_next --drive --started 0102 --started 0103)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                      "$rc" 0 "$out"
assert_eq "batches the started pair and no more"    "$(dispatch_line "$out")" 'DISPATCH  verify 0102 0103'

echo "0132 AC2 — started rows that share neither a parent nor a file are separate gates"
# Two rows this run really did develop, in two different gates. `--started` alone would batch
# them; recovering the membership with `gate_from` is what keeps them apart.
scaffold
add_row 0102 'From gate one' verify ready ''
add_row 0103 'From gate two' verify ready ''
add_ticket 0102 verify ready '[]' '' a/one.md
add_ticket 0103 verify ready '[]' '' c/three.md
seal
out="$(run_next --drive --started 0102 --started 0103)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                       "$rc" 0 "$out"
assert_eq "dispatches the higher-ranked one alone"   "$(dispatch_line "$out")" 'DISPATCH  verify 0102'

echo "0132 FR6 — --propose states the verify batch it selected"
# FR6 is "selects the batch AND states it". A batch a person cannot see is a batch they cannot
# refuse, and the gate block is where 0130 put that.
scaffold
add_row 0102 'First built'  verify ready 0100
add_row 0103 'Second built' verify ready 0100
add_ticket 0102 verify ready '[]' 0100 a/one.md
add_ticket 0103 verify ready '[]' 0100 b/two.md
seal
out="$(run_next --drive --propose --started 0102 --started 0103)" && rc=0 || rc=$?
assert_rc       "exits 0 — dispatch"             "$rc" 0 "$out"
assert_contains "names the stage and the count"  "$out" 'PROPOSE   verify | 2 ticket(s)'
assert_contains "and lists the second ticket"    "$out" 'TICKET    0103'

echo "0132 — the finish-before-start preference dispatches the whole batch, not its lead"
# 0131 put a started verify row ahead of a new develop gate. It picked ONE. Left alone, the
# preference would hand back a single id and the rest of the gate would be re-dispatched one at a
# time on later calls — the session floors this ticket exists to stop being paid anyway.
scaffold
add_row 0105 'A new develop row' develop ready ''
add_row 0102 'First built'       verify  ready 0100
add_row 0103 'Second built'      verify  ready 0100
add_ticket 0105 develop ready '[]' '' z/nine.md
add_ticket 0102 verify  ready '[]' 0100 a/one.md
add_ticket 0103 verify  ready '[]' 0100 b/two.md
seal
out="$(run_next --drive --started 0102 --started 0103)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                        "$rc" 0 "$out"
assert_eq "the preference carries the whole batch"    "$(dispatch_line "$out")" 'DISPATCH  verify 0102 0103'

# --- 0154 AC2 — --propose with unheld design row also prints the develop gate beneath it -------
echo "0154 AC2 — --drive --propose with a design row above a develop gate names the gate ids"
scaffold
add_row 0001 'A design decision' design ready ''
add_row 0002 'A develop ticket' develop ready ''
add_ticket_expects 0001 design ready '[]' '' '
  - design/spec.md'
add_ticket_expects 0002 develop ready '[]' '' '
  - src/feature.ts'
seal
out="$(run_next --drive --propose)" && d154_rc=0 || d154_rc=$?
# SUPERSEDED BY 0159, then by 0188, and rewritten rather than deleted each time. 0154 made
# `--propose` name the develop gate BELOW a design row because the run was going to stop there; 0159
# made the design row itself the proposal. 0188 (the user's rule, 2026-09-24): a sprint is planned
# from the first develop-ready row, so the proposal names that gate again, and the design row is
# named as a DESIGN line. The decision line is unchanged: design still goes first.
assert_rc "exits 0 — the design row is dispatched" "$d154_rc" 0 "$out"
assert_contains "dispatches the design row" "$out" 'DISPATCH  design 0001'
# The NFR requires equality on the PROPOSE line, not containment.
propose_line="$(printf '%s' "$out" | grep '^PROPOSE' || true)"
assert_eq "PROPOSE line names the develop gate the sprint is planned from" \
  "$propose_line" 'PROPOSE   develop | 1 ticket(s)'
# The count alone is satisfied by the wrong ticket: re-verification 2026-09-13 found the ids asserted
# by nothing. The proposal's TICKET lines, whole, by equality.
ticket_lines="$(printf '%s\n' "$out" | grep '^TICKET' || true)"
assert_eq "the proposed ticket is 0002 and only 0002" \
  "$ticket_lines" 'TICKET    0002 | size s | A develop ticket'

# --- 0178 — a join reaches below rank adjacency; the gate is bounded by a row cap --------------
# `0158` bounded a new gate by rank contiguity: the gate ended at the first pool row that did not
# join. The user's correction (2026-09-21): rank PRIORITISES rows into a gate, it does not LIMIT
# which rows may join one. So rank still picks the lead (FR1), a joiner is admissible however many
# non-joining rows separate it from the lead (FR2), and what bounds the gate is `gate_max_rows`,
# admitted nearest-in-rank first (FR5, FR6). These cases amend 0158's in place; 0158 AC2, AC3 and
# AC6 carry through unchanged as 0178 AC5 and AC6.

echo "0178 AC1 — the topmost takeable row leads and nothing unrelated joins it"
scaffold
add_row 0101 'The lead'   develop ready ''
add_row 0102 'Unrelated'  develop ready ''
add_row 0103 'Unrelated'  develop ready ''
add_ticket 0101 develop ready '[]' '' a/x.md
add_ticket 0102 develop ready '[]' '' b/y.md
add_ticket 0103 develop ready '[]' '' c/z.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                        "$rc" 0 "$out"
assert_eq "the gate is the lead alone"                "$(dispatch_line "$out")" 'DISPATCH  develop 0101'

echo "0178 AC2 — a joining row below a non-joining one joins (0158 AC1 inverted)"
scaffold
add_row 0101 'The lead'          develop ready ''
add_row 0102 'Does not join'     develop ready ''
add_row 0103 'Joins from below'  develop ready ''
add_ticket 0101 develop ready '[]' '' a/x.md
add_ticket 0102 develop ready '[]' '' b/y.md
add_ticket 0103 develop ready '[]' '' a/x.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                        "$rc" 0 "$out"
assert_eq "the joiner below the gap is admitted"      "$(dispatch_line "$out")" 'DISPATCH  develop 0101 0103'

echo "0178 AC5 — an adjacent joining row still batches (0158 AC2, unchanged)"
scaffold
add_row 0101 'The lead'   develop ready ''
add_row 0102 'Adjacent'   develop ready ''
add_row 0103 'Unrelated'  develop ready ''
add_ticket 0101 develop ready '[]' '' a/x.md
add_ticket 0102 develop ready '[]' '' a/x.md
add_ticket 0103 develop ready '[]' '' b/y.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                        "$rc" 0 "$out"
assert_eq "batches the adjacent pair"                 "$(dispatch_line "$out")" 'DISPATCH  develop 0101 0102'

echo "0178 AC5 — a row the rank walk steps over does not end the gate (0158 AC3, unchanged)"
scaffold
add_row 0101 'The lead'     develop ready ''
add_row 0102 'Blocked'      develop blocked ''
add_row 0103 'Joins'        develop ready ''
add_row 0104 'The blocker'  develop ready ''
add_ticket 0101 develop ready '[]'       '' a/x.md
add_ticket 0102 develop blocked '["0104"]' '' b/y.md
add_ticket 0103 develop ready '[]'       '' a/x.md
add_ticket 0104 develop ready '[]'       '' d/w.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                        "$rc" 0 "$out"
assert_eq "steps over the blocked row and keeps going" "$(dispatch_line "$out")" 'DISPATCH  develop 0101 0103'

echo "0178 AC3 — a row at another stage does not end the gate (0158 AC4 inverted)"
scaffold
add_row 0101 'The lead'          develop ready ''
add_row 0102 'Somebody else'     verify  ready ''
add_row 0103 'Joins from below'  develop ready ''
add_ticket 0101 develop ready '[]' '' a/x.md
add_ticket 0102 verify  ready '[]' '' c/z.md
add_ticket 0103 develop ready '[]' '' a/x.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                        "$rc" 0 "$out"
assert_eq "the verify row between does not stop it"   "$(dispatch_line "$out")" 'DISPATCH  develop 0101 0103'

echo "0178 AC4 — the depth line counts the same gates the dispatch forms (0158 AC5 amended)"
# `depth_line` re-runs the same grouping, so a count left on the old rule contradicts the dispatch
# line printed directly above it: 0101+0103 are one gate, 0102 another.
scaffold
add_row 0101 'The lead'          develop ready ''
add_row 0102 'Does not join'     develop ready ''
add_row 0103 'Joins from below'  develop ready ''
add_ticket 0101 develop ready '[]' '' a/x.md
add_ticket 0102 develop ready '[]' '' b/y.md
add_ticket 0103 develop ready '[]' '' a/x.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_contains "counts two gates" "$out" 'DEPTH     2 develop gate(s)'

echo "0178 AC6 — verify_batch is unbounded in rank (0158 AC6, unchanged)"
# FR3. A gate really developed as 0101 0103 verifies as one batch even though 0102 ranks between
# them and was never part of it: `verify_batch` RECOVERS a membership already fixed, where the
# develop arm FORMS one.
scaffold
add_row 0101 'Built here'      verify  ready ''
add_row 0102 'Never started'   develop ready ''
add_row 0103 'Built here too'  verify  ready ''
add_ticket 0101 verify  ready '[]' '' a/x.md
add_ticket 0102 develop ready '[]' '' b/y.md
add_ticket 0103 verify  ready '[]' '' a/x.md
seal
out="$(run_next --drive --started 0101 --started 0103)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                        "$rc" 0 "$out"
assert_eq "verifies the developed gate as one batch"  "$(dispatch_line "$out")" 'DISPATCH  verify 0101 0103'

echo "0178 AC7 — with no gate_max_rows key the cap defaults to 5, and it counts the lead"
scaffold
for n in 1 2 3 4 5 6 7; do add_row "010$n" "Row $n" develop ready ''; done
for n in 1 2 3 4 5 6 7; do add_ticket "010$n" develop ready '[]' '' a/x.md; done
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                        "$rc" 0 "$out"
assert_eq "the first five in rank make the gate"      "$(dispatch_line "$out")" 'DISPATCH  develop 0101 0102 0103 0104 0105'
assert_contains "the two left over are a second gate" "$out" 'DEPTH     2 develop gate(s)'

echo "0178 AC8 — past the cap, the joiner nearest the lead in rank is the one admitted"
scaffold
set_gate_max_rows 2
add_row 0101 'The lead'        develop ready ''
add_row 0102 'Does not join'   develop ready ''
add_row 0103 'Nearer joiner'   develop ready ''
add_row 0104 'Farther joiner'  develop ready ''
add_ticket 0101 develop ready '[]' '' a/x.md
add_ticket 0102 develop ready '[]' '' b/y.md
add_ticket 0103 develop ready '[]' '' a/x.md
add_ticket 0104 develop ready '[]' '' a/x.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                        "$rc" 0 "$out"
assert_eq "0103 gets in and 0104 waits"               "$(dispatch_line "$out")" 'DISPATCH  develop 0101 0103'

echo "0178 AC9 — the pass stops at the cap, so a capped-out scope admits nothing further"
# 0103 joins only through b/y.md, which 0102 brought in. Were the pass to keep testing after the
# cap it would still widen the scope; stopping is what keeps a full gate from reaching further.
scaffold
set_gate_max_rows 2
add_row 0101 'The lead'          develop ready ''
add_row 0102 'Brings b/y.md'     develop ready ''
add_row 0103 'Joins through it'  develop ready ''
add_ticket 0101 develop ready '[]' '' a/x.md
add_ticket_expects 0102 develop ready '[]' '' "
  - a/x.md
  - b/y.md"
add_ticket 0103 develop ready '[]' '' b/y.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                        "$rc" 0 "$out"
assert_eq "the gate is full at two"                   "$(dispatch_line "$out")" 'DISPATCH  develop 0101 0102'

for bad_cap in x 0; do
  echo "0178 AC10 — gate_max_rows: $bad_cap fails loudly rather than defaulting"
  scaffold
  set_gate_max_rows "$bad_cap"
  add_row 0101 'The lead' develop ready ''
  add_ticket 0101 develop ready '[]' '' a/x.md
  seal
  out="$(run_next --drive)" && rc=0 || rc=$?
  if [ "$rc" -ne 0 ]; then ok "exits non-zero ($rc)"; else bad "exits 0 on gate_max_rows: $bad_cap"; fi
  assert_contains "names the key"                     "$out" 'gate_max_rows'
  assert_contains "names the offending value"         "$out" ": $bad_cap"
  assert_not_contains "dispatches nothing"            "$out" 'DISPATCH'
done

echo "0178 AC11 — both config.yml copies carry the cap at its default"
for cfg in "$ROOT/skills/queue/templates/config.yml" "$ROOT/.tickets/config.yml"; do
  if grep -q '^gate_max_rows: 5' "$cfg"; then ok "${cfg#"$ROOT"/} has gate_max_rows: 5"
  else bad "${cfg#"$ROOT"/} has no '^gate_max_rows: 5' line"; fi
done

echo "0178 AC12 — the comment above the gate builder states the new rule, not the old"
# The template's comment is FR4's fourth site; the two skills are guarded in tests/sprint.test.sh.
# Every phrase within one line, because grep is line-based.
NEXT_TEMPLATE="$ROOT/skills/queue/templates/next"
if grep '^ *#' "$NEXT_TEMPLATE" | grep -F 'gate_max_rows' | grep -qF '0178'; then
  ok "a comment line in next names gate_max_rows and 0178 together"
else
  bad "no comment line in next names gate_max_rows and 0178 together"
fi
for old in 'rank-adjacent' 'adjacent in rank' 'RANK CONTIGUITY'; do
  if grep -qF -- "$old" "$NEXT_TEMPLATE"; then bad "next still says '$old'"
  else ok "next no longer says '$old'"; fi
done

# --- 0168 — the tail runs at the END of confirmed scope, not in the middle of it ----------------
# The gate fired wherever a develop gate formed, so a run with two tickets left to build spent
# exit 5 and the supervisor started nothing further. The user's rule is that retro and queue run at
# the very end of the working session whatever the count says. `--drive` could not honour it because
# it could not SEE the confirmed scope: `--started` names what is already open, and a scope ticket
# not yet started is invisible to it. Hence `--scope`, a separate input with a different lifetime.
#
# Fixture ids are 9901--9903 so no evidence below reads as a real backlog row.


echo "0168 AC1 — a crossed gate defers while confirmed scope is still dispatchable"
scaffold
set_threshold 8
add_row 9901 'In scope'      develop ready ''
add_row 9902 'Also in scope' develop ready ''
add_ticket 9901 develop ready '[]' '' a/x.md
add_ticket 9902 develop ready '[]' '' a/x.md
eight_findings
seal
out="$(run_next --drive --scope 9901 --scope 9902)" && rc=0 || rc=$?
assert_rc       "exits 0 — the dispatch goes ahead"  "$rc" 0 "$out"
assert_contains "dispatches the in-scope work"       "$out" 'DISPATCH  develop 9901'
assert_contains "and says the gate is deferred"      "$out" 'deferred'
assert_not_contains "no tail is dispatched yet"      "$out" 'DISPATCH  retro'

echo "0168 AC2 — the deferral is re-asserted on a later call in the same run"
scaffold
set_threshold 8
add_row 9901 'In scope, now built' verify  ready ''
add_row 9902 'Still to build'      develop ready ''
add_ticket 9901 verify  ready '[]' '' a/x.md
add_ticket 9902 develop ready '[]' '' a/x.md
eight_findings
seal
out="$(run_next --drive --scope 9901 --scope 9902 --started 9901 --completed develop:9901)" && rc=0 || rc=$?
assert_rc       "exits 0 — still dispatching"        "$rc" 0 "$out"
assert_contains "dispatches the verify it just built" "$out" 'DISPATCH  verify 9901'

echo "0168 AC3 — the deferral does not outlive the scope"
# The other half of the rule, and the one that makes it a deferral rather than a repeal: with every
# scope id closed, the gate decides ahead of the out-of-scope row below it.
scaffold
set_threshold 8
add_row 9903 'Not in scope' develop ready ''
add_ticket 9903 develop ready '[]' '' b/y.md
eight_findings
seal
out="$(run_next --drive --scope 9901 --scope 9902)" && rc=0 || rc=$?
assert_rc       "exits 5 — the findings gate"        "$rc" 5 "$out"
assert_contains "dispatches the whole tail"          "$out" 'retro, then queue'
assert_not_contains "and not the out-of-scope row"   "$out" 'DISPATCH  develop 9903'

echo "0274 AC1 — a crossed gate defers to the in-scope queue re-entry it was about to dispatch"
# `scope_live` reads a row at next: queue as finished scope, so the gate fired on the repair itself.
for reentry_stage in develop verify design; do
  scaffold
  set_threshold 8
  add_row 9901 'Handed to queue' queue ready ''
  add_ticket 9901 queue ready '[]' '' a/x.md
  eight_findings
  seal
  out="$(run_next --drive --scope 9901 --completed "$reentry_stage:9901")" && rc=0 || rc=$?
  assert_rc       "after $reentry_stage: exits 0"         "$rc" 0 "$out"
  assert_contains "dispatches the queue re-entry"         "$out" 'DISPATCH  queue 9901'
  assert_contains "and says the gate is deferred"         "$out" 'deferred until confirmed scope is finished'
  assert_not_contains "no tail is dispatched yet"         "$out" 'DISPATCH  retro'
done

echo "0274 AC2 — a scope whose only row is closed still fires the gate"
scaffold
set_threshold 8
add_item 9901 done '[]'
printf '# Done\n\n| ID | Title |\n|------|-------|\n| 9901 | Closed |\n' > "$FIX/.tickets/DONE.md"
eight_findings
seal
out="$(run_next --drive --scope 9901 --completed verify:9901)" && rc=0 || rc=$?
assert_rc       "exits 5 — the findings gate"        "$rc" 5 "$out"
assert_contains "dispatches the whole tail"          "$out" 'DISPATCH  retro, then queue'

echo "0168 AC4 — the age limit defers on the same rule, and no longer"
scaffold
set_findings_limits 8 2
add_row 9901 'In scope' develop ready ''
add_ticket 9901 develop ready '[]' '' a/x.md
add_findings "$(printf -- '- 2026-01-02 — one entry.')"
add_ended_run r1 2026-01-03
add_ended_run r2 2026-01-04
seal
out="$(run_next --drive --scope 9901)" && rc=0 || rc=$?
assert_rc       "exits 0 while the scope row is dispatchable" "$rc" 0 "$out"
assert_contains "and says so"                                 "$out" 'deferred'
# The same fixture with the scope row gone: the age gate has to fire, or it is deferred forever.
scaffold
set_findings_limits 8 2
add_findings "$(printf -- '- 2026-01-02 — one entry.')"
add_ended_run r1 2026-01-03
add_ended_run r2 2026-01-04
seal
out="$(run_next --drive --scope 9901)" && rc=0 || rc=$?
assert_rc       "exits 5 once the scope is spent"    "$rc" 5 "$out"
assert_contains "on the age limit"                   "$out" 'completed sprint'

echo "0168 AC5 — with no --scope the gate waits for the end of the run"
# FR4. A hand-driven run confirms no scope, and the rule is the user's either way: finish the work
# that is takeable, then run the tail.
scaffold
set_threshold 8
add_row 9901 'Takeable' develop ready ''
add_ticket 9901 develop ready '[]' '' a/x.md
eight_findings
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc       "exits 0 — the takeable row goes first" "$rc" 0 "$out"
assert_contains "dispatching it"                        "$out" 'DISPATCH  develop 9901'
# Nothing takeable: the gate decides here, ahead of COMPLETE, or the tail is never dispatched at all.
scaffold
set_threshold 8
eight_findings
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc           "exits 5 rather than 3"          "$rc" 5 "$out"
assert_contains     "dispatching the tail"           "$out" 'retro, then queue'
assert_not_contains "and not a run-complete line"    "$out" 'COMPLETE'

echo "0168 AC6 — --scope takes a four-digit id"
scaffold
set_threshold 8
seal
out="$(run_next --drive --scope 12)" && rc=0 || rc=$?
assert_rc       "exits 2 — usage"                    "$rc" 2 "$out"
assert_contains "names the argument"                 "$out" '--scope'

echo
echo "$PASS passed, $FAIL failed"
TALLIED=1
[ "$FAIL" -eq 0 ] || exit 1
