#!/bin/sh
#
# Behavioural guard for skills/queue/templates/next: design rows, planning a sprint from its develop
# head, and the legs of a sliced ticket. Split from tests/next.test.sh so the two can run at once;
# fixtures and assertions are in tests/next-fixture.sh.
#
# Usage:  tests/next-design.test.sh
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

# --- 0159 — a ready design row is dispatched, not escalated ------------------------------------
# `--drive` treated `next: design, status: ready` as a person's decision, so every driven sprint
# halted at the first design row. Design is autonomous work — `/design` settles the question and
# writes the answer — and `status: waiting` is the only person-held state left.
# AC1 and AC4 are the two 0038 AC9 cases above, rewritten in place over their original fixtures.

echo "0159 AC2 — a WAITING design row still escalates"
# The line the whole ticket turns on. Without this case the change reads as "design never stops a
# run", which is the over-correction: a designer waiting on an answer is a person's call.
scaffold
add_row 0101 'Waiting on an answer' design waiting ''
add_ticket 0101 design waiting '[]' '' a/one.md
append_section 0101 '## Waiting on

Does legal accept the shorter retention window?'
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc           "exits 4 — escalate"          "$rc" 4 "$out"
assert_contains     "carries the waiting question" "$out" 'shorter retention window'
assert_not_contains "and dispatches no design"    "$out" 'DISPATCH  design'

echo "0159 AC3 — a design row another session holds is stepped over, not dispatched"
scaffold
add_row 0101 'Held by a design session' design  in-progress ''
add_row 0102 'A develop row below it'   develop ready       ''
add_ticket_held 0101 design in-progress '[]' '' a/one.md '"tok9"'
add_ticket      0102 develop ready      '[]' '' b/two.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_rc           "exits 0 — dispatch"                "$rc" 0 "$out"
assert_contains     "dispatches the row below it"       "$out" 'DISPATCH  develop 0102'
assert_not_contains "and not the one already held"      "$out" 'DISPATCH  design'

echo "0159 AC5 — a finished design that moved the row on carries on to the rank walk"
# The `--completed design:<id>` path, which fell to *no routing rule covers it* and stopped a run
# on the one stage that had just succeeded.
scaffold
add_row 0101 'Designed, now buildable' develop ready ''
add_ticket 0101 develop ready '[]' '' a/one.md
seal
out="$(run_next --drive --completed design:0101)" && rc=0 || rc=$?
assert_rc           "exits 0 — dispatch"        "$rc" 0 "$out"
assert_contains     "dispatches the develop it unblocked" "$out" 'DISPATCH  develop 0101'
assert_not_contains "and escalates nothing"     "$out" 'ESCALATE'

echo "0159 FR2 — a row STILL at design after a completed design is a loop, and still escalates"
# The other half of AC5, and the one that keeps the fail-loudly floor: design ran and moved
# nothing, which is a run going round in circles rather than a stage to re-dispatch.
scaffold
add_row 0101 'Design ran and changed nothing' design ready ''
add_ticket 0101 design ready '[]' '' a/one.md
append_section 0101 '## Open design question

Which of the two shapes does this take?'
seal
out="$(run_next --drive --completed design:0101)" && rc=0 || rc=$?
assert_rc       "exits 4 — escalate"              "$rc" 4 "$out"
assert_contains "names the same stage twice over" "$out" 'same ticket, same stage'

echo "0159 AC6 — the depth line runs dry at a queue row, stepping past a ready design row"
scaffold
add_row 0101 'A takeable row'  develop ready ''
add_row 0102 'A design row'    design  ready ''
add_row 0103 'An unspecified row' queue ready ''
add_ticket 0101 develop ready '[]' '' a/one.md
add_ticket 0102 design  ready '[]' '' b/two.md
add_ticket 0103 queue   ready '[]' '' c/three.md
append_section 0102 '## Open design question

Where does the control live?'
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_contains     "runs dry at the queue row"      "$out" 'runs dry at 0103 (next: queue'
assert_not_contains "and not at the design row"      "$out" '0102 (next: design'

echo "0159 AC8 — a design dispatch is gated by the findings buffer exactly as a develop gate is"
# The gate is evaluated at the design arm too. Since 0168 a crossed gate DEFERS while confirmed
# scope is still dispatchable, so the firing case runs at the end of a spent scope — `--scope 9999`
# names an id with no row. The claim asserted is 0159's: the design arm does not skip the gate.
scaffold
set_threshold 2
add_row 0101 'A design question' design ready ''
add_ticket 0101 design ready '[]' '' a/one.md
append_section 0101 '## Open design question

Which of the two shapes does this take?'
add_findings "$(printf -- '- 2026-01-02 — one entry.\n- 2026-01-03 — and a second, which reaches the threshold.')"
seal
out="$(run_next --drive --scope 9999)" && rc=0 || rc=$?
assert_rc           "exits 5 — the findings gate"  "$rc" 5 "$out"
assert_contains     "dispatches the tail"          "$out" 'retro, then queue'
assert_not_contains "and no design session"        "$out" 'DISPATCH  design'
# The deferral half, for the same fixture inside a live scope: the design row goes ahead.
out="$(run_next --drive --scope 0101)" && rc=0 || rc=$?
assert_rc       "exits 0 while the design row is in scope" "$rc" 0 "$out"
assert_contains "dispatching it"                           "$out" 'DISPATCH  design 0101'
assert_contains "and saying the gate is deferred"          "$out" 'deferred'

# --- sprint size — --propose extends a short gate down the rank to a sprint of three to five ------
#
# 2026-09-25, a person's correction: --propose named a one-ticket gate, the supervisor proposed that
# one ticket, and a one-ticket sprint is slower and dearer than /develop by hand. A gate is the
# BATCHING unit and the first dispatch; it is not the scope. So the proposal keeps the gate as the
# first dispatch and extends the SPRINT down the rank, naming the design rows in the way so the run
# does not stop on them. Asserted here against the real script, because the prose rule in
# skills/sprint/SKILL.md was already there and the script still proposed one ticket.

# 0101 leads a gate of one; 0103 is a design row ranked inside the sprint; 0107 is the sixth
# develop row, past the target, and must be named nowhere.
sprint_fixture() {
  scaffold
  add_row 0101 'The head, a gate of one'     develop ready ''
  add_row 0102 'Second develop row'           develop ready ''
  add_row 0103 'A design row inside the run'  design  ready ''
  add_row 0104 'Third develop row'            develop ready ''
  add_row 0105 'Fourth develop row'           develop ready ''
  add_row 0106 'Fifth develop row'            develop ready ''
  add_row 0107 'Sixth develop row, past five' develop ready ''
  add_ticket 0101 develop ready '[]' '' own/one.md
  add_ticket 0102 develop ready '[]' '' own/two.md
  add_ticket 0103 design  ready '[]' '' own/three.md
  add_ticket 0104 develop ready '[]' '' own/four.md
  add_ticket 0105 develop ready '[]' '' own/five.md
  add_ticket 0106 develop ready '[]' '' own/six.md
  add_ticket 0107 develop ready '[]' '' own/seven.md
}

echo "sprint size — a one-ticket gate is proposed as the first dispatch of a five-ticket sprint"
sprint_fixture
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_rc       "exits 0 — still a dispatch decision"          "$rc" 0
assert_contains "the decision is still the gate alone"          "$out" 'DISPATCH  develop 0101'
assert_contains "the gate is still stated as the gate"          "$out" 'PROPOSE   develop | 1 ticket(s)'
assert_contains "the sprint is stated at the target size"       "$out" 'SPRINT    5 develop ticket(s)'
assert_contains "names the next develop row"                    "$out" 'SPRINT    0102 | develop | size s | Second develop row'
assert_contains "names the fifth develop ticket"                "$out" 'SPRINT    0106 | develop | size s | Fifth develop row'
assert_contains "takes the design row in the way into scope"    "$out" 'SPRINT    0103 | design | size s | A design row inside the run'
assert_not_contains "stops at the target"                       "$out" '0107'

echo "sprint size — a queue holding fewer than three says why the sprint is short"
scaffold
add_row 0101 'The head'        develop ready ''
add_row 0102 'The only other'  develop ready ''
add_ticket 0101 develop ready '[]' '' own/one.md
add_ticket 0102 develop ready '[]' '' own/two.md
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_rc       "exits 0"                                        "$rc" 0
assert_contains "states the short sprint and the reason"         "$out" 'SHORT     2 develop ticket(s), under the minimum of 3 — the queue holds no further takeable develop row'
assert_contains "and still names what it has"                    "$out" 'SPRINT    0102 | develop'

echo "sprint size — a gate already at the target is not extended"
propose_fixture
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_contains     "the gate of five is the sprint"             "$out" 'PROPOSE   develop | 5 ticket(s)'
assert_not_contains "no row past the gate is added"              "$out" 'SPRINT    0109'
assert_not_contains "and nothing is reported short"              "$out" 'SHORT'

echo "sprint size — the extension is part of the opt-in proposal, never of a routine cycle"
sprint_fixture
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_not_contains "no SPRINT line without --propose"           "$out" 'SPRINT'

# --- 0188 — plan a sprint from a develop-ready head; design first, and never over a develop's files --

echo "0188 AC1 — a design row heading the queue does not become the sprint; it heads the next one"
scaffold
add_row 0001 'A design row on top' design  ready ''
add_row 0002 'The develop head'    develop ready ''
add_ticket 0001 design  ready '[]' '' own/one.md
add_ticket 0002 develop ready '[]' '' own/two.md
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_rc       "exits 0"                                       "$rc" 0 "$out"
assert_eq       "the block proposes the develop gate"           "$(first_line "$out" PROPOSE)" 'PROPOSE   develop | 1 ticket(s)'
assert_contains "its ticket is the develop head"                "$out" 'TICKET    0002'
assert_contains "the design row heads the next sprint"          "$out" 'DESIGN    0001 | heads the next sprint'
assert_contains "the decision is still design first"            "$out" 'DISPATCH  design 0001'
assert_contains "and the one-ticket sprint says it is short"    "$out" 'SHORT     1 develop ticket(s), under the minimum of 3'

echo "0188 AC2 — with no takeable develop row the proposal is today's design proposal"
scaffold
add_row 0001 'A design row on top' design ready ''
add_row 0002 'A verify row'        verify ready ''
add_ticket 0001 design ready '[]' '' own/one.md
add_ticket 0002 verify ready '[]' '' own/two.md
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_eq       "PROPOSE design, as before"                     "$(first_line "$out" PROPOSE)" 'PROPOSE   design | 1 ticket(s)'
assert_not_contains "and no DESIGN line"                        "$out" 'DESIGN    '

echo "0188 AC3 — a waiting or next: queue row above the develop head still stops the run"
for blocker in waiting queue; do
  scaffold
  if [ "$blocker" = waiting ]; then
    add_row 0001 'Waits on a person' develop waiting ''
    add_ticket 0001 develop waiting '[]' '' own/one.md
  else
    add_row 0001 'Needs specifying' queue ready ''
    add_ticket 0001 queue ready '[]' '' own/one.md
  fi
  add_row 0002 'The develop head' develop ready ''
  add_ticket 0002 develop ready '[]' '' own/two.md
  seal
  out="$(run_next --drive --propose)" && rc=0 || rc=$?
  assert_rc       "a $blocker row exits 4"          "$rc" 4 "$out"
  assert_contains "on that row"                     "$out" 'ESCALATE  0001'
done
# Only design-ready rows are passed: a design row above a waiting row plans from nothing below it.
scaffold
add_row 0001 'A design row on top' design  ready   ''
add_row 0002 'Waits on a person'   develop waiting ''
add_row 0003 'A develop row below' develop ready   ''
add_ticket 0001 design  ready   '[]' '' own/one.md
add_ticket 0002 develop waiting '[]' '' own/two.md
add_ticket 0003 develop ready   '[]' '' own/three.md
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_eq       "the plan walk stops at the waiting row"        "$(first_line "$out" PROPOSE)" 'PROPOSE   design | 1 ticket(s)'
assert_not_contains "and never reaches the develop row past it" "$out" 'TICKET    0003'
# The same for a next: queue row: any row that is not design-ready ends the plan walk, not only
# waiting (the 0188 mutation sweep found the waiting case alone left this half unguarded).
scaffold
add_row 0001 'A design row on top' design  ready ''
add_row 0002 'Needs specifying'    queue   ready ''
add_row 0003 'A develop row below' develop ready ''
add_ticket 0001 design  ready '[]' '' own/one.md
add_ticket 0002 queue   ready '[]' '' own/two.md
add_ticket 0003 develop ready '[]' '' own/three.md
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_eq       "the plan walk stops at the queue row"          "$(first_line "$out" PROPOSE)" 'PROPOSE   design | 1 ticket(s)'
assert_not_contains "and never reaches the develop row past it" "$out" 'TICKET    0003'

echo "0188 AC4 — a design row joining the gate is named as related and does not end the gate"
scaffold
add_row 0002 'The develop head'       develop ready ''
add_row 0003 'A design row, same file' design ready ''
add_row 0004 'A develop row, same file' develop ready ''
add_ticket 0002 develop ready '[]' '' a.md
add_ticket 0003 design  ready '[]' '' a.md
add_ticket 0004 develop ready '[]' '' a.md
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_contains "the gate is 0002 0004"                         "$out" 'DISPATCH  develop 0002 0004'
assert_contains "the design row is related to this gate"        "$out" 'DESIGN    0003 | related to this gate'
assert_not_contains "and is not also listed as a sprint row"    "$out" 'SPRINT    0003'

echo "0188 AC5 — a design row above the head sharing its parent is related, not the next head"
scaffold
add_row 0001 'A design row, same parent' design  ready 0090
add_row 0002 'The develop head'          develop ready 0090
add_ticket 0001 design  ready '[]' 0090 own/one.md
add_ticket 0002 develop ready '[]' 0090 own/two.md
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_contains     "named as related"                          "$out" 'DESIGN    0001 | related to this gate'
assert_not_contains "never as the next head"                    "$out" 'heads the next sprint'

echo "0188 AC6 — only the higher of two unrelated design rows heads the next sprint"
scaffold
add_row 0001 'Higher design row' design  ready ''
add_row 0002 'Lower design row'  design  ready ''
add_row 0003 'The develop head'  develop ready ''
add_ticket 0001 design  ready '[]' '' own/one.md
add_ticket 0002 design  ready '[]' '' own/two.md
add_ticket 0003 develop ready '[]' '' own/three.md
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_contains     "the higher one heads the next sprint"      "$out" 'DESIGN    0001 | heads the next sprint'
assert_not_contains "the lower one is named nowhere"            "$out" '0002'
# The first row left after the scope is a develop row: no next-sprint head is named.
scaffold
add_row 0001 'A design row, same parent' design ready 0090
add_ticket 0001 design ready '[]' 0090 own/one.md
for n in 2 3 4 5 6 7; do
  add_row 000$n "Develop row $n" develop ready ''
  add_ticket 000$n develop ready '[]' '' own/$n.md
done
add_ticket 0002 develop ready '[]' 0090 own/2.md
seal
out="$(run_next --drive --propose)" && rc=0 || rc=$?
assert_contains     "the parent-sharing design row is related"  "$out" 'DESIGN    0001 | related to this gate'
assert_not_contains "and 0007, a develop row, heads nothing"    "$out" 'heads the next sprint'

echo "0188 AC7 — --scope steps over an out-of-scope design row above the gate"
scaffold
add_row 0001 'Outside the scope' design  ready ''
add_row 0002 'The develop head'  develop ready ''
add_ticket 0001 design  ready '[]' '' own/one.md
add_ticket 0002 develop ready '[]' '' own/two.md
seal
out="$(run_next --drive --scope 0002)" && rc=0 || rc=$?
assert_rc       "exits 0"                                       "$rc" 0 "$out"
assert_contains "a NOTE steps over 0001 as outside the scope"   "$(first_line "$out" 'NOTE      0001')" 'outside the confirmed scope'
assert_contains "and dispatches the develop row"                "$out" 'DISPATCH  develop 0002'
out="$(run_next --drive)" && rc=0 || rc=$?
assert_contains "without --scope the design row is dispatched as before" "$out" 'DISPATCH  design 0001'
assert_not_contains "with no NOTE about scope"                  "$out" 'outside the confirmed scope'

echo "0188 AC8 — an in-scope design row ranked below the gate is dispatched first"
scaffold
add_row 0002 'The develop head'    develop ready ''
add_row 0003 'An in-scope design'  design  ready ''
add_ticket 0002 develop ready '[]' '' own/two.md
add_ticket 0003 design  ready '[]' '' own/three.md
seal
out="$(run_next --drive --scope 0002 --scope 0003)" && rc=0 || rc=$?
assert_rc       "exits 0"                                       "$rc" 0 "$out"
assert_contains "dispatches design 0003 before the develop gate" "$out" 'DISPATCH  design 0003'
assert_not_contains "and no develop gate"                       "$out" 'DISPATCH  develop'

echo "0188 AC9 — an in-scope design row over a running develop's files is stepped over"
for files in a.md b.md; do
  scaffold
  add_row 0002 'A develop in progress' develop in-progress ''
  add_row 0003 'An in-scope design'    design  ready       ''
  add_ticket_held 0002 develop in-progress '[]' '' "$files" 'fx01'
  awk -v f="$files" '/^touches:$/ { print "touches:"; print "  - " f; next } { print }' \
    "$FIX/.tickets/items/0002-fixture.md" > "$FIX/i.tmp" && mv "$FIX/i.tmp" "$FIX/.tickets/items/0002-fixture.md"
  add_ticket 0003 design ready '[]' '' a.md
  seal
  out="$(run_next --drive --scope 0003)" && rc=0 || rc=$?
  if [ "$files" = a.md ]; then
    assert_contains     "stepped over, naming the develop row" "$(first_line "$out" 'NOTE      0003')" '0002'
    assert_contains     "and the file"                          "$(first_line "$out" 'NOTE      0003')" 'a.md'
    assert_not_contains "and not dispatched"                    "$out" 'DISPATCH  design 0003'
  else
    assert_contains     "with disjoint files it is dispatched"  "$out" 'DISPATCH  design 0003'
  fi
done

echo "0188 AC10 — a develop gate over a running design's files waits, exit 6"
for files in a.md b.md; do
  scaffold
  add_row 0002 'The develop head'    develop ready       ''
  add_row 0003 'A design in progress' design in-progress ''
  add_ticket 0002 develop ready '[]' '' a.md
  add_ticket_held 0003 design in-progress '[]' '' "$files" 'fx02'
  seal
  out="$(run_next --drive)" && rc=0 || rc=$?
  if [ "$files" = a.md ]; then
    assert_rc       "exits 6 — wait"                            "$rc" 6 "$out"
    wline="$(first_line "$out" 'WAIT      ')"
    assert_contains "the WAIT line names the gate"              "$wline" '0002'
    assert_contains "the design row"                            "$wline" '0003'
    assert_contains "and the file"                              "$wline" 'a.md'
  else
    assert_rc       "with disjoint files it exits 0"            "$rc" 0 "$out"
    assert_contains "and dispatches the gate"                   "$out" 'DISPATCH  develop 0002'
  fi
done

echo "0188 AC11 — design beside a running design or verify is never a conflict"
for stage in design verify; do
  scaffold
  add_row 0002 "A $stage in progress" $stage in-progress ''
  add_row 0003 'An in-scope design'   design ready       ''
  add_ticket_held 0002 $stage in-progress '[]' '' a.md 'fx03'
  add_ticket 0003 design ready '[]' '' a.md
  seal
  out="$(run_next --drive --scope 0003)" && rc=0 || rc=$?
  assert_contains "beside $stage the design row is dispatched"  "$out" 'DISPATCH  design 0003'
done

echo "0188 AC12 — --help lists exit 6 as wait"
scaffold
seal
out="$(run_next --help)" && rc=0 || rc=$?
assert_contains "6 is wait"                                     "$out" '6 wait'

# --- 0174 — the deferral NOTE names the condition the run is in ---------------------------------
# With no --scope there is no confirmed scope, so a NOTE saying the gate waits for one sends a
# supervisor looking for --scope ids it never passed (found verifying 0168, claim 8b1d).
echo "0174 AC1 — with no --scope the NOTE says the gate waits for the run to be out of work"
scaffold
set_threshold 8
add_row 9901 'Takeable' develop ready ''
add_ticket 9901 develop ready '[]' '' a/x.md
eight_findings
seal
out="$(run_next --drive)" && rc=0 || rc=$?
note174="$(first_line "$out" 'NOTE      the findings gate crossed')"
assert_contains     "the NOTE says the gate is deferred until the run is out of work" "$note174" 'deferred until the run is out of work'
assert_not_contains "and never mentions a confirmed scope"                            "$note174" 'confirmed scope'

echo "0174 AC2 — with a --scope naming an unfinished id the wording is unchanged"
scaffold
set_threshold 8
add_row 9901 'In scope' develop ready ''
add_ticket 9901 develop ready '[]' '' a/x.md
eight_findings
seal
out="$(run_next --drive --scope 9901)" && rc=0 || rc=$?
assert_contains "the confirmed-scope NOTE, word for word" "$(first_line "$out" 'NOTE      the findings gate crossed')" \
  'NOTE      the findings gate crossed and is deferred until confirmed scope is finished — FINDINGS.md holds 8 entries'

# --- 0175 AC6 — one run log ending twice is still one completed sprint ------------------------
# A run interrupted and resumed is one sprint (0175), and a superseded run can gain its ending from
# the run that took over its marker. Either way the count is per LOG: two sprint_ended events in one
# file must count once, or a resumed run inflates the age half of the findings gate.
echo "0175 AC6 — a log carrying two sprint_ended events after D counts as one sprint since D"
scaffold
set_findings_limits 8 2
one_takeable_row
add_findings "$(printf -- '- 2026-01-02 — one entry.')"
mkdir -p "$FIX/.tickets/runs"
printf '{"event":"sprint_ended","at":"2026-01-03T12:00:00Z","run":"r1","reason":"stopped"}\n{"event":"sprint_ended","at":"2026-01-04T12:00:00Z","run":"r1","reason":"completed"}\n' \
  > "$FIX/.tickets/runs/r1.jsonl"
seal
out="$(run_next --findings)" && rc=0 || rc=$?
assert_rc       "exits 0"                                  "$rc" 0
assert_contains "counts the one log once"                  "$out" 'has survived 1 completed sprint(s)'
assert_contains "and so stays under a limit of two"        "$out" 'under the limit'

# --- 0231 S3 — `--drive` routes the legs of a sliced ticket ------------------------------------
# A sliced ticket carries `## Progress` (one line per slice) and `slice:`, the last slice of the most
# recent leg, which `handoff --slice` writes. Whether that slice is TICKED is what tells a leg that
# ended cleanly (develop -> develop, or a verify pass) from a verify bounce: the fixtures below are
# the states `handoff` leaves behind, written by hand so this file does not depend on that script.
#
# add_sliced <id> <next> <status> <slice: value> <one expects path> <the ## Progress lines>
add_sliced() {
  cat > "$FIX/.tickets/items/$1-fixture.md" <<ITEM
---
id: "$1"
title: Fixture $1
next: $2
status: $3
qa_level: unit
size: l
parent: ""
blocked_by: []
expects:
  - $5  # new
claimed_by:
claimed_at:
touches:
slice: $4
---

## Problem

## Progress

$6
ITEM
}

# fixture_handed_off_from <id> <stage> — commit the item as it stood at <stage>, then as the fixture
# wrote it, so the item's last commit reads as a hand-off out of <stage> (the earlier version is
# the claimed one, in-progress). `--drive` dispatches a leg
# only after one (a session that died before claiming leaves the same state with no hand-off).
fixture_handed_off_from() {
  fh_f="$FIX/.tickets/items/$1-fixture.md"
  fh_keep="$(mktemp)"
  cp "$fh_f" "$fh_keep"
  sed "s/^next: .*/next: $2/; s/^status: .*/status: in-progress/" "$fh_keep" > "$fh_f"
  seal
  cp "$fh_keep" "$fh_f"
  rm -f "$fh_keep"
  git -C "$FIX" commit -q -am "Hand off $1"
}

echo "0231 AC7 — after develop -> develop, the next leg of the same ticket is dispatched"
scaffold
add_row 0911 'Sliced' develop ready ''
add_sliced 0911 develop ready S1 a/x.md '- [x] S1 — scaffolding — discharges none
- [ ] S2 — the first behaviour — discharges AC1
- [ ] S3 — the rest — discharges AC2'
fixture_handed_off_from 0911 develop
out="$(run_next --drive --completed develop:0911)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch, not the same-stage escalation" "$rc" 0 "$out"
assert_eq "dispatches that ticket's next leg"                 "$(dispatch_line "$out")" 'DISPATCH  develop 0911'

echo "0231 AC7 — after develop -> verify, that ticket alone is verified"
# 0912 was started by this run and shares 0911's file, so the gate recovery would batch the two.
# A leg is its own verify unit (FR5, FR11): the develop session that built it built nothing else.
scaffold
add_row 0911 'Sliced'        verify ready ''
add_row 0912 'Another built' verify ready ''
add_sliced 0911 verify ready S2 a/x.md '- [ ] S1 — scaffolding — discharges none
- [ ] S2 — the first behaviour — discharges AC1
- [ ] S3 — the rest — discharges AC2'
add_ticket 0912 verify ready '[]' '' a/x.md
seal
out="$(run_next --drive --completed develop:0911 --started 0912)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                 "$rc" 0 "$out"
assert_eq "verifies the leg's ticket alone"    "$(dispatch_line "$out")" 'DISPATCH  verify 0911'

echo "0231 AC7 — after a leg verify passes, the next leg is dispatched"
scaffold
add_row 0911 'Sliced' develop ready ''
add_sliced 0911 develop ready S2 a/x.md '- [x] S1 — scaffolding — discharges none
- [x] S2 — the first behaviour — discharges AC1
- [ ] S3 — the rest — discharges AC2'
fixture_handed_off_from 0911 verify
out="$(run_next --drive --completed verify:0911)" && rc=0 || rc=$?
assert_rc "exits 0 — a pass is not a bounce"   "$rc" 0 "$out"
assert_eq "dispatches the next leg"            "$(dispatch_line "$out")" 'DISPATCH  develop 0911'

# AMENDED BY 0234 (AC2), on the user's call: the bounce re-dispatches the leg's ticket, where 0231
# delivered an escalation. Same fixture.
echo "0231 AC7 / 0234 AC2 — after a leg verify fails, the leg is re-dispatched to develop"
scaffold
add_row 0911 'Sliced' develop ready ''
add_sliced 0911 develop ready S2 a/x.md '- [ ] S1 — scaffolding — discharges none
- [ ] S2 — the first behaviour — discharges AC1
- [ ] S3 — the rest — discharges AC2'
# Handed off out of verify, as a real bounce is: the unticked S2 alone is what says "bounce".
fixture_handed_off_from 0911 verify
out="$(run_next --drive --completed verify:0911)" && rc=0 || rc=$?
assert_rc           "exits 0 — dispatch"           "$rc" 0 "$out"
assert_eq           "re-dispatches the leg"        "$(dispatch_line "$out")" 'DISPATCH  develop 0911'
assert_not_contains "escalates nothing"            "$out" 'ESCALATE'

echo "0231 FR8 — a develop that ended no leg is the same-stage loop, not a further leg"
# The state a verify pass leaves, then a develop session that died before it claimed: the item's last
# commit is still verify's hand-off, so nothing came out of develop and dispatching again would loop.
scaffold
add_row 0911 'Sliced' develop ready ''
add_sliced 0911 develop ready S2 a/x.md '- [x] S1 — scaffolding — discharges none
- [x] S2 — the first behaviour — discharges AC1
- [ ] S3 — the rest — discharges AC2'
fixture_handed_off_from 0911 verify
out="$(run_next --drive --completed develop:0911)" && rc=0 || rc=$?
assert_rc           "exits 4 — a person decides"    "$rc" 4 "$out"
assert_contains     "names the same-stage loop"     "$out" 'ESCALATE  0911 is still at next: develop after a completed develop'
assert_not_contains "and dispatches nothing"        "$out" 'DISPATCH'

echo "0231 FR8 — a ticket with every slice ticked has no further leg to dispatch"
scaffold
add_row 0911 'Sliced' develop ready ''
add_sliced 0911 develop ready S2 a/x.md '- [x] S1 — scaffolding — discharges none
- [x] S2 — the rest — discharges none'
fixture_handed_off_from 0911 develop
out="$(run_next --drive --completed develop:0911)" && rc=0 || rc=$?
assert_rc           "exits 4 — nothing is left to build"  "$rc" 4 "$out"
assert_not_contains "and dispatches nothing"              "$out" 'DISPATCH'

echo "0231 AC8 — a started ticket with slices left is finished before a higher-ranked row"
scaffold
add_row 0920 'Ranked above' develop ready ''
add_row 0921 'Sliced'       develop ready ''
add_ticket 0920 develop ready '[]' '' b/y.md
add_sliced 0921 develop ready S2 a/x.md '- [x] S1 — scaffolding — discharges none
- [x] S2 — the first behaviour — discharges AC1
- [ ] S3 — the rest — discharges AC2'
fixture_handed_off_from 0921 develop
out="$(run_next --drive --completed develop:0921 --scope 0921 --scope 0920)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"           "$rc" 0 "$out"
assert_eq "dispatches the sliced ticket" "$(dispatch_line "$out")" 'DISPATCH  develop 0921'

echo "0231 FR8 — the same preference holds in the rank walk, from --started alone"
out="$(run_next --drive --started 0921 --scope 0921 --scope 0920)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                  "$rc" 0 "$out"
assert_eq "the started leg goes before rank 1"  "$(dispatch_line "$out")" 'DISPATCH  develop 0921'
out="$(run_next --drive --scope 0921 --scope 0920)" && rc=0 || rc=$?
assert_eq "and without it, rank decides"        "$(dispatch_line "$out")" 'DISPATCH  develop 0920'

echo "0231 FR8 — a sliced ticket is its own dispatch unit, never a gate member"
# A leg is handed off with `--slice`, per ticket; a gate session working a slice of one ticket and
# all of another would end the leg with no hand-off that describes it.
scaffold
add_row 0920 'Ranked above' develop ready ''
add_row 0921 'Sliced'       develop ready ''
add_ticket 0920 develop ready '[]' '' a/x.md
add_sliced 0921 develop ready S2 a/x.md '- [x] S1 — scaffolding — discharges none
- [x] S2 — the first behaviour — discharges AC1
- [ ] S3 — the rest — discharges AC2'
fixture_handed_off_from 0921 develop
out="$(run_next --drive)" && rc=0 || rc=$?
assert_eq "the gate above it does not take it in"   "$(dispatch_line "$out")" 'DISPATCH  develop 0920'
out="$(run_next --drive --completed develop:0921)" && rc=0 || rc=$?
assert_eq "and its leg takes nothing in"            "$(dispatch_line "$out")" 'DISPATCH  develop 0921'
# Ranked first, unstarted, in the plain walk: it leads a gate of one.
scaffold
add_row 0921 'Sliced'      develop ready ''
add_row 0922 'Ranked below' develop ready ''
add_sliced 0921 develop ready '' a/x.md '- [ ] S1 — scaffolding — discharges none
- [ ] S2 — the rest — discharges AC1'
add_ticket 0922 develop ready '[]' '' a/x.md
seal
out="$(run_next --drive)" && rc=0 || rc=$?
assert_eq "leading the walk, it is a gate of one"   "$(dispatch_line "$out")" 'DISPATCH  develop 0921'

echo "0231 AC9 — every row one gate developed is named in one verify session"
# The 0220 shape: three rows built by one develop session, sharing no file and no parent NOW — the
# gate joined them through a member that has since left verify, or a session corrected an
# `expects:` after the gate formed. Re-running the join over what is at verify splits them.
scaffold
add_row 0931 'Gate lead'   verify ready ''
add_row 0932 'Gate member' verify ready ''
add_row 0933 'Gate member' verify ready ''
add_ticket 0931 verify ready '[]' '' a/one.md
add_ticket 0932 verify ready '[]' '' b/two.md
add_ticket 0933 verify ready '[]' '' c/three.md
seal
out="$(run_next --drive --completed develop:0931 --started 0932 --started 0933)" && rc=0 || rc=$?
assert_rc "exits 0 — dispatch"                       "$rc" 0 "$out"
assert_eq "names all three in one verify session"    "$(dispatch_line "$out")" 'DISPATCH  verify 0931 0932 0933'

echo "0231 AC9 — a sliced ticket's leg does not join a gate's verify session"
add_row 0934 'Sliced' verify ready ''
add_sliced 0934 verify ready S1 a/one.md '- [ ] S1 — the behaviour — discharges AC1
- [ ] S2 — the rest — discharges AC2'
seal
out="$(run_next --drive --completed develop:0931 --started 0932 --started 0933 --started 0934)" && rc=0 || rc=$?
assert_eq "the gate's batch leaves the leg out"      "$(dispatch_line "$out")" 'DISPATCH  verify 0931 0932 0933'

# --- 0231 S4 — waiting and out-of-scope rows, and the held design file ------------------------
# FR9 (absorbing 0226) and FR10 (absorbing 0212). FR9's "in-scope" presupposes a confirmed scope:
# with no --scope, a waiting row still stops the walk exactly as 0038 AC9 and 0188 AC3 assert.

# A `## Waiting on` carrying the FR14 brief, every subsection and two options. `next` does not read
# its shape (S5's `handoff` does); AC10 names a complete brief, so the fixture carries one.
waiting_brief() {
  append_section "$1" '## Waiting on

### Outcome
Retention that legal can sign.
### Where it stands
Everything else in scope keeps running.
### What needs you
Does legal accept the shorter retention window?
### Options
#### Option A — accept
Pros, cons, and what would have to be true.
#### Option B — keep the long window
Pros, cons, and what would have to be true.
### Recommendation
Option A.
### What to do
Reply A or B; resume with /sprint.
### If no answer
This row waits; nothing else does.'
}

echo "0231 AC10 — an in-scope waiting row is stepped over while other in-scope work is takeable"
scaffold
add_row 0941 'Waits on a person' design  waiting ''
add_row 0942 'In-scope develop'  develop ready   ''
add_ticket 0941 design  waiting '[]' '' a/one.md
add_ticket 0942 develop ready   '[]' '' b/two.md
waiting_brief 0941
seal
out="$(run_next --drive --scope 0941 --scope 0942)" && rc=0 || rc=$?
assert_rc           "exits 0 — dispatch"                     "$rc" 0 "$out"
assert_contains     "a NOTE names the waiting row"           "$(first_line "$out" 'NOTE      0941')" 'waiting on a person'
assert_eq           "and the develop row is dispatched"      "$(dispatch_line "$out")" 'DISPATCH  develop 0942'
assert_not_contains "nothing escalates"                      "$out" 'ESCALATE'

echo "0231 AC10 — with the waiting row the only in-scope work, exit 4"
out="$(run_next --drive --scope 0941)" && rc=0 || rc=$?
assert_rc           "exits 4 — escalate"                     "$rc" 4 "$out"
assert_contains     "on the waiting row"                     "$out" 'ESCALATE  0941'
assert_contains     "carrying its question"                  "$out" 'shorter retention window'
assert_not_contains "and dispatches nothing"                 "$out" 'DISPATCH'

echo "0231 FR9 — a stage that leaves its row waiting does not halt a scope with other work"
out="$(run_next --drive --completed design:0941 --scope 0941 --scope 0942)" && rc=0 || rc=$?
assert_rc           "exits 0 — dispatch"                     "$rc" 0 "$out"
assert_eq           "the other in-scope row is dispatched"   "$(dispatch_line "$out")" 'DISPATCH  develop 0942'
out="$(run_next --drive --completed design:0941 --scope 0941)" && rc=0 || rc=$?
assert_rc           "and alone in scope it escalates"        "$rc" 4 "$out"

echo "0231 FR9 — stepped over for in-scope work the walk then cannot dispatch, the waiting row escalates"
# The other in-scope row is a design row naming a file a running develop session holds, so the walk
# steps over it too (0188). Nothing is dispatched: the waiting row is what the run stops on, exit 4,
# not COMPLETE.
scaffold
add_row 0971 'Waits on a person'          develop waiting     ''
add_row 0972 'An in-scope design, held'   design  ready       ''
add_row 0973 'A develop in progress'      develop in-progress ''
add_ticket 0971 develop waiting '[]' '' a/one.md
add_ticket 0972 design  ready   '[]' '' f/held.md
add_ticket_held 0973 develop in-progress '[]' '' f/held.md 'fx73'
waiting_brief 0971
seal
out="$(run_next --drive --scope 0971 --scope 0972)" && rc=0 || rc=$?
assert_rc           "exits 4 — escalate"                     "$rc" 4 "$out"
assert_contains     "on the waiting row"                     "$out" 'ESCALATE  0971'
assert_contains     "carrying its question"                  "$(printf '%s\n' "$out" | grep -A1 'ESCALATE  0971')" 'shorter retention window'

echo "0231 FR9 — a waiting row that is in scope but ranked below in-scope work does not stop it"
scaffold
add_row 0942 'In-scope develop'  develop ready   ''
add_row 0941 'Waits on a person' develop waiting ''
add_ticket 0942 develop ready   '[]' '' b/two.md
add_ticket 0941 develop waiting '[]' '' a/one.md
seal
out="$(run_next --drive --scope 0941 --scope 0942)" && rc=0 || rc=$?
assert_eq           "rank 1 is dispatched"                   "$(dispatch_line "$out")" 'DISPATCH  develop 0942'

echo "0231 AC11 — out-of-scope waiting and next: queue rows above a finished scope: NOTE, exit 5"
scaffold
set_threshold 8
add_row 0951 'Waits, out of scope'       develop waiting ''
add_row 0952 'Needs specifying, outside' queue   ready   ''
add_ticket 0951 develop waiting '[]' '' a/one.md
add_ticket 0952 queue   ready   '[]' '' b/two.md
add_done 0953
eight_findings
seal
out="$(run_next --drive --scope 0953)" && rc=0 || rc=$?
assert_rc           "exits 5 — the findings gate"            "$rc" 5 "$out"
assert_contains     "the waiting row is stepped over"        "$(first_line "$out" 'NOTE      0951')" 'outside the confirmed scope'
assert_contains     "the queue row is stepped over"          "$(first_line "$out" 'NOTE      0952')" 'outside the confirmed scope'
assert_contains     "and the tail is dispatched"             "$out" 'DISPATCH  retro, then queue'
assert_not_contains "no escalation masks it"                 "$out" 'ESCALATE'

echo "0231 AC11 — an IN-scope next: queue row still escalates"
out="$(run_next --drive --scope 0952)" && rc=0 || rc=$?
assert_rc           "exits 4"                                "$rc" 4 "$out"
assert_contains     "on the queue row"                       "$out" 'ESCALATE  0952'

# A design session holding a file in `touches:` that its `expects:` never predicted — the shape 0212
# names: the design pass widened its reading after it claimed.
# add_design_holding <id> <expects path> <touches path>
add_design_holding() {
  cat > "$FIX/.tickets/items/$1-fixture.md" <<ITEM
---
id: "$1"
title: Fixture $1
next: design
status: in-progress
qa_level: unit
size: s
parent: ""
blocked_by: []
expects:
  - $2  # new
claimed_by: "fx61"
claimed_at: 2026-09-09T00:00:00Z
touches:
  - $3  # new
---

## Problem
ITEM
}

echo "0231 AC12 — a develop row expecting a file a design session holds in touches: waits, exit 6"
for held in f/held.md g/other.md; do
  scaffold
  add_row 0961 'A design in progress' design  in-progress ''
  add_row 0962 'The develop head'     develop ready       ''
  add_design_holding 0961 x/read.md "$held"
  add_ticket 0962 develop ready '[]' '' f/held.md
  seal
  out="$(run_next --drive)" && rc=0 || rc=$?
  if [ "$held" = f/held.md ]; then
    assert_rc           "exits 6 — wait"                   "$rc" 6 "$out"
    wline="$(first_line "$out" 'WAIT      ')"
    assert_contains     "the WAIT line names the design"   "$wline" '0961'
    assert_contains     "and the file"                     "$wline" 'f/held.md'
    assert_not_contains "no DISPATCH for the develop row"  "$out" 'DISPATCH'
  else
    assert_rc           "with disjoint files it exits 0"   "$rc" 0 "$out"
    assert_eq           "and dispatches the develop row"   "$(dispatch_line "$out")" 'DISPATCH  develop 0962'
  fi
done

echo "0231 AC12 — a develop that left its row unchanged while the design still holds the file waits"
scaffold
add_row 0961 'A design in progress' design  in-progress ''
add_row 0962 'The develop head'     develop ready       ''
add_design_holding 0961 x/read.md f/held.md
add_ticket 0962 develop ready '[]' '' f/held.md
seal
out="$(run_next --drive --completed develop:0962)" && rc=0 || rc=$?
assert_rc           "exits 6, not 4"                         "$rc" 6 "$out"
assert_contains     "naming the design"                      "$(first_line "$out" 'WAIT      ')" '0961'
assert_not_contains "not the loop escalation"                "$out" 'same ticket, same stage'
add_design_holding 0961 x/read.md g/other.md
seal
out="$(run_next --drive --completed develop:0962)" && rc=0 || rc=$?
assert_rc           "with the file released it is the loop again" "$rc" 4 "$out"

echo "0231 FR10 — a sliced ticket's next leg waits on a held design file too"
scaffold
add_row 0961 'A design in progress' design  in-progress ''
add_row 0963 'Sliced'               develop ready       ''
add_design_holding 0961 x/read.md f/held.md
add_sliced 0963 develop ready S1 f/held.md '- [x] S1 — groundwork — discharges none
- [ ] S2 — the behaviour — discharges AC1'
fixture_handed_off_from 0963 develop
out="$(run_next --drive --completed develop:0963)" && rc=0 || rc=$?
assert_rc           "exits 6 — wait"                         "$rc" 6 "$out"
assert_contains     "the WAIT line names the leg"            "$(first_line "$out" 'WAIT      ')" '0963'
assert_not_contains "and dispatches nothing"                 "$out" 'DISPATCH'

echo
echo "$PASS passed, $FAIL failed"
TALLIED=1
[ "$FAIL" -eq 0 ] || exit 1
